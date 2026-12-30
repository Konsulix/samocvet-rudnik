shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D paint : filter_linear_mipmap,repeat_disable;
uniform vec3 body;
uniform int deposit = 0;
uniform sampler2D veins : filter_linear_mipmap,repeat_disable,hint_default_black;
uniform vec3 ore_hot = vec3(1.,.78,.36);
uniform float phase = 0.;
uniform vec4 movement;
uniform vec3 flash;
uniform float fracture;
uniform vec3 resonance=vec3(0.);
uniform vec3 reflected_tint=vec3(0.);
uniform vec4 cut_a;
uniform vec4 cut_b;
varying vec3 local;
varying vec3 face;

void vertex(){
 local=VERTEX;
 face=NORMAL;
}
float shine(vec3 n,vec3 h,float power){
 return pow(clamp(dot(n,h),0.,1.),power);
}
void fragment(){
 vec2 uv=vec2(.5)+local.xy*vec2(1.,-1.)/1.15;
 vec4 ink=texture(paint,uv);
 vec3 n=normalize(NORMAL);
 vec3 eye=vec3(0.,0.,1.);
 vec3 l=normalize(vec3(-.72,.54,.8));
 vec3 r=reflect(-eye,n);
 float fres=pow(max(0.,1.-n.z),3.);
 float strength=movement.z;
 float offset=movement.w;
 // Sample the original mineral grain on faces revealed by rolling.
 vec3 axis=abs(face);
 vec2 plane=axis.x>axis.y ? local.zy : local.xz;
 if(axis.z>max(axis.x,axis.y)) plane=local.xy;
 vec2 back_uv=.5+vec2(.34,.54)*plane+vec2(.023,-.019)*face.xy;
 vec3 mineral=texture(paint,back_uv).rgb;
 float contour=dot(local,vec3(3.2,-4.7,7.3))+.67*face.y;
 float stripe=sin(contour+mineral.r*.3);
 float seam=smoothstep(.977,.999,stripe)*.22;
 vec3 side=mix(body*.82,mineral,.71)*(.57+.36*n.y+.31*abs(n.x)+.37*UV.x+.22*stripe);
 side+=body*(.06+seam)+vec3(.11,.097,.083)*seam;
 vec3 base=mix(side,ink.rgb,smoothstep(.15,.83,ink.a)*step(.001,face.z));
 // A tilted gem shows a second, displaced layer of inclusions below the facets.
 vec3 through=refract(-eye,n,.61);
 vec3 core=texture(paint,.5+(uv-.5)*.67+through.xy*.19).rgb;
 float delta=dot(n-face,l);
 vec3 col=base*max(.35,1.+delta*.76);
 col+=strength*(core*.27+body*.12)*(1.-max(0.,dot(n,l)));
 float beam=r.x*.8+r.y*.45+local.x*.73-offset;
 float strip=exp(-beam*beam*91.)*smoothstep(-.98,.5,r.y);
 float sky=shine(n,normalize(vec3(.6,.47,1.)),13.);
 float white=shine(n,normalize(l+eye),26.);
 col+=strength*(vec3(.69,.85,1.)*(sky*.55+fres*.48)+vec3(1.,.92,.76)*(strip*.77+white*.82));
 vec3 point=normalize(vec3(flash.xy-local.xy,.94));
 vec3 halfway=normalize(point+eye);
 float diffuse=max(0.,dot(n,point));
 float spec=shine(n,halfway,10.);
 col+=reflected_tint*(.08+diffuse*.42+spec*.68+fres*.33);
 col+=flash.z*(vec3(1.,.57,.22)*(.065+.42*diffuse+body*.59)+vec3(1.,.91,.73)*(.87*spec+.25*fres));
 // Inclusions live in local space, including during dragging, impact and fragmentation.
 if(deposit==1 && UV2.x>.05){
  float incidence=max(0.,dot(n,l));
  float gleam=shine(n,normalize(vec3(-.26,.50,1.)),10.);
  float sweep=fract(TIME*.42+phase*.16);
  float glint=1.-smoothstep(.0,.082,abs(uv.x*.62+(1.-uv.y)*.38-sweep*1.6+.3));
  vec3 steel=mix(vec3(.095,.115,.145),vec3(.86,.917,.973),pow(incidence,.85));
  steel+=vec3(.15,.16,.17)*UV2.y+vec3(.4,.42,.45)*gleam;
  steel+=vec3(.39,.46,.54)*glint*(.32+.68*incidence);
  col=steel*UV2.x+flash.z*vec3(.9,.65,.36)*(.18+.65*spec)+reflected_tint*.35;
 }
 if(deposit==2 && face.z>0.){
  vec4 ore=texture(veins,uv);
  float slow=.5+.5*sin(TIME*1.6+phase);
  float ripple=.5+.5*sin(TIME*3.68+phase*1.7-(uv.x+uv.y)*9.);
  col+=ore.r*ore.a*ore_hot*(.065+.29*slow*slow*(.55+.45*ripple)+.28*strength*white);
 }
 if(fracture>0.){
  float sa=dot(vec4(local,1.),cut_a);
  float sb=dot(vec4(local,1.),cut_b);
  float off=.005*sin(dot(local,vec3(82.,51.,78.)));
  float d=min(abs(sa+off),abs(sb-off));
  float width=max(.0075,.61*fwidth(d));
  float crack=1.-smoothstep(.0,width*1.72,d);
  float glow=exp(-d*17.);
  col+=(vec3(1.,.87,.64)*crack+(.42*body+vec3(.16,.11,.08))*glow)*fracture;
  col+=resonance*(.3+.6*glow+.25*fres);
 }
 col=clamp(col,vec3(0.),vec3(1.55));
 ALBEDO=mix(pow((col+.055)/1.055,vec3(2.4)),col/12.92,step(col,vec3(.04045)));
}

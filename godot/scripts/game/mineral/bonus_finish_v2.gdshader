shader_type spatial;
uniform vec3 resonance=vec3(0.);
uniform float core_heat=0.;
render_mode unshaded,cull_back;
uniform int kind;
uniform vec3 pigment;
uniform float bundle_x=10.;
uniform float sun = 0.0;
uniform float flow=0.0;
uniform vec3 inner_normal;
uniform vec3 outer_normal;
varying vec3 pos;
varying vec3 local_n;
void vertex(){pos=VERTEX;local_n=NORMAL;}
float hash3(vec3 p){
 p=fract(p*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
float value_noise(vec3 p){
 vec3 b=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 vec2 d=vec2(0.,1.);
 return mix(mix(mix(hash3(b),hash3(b+d.yxx),f.x),mix(hash3(b+d.xyx),hash3(b+d.yyx),f.x),f.y),
 mix(mix(hash3(b+d.xxy),hash3(b+d.yxy),f.x),mix(hash3(b+d.xyy),hash3(b+d.yyy),f.x),f.y),f.z);
}
float lobe(float v,float power){return pow(max(0.,v),power);}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 l=normalize(vec3(-.72+sun,.69,.78));
 vec3 eye=vec3(0.,0.,1.);
 vec3 r=reflect(-eye,n);
 float edge=lobe(1.-max(n.z,0.),3.);
 float h=dot(n,normalize(l+eye));
 float a=dot(l,n);
 vec3 warm=vec3(1.,.876,.676);
 vec3 cool=vec3(.52,.72,1.);
 float grain=(value_noise(pos*96.)-.5)*.8+(value_noise(pos*37.)-.5)*.5+(value_noise(pos*15.)-.5)*.33;
 vec3 c=pigment*(.12+warm*max(a,0.)*1.03+cool*(.061+.14*max(n.x,0.)));
 float strip=exp(-pow(abs((r.x+.63-sun*.38)+r.y*.52),2.)*32.)*smoothstep(-.47,.15,r.y);
 float softbox=exp(-pow(abs(r.x-.78+r.y*.32),2.)*45.)*smoothstep(-.63,.65,r.y);
 if(kind<4){
  float fall=kind==0? .015:.026;
  float fiber=value_noise(pos*vec3(29.,120.,120.))-.5;
  c*=1.+grain*.43+fiber*.16;
  c+=warm*(fall*lobe(h,14.)+.017*strip+.014*grain*max(a,0.))+cool*(.013*softbox+edge*.027);
  if(kind==3){
   float crossing=1.-smoothstep(.036,.16,abs(pos.x));
   c*=1.-crossing*(1.-smoothstep(.99,1.103,abs(pos.z)))*.57;
   c*=.64+.37*max(n.z,0.);
   c+=.045*warm*lobe(h,24.);
  }
  if(kind==0 || kind==1){
   float fold=smoothstep(1.115,1.148,abs(pos.x));
   float crease=cos(8.*atan(pos.z,pos.y)+.91*length(pos.yz));
   float creases=1.-fold*(.18+.24*smoothstep(.15,.96,-crease));
   c*=creases*(.54+.46*abs(n.z));
   if(bundle_x<5.){
    // Local paper position transformed into the triangular stack frame.
    bool front=abs(bundle_x)<.2;
    vec2 p=vec2(pos.y+bundle_x, pos.z+(front?-.499:.2494));
    float l0=length(p-vec2(0.,-.499));
    float l1=length(p-vec2(.432,.2494));
    float l2=length(p-vec2(-.432,.2494));
    float closest=front?min(l1,l2):min(l0,bundle_x>0.?l2:l1);
    float seam=smoothstep(.418,.709,closest);
    float d=abs(abs(pos.x-.024)-.494*abs(p.x-.016));
    float face=max(max(dot(p,vec2(.866,-.5)),dot(p,vec2(-.866,-.5))),p.y);
    float ao=1.-.86*(1.-smoothstep(.047,.19,d))*max(smoothstep(.42,.63,face),smoothstep(.64,.83,-p.y));
    c*=ao*(.28+.72*seam);
    if(!front)c*=.58+.42*smoothstep(.09,.76,abs(p.x));
   }
  }
 }else if(kind<8){
  // Wide reflection bands define the brushing even at the 39 px board size.
  float sky=smoothstep(-.21,.56,r.y+r.x*.23);
  float lower=exp(-abs(r.y+.72)*10.);
  float mid=exp(-abs(r.y-.13-r.x*.36)*7.);
  float env=.09+sky*.38+lower*.24+mid*.22+.25*a+.18*max(0.,n.y)+grain*.17;
  c=pigment*max(.064,env)+(.54*pigment+.46*warm)*(strip*.93+lobe(h,28.)*.92)
    +(.70*pigment+.30*cool)*(softbox*.71+edge*.46);
  if(kind==4){c*=vec3(1.,.86,.71)*(.83+.19*n.y);c+=pigment*(.14+.14*n.y)*lobe(n.z,12.);c+=warm*.44*lobe(dot(r,normalize(vec3(-.44+sun*.26,.48,.86))),36.);}
  if(kind==6){
   float ao=clamp(.65+local_n.y*.5+length(pos.xz)*.24,.32,1.);
   float wall=length(pos.xz)/(.002+.721*pow(clamp((pos.y+1.05)/1.505,.003,1.),.76));
   c*=ao*(.44+.68*smoothstep(.72,.99,wall));
   c+=vec3(.58,.55,.49)*smoothstep(.90,.998,wall)*(.65+.35*max(a,.0));
  }
 }else if(kind==8){
  vec3 p=pos*4.+vec3(.5*local_n.y,.1*local_n.z,0.);
  vec3 drift=vec3(sin(flow),cos(flow),sin(flow*2.));
  p+=drift*.097;
  float turbulence=value_noise(p*1.6+.11*drift.yzx)+.52*value_noise(p*4.)+.24*value_noise(p*9.);
  float cloud=value_noise(p*.9+turbulence)+value_noise(p*6.+turbulence)*.24;
  float vein=exp(-abs(cloud-.65)*42.);
  c=mix(vec3(.002,.026,.072),vec3(.028,.65,.66),smoothstep(.17,1.12,cloud));
  c=mix(c,COLOR.rgb,.29)*(.25+.52*max(a,0.)+.4*n.z)+grain*.038;
  c+=vec3(.035,.18,.18)*vein+vec3(.007,.16,.3)*lobe(-n.y,3.);
  vec2 window=vec2(r.x+.55-sun*.45,r.y-.56);
  window.x-=.41*window.y;
  float pane=(1.-smoothstep(.16,.22,abs(window.x)))*(1.-smoothstep(.105,.175,abs(window.y)));
  c*=vec3(.46,.51,.60)*(.67+.43*max(a,0.));
  float band=min(abs(dot(inner_normal,pos)),abs(dot(outer_normal,pos)));
  c*=.53+.47*smoothstep(.024,.135,band);
  c+=vec3(.007,.088,.09)*smoothstep(.38,.86,cloud)*(.54+.46*sin(flow+3.1*pos.y));
  c+=cool*(.29*edge+.37*lobe(h,24.)+.23*softbox)+pane*vec3(.78,.93,1.)*.78;
  float strength=max(resonance.r,max(resonance.g,resonance.b));
  c=mix(c,pow(resonance,vec3(2.2))*(.48+cloud*.76+.36*n.z)+pane*.6+vec3(.29*edge+.08*vein),min(1.,strength*1.35));
  float core=exp(-dot(pos.xy,pos.xy)*7.);
  c+=(resonance*(.4+cloud+vein*1.6)+vec3(.99,.88,.69)*core*core_heat*1.1)*core_heat*(.4+.84*core);
 }else{c=vec3(2.4,1.52,.46);}
 ALBEDO=max(c,vec3(0.));
}

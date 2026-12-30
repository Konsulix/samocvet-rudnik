shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float seconds;
uniform float flicker;
uniform float power=1.;
uniform float small=0.;
float rnd(float t){return fract(sin(t*73.331+18.74)*23456.123);}
void vertex(){
 vec3 p=(MODELVIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz;
 float s=length(MODEL_MATRIX[0].xyz);
 POSITION=PROJECTION_MATRIX*vec4(p+vec3(VERTEX.xy*s,.025*s),1.);
}
float seg(vec2 p,vec2 a,vec2 b){
 vec2 ab=b-a;
 float h=clamp(dot(p-a,ab)/max(dot(ab,ab),.0000001),0.,1.);
 return length(p-a-h*ab);
}
void fragment(){
 vec2 p=vec2(UV.x-.5,.5-UV.y);
 float t=seconds;
 float gain=power*(1.+small*.26);
 float r=length(p)/gain;
 float aa=max(fwidth(p.x)*.58,.001);
 float a=atan(p.y,p.x+.00001);
 // A tiny live coal with an irregular, changing corona.
 float star=pow(abs(cos(a*3.+t*1.7)),15.)+.62*pow(abs(sin(a*5.-t*1.3)),28.);
 float heat=exp(-19.*r)*.83+exp(-8.*r)*.21+star*exp(-19.*r)*1.02;
 float hot=(1.-smoothstep(.013-aa,.025+aa,r))*1.28+exp(-46.*r)*.91;
 float smoke=0.;
 for(int i=0;i<5;i++){
  float u=fract(t*.92+float(i)/5.);
  float y=.032+(.38-.45*(power-1.))*u;
  float x=.058*sin(t*3.1-7.5*u)*u+.053*u;
  vec2 q=(p-vec2(x,y))/vec2(.021+.047*u,.075+.02*u);
  smoke+=exp(-dot(q,q))*sin(3.14159*u)*.135;
 }
 // Each spark has its own launch time, azimuth and ballistic arc.
 float flecks=0.;
 for(int i=0;i<10;i++){
  float j=float(i);
  float clock=t*(1.55+.47*rnd(j))+.386*j;
  float seed=floor(clock)+j*63.;
  float u=fract(clock);
  float theta=.035+3.06*rnd(seed+.37);
  vec2 v=vec2(cos(theta),sin(theta))*(.175+.27*rnd(seed+2.6))*power;
  vec2 xy=v*u-vec2(0.,.157)*u*u;
  vec2 vel=v-vec2(0.,.314)*u;
  float dst=seg(p,xy,xy-vel*(.134-.073*u));
  float width=(.0047+.003*rnd(seed+.15))*(1.-u*.5)+.003*small;
  float intensity=smoothstep(.0,.11,u)*(1.-smoothstep(.4,.96,u));
  flecks+=intensity*(1.-smoothstep(max(.0,width-aa),width+aa,dst));
 }
 float flames=(heat+hot)*flicker;
 vec3 tint=mix(vec3(1.47,.201,.01),vec3(2.68,2.14,.91),clamp(hot+.2*star,.0,1.));
 float alpha=clamp(smoke+flames+flecks,0.,1.);
 vec3 rgb=(vec3(.62,.54,.49)*smoke+tint*flames+vec3(2.,.765,.08)*flecks)/max(.0001,smoke+flames+flecks);
 ALBEDO=rgb;
 ALPHA=alpha*(1.-smoothstep(.43,.5,length(p)));
}

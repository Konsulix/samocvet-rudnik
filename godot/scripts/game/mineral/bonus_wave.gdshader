shader_type canvas_item;
render_mode unshaded,blend_add;
uniform vec2 source;
uniform float time;
uniform int mode;
uniform vec3 tint;
uniform float power=1.;
uniform float reach=1.;
float hash(vec2 p){
 vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.y)*v.z);
}
float noise2(vec2 p){
 vec2 a=floor(p),u=fract(p);u*=u*(3.-2.*u);
 return mix(mix(hash(a),hash(a+vec2(1.,0.)),u.x),mix(hash(a+vec2(0.,1.)),hash(a+1.),u.x),u.y);
}
float bell(float x){return exp(-x*x);}
uniform vec2 cells=vec2(8.,9.);
void fragment(){
 vec2 p=UV*cells-source;
 p/=reach;
 float t=max(time,0.);
 float r=length(p);
 vec2 dir=p/max(.05,r);
 vec2 sample_at=p*4.-dir*t*16.;
 float f=.57*noise2(sample_at)+.28*noise2(sample_at*2.7)+.15*noise2(sample_at*6.6);
 float core=0.,hot=0.,glow=0.;
 if(mode<2){
  if(mode==1)p=p.yx;
  float x=abs(p.x);
  float a=t-x*.032;
  float j=p.y+.17*(f-.5);
  float plume=exp(-max(0.,a)*25.)*smoothstep(-.008,.003,a);
  float spread=.055+.47*f+.13*exp(-x*2.);
  hot=plume*bell(j/spread)*(.46+1.6*f);
  core=plume*bell(j/(.035+.065*f))*.94;
  glow=bell(j/.61)*plume*.4+bell(r/.75)*exp(-t*18.);
  hot+=bell(r/(.32+.34*f))*exp(-t*29.);
 }else if(mode==2){
  float wave=(max(abs(p.x),abs(p.y))*.55+r*.45)-t*27.;
  glow=bell(r/2.)*exp(-t*11.)*.72;
  float a=r+(.5-f)*.94;
  hot=bell(a/(.45+min(1.7,t*19.)))*(.38+f*2.)*exp(-t*11.);
  core=bell(a/(.42+t*6.))*exp(-t*21.)*1.52;
  hot+=bell((wave+.42*(f-.5))/.23)*(.35+f)*exp(-t*13.);
 }else if(mode==3){
  float fade=1.-smoothstep(.0,.45,t);
  float pulse=bell((r-t*16.)/.23)*fade;
  glow=bell(r/1.49)*exp(-t*4.)*.44;
  hot=bell(r/.54)*exp(-t*12.)+pulse*.26;
  core=pulse*.18;
 }else{
  hot=bell(r/.45)*exp(-t*17.)*(.46+f);
  core=bell(r/.18)*exp(-t*25.);
  glow=bell(r/.86)*exp(-t*12.)*.46;
 }
 vec3 rgb=vec3(1.,.36,.053)*hot+vec3(1.,.48,.13)*glow+vec3(1.,.92,.68)*core;
 if(mode==3)rgb=tint*(hot+glow)+vec3(.87,.98,1.)*core;
 COLOR=vec4(rgb*power,step(0.,time));
}

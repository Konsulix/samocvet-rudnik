shader_type canvas_item;
render_mode unshaded,blend_disabled;

uniform sampler2D field : hint_screen_texture,filter_linear,repeat_disable;
uniform vec2 source;
uniform vec3 tint;
uniform float time;
uniform float collapse;
uniform bool resonant;
uniform bool dual;
// xy in cells, z in seconds since impact, w selects the shape of the front.
uniform vec4 hits[24];
uniform int count;

float hash(vec2 p){
 vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.y)*v.z);
}
float noise2(vec2 p){
 vec2 a=floor(p),u=fract(p);u*=u*(3.-2.*u);
 return mix(mix(hash(a),hash(a+vec2(1.,0.)),u.x),mix(hash(a+vec2(0.,1.)),hash(a+1.),u.x),u.y);
}
float cloud(vec2 p){
 mat2 m=mat2(vec2(1.63,1.21),vec2(-1.21,1.63));
 float n=.53*noise2(p); p=m*p+11.;
 n+=.27*noise2(p); p=m*p-8.;
 return n+.14*noise2(p)+.06*noise2(m*p+27.);
}
float g(float x){return exp(-x*x);}
vec3 heat(float e){
 float x=clamp(e,0.,3.);
 return vec3(1.-exp(-3.8*x),1.-exp(-1.19*x*sqrt(x)),1.-exp(-.31*x*x));
}
uniform vec2 cells=vec2(8.,9.);
void fragment(){
 vec2 uv=UV*cells;
 vec2 px=SCREEN_PIXEL_SIZE/max(vec2(.00001),fwidth(uv));
 vec2 p=uv-source;
 float r=length(p);
 vec2 dir=p/max(.05,r);
 vec2 warp=vec2(0.);
 vec3 light=vec3(0.);
 float cover=0.;
 float intensity=0.;
 float soil=0.;
 float shade=0.;
 float rim=0.;
 float dust_flow=0.;
 vec2 flow=uv+vec2(.17,1.46)*time;
 float n=cloud(flow*3.7);
 float f=.62*cloud(flow*7.9+3.1*n)+.38*n;
 float j=f-.5;
 if(resonant){
  // The glass draws in the surrounding reflections before the front passes.
  float wind=smoothstep(dual?-.338:-.246,-.018,time)*(1.-smoothstep(-.018,.128,time));
  float peak=g(time/.041);
  float separation=dual?1.06:.84;
  float release=dual?1.:.62;
  float radial=dual?mix(r,(abs(p.x)+abs(p.y))*.79,.42):r;
  float front=radial-time*(dual?32.:19.);
  float strength=smoothstep(-.012,.013,time)*exp(-max(0.,time)*(dual?5.3:8.7));
  float wave=g((front+.10*j)/.285)*strength;
  float after=g((front+.47)/.64)*strength;
  float edge=g((r-separation*(1.4-.54*wind))/.24);
  shade=wind*(dual?.24:.119)*(1.-g(r/.77));
  warp=dir*(release*(.175*wave-.054*after)-.069*wind*edge);
  vec3 prismatic=mix(vec3(.58,.8,.93),vec3(1.,.72,.38),.5+.47*sin(6.*dir.x+3.*dir.y+front*6.));
  vec3 color=dual?prismatic:mix(tint,vec3(1.),.14);
  light+=color*(wave*.56+after*.23+wind*edge*.18)*release;
  light+=mix(tint,vec3(1.,.86,.64),.33)*(.38*wind*g(r/1.17)+peak*.87*g(r/1.53));
  light+=color*.49*g(collapse/.047)*g(r/1.13);
  rim=wave*.155*release;
  if(dual){
   // Stray light stays in suspended grit behind the travelling glass front.
   float lag=time-(abs(p.x)+abs(p.y))*.025;
   float cloudlet=cloud(uv*5.8-dir*time*6.4+n*1.7);
   float trail=smoothstep(.0,.062,lag)*(1.-smoothstep(.084,.296,lag));
   light+=trail*mix(vec3(.21,.32,.44),vec3(.55,.41,.26),cloudlet)*(.046+smoothstep(.31,.75,cloudlet)*.47);
   light+=prismatic*pow(max(0.,cloudlet),5.)*trail*.81;
   warp+=dir*trail*j*.11;
  }
 }
 // Combine simultaneous bursts before tonemapping. The first burst should
 // remain legible even where several loads meet on the same row.
 for(int i=0;i<24;i++){
  if(i>=count) break;
  vec4 h=hits[i];
  vec2 q=uv-h.xy;
  float a=h.z;
  float d=length(q);
  vec2 normal=q/max(.12,d);
  float end=1.-smoothstep(.279,.392,a);
  float hot=0.;
  float haze=0.;
  float shock=0.;
  float flash=0.;
  float fade=exp(-a*9.);
  if(h.w<1.5){
   if(h.w>.5) q=q.yx;
   float x=abs(q.x);
   float age=a-x*.032;
   float band=g((q.y+.22*j)/(.225+.23*f));
   float spark=smoothstep(-.017,.006,age)*exp(-max(0.,age)*26.);
   hot=band*spark*(.43+f*2.56+g(q.y/.10))+.79*g(d/.46)*fade;
   flash=(band+.22*g(q.y/.65))*g(age/.042);
   haze=g((q.y+j*.31)/.53)*smoothstep(.012,.061,age)*g((age-.091)/.12)*f;
   shock=g((x-a*31.)/.33)*g(q.y/.7);
  }else if(h.w>5.5){
   // A carried charge bursts at the drill tip. Transport the texture in
   // expanding material coordinates so the flame curls move with the gas.
   vec2 axis=h.xy-source;
   axis/=max(.01,length(axis));
   float expansion=1.-exp(-a*12.5);
   vec2 rise=vec2(0.,3.8*a*a)-axis*(.17*expansion);
   vec2 rel=q+rise;
   float reach=.29+1.39*expansion+1.06*a;
   vec2 u=rel/reach;
   float radius=length(u);
   vec2 outwards=u/max(.09,radius);
   vec2 shear=vec2(-outwards.y,outwards.x);
   float lift=dot(axis,shear);
   float turn=a*(1.9+lift*1.17)*exp(-radius*.79);
   vec2 adv=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*u;
   vec2 seed=h.xy*.79;
   vec2 curl=vec2(cloud(adv*2.7+seed+vec2(0.,3.2*a)),
                  cloud(adv*2.7-seed-vec2(3.1*a,4.7)))-.5;
   vec2 rolling=adv+curl*.52+shear*.082*sin(radius*7.-a*24.);
   float billow=cloud(rolling*4.2+seed+vec2(0.,a*2.8));
   float grain=cloud(rolling*9.5+seed+billow*2.2-outwards*2.4*a);
   float fine=cloud(rolling*18.6+seed+grain*1.52-adv*a*9.);
   float gas=.54*billow+.32*grain+.14*fine;
   float edge=radius+(.5-gas)*.71;
   float lobe=1.-smoothstep(.59,1.08,edge);
   float hollow=smoothstep(.053,.21,a)*(1.-smoothstep(.07,.58,edge));
   float core=g(length(rel)/(.31+.51*expansion))*exp(-a*24.);
   float roll=g((edge-.61)/.32);
   float front=mix(max(abs(q.x),abs(q.y)),d,.79)-a*26.;
   shock=g((front+.8*(gas-.5))/.25)*exp(-a*9.)*(1.-smoothstep(1.7,3.04,d));
   float cooling=exp(-a*8.3)*(1.-smoothstep(.156,.30,a));
   float flame=max(0.,1.21+8.1*(gas-.5)+roll*.71-a*4.9);
   hot=core*2.33+lobe*flame*cooling*(1.-hollow)+shock*.41*gas;
   flash=g(d/1.76)*exp(-a*17.);
   haze=(lobe*.57+roll*.41)*smoothstep(.029,.125,a)*(1.-smoothstep(.158,.362,a));
   haze*=clamp(.19+gas*1.48,0.,1.)*(1.-.91*hollow);
   dust_flow+=haze*(gas-f);
   warp+=normal*.041*roll*cooling*(gas+.3);
  }else if(h.w<2.5){
   float dist=max(abs(q.x),abs(q.y));
   float front=mix(dist,d,.78)-a*26.;
   float radius=.21+1.55*(1.-exp(-a*16.));
   float body=1.-smoothstep(.55*radius,1.13*radius,d-j*1.52);
   float core=g(d/(.38+min(.52,6.*a)));
   hot=(body*max(0.,.86+j*6.9+core*2.12-a*4.6)+1.21*core)*fade;
   shock=g((front+j*.93)/.28)*exp(-a*9.)*(1.-smoothstep(1.67,3.23,d));
   hot+=shock*(.12+f)*smoothstep(.31,.77,n);
   flash=g(d/2.06)*exp(-a*15.);
   haze=(body+.33*g(front+.63)*(1.-smoothstep(1.9,3.06,d)))*smoothstep(.03,.129,a)*(1.-smoothstep(.16,.33,a))*(.51+f);
  }else{
   // A narrow impact throws crushed rock out from the helix.
   bool launch=h.w<4.5;
   float speed=launch?11.:15.;
   float radius=.18+(launch?.85:1.13)*(1.-exp(-a*speed));
   float shell=d-radius+j*.47;
   float jets=cloud(normal*5.7+vec2(a,-a)*3.+h.xy);
   shock=g(shell/.184)*exp(-a*11.);
   hot=(.46+jets)*g(d/.35)*exp(-a*28.)+(launch?.076:.19)*shock*smoothstep(.22,.7,jets);
   haze=(g(shell/(.19+.45*a))*1.21+.53*g(d/radius))*f*(.32+jets*1.57)*exp(-a*5.);
   flash=(launch?.42:.72)*fade*g(d/.54);
   if(!launch)shade+=.27*g(d/.46)*g((a-.09)/.078);
  }
  float gain=end*(resonant?.60:1.);
  warp+=normal*shock*gain*.091;
  intensity+=hot*gain*(resonant?.87:1.);
  soil+=haze*gain;
  cover+=flash*gain;
 }
 vec2 sample_uv=clamp(SCREEN_UV-warp*px,SCREEN_UV+(vec2(.02)-uv)*px,SCREEN_UV+((cells-vec2(.02))-uv)*px);
 vec3 bg=texture(field,sample_uv).rgb;
 bg*=1.-min(shade,.32);
 vec3 grit=mix(vec3(.085,.076,.073),vec3(.58,.49,.39),smoothstep(.18,.79,f+dust_flow));
 bg=mix(bg,grit,1.-exp(-1.16*soil));
 vec3 fuel=heat(intensity);
 light+=vec3(.93,.53,.23)*cover*.51;
 vec3 result=1.-(1.-bg)*(1.-fuel)*exp(-light);
 COLOR=vec4(mix(result,bg,resonant?.145:.065)+rim,1.);
}

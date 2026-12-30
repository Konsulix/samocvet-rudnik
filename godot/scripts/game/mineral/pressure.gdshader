shader_type canvas_item;
render_mode unshaded,blend_disabled;

uniform sampler2D field : hint_screen_texture,filter_linear,repeat_disable;
uniform vec2 center;
uniform float time;
uniform int kind;
// Zero keeps the original BlastPressure preview unchanged.
uniform float restraint=0.;

float g(float a){return exp(-a*a);}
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
 mat2 stepper=mat2(vec2(1.63,1.21),vec2(-1.21,1.63));
 float n=.5*noise2(p); p=stepper*p+11.;
 n+=.26*noise2(p); p=stepper*p-8.;
 n+=.14*noise2(p); p=stepper*p+27.;
 n+=.069*noise2(p)+.031*noise2(stepper*p);
 return n;
}
vec3 fire(float energy){
 // Cooling edges keep their ochre and iron-red tones.
 float x=clamp(energy,0.,4.);
 return vec3(1.-exp(-3.9*x),1.-exp(-1.16*x*sqrt(x)),1.-exp(-.30*x*x));
}

uniform vec2 cells=vec2(8.,9.);
void fragment(){
 vec2 uv=UV*cells;
 vec2 p=uv-center;
 float r=length(p);
 vec2 dir=p/max(.05,r);
 vec2 px=SCREEN_PIXEL_SIZE/max(vec2(.00001),fwidth(uv));
 float t=max(time,0.);
 bool wide=kind==1;
 bool mass=kind==2;
 float size=(mass?1.8:(wide?1.17:.80))*(1.-.104*restraint);
 float windup=smoothstep(-.207,-.028,time)*(1.-smoothstep(-.015,.121,time));
 float strike=smoothstep(-.012,.003,time);
 float dist=max(abs(p.x),abs(p.y));
 float side=min(abs(p.x),abs(p.y));
 float front=mass?dist*.62+r*.38:dist;
 float arrival=mass?dist*.040:dist*.032+(wide?.040:0.);
 float age=time-arrival;
 float lane=mass?1.:(1.-smoothstep(wide?1.23:.31,wide?1.68:.65,side));
 float wave=front-t*(mass?27.:32.);
 float edge=g((wave-.13)/.29)*exp(-t*5.)*strike;
 edge*=mass?1.:(.22+.78*lane);
 float recoil=edge*(mass?.139:.101)-.034*windup*g((r-1.42)/.76);
 vec2 sample_uv=SCREEN_UV-dir*px*recoil;
 vec3 bg=texture(field,clamp(sample_uv,SCREEN_UV+(vec2(.02)-uv)*px,SCREEN_UV+((cells-vec2(.02))-uv)*px)).rgb;
 bg*=1.-windup*(.17+.115*g((r-1.85)/1.17));
 bg*=1.+.26*edge;
 bg+=vec3(.98,.31,.053)*windup*.13*g(r/(size*1.07));
 if(time>-.013){
  // Advect several scales of hot gas outwards, with a slower buoyant soot trail.
  float radius=size*(.18+1.47*(1.-exp(-t*13.)));
  vec2 q=(p+vec2(.042*t,1.92*t*t))/(.54+.53*radius);
  vec2 curl=vec2(cloud(q*2.7+vec2(0.,t*3.)),cloud(q*2.4-vec2(t*2.,16.)))-.5;
  float roll=cloud(q*3.25+curl*2.67-dir*.64*t+vec2(9.,t*2.8));
  float billow=cloud(q*6.8+curl*3.-dir*t*2.7+roll*.82);
  float fleck=cloud(p*14.+curl*6.-t*dir*8.);
  float gas=.60*roll+.24*billow+.16*fleck;
  float lobe=length(p+vec2(0.,1.92*t*t))+size*(.52-gas)*1.69;
  float body=1.-smoothstep(radius*.64,radius*1.16,lobe);
  float shell=1.-smoothstep(radius*.85,radius*1.26,lobe);
  float flash=g(t/.043)*g(r/(size*(.58+10.*t)));
  float warmth=exp(-t*(mass?7.8:10.4))*(1.-smoothstep(.19,.331,t));
  float density=clamp(.17+gas*1.36,0.,1.)*shell;
  float core=g(lobe/(size*(.28+min(.71,t*7.))));
  float flame=body*max(0.,(gas-.385)*9.4+.87+core*2.4-t*5.2)*warmth;
  float soot=density*smoothstep(.03,.176,t)*(1.-smoothstep(.194,.51,t));
  float puff=0.;
  float jet=0.;
  float trail=0.;
  if(!mass){
   // Each of the six lanes vents separately from the centre of its own stick.
   vec2 along=abs(p.x)>abs(p.y)?p:p.yx;
   float gap=wide?abs(along.y-clamp(round(along.y),-1.,1.)):side;
   float drift=noise2(vec2(along.x*5.-t*18.,along.y*7.));
   float width=(.17+.39*gas+.08*drift)*(1.-.13*restraint);
   float local=age+.013*(drift-.4);
   float thrust=smoothstep(-.024,.0,local)*exp(-max(0.,local)*21.);
   float tip=g(gap/width)*g(local/.022);
   float ribs=g((gap+.23*(billow-.5))/(width*.57));
   jet=lane*(tip*(.69+gas)+thrust*(.12+1.02*ribs+.82*gas)*g(gap/width))*(.56+.86*billow);
   trail=lane*exp(-abs(age-.115)*7.)*g(gap/(.38+gas*.62))*smoothstep(.015,.10,age);
   soot+=trail*(.51+.43*gas);
  }else{
   puff=g((wave+.92*(gas-.51))/.32)*exp(-t*8.)*(.46+gas);
   soot+=.86*smoothstep(-.035,.029,age)*g((age-.091)/.151)*smoothstep(.28,.76,gas)*(1.-smoothstep(4.05,4.72,dist));
  }
  float ember=pow(max(0.,gas+.28*fleck-.21),3.)*soot;
  float burn=(.83*flame+flash*2.35+jet+puff+.81*ember*exp(-t*7.))*strike;
  float glare=(1.61*g(t/.051)+.42*warmth)*g(r/(size*1.81))+.51*lane*g(age/.046);
  vec3 smoke=mix(vec3(.073,.066,.071),vec3(.45,.392,.326),smoothstep(.22,.83,roll+curl.x*.51));
  smoke+=vec3(.32,.147,.058)*gas*exp(-t*4.);
  vec3 base=mix(bg,smoke,clamp(soot*.89+body*.78*warmth,0.,.94)*strike);
  vec3 fuel=fire(burn*(1.-.23*restraint));
  vec3 bloom=vec3(1.,.51,.19)*glare*strike*.61;
  vec3 lit=1.-(1.-base)*(1.-fuel)*exp(-bloom*(1.-.28*restraint));
  float through=restraint*(.085+.12*smoothstep(.04,.186,t));
  bg=mix(lit,bg,max(through,smoothstep(.376-.075*restraint,.55-.054*restraint,t)));
 }
 COLOR=vec4(bg,1.);
}

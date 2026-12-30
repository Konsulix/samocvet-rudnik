shader_type canvas_item;
render_mode unshaded,blend_add;
uniform vec2 source;
uniform float time;
uniform vec3 tint;
float bell(float x){return exp(-x*x);}
float wave(float t,float r,float speed){
 float d=r-speed*t;
 return (.1*bell(d/.49)+.23*bell(d/.071))*smoothstep(0.,.042,t)*(1.-smoothstep(.085,.42,t));
}
uniform vec2 cells=vec2(8.,9.);
void fragment(){
 vec2 p=UV*cells-source;
 float t=time;
 float r=length(p);
 float life=smoothstep(.04,.31,t)*(1.-smoothstep(1.09,1.27,t));
 float beat=.64+.36*cos((t-.42)*35.);
 float peak=bell((t-.438)/.054);
 float last=bell((t-1.11)/.064);
 float glow=life*(.16+.14*beat)+peak*.38+last*.71;
 float field=wave(t-.169,r,18.)*.56+wave(t-.413,r,24.)+wave(t-1.095,r,20.)*1.29;
 vec2 v=p-vec2(0.,-.11*life);
 float rays=pow(abs(cos(atan(v.y,v.x+.00001)*5.+.54)),24.)*bell(r/1.43);
 vec3 light=mix(tint,vec3(1.),.14);
 vec3 col=light*(field+glow*bell(r/1.12)+(.19*peak+.36*last)*rays);
 col+=mix(tint,vec3(1.),.6)*(.32*peak+.86*last)*bell(v.y/.045)*bell(v.x/1.48);
 col+=vec3(1.,.91,.73)*last*bell(length(v)/.41);
 COLOR=vec4(col,1.);
}

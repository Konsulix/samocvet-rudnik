shader_type spatial;
render_mode unshaded, cull_back, depth_prepass_alpha;
uniform float time_after;
uniform float opacity;
float shine(float x, float p) {return pow(clamp(x,0.,1.),p);}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 r=reflect(vec3(0.,0.,-1.),n);
 vec3 key=normalize(vec3(-.72,.59,.79));
 float exposed=clamp(dot(n,key),0.,1.);
 float rim=1.-clamp(n.z,0.,1.);
 float upper=smoothstep(.22,.62,r.y+.32*r.x);
 float dark=exp(-abs(r.y+.04+.23*r.x)*9.);
 float lower=exp(-abs(r.y+.67)*9.);
 float sweep=shine(dot(r,normalize(vec3(-.61,.64,.56))),19.);
 float strip=exp(-abs(.74*r.x+.36*r.y-.31+.34*UV.x)*14.);
 float grain=fract(sin(dot(floor(UV*vec2(307.,51.)),vec2(51.317,17.55)))*836.75);
 vec3 metal=vec3(.72,.305,.066)*(.095+.5*exposed+.27*upper+.29*lower+.03*grain);
 metal*=1.-.52*dark;
 metal+=vec3(1.,.75,.39)*(.92*strip+1.66*sweep+.21*rim*rim);
 float cut=step(1.5,UV.y);
 float edge=exp(-min(UV.x,1.-UV.x)*85.);
 vec3 raw=vec3(.94,.59,.25)*(.4+.56*grain+.43*exposed);
 metal=mix(metal,raw,cut);
 float heat=exp(-time_after*18.);
 metal+=vec3(1.,.41,.09)*(1.+2.7*max(cut,edge))*heat;
 ALBEDO=metal*(1.-.54*smoothstep(.085,.29,time_after));
 ALPHA=opacity;
}

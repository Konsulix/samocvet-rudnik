shader_type spatial;
render_mode unshaded,cull_disabled;
uniform bool brass=false;
uniform vec3 tint;
void fragment(){
 vec3 n=normalize(NORMAL);
 float nL=abs(dot(n,normalize(vec3(-.72,.45,.95))));
 float stripe=pow(abs(dot(n,normalize(vec3(.32,.54,.87)))),12.);
 vec3 color=brass?vec3(.69,.31,.093):pow(tint,vec3(2.2));
 color*=.36+.84*nL;
 color+=vec3(.99,.88,.67)*(.094+1.62*stripe);
 if(brass){
  float bevel=pow(abs(dot(n,normalize(vec3(-.6,.08,1.)))),15.);
  color=vec3(.87,.41,.13)*(.26+.53*nL+.27*n.y)+vec3(1.,.80,.43)*(1.15*stripe+bevel);
 }else color+=tint*.51;
 ALBEDO=color;
}

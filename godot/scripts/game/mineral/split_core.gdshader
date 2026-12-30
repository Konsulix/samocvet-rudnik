shader_type spatial;
render_mode unshaded,cull_back;
uniform sampler2D paint: filter_linear_mipmap,repeat_disable;
uniform vec3 body;
varying vec3 original;
varying vec3 face;
void vertex(){
 original=vec3((UV-.5)*vec2(1.15,-1.15),UV2.y);
 face=NORMAL;
}
float hash3(vec3 p){
 p=fract(p*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yxz+33.33);
 return fract((p.x+p.y)*p.z);
}
void fragment(){
 vec4 ink=texture(paint,UV);
 vec3 n=normalize(NORMAL);
 vec3 l=normalize(vec3(-.72,.64,.8));
 float grit=hash3(floor(original*74.));
 vec3 patch_pos=original+vec3(original.z*.68,original.x*.28,original.y*.63);
 float chisel=hash3(floor(patch_pos*23.));
 float fleck=hash3(floor(patch_pos*8.));
 vec3 rough=normalize(n+vec3(chisel-.5,fleck-.5,grit-.5)*.24*UV2.x);
 float intensity=clamp(.65+.47*dot(rough,l),.29,1.16);
 vec3 mineral=texture(paint,vec2(.5)+vec2(.4,.55)*vec2(original.x+original.z*.32,original.y)).rgb;
 vec3 inside=mix(body,mineral,.44)*(.68+.18*grit+.18*chisel+.16*fleck)*intensity;
 inside+=vec3(.11,.1,.087)*(.56*chisel+.44*grit)*intensity;
 vec3 side=body*intensity*.78;
 vec3 outside=mix(side,ink.rgb,smoothstep(.15,.83,ink.a)*step(.001,face.z));
 outside*=max(.25,1.+dot(n-face,l)*.73);
 vec3 base=mix(outside,inside,UV2.x);
 float spec=pow(max(0.,dot(rough,normalize(vec3(-.36,.34,1.)))),15.);
 vec3 col=base+vec3(1.,.9,.75)*(.29*spec+.07*pow(1.-abs(n.z),2.));
 ALBEDO=pow(max(col,vec3(.001)),vec3(2.2));
}

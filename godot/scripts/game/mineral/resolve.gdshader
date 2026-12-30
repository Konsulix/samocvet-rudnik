shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform float mono = 0.;
varying float opacity;

void vertex(){ opacity=COLOR.a; }
vec3 display_color(vec3 rgb){
 // Compress highlights in linear space before the final sRGB transfer.
 float peak=max(rgb.r,max(rgb.g,rgb.b));
 float roll=max(0.,peak-.76);
 float mapped=min(peak,.76)+.24*roll/(roll+.24);
 rgb*=mapped/max(peak,.000001);
 rgb=mix(rgb,vec3(mapped),.095*(1.-exp(-.51*roll)));
 rgb=mix(rgb,vec3(dot(rgb,vec3(.2126,.7152,.0722))),mono);
 return mix(12.92*rgb,1.055*pow(max(rgb,vec3(0.)),vec3(1./2.4))-.055,step(vec3(.0031308),rgb));
}
void fragment(){
 vec2 footprint=fwidth(UV);
 vec2 delta=footprint*.31;
 vec4 c=texture(TEXTURE,UV);
 if(footprint.x>TEXTURE_PIXEL_SIZE.x*1.1){
  c+=texture(TEXTURE,UV+delta);
  c+=texture(TEXTURE,UV-delta);
  c+=texture(TEXTURE,UV+vec2(delta.x,-delta.y));
  c+=texture(TEXTURE,UV+vec2(-delta.x,delta.y));
  c*=.2;
 }
 c.rgb=display_color(c.rgb/max(c.a,.001))*c.a;
 COLOR=c*opacity;
}

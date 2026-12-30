shader_type spatial;
render_mode cull_back,shadows_disabled;
// (30.12) A stone of Astra's mended with gold by a kintsugi stone (SpecimenBuilder._mend_astra): the seams of her
// kintsugi card, laid for good over the stone's own material (material_overlay). mend_k: how far the gold has run,
// mend_hot: still molten (CardKintsugi.pour)
#include "res://shaders/astra/weld.gdshaderinc"
uniform mat4 part;            // the mesh in the stone's space
uniform vec3 centre;
uniform float span = 1.0;
uniform float own = 0.0;
uniform float host = 0.0;
uniform float mend_k = 1.0;
uniform float mend_hot = 0.0;
uniform sampler2D gold_diff : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D gold_nrm : filter_linear_mipmap,repeat_enable;
uniform sampler2D gold_rough : filter_linear_mipmap,repeat_enable;
varying vec3 site;

void vertex() {
	site = ((part*vec4(VERTEX,1.0)).xyz-centre)/span;
	VERTEX += NORMAL*(span*0.0012/max(0.001,length(part[0].xyz)));
}

void fragment() {
	vec3 p = site;
	float d = weld_at(p,0.0,own);
	float pixel = clamp(fwidth(d),0.00052,0.006);
	float w = 0.0084*(1.0-host*0.31)*(1.0+0.19*sin(57.0*p.y+29.0*p.z));
	float ran = smoothstep(-0.03,0.03,mend_k*1.5-0.04-length(p-vec3(0.0,0.4,0.0)));
	float a = (1.0-smoothstep(w,w+pixel,d))*ran;
	if (a < 0.02) discard;
	vec3 q = p*3.2;
	vec3 side = pow(abs(normalize(cross(dFdx(p),dFdy(p))+vec3(0.0,0.0,0.0000001))),vec3(4.0));
	side /= max(side.x+side.y+side.z,0.0001);
	float leaf = texture(gold_diff,q.zy).r*side.x+texture(gold_diff,q.xz).r*side.y+texture(gold_diff,q.xy).r*side.z;
	float gr = texture(gold_rough,q.zy).r*side.x+texture(gold_rough,q.xz).r*side.y+texture(gold_rough,q.xy).r*side.z;
	vec3 tn = (texture(gold_nrm,q.zy).xyz*side.x+texture(gold_nrm,q.xz).xyz*side.y+texture(gold_nrm,q.xy).xyz*side.z)*2.0-1.0;
	vec2 away = vec2(dFdx(d),-dFdy(d));
	away /= max(length(away),0.000001);
	vec3 n = NORMAL/max(length(NORMAL),0.0001);
	n = normalize(n+vec3(away*min(d/w,1.0)*0.9,0.0));
	ALBEDO = vec3(0.87,0.53,0.08)*leaf*1.15;
	METALLIC = 1.0;
	ROUGHNESS = clamp(gr*0.9,0.08,0.6);
	NORMAL = normalize(n+vec3(tn.xy,0.0)*0.5);
	EMISSION = vec3(3.2,1.6,0.33)*mend_hot;
	ALPHA = a;
}

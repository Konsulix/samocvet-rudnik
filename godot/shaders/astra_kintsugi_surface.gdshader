shader_type spatial;
render_mode cull_back,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display_skin.gdshaderinc"
#include "res://shaders/astra/urushi.gdshaderinc"
#include "res://shaders/astra/weld.gdshaderinc"

// Broken planes in specimen space. Each shorter stroke has a parent
// fracture at both ends or travels out through the side of the stone.
float weld(vec3 p, float seed) {
	return weld_at(p,seed,clock.w);
}

// Point on the original camera ray, in the stone's rotating local space.
uniform vec3 strike;

void fragment() {
	vec3 p = (site-centre)/span;
	vec2 at = SCREEN_UV*window.zw+window.xy;
	float seed = max(0.0,fracture.w-1.0);
	float d = weld(p,seed);
	float pixel = clamp(fwidth(d),0.00052,0.006);
	float w = 0.0084*(1.0-host*0.31)*(1.0+0.19*sin(57.0*p.y+29.0*p.z));
	float x = d/w;
	float channel = 1.0-smoothstep(w*1.45,w*1.45+pixel,d);
	float metal = 1.0-smoothstep(w,w+pixel,d);
	float t = fracture.z;
	float fire = t-length(at-fracture.xy)/783.0;
	float opened = smoothstep(0.0,0.064,fire);
	float age = t-pour-length(p-strike)*1.46;
	float laid = smoothstep(-0.027,0.02,age);
	vec3 n = NORMAL/max(length(NORMAL),0.0001);
	// The gold of our own kintsugi stones (spec.gdshaderinc, kin_k): a real
	// metal under the worked-gold maps. The studio's lamps and sky light it.
	vec3 q = p*3.2;
	vec3 side = pow(abs(normalize(cross(dFdx(p),dFdy(p))+vec3(0.0,0.0,0.0000001))),vec3(4.0));
	side /= max(side.x+side.y+side.z,0.0001);
	float leafy = texture(aurotex,q.zy).r*side.x+texture(aurotex,q.xz).r*side.y+texture(aurotex,q.xy).r*side.z;
	float gr = texture(worn,q.zy).r*side.x+texture(worn,q.xz).r*side.y+texture(worn,q.xy).r*side.z;
	vec3 tn = (texture(hammered,q.zy).xyz*side.x+texture(hammered,q.xz).xyz*side.y+texture(hammered,q.xy).xyz*side.z)*2.0-1.0;
	vec2 away = vec2(dFdx(d),-dFdy(d));
	away /= max(length(away),0.000001);
	vec3 bead = normalize(n+vec3(away*min(x,1.0)*0.9,0.0));
	bead = normalize(bead+vec3(tn.xy,0.0)*0.5);
	float gleam = pow(0.5+0.5*sin(dot(p,vec3(3.0,5.0,2.0))*1.5-TIME*1.8),12.0);
	float hot = molten(age);
	vec3 ditch = mix(vec3(0.008,0.001,0.0),vec3(0.086,0.022,0.005),peak(x));
	float kept = laid;
	float alpha = opened*mix(channel,metal,laid);
	if (seed>0.5) {
		float prior = weld(p,seed-1.0);
		float holding = (1.0-smoothstep(w,w+pixel,prior))*(1.0-smoothstep(0.53,1.35,fire));
		kept = max(kept,holding);
		alpha = max(alpha,holding);
	}
	ALBEDO = mix(vec3(0.0),vec3(0.87,0.53,0.08)*leafy*1.15,kept);
	METALLIC = kept;
	ROUGHNESS = mix(1.0,clamp(gr*0.9,0.08,0.6),kept);
	SPECULAR = 0.5*kept;
	NORMAL = normalize(mix(n,bead,kept));
	EMISSION = ditch*(1.0-kept)+vec3(1.6,1.1,0.45)*gleam*(1.0-gr)*kept*(1.0-hot)+vec3(3.2,1.6,0.33)*hot;
	ALPHA = alpha;
}

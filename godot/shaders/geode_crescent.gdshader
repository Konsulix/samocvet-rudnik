shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// (17.12, after Astra's amethyst crescent.gdshader) a broken geode seen as a crescent: its rind swept round an arc.
// UV = (cos b, sin b) of the place round the cross-section: x 1 the rough outer shell, -1 the crystal lip inside;
// y ±1 the two cut faces, polished, where the agate bands show. A thin quartz seam crosses the outer wall.
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform float phase;
uniform float unit = 1.0;   // her units to ours
uniform float gain = 1.0;
varying vec3 rock;
varying vec3 face;

void vertex() {
	rock = VERTEX / unit;
	face = NORMAL;
}

float line(float u, float v, float width) {
	return 1.0 - smoothstep(width * 0.57, width + 0.006, abs(u - v));
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 p = rock + vec3(phase);
	vec3 w = face * face;
	vec3 grit = texture(stone, p.xy * 0.5).rgb * w.z + texture(stone, p.zy * 0.5).rgb * w.x + texture(stone, p.xz * 0.5).rgb * w.y;
	vec3 cloud = texture(veils, p.xy * 0.29 + p.z * 0.16).rgb;
	float f = dot(grit, vec3(1.26, 2.38, 1.01));
	float layer = 0.5 + UV.x * 0.5 + (cloud.r - 0.5) * 0.13 + 0.011 * (f - 0.8);
	float rind = smoothstep(0.73, 0.85, layer);
	float polish = smoothstep(0.5, 0.89, abs(UV.y)) * (1.0 - rind);
	vec3 shell = mix(vec3(0.026, 0.018, 0.033), vec3(0.073, 0.049, 0.058), cloud.g);
	float split = UV.y - 0.29 * sin(rock.y * 3.1 + phase + 0.49 * rock.x) - 0.12 * sin(rock.x * 6.2 + rock.y * 4.8);
	split += 0.22 * (cloud.r - 0.5) + 0.04 * (f - 0.87);
	float quartz = line(split, 0.0, 0.086) + 0.56 * line(split, 0.148, 0.018);
	float thread = line(split, -0.062, 0.009) + line(split, 0.061, 0.011);
	shell = mix(shell, vec3(0.24, 0.053, 0.32), quartz * cloud.g);
	shell = mix(shell, vec3(0.54, 0.22, 0.033), thread);
	vec3 inside = mix(vec3(0.069, 0.018, 0.12), vec3(0.16, 0.076, 0.18), smoothstep(0.1, 0.49, layer));
	float shadow = line(layer, 0.38, 0.051) + line(layer, 0.68, 0.042);
	float white = line(layer, 0.22, 0.085) + line(layer, 0.461, 0.011) + line(layer, 0.574, 0.043);
	float gold = line(layer, 0.754, 0.017) + 0.51 * line(layer, 0.409, 0.012);
	inside *= 1.0 - 0.75 * shadow;
	inside = mix(inside, vec3(0.36, 0.275, 0.34), white);
	inside = mix(inside, vec3(0.62, 0.29, 0.055), gold);
	// (17.12, playtest: «still glazed outside») the rough shell gets relief: the scan's grain at two sizes as height,
	// bent into the normal (a smooth sweep lit by our bright studio read as lacquer), and darker in its pits
	vec3 grit2 = texture(stone, p.xy * 1.7).rgb * w.z + texture(stone, p.zy * 1.7).rgb * w.x + texture(stone, p.xz * 1.7).rgb * w.y;
	float hgt = dot(grit, vec3(0.33)) + 0.6 * dot(grit2, vec3(0.33));
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(hgt) * r1 + dFdy(hgt) * r2);
	NORMAL = normalize(mix(NORMAL, normalize(abs(det) * NORMAL - grad * 2.2), rind));
	shell *= mix(1.0, 1.0 + 1.3 * smoothstep(0.25, 0.75, hgt * 0.62), rind);
	vec3 albedo = mix(inside, shell, rind) * (0.38 + 0.46 * clamp(f, 0.04, 1.8));
	// (17.12, playtest: dull bands) the studio dims the dark rock; the white and gold bands keep their light
	ALBEDO = albedo * (0.62 + 0.35 * smoothstep(0.1, 0.34, layer)) * mix(gain, 1.0, clamp(white + gold, 0.0, 1.0) * (1.0 - rind));
	// (17.12, playtest: «the rock looks glazed») our studio's bright sky in every gloss: the outer shell stays matte
	// rock, the cut faces only satin, no metal on the shell's threads
	ROUGHNESS = mix(1.0, 0.55, polish);
	SPECULAR = mix(0.02, 0.3, polish) * (1.0 - 0.9 * rind);
	METALLIC = gold * 0.25 * (1.0 - rind);
	EMISSION = vec3(0.039, 0.016, 0.12) * (1.0 - smoothstep(0.1, 0.36, layer)) * gain;
}

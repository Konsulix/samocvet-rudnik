// Signed angular response in world space, plus the studio pivot's height.
// Opposite sides trail in opposite directions. Soften the falloff near
// the axis and limit the lever at the rim, independently of model scale.
uniform vec4 hand_turn = vec4(0.0);

vec3 hand_bend(mat4 model, vec3 point, vec3 stem, float flex) {
	if (hand_turn.xyz == vec3(0.0)) return vec3(0.0);
	vec3 r = (model * vec4(point, 1.0)).xyz;
	r.y -= hand_turn.w;
	vec3 lag = cross(r, hand_turn.xyz) * inversesqrt(0.36 + dot(r, r));
	// Rotate into the scan's frame. All copies of a leaf share this
	// function, including fronds planted almost sideways on the rim.
	vec3 local = (lag * mat3(model)) * inversesqrt(max(dot(model[1].xyz, model[1].xyz), 1e-8));
	local -= stem * (dot(stem, local) / max(dot(stem, stem), 1e-6));
	return local * flex;
}

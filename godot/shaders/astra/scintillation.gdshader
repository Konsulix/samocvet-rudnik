shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

varying flat float power;
varying flat vec3 tint;
varying vec2 point;

void vertex() {
    vec4 center = MODELVIEW_MATRIX * vec4(VERTEX,1.0);
    vec3 n = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
    float cycle = COLOR.g * 6.2831853;
    float phase = TIME * (1.07 + 0.58 * fract(COLOR.g * 8.31)) + cycle + n.x * 2.4 + n.z;
    float pulse = max(0.0,cos(phase));
    pulse *= pulse;
    pulse *= pulse;
    pulse *= pulse;
    power = (0.025 + 0.98 * pulse * pulse) * smoothstep(-0.74,0.1,n.z);
    float angle = 0.41 * (COLOR.g - 0.5);
    mat2 roll = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
    point = roll * UV;
    float size = length(MODELVIEW_MATRIX[0].xyz) * 0.5 * COLOR.r;
    center.xy += UV * size * (0.39 + 0.61 * pulse);
    center.z += size * 0.048;
    POSITION = PROJECTION_MATRIX * center;
    tint = mix(vec3(0.55,0.68,1.0),vec3(1.0,0.57,0.19),COLOR.b);
}

void fragment() {
    vec2 p = abs(point);
    float dist = length(p);
    float star = max(0.0,1.0 - p.x * 1.29 - p.y - p.x * p.y * 47.0);
    float fire = pow(max(0.0,1.0 - dist),4.0);
    ALBEDO = tint * (0.6 * fire + 1.76 * star * star) + vec3(1.5) * (1.0 - smoothstep(0.02,0.119,dist));
    ALPHA = power;
}

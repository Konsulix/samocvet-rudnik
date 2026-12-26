shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

uniform sampler2D fields : filter_linear_mipmap,repeat_enable;
uniform sampler2D bed_map : filter_linear,repeat_disable;
uniform vec2 cover;
uniform bool gold;

varying vec3 site;
varying vec4 habit;
varying flat vec3 pole;
varying flat mat3 crystal_view;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    mat3 to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    vec4 q = CUSTOM1;
    mat3 s = mat3(vec3(0.0,-q.z,q.y),vec3(q.z,0.0,-q.x),vec3(-q.y,q.x,0.0));
    mat3 identity = mat3(vec3(1,0,0),vec3(0,1,0),vec3(0,0,1));
    mat3 basis = identity-2.0*q.w*s+2.0*s*s;
    crystal_view = to_view*basis;
    pole = transpose(basis)*NORMAL;
    site = VERTEX;
    habit = CUSTOM0;
}

void fragment() {
    vec3 p = habit.xyz;
    vec2 uv = vec2(p.x+0.31*p.z,p.y-0.52*p.z)*vec2(0.41,0.28)+COLOR.r;
    vec4 grain = texture(fields,uv);
    float h = clamp(p.y/habit.w,0.0,1.0);
    float floor_y = textureLod(bed_map,0.5+site.xz/cover,0.0).r;
    float shade = (0.32+0.68*smoothstep(-0.02,0.117,site.y-floor_y))*(0.39+0.61*smoothstep(0.06,0.58,h));
    vec3 n = normalize(pole+(grain.rgb-0.5)*vec3(0.18,0.083,0.071));
    vec3 normal = normalize(crystal_view*n);
    vec3 r = reflect(-VIEW,normal);
    float luster = smoothstep(0.72,0.981,dot(r,vec3(-0.39,0.73,0.56)));
    float fade = mix(COLOR.b,grain.b,0.34);
    vec3 pigment;
    vec3 body;
    if (gold) {
        float steps = p.x*13.4+p.y*0.68+0.71*grain.b;
        float glint = 0.5+0.5*cos(steps);
        pigment = mix(vec3(0.32,0.068,0.003),vec3(0.97,0.50,0.022),fade);
        body = vec3(0.46,0.168,0.006)*(0.13+0.42*h+0.36*glint*fade);
        body += vec3(0.48,0.31,0.063)*luster*(0.59+0.41*glint);
        pigment *= (0.59+0.34*glint+0.43*grain.r);
    } else {
        pigment = mix(vec3(0.29,0.275,0.29),vec3(0.60,0.58,0.514),fade);
        body = vec3(0.33,0.34,0.38)*(0.16+0.31*h+0.29*grain.b+0.53*luster);
        pigment *= 0.82+0.41*grain.b;
    }
    NORMAL = normal;
    ALBEDO = shade*pigment;
    EMISSION = shade*body;
    ROUGHNESS = 0.28+0.21*COLOR.g+0.081*grain.a;
    SPECULAR = (gold ? 0.33 : 0.25)*shade;
}

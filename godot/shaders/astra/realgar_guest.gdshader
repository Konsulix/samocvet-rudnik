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
    float shade = (0.21+0.79*smoothstep(-0.014,0.16,site.y-floor_y))*(0.33+0.67*smoothstep(0.14,0.81,h));
    // Narrow books of orpiment have interrupted, unequal lamellae.
    // The grooves turn the reflected light as the face turns.
    float leaf = 0.0;
    vec3 n = normalize(pole+(grain.rgb-0.5)*vec3(0.18,0.083,0.071));
    if (gold) {
        vec4 ribs = texture(fields,vec2(p.x*0.83,p.y*0.071)+COLOR.r*1.7);
        float s = (p.x+0.052*p.z)*(16.3+21.0*COLOR.g)+0.42*p.y+5.9*ribs.b;
        float stria = sin(s)+0.56*sin(1.71*s+COLOR.b*13.1);
        float weight = smoothstep(0.08,0.78,grain.b+0.42*grain.a);
        leaf = smoothstep(-0.74,0.67,stria)*weight+0.43*ribs.a;
        n = normalize(n+vec3((ribs.r-0.5)*0.43+0.094*stria*weight,0,0));
    }
    vec3 normal = normalize(crystal_view*n);
    vec3 r = reflect(-VIEW,normal);
    float luster = smoothstep(0.72,0.981,dot(r,vec3(-0.39,0.73,0.56)));
    float fade = clamp(0.34*COLOR.b+0.51*grain.b+0.52*h-0.21,0.0,1.0);
    vec3 pigment;
    vec3 body;
    if (gold) {
        pigment = mix(vec3(0.081,0.018,0.001),vec3(0.58,0.258,0.005),fade*fade);
        body = vec3(0.21,0.073,0.002)*(0.11+0.41*h+0.21*leaf*fade);
        body += vec3(0.32,0.214,0.056)*luster*(0.36+0.57*leaf);
        pigment *= (0.37+0.31*leaf+0.51*grain.r+0.41*grain.a);
    } else {
        pigment = mix(vec3(0.087,0.093,0.111),vec3(0.317,0.29,0.26),fade);
        body = vec3(0.16,0.174,0.19)*(0.11+0.19*h+0.56*grain.b+0.39*luster);
        pigment *= 0.49+0.78*grain.b+0.25*grain.a;
    }
    NORMAL = normal;
    ALBEDO = shade*pigment;
    EMISSION = shade*body;
    ROUGHNESS = 0.28+0.21*COLOR.g+0.081*grain.a;
    SPECULAR = (gold ? 0.28 : 0.17)*shade;
}

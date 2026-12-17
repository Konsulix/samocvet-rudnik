shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform float oxide;
uniform vec4 emitter;
uniform vec3 spill;
varying vec3 site;
varying float pool;

void vertex() {
    site = VERTEX;
    // The raised lips nearest the opal catch some of its light.
    vec3 light = emitter.xyz - VERTEX;
    float distance_to_stone = length(light);
    float incidence = max(0.0,dot(NORMAL, light / max(0.001,distance_to_stone)));
    pool = (1.0-smoothstep(-0.15,0.76,distance_to_stone-emitter.w)) * incidence;
}

vec3 patina(float x) {
    // Thin oxide films pass from blue-black through petroleum green to copper.
    vec3 a = mix(vec3(0.013,0.038,0.18),vec3(0.01,0.44,0.53),smoothstep(0.0,0.25,x));
    a = mix(a,vec3(0.025,0.76,0.47),smoothstep(0.23,0.39,x));
    a = mix(a,vec3(0.073,0.08,0.47),smoothstep(0.38,0.58,x));
    a = mix(a,vec3(0.49,0.039,0.26),smoothstep(0.58,0.73,x));
    a = mix(a,vec3(0.91,0.33,0.067),smoothstep(0.72,0.83,x));
    return mix(a,vec3(0.013,0.038,0.18),smoothstep(0.83,1.0,x));
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 eye = normalize(VIEW);
    vec3 v = reflect(-eye,n);
    float facing = abs(dot(eye,n));
    vec2 uv = vec2(site.x + 0.62*site.z,site.y - 0.43*site.z);
    vec3 grain = texture(veils,uv*0.52+oxide).rgb;
    float light = clamp(0.5 + 0.31*n.y - 0.21*n.x + v.y*0.23,0.08,1.0);
    float window = smoothstep(0.59,0.82,dot(v,vec3(-0.74,0.52,0.42)));
    float rim = 1.0-smoothstep(0.029,0.08,abs(v.x+0.29*v.y-0.73));
    float spec = window * 0.89 + rim*0.54 + 0.65*smoothstep(0.86,0.99,v.y);
    float hue = fract(COLOR.r + 0.23*site.y + 0.24*(1.0-facing)+0.084*(grain.r-0.5));
    float gold = COLOR.b;
    vec3 film = patina(hue);
    vec3 gild = mix(vec3(0.52,0.143,0.028),vec3(1.42,0.69,0.11),light);
    float brush = texture(veils,uv*vec2(0.34,2.1)).r;
    float k = 0.088 + 0.48 * light*light + spec*0.78 + 0.14 * (brush - 0.5);
    vec3 metal = mix(film,gild,gold*gold) * k;
    metal += vec3(0.69,0.78,1.0)*(spec*spec*0.22 + 0.029*(1.0-facing));
    metal *= (0.74 + grain.g * 0.51);
    metal += (0.03 + 0.10*grain.b) * film;
    metal = metal * (1.0-0.38*pool) + spill * pool * (0.76+0.31*spec);
    metal *= COLOR.g * COLOR.g;
    if (COLOR.a < 0.5) {
        float vein = 1.0-smoothstep(0.0,0.067,abs(site.y*2.7 + 1.76 + 0.49*grain.r + 0.21*sin(site.x*6.0)));
        vec3 base = mix(vec3(0.006,0.012,0.025),vec3(0.027,0.109,0.148),grain.r*grain.g);
        base += vec3(0.67,0.25,0.043) * vein * (0.32 + grain.g);
        vec3 facets = texture(veils,uv*1.84+site.z*0.38).rgb;
        metal = base * (0.20 + light*1.12 + grain.b*0.65) + spec*0.022;
        metal += vec3(0.023,0.097,0.128)*facets.g*facets.r*light;
        metal += vec3(0.65,0.29,0.047) * smoothstep(0.776,0.91,facets.g) * grain.r;
    }
    ALBEDO = metal * mix(0.68,1.12,smoothstep(0.8,1.0,gold));
}

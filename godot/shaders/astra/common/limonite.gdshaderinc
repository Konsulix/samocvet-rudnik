uniform bool limonite;

// Iron-rich water rises along chipped edges, then leaves russet
// islands on the clear glass as the meniscus dries. The two projections
// are in specimen space, shared by neighbouring crystals and the rock.
vec4 oxide(vec3 s, float rise, float radius, float fracture, float ridge) {
    vec3 q = s*0.68+phase;
    vec2 uv = vec2(q.x+q.z*0.53,q.y-q.z*0.83);
    vec3 bank = textureLod(veils,uv*0.72,1.3).rgb;
    vec3 flake = textureLod(veils,uv*4.27,1.75).rgb;
    float streak = textureLod(veils,vec2(q.x-q.z*0.81,q.y+q.z*0.34)*vec2(1.37,0.26),1.0).r;
    float scale = clamp(radius*0.78,0.085,0.32);
    float edge = 0.29*ridge + 0.66*fracture;
    float seam = 1.0-smoothstep(0.018,0.12,abs(streak-0.55));
    float pool = 0.74*bank.r + 0.85*streak + 0.61*flake.g + 0.30*seam;
    float crust = pool - rise/scale + edge;
    float stain = smoothstep(0.35,0.91,crust)*smoothstep(0.74,1.29,pool+edge);
    float wet = clamp(0.68*bank.g+0.69*flake.r-0.21+0.23*seam,0.0,1.0);
    vec3 rust = mix(vec3(0.056,0.013,0.004),vec3(0.42,0.143,0.035),wet*wet);
    rust += vec3(0.36,0.135,0.024)*flake.b;
    return vec4(rust,stain);
}


float stain_crystal(vec3 position, float rise, float radius, float scar, float edge,
                    float light, inout vec3 body, inout vec3 spec) {
    vec4 rust = oxide(position,rise,radius,scar,edge);
    body = mix(body,rust.rgb*(0.78+0.39*light)+body*0.11,rust.a*0.93);
    spec *= 1.0-0.75*rust.a;
    return rust.a;
}

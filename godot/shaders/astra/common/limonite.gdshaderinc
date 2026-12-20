uniform bool limonite;
uniform vec3 oxide_tint;
uniform float oxide_density;
uniform float oxide_height;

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
    float crust = pool - rise/(scale*oxide_height) + edge;
    float stain = smoothstep(0.35,0.91,crust)*smoothstep(0.74,1.29,pool+edge);
    float wet = clamp(0.68*bank.g+0.69*flake.r-0.21+0.23*seam,0.0,1.0);
    vec3 rust = mix(vec3(0.056,0.013,0.004),vec3(0.42,0.143,0.035),wet*wet);
    rust += vec3(0.36,0.135,0.024)*flake.b;
    return vec4(rust*oxide_tint,stain*oxide_density);
}


// A shallow weathering front follows the refracted ray into the
// growth face. Leave the studio reflection on the outer face intact.
float stain_crystal(vec3 position, float rise, float radius, float scar, float edge,
                    float light, vec3 tint, vec3 density, float depth, float haze,
                    inout vec3 body) {
    vec4 rust = oxide(position,rise,radius,scar,edge);
    vec3 filter_color = exp2(-density*depth)*mix(vec3(1.0),tint,0.24);
    float cover = rust.a*exp2(-haze*depth*2.7);
    body = mix(body,rust.rgb*filter_color*(0.78+0.39*light)+body*0.11,cover);
    return cover;
}

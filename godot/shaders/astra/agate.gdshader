shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
#include "res://shaders/astra/common/limonite_rock.gdshaderinc"
uniform vec3 bed;
uniform bool quartzite;
uniform int contact_count = 0;
uniform vec4 contacts[4];
varying float contact;
varying vec3 rock;
varying vec3 face;

void vertex() {
    rock = VERTEX;
    face = NORMAL;
    contact = 1.0;
    for (int i=0; i<4; ++i) {
        if (i>=contact_count) break;
        vec4 anchor = contacts[i];
        vec3 delta = VERTEX-anchor.xyz;
        float d = dot(delta,delta)/(anchor.w*anchor.w);
        contact = min(contact,0.25+0.75*smoothstep(0.0,1.0,d));
    }
}

float band(float x, float center, float width) {
    return 1.0 - smoothstep(width * 0.8, width + 0.008, abs(x - center));
}

void fragment() {
    vec3 p = rock + vec3(0.7, 0.21, 0.3) * bed.z;
    vec3 weights = abs(face * face);
    vec3 grit = texture(stone, p.xy * 0.48).rgb * weights.z
              + texture(stone, p.yz * 0.48).rgb * weights.x
              + texture(stone, p.xz * 0.48).rgb * weights.y;
    vec2 uv = vec2(p.x + p.z * 0.47, p.y - p.z * 0.68);
    vec3 stain = texture(veils, uv * 0.32).rgb;
    float value = clamp(dot(grit, vec3(1.6, 2.8, 1.2)), 0.09, 2.2);
    float t = (-rock.y - 0.22 * rock.z + bed.x * rock.x) / bed.y;
    t += 0.075 * sin(p.x * 4.2 + p.z) + 0.14 * (stain.r - 0.5) + 0.005 * (value - 1.0);
    // Each seam grades from cool chalcedony to warm jasper. Narrow parallel
    // bands follow the same fold on both the fracture and the outer rim.
    float rust = smoothstep(-0.87,0.87,sin(bed.z * 1.83 + 0.23));
    float chalcedony = 1.0 - smoothstep(0.32, 0.42, t);
    float lace = band(t, 0.19, 0.031) + band(t, 0.275, 0.011) + 0.38 * band(t, 0.386, 0.015);
    float layer = band(t,0.322,0.022) * (0.66 + 0.33*stain.g);
    vec3 slate = mix(vec3(0.007,0.017,0.061),vec3(0.045,0.025,0.039),rust);
    vec3 base = mix(slate, mix(vec3(0.013,0.101,0.14),vec3(0.123,0.055,0.027),rust),stain.g*stain.g);
    vec3 rind = mix(vec3(0.063,0.019,0.10),vec3(0.095,0.068,0.162),smoothstep(-0.15,0.19,t));
    vec3 albedo = mix(base, rind, chalcedony);
    albedo = mix(albedo, mix(vec3(0.118,0.32,0.43),vec3(0.46,0.21,0.079),rust),layer);
    albedo = mix(albedo, mix(vec3(0.19,0.31,0.41),vec3(0.41,0.25,0.16),rust),lace);
    albedo += smoothstep(0.63,0.82,stain.r) * mix(vec3(0.012,0.051,0.08),vec3(0.077,0.038,0.009),rust);
    albedo *= (0.12 + 0.53 * value) * (0.78 + 0.48 * COLOR.r);
    if (quartzite) {
        vec3 sugar = texture(veils,uv*3.1).rgb;
        float seam = smoothstep(0.45,0.75,stain.r+0.08*sin(13.0*t+stain.g));
        albedo = mix(vec3(0.29,0.255,0.25),vec3(0.70,0.68,0.62),seam);
        albedo *= (0.32+0.43*value+0.47*sugar.g)*(0.65+0.65*COLOR.r);
        chalcedony = 0.22+0.46*sugar.b;
    }
    if (limonite) {
        float shade = contact;
        stain_rock(abs(t)*0.46,contact,stain.r,lace,grit,stain.g,stain.b,layer,
                   smoothstep(0.37,0.72,stain.r),albedo,shade);
        albedo *= shade/max(contact,0.01);
    }
    albedo *= 0.23 + 0.77 * smoothstep(0.28, 0.89, length(rock.xz));
    ALBEDO = albedo*contact;
    ROUGHNESS = clamp(0.93 - 0.43 * chalcedony - 0.22 * stain.g, 0.3, 0.94);
    SPECULAR = 0.23;
}

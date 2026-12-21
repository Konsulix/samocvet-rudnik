shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D ore : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D shards : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D contacts : repeat_disable, filter_linear_mipmap;
uniform sampler2D flow : repeat_disable, filter_linear_mipmap;
uniform bool has_spring;
uniform mat3 strata;
uniform vec3 outer;
uniform vec3 inner;
uniform float phase;
uniform float spread;
uniform vec2 strike;
uniform float bedded;
#include "res://shaders/astra/common/limonite_rock.gdshaderinc"

varying vec3 place;
varying vec3 grain_axis;
varying flat mat3 frame;

void vertex() {
    place = strata*VERTEX;
    grain_axis = strata*NORMAL;
    frame = mat3(MODELVIEW_MATRIX)*transpose(strata)/length(MODELVIEW_MATRIX[0].xyz);
}

void fragment() {
    vec3 n = normalize(grain_axis);
    vec3 weight = pow(abs(n),vec3(3.0));
    weight /= dot(weight,vec3(1));
    float bed = place.y+dot(place.xz,strike);
    vec3 p = vec3(place.x+0.12*place.z,bed*1.24,place.z-0.18*place.x);
    vec2 shift = vec2(phase*0.41,phase*1.21);
    vec3 rock = texture(ore,p.zy*0.72+shift).rgb*weight.x
              + texture(ore,p.xz*0.72+shift).rgb*weight.y
              + texture(ore,p.xy*0.72+shift).rgb*weight.z;
    // Sample the large fissures on all three planes. Bedding must
    // neither project along an edge nor change direction at a seam.
    vec3 belt = p*vec3(0.58,0.69,0.61);
    vec3 veins = texture(shards,belt.zy+shift.yx).rgb*weight.x
               + texture(shards,belt.xz+shift).rgb*weight.y
               + texture(shards,belt.xy-shift).rgb*weight.z;
    vec2 chart = vec2(p.x-0.47*place.y,p.z+0.82*place.y)+vec2(0.091,-0.032)*rock.r;
    vec3 flakes = texture(ore,chart*2.7+shift.yx).rgb;
    vec2 coarse = texture(relief,p.zy*0.91-shift).rg*weight.x
                + texture(relief,p.xz*0.91-shift).rg*weight.y
                + texture(relief,p.xy*0.91-shift).rg*weight.z-0.5;
    vec2 grit = texture(relief,chart*4.2+shift).rg-0.5;
    float rough = 0.53*coarse.x+0.29*coarse.y+0.52*grit.y;
    float body = dot(rock,vec3(0.35,0.44,0.21));
    float strata_v = bed+0.12*body+0.073*veins.g+0.024*flakes.g+0.016*rough;
    float band = abs(sin(phase+12.3*strata_v));
    float cracks = (1.0-smoothstep(0.01,0.21,band))*bedded;
    float lamina = sin(strata_v*86.0+phase)*0.064+sin(strata_v*169.0)*0.038;
    float wrap = smoothstep(0.11,0.61,veins.g+0.31*body+0.39*rough);
    float hollow = 1.0-smoothstep(0.028,0.16,body);
    float fleck = max(0.0,flakes.r-0.16);
    float lip = smoothstep(0.13,0.45,body+0.77*rough);
    float rind = clamp(0.21+0.72*COLOR.r+0.57*hollow-0.60*wrap+lamina-0.18*n.z,0.0,1.0);
    vec3 host = mix(inner,outer,rind);
    float iron = smoothstep(0.73,0.96,veins.r+0.63*rock.r+0.12*coarse.y);
    host = mix(host,vec3(0.19,0.054,0.015),iron*(0.43+0.27*cracks));
    host *= max(0.16,2.2*body+0.63*flakes.r+0.94*veins.g-0.21)*(1.0+0.89*rough);
    host += 0.032*lip*lip+vec3(0.13,0.11,0.096)*fleck;
    host *= 1.0-cracks*(0.43+0.21*hollow)+lamina*bedded;
    host *= 0.42+0.59*smoothstep(0.16,0.43,veins.g+0.12*coarse.x);
    vec2 uv = place.xz/spread+vec2(0.5);
    float shadow = textureLod(contacts,uv,0.9).r*0.52
                 + textureLod(contacts,uv,2.1).r*0.31
                 + textureLod(contacts,uv,3.54).r*0.17;
    shadow *= smoothstep(-0.31,0.01,place.y);
    float shade = (0.69+0.31*smoothstep(-0.46,0.04,place.y))*(1.0-0.91*shadow);
    if (limonite) {
        vec3 stone = host;
        stain_rock(place.y,1.0-shadow,shadow,cracks,rock,body,hollow,lip,iron,host,shade);
        // Friable oxide leaves the high points of the shale exposed.
        host = mix(host,stone,0.12+0.28*lip+0.16*wrap);
    }
    vec2 detail = coarse*0.85+grit*0.43;
    NORMAL = normalize(NORMAL+frame*vec3(detail.x,detail.y,0.58*detail.x-0.72*detail.y));
    ALBEDO = host*shade;
    ROUGHNESS = clamp(0.85+0.09*hollow-0.14*lip,0.69,0.96);
    SPECULAR = 0.145;
    AO = clamp(shade*(1.0-0.57*hollow),0.065,1.0);
    if (has_spring) {
        vec2 map = uv+vec2(0.23,-0.41)*place.y/spread;
        vec2 scar = texture(flow,map+coarse*0.011+grit*0.0061).rg;
        if (scar.r>0.04) {
            float groove = scar.r+0.58*rough+0.67*(body-0.16);
            float pulse = 0.5+0.5*cos(31.0*scar.g+TIME*1.73+phase);
            float tide = smoothstep(0.14,0.89,pulse);
            float fracture = smoothstep(0.09,0.39,groove)*smoothstep(-0.32,-0.10,place.y);
            fracture *= 1.0-0.65*smoothstep(0.27,0.51,flakes.r+coarse.y);
            float wet = smoothstep(0.27,0.64,groove);
            float core = smoothstep(0.31,0.81,groove);
            float sharp = smoothstep(0.89,0.997,pulse)*core*smoothstep(0.06,0.31,flakes.r+rough);
            vec3 seam = mix(vec3(0.028,0.026,0.039),vec3(0.005,0.037,0.111),wet);
            vec3 bloom = mix(vec3(0.006,0.016,0.041),vec3(0.018,0.11,0.216),tide)*core;
            float rock_light = (0.32+0.68*shade)*(0.31+1.64*flakes.r+rough);
            ALBEDO = mix(ALBEDO,seam*rock_light,fracture*0.96);
            NORMAL = normalize(NORMAL+frame*vec3(grit.x,coarse.x,-grit.y)*fracture*1.41);
            ROUGHNESS = mix(ROUGHNESS,0.36,wet*fracture);
            EMISSION = (bloom+vec3(0.21,0.27,0.32)*sharp)*rock_light*fracture;
        }
    }
}

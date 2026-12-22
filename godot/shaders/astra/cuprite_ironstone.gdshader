shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D sand : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D rift : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform mat3 strata;
uniform vec3 heart;
uniform vec3 crust;
uniform vec2 shear;
uniform float phase;
uniform vec4 pads[14];
uniform bool tide;
uniform float cycle;

#include "res://shaders/astra/cuprite_contact.gdshaderinc"
#include "res://shaders/astra/common/limonite_rock.gdshaderinc"

varying vec3 site;
varying vec3 plane;
varying float shade;

void vertex() {
    site = VERTEX;
    plane = strata*NORMAL;
    shade = 1.;
    for (int i=0; i<14; i++) {
        vec4 s = pads[i];
        if (s.w<=0.) break;
        shade = min(shade,smoothstep(0.13,1.23,distance(VERTEX,s.xyz)/s.w));
    }
}

vec3 stone_texture(sampler2D source, vec3 pos, vec3 w) {
    return texture(source,pos.zy).rgb*w.x + texture(source,pos.xz).rgb*w.y
        + texture(source,pos.xy).rgb*w.z;
}

void fragment() {
    vec3 p = strata*site;
    vec3 q = p+phase;
    vec3 w = pow(abs(plane),vec3(3.1));
    w /= max(0.001,dot(w,vec3(1.0)));
    vec3 rock = stone_texture(sand,q*0.51,w);
    vec3 r = stone_texture(rift,q*0.37+rock.r*0.013,w);
    vec3 gravel = stone_texture(sand,p.zyx*1.63+0.5,w.zyx);
    vec2 uv = vec2(p.x-0.58*p.z,0.78*p.y+0.71*p.z);
    vec3 bump = texture(grain,uv*1.63+phase).xyz-0.5;

    float bed = -p.y;
    float slice = p.y+dot(p.xz,shear)+0.13*(rock.r-0.24)+0.057*(gravel.g-0.18);
    float seam = abs(sin(7.7*slice+phase));
    float crack = 1.0-smoothstep(0.0,0.159,seam);
    float join = 1.0-smoothstep(0.022,0.066,abs(seam-0.241));
    float rust = smoothstep(0.24,0.83,r.r+1.47*(rock.g-0.16)+1.45*(gravel.b-0.08));
    float grit = dot(gravel,vec3(0.4,0.45,0.15));
    // Rust collects along bedding lines. Newly split planes retain the
    // colder heart of the ore and a few thin, pale partings.
    float exposed = (1.0-COLOR.r)*0.82+0.31*(1.0-abs(plane.y));
    float fresh = smoothstep(0.25,0.91,exposed+0.49*rock.r-0.16*rust);
    float bedding = 0.81*slice+0.19*p.y+0.026*(r.g-0.32);
    float plates = abs(sin(29.0*bedding+phase));
    float layer = (1.0-smoothstep(0.031,0.219,plates))*smoothstep(0.11,0.35,r.r);
    float dirt = clamp(COLOR.r*0.68+rust*0.67+crack*0.31-0.13-0.31*fresh,0.,1.);
    vec3 albedo = mix(heart,crust,dirt);
    albedo *= mix(vec3(0.48,0.42,0.36),vec3(1.17,1.09,0.99),rust);
    albedo += vec3(0.078,0.061,0.038)*join*rust;
    albedo = mix(albedo,heart*vec3(0.89,0.97,1.13),fresh*0.43);
    albedo += vec3(0.112,0.085,0.051)*layer*(0.39+fresh);
    float contrast = 2.26*rock.r+0.89*r.g+1.48*grit-0.42;
    float ao = separation(site,-1);
    float shadow = (1.-shade)*0.88;
    float occlusion = (0.19+0.81*ao)*(1.-shadow)*COLOR.a;
    float cavity = smoothstep(0.08,0.31,0.43*rock.r+0.57*r.g);
    float value = clamp(contrast,0.15,1.68)*mix(0.37,1.0,cavity)*(1.0-0.67*crack);
    float vein = 1.0-smoothstep(0.002,0.036,abs(bedding+0.23+0.073*gravel.g));
    albedo = mix(albedo,vec3(0.48,0.37,0.246),0.72*vein*(0.23+0.77*rust));
    float split = smoothstep(0.064,0.255,r.g+0.09*bump.x);
    value *= (0.42+0.58*split)*clamp(0.94+0.59*bump.y-0.51*bump.x,0.32,1.57);
    value = mix(value,0.61+0.37*value,0.56*fresh*(1.0-crack));
    if (limonite) {
        stain_rock(bed,ao,shadow,crack,rock,grit,cavity,join,rust,albedo,value);
    }
    mat3 m = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    vec3 n = normalize(plane);
    vec3 tangent = normalize(cross(n,abs(n.x)<0.92 ? vec3(1,0,0) : vec3(0,0,1)));
    vec3 relief = tangent*bump.x+cross(n,tangent)*bump.y;
    NORMAL = normalize(NORMAL+m*(transpose(strata)*relief)*(1.36-0.57*fresh)/length(m[0]));
    ALBEDO = albedo*occlusion*value*0.66;
    ROUGHNESS = 0.91;
    SPECULAR = 0.12;
    if (tide) {
        float t = fract(cycle+TIME*0.235);
        float heat_v = 1.0-smoothstep(0.0,0.18,abs(t-0.17));
        EMISSION = vec3(0.169,0.014,0.002)*heat_v*(1.-ao)*cavity;
    }
}

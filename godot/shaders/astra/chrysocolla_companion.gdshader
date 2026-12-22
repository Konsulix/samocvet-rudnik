shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D boundaries : filter_nearest, repeat_disable;
uniform mat3 strata;
uniform bool cuprite;
uniform sampler2D ore : repeat_enable, filter_linear_mipmap;
uniform sampler2D rind : repeat_enable, filter_linear_mipmap;
uniform sampler2D heights : repeat_disable, filter_linear;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 map_scale;
uniform vec2 joint;
uniform float phase;
varying vec3 site;
varying vec4 local;
varying flat vec4 spin;
varying flat mat3 frame;
#include "res://shaders/astra/common/optics.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = strata*VERTEX;
    spin = CUSTOM1;
    local = CUSTOM0;
}

// In local radii. Small bevels stand just above their parent plane,
// so ignore intersections on the entering side of the crystal.
vec4 traverse(vec3 start,vec3 direction,ivec2 row) {
    vec4 far_face = vec4(0.0,1.0,0.0,11.0);
    for (int i=0;i<20;i++) {
        if (i>=row.y) break;
        vec4 cut = texelFetch(boundaries,ivec2(i,row.x),0);
        float denom = dot(cut.xyz,direction);
        if (denom<0.0001) continue;
        float t = (cut.w-dot(start,cut.xyz))/denom;
        if (t>0.0 && t<far_face.w) far_face = vec4(cut.xyz,t);
    }
    return far_face;
}

// The transmitted ray samples the host chart, even through the side
// of a bent prism. No screen texture and no transparent sorting.
vec3 field_colour(vec3 p,vec3 d,vec3 sky) {
    float step_len = 0.023;
    for (int i=0;i<7;i++) {
        vec2 uv = p.xy*map_scale+0.5;
        if (any(greaterThan(abs(uv-vec2(0.5)),vec2(0.5)))) break;
        vec4 h = textureLod(heights,uv,0.0);
        if (h.a>0.0 && p.z<(h.b>0.0?h.g:h.r)) {
            vec2 ground = vec2(p.x-0.68*p.z,p.y+0.47*p.z);
            vec4 patch = textureLod(ore,ground*0.57+phase,0.9);
            vec3 host = textureLod(stone,p.xy*0.73+phase,0.95).rgb;
            vec3 blue = mix(vec3(0.003,0.073,0.12),vec3(0.035,0.59,0.61),patch.r);
            return mix(host*vec3(0.61,0.41,0.22),blue,smoothstep(-0.02,0.025,h.b))*(1.0-patch.a*0.78);
        }
        p += d*step_len;
        step_len *= 1.65;
    }
    return sky;
}

void fragment() {
    vec3 p = local.xyz;
    vec2 uv = vec2(p.x-0.51*p.z,p.y+0.45*p.z)*0.23+COLOR.g+phase;
    vec4 pits = texture(rind,uv);
    vec4 deposit = texture(ore,uv*0.51);
    float broken = 1.0-smoothstep(0.15,0.35,COLOR.b);
    vec3 scratch = studio_normal(vec3(pits.rg-0.5,0.0));
    vec3 n = normalize(NORMAL+(scratch-dot(scratch,NORMAL)*NORMAL)*(0.053+0.23*broken+0.056*COLOR.g));
    vec3 beam = refract(-VIEW,n,cuprite?0.349:0.648);
    vec3 d = rotate_by(vec4(-spin.xyz,spin.w),transpose(frame)*beam);
    vec4 far_face = traverse(p,d,ivec2(UV2+0.5));
    float path = min(7.5,far_face.w);
    vec3 back = studio_normal(far_face.xyz);
    vec3 shine = bank_light(reflect(-VIEW,n));
    float f = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),4.0);
    NORMAL = n;
    if (cuprite) {
        // Cuprous oxide only passes deep red on the shorter paths.
        // Tumbled edges admit more light than the oxidised faces.
        float depth = path*(1.13+1.08*COLOR.r+0.74*deposit.g)+0.058;
        float glint = smoothstep(0.06,0.84,dot(back,vec3(0.56,-0.73,-0.41)));
        vec3 ray = reflect(beam,back);
        float bounce = smoothstep(0.21,0.92,ray.y-0.47*ray.x);
        vec3 red = exp2(-depth*vec3(1.82,8.3,6.71))*vec3(0.79,0.037,0.012);
        red *= 0.14+0.94*glint+1.08*bounce+0.14*broken;
        float tarnish = smoothstep(0.28,0.73,0.39*COLOR.g+0.37*deposit.g+0.74*pits.a+0.49*deposit.a);
        float ao = 0.39+0.61*smoothstep(-0.49,0.33,p.y);
        vec3 core = mix(vec3(0.007,0.0011,0.0013),vec3(0.038,0.002,0.0015),deposit.r);
        vec3 iron = vec3(0.026,0.021,0.023)*(0.45+pits.b);
        vec3 oxide = mix(core+red,iron,tarnish*0.94);
        float copper = smoothstep(0.63,0.86,0.45*deposit.r+0.64*deposit.b+0.36*pits.a+0.29*(1.0-ao));
        float steps = sin(89.0*p.y+phase+5.0*deposit.g);
        oxide = mix(oxide,vec3(0.006,0.093,0.076),copper);
        ALBEDO = oxide*ao*(0.76+0.39*pits.b+0.18*steps);
        METALLIC = 0.53+0.35*tarnish;
        SPECULAR = 0.51;
        ROUGHNESS = 0.122+0.079*COLOR.r+0.21*broken+0.26*tarnish+0.036*steps;
        EMISSION = (red*0.23*(1.0-tarnish)+shine*vec3(1.0,0.77,0.64)*(0.043+0.043*UV.x+0.16*f))*ao;
    } else {
        vec3 far_ray = refract(beam,-back,1.543);
        float internal = 1.0-step(0.5,dot(far_ray,far_ray));
        vec3 reflected = reflect(beam,back);
        vec3 out_ray = mix(far_ray,reflected,internal);
        vec3 far_site = site+strata*(transpose(frame)*beam)*(path*UV.y);
        vec3 far_dir = strata*(transpose(frame)*out_ray);
        vec3 sky = vec3(0.027,0.055,0.081)*(0.83+0.53*out_ray.y);
        vec3 window = bank_light(out_ray);
        vec3 scene = field_colour(far_site,far_dir,sky)+window*(0.18+0.35*internal);
        vec3 inside = p+d*path*(0.38+0.18*COLOR.g);
        vec2 at = vec2(inside.x+0.46*inside.z,inside.y-0.65*inside.z);
        vec4 cloud = texture(ore,at*0.16+phase);
        float h = clamp(inside.y/local.w,0.0,1.0);
        float frost = 1.0-smoothstep(0.11,0.76,h+0.44*cloud.g-0.21);
        float milk = clamp(0.75*frost+0.34*cloud.b+0.21*COLOR.r*COLOR.r,0.0,1.0);
        vec3 through = exp2(-path*(milk*milk*1.96+0.018)*vec3(1.47,1.08,0.79));
        float body = (0.29+0.65*cloud.r+0.11*COLOR.b)*(0.36+0.73*h);
        vec3 colour = scene*through+(1.0-through)*body*vec3(0.69,0.80,0.92);
        colour += vec3(0.19,0.32,0.46)*smoothstep(0.52,0.86,cloud.b+0.34*cloud.a);
        colour = mix(colour,vec3(0.37,0.41,0.46),0.38*broken+deposit.a*0.11);
        float ao = 0.19+0.81*smoothstep(0.09,0.74,p.y/local.w);
        colour *= ao;
        ALBEDO = colour*0.59;
        ROUGHNESS = 0.091+0.13*COLOR.g+0.28*broken+0.18*pits.a;
        SPECULAR = 0.43;
        EMISSION = 0.38*colour+shine*(0.067+0.69*f+0.081*UV.x)*ao;
    }
}

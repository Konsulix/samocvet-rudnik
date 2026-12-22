shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform mat3 strata;
uniform sampler2D ore : repeat_enable, filter_linear_mipmap;
uniform sampler2D rind : repeat_enable, filter_linear_mipmap;
uniform sampler2D heights : repeat_disable, filter_linear;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 map_scale;
uniform vec2 joint;
uniform float phase;
uniform float wear;
uniform int palette;
uniform vec4 accessory;
uniform bool on_bone = false;

varying vec3 site;
varying vec3 relief_site;
varying flat vec4 spin;
varying flat mat3 frame;
#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/chrysocolla_light.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX)*transpose(strata);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = strata*VERTEX;
    relief_site = site;
    spin = vec4(0,0,0,1);
    if (on_bone) {
        // Continue one field of colour across seams, irrespective of how
        // the growth is folded. Silica retains each patch's own relief.
        spin = CUSTOM1;
        relief_site = strata*CUSTOM0.xyz;
        site = 3.84*VERTEX;
        mat3 view_frame = mat3(MODELVIEW_MATRIX);
        frame = mat3(normalize(view_frame[0]),normalize(view_frame[1]),normalize(view_frame[2]));
    }
}

// Intersect the refracted chord with both reliefs and the lateral cut.
// The open side of a chipped vein can be closer than the opaque bed.
// The field is authored on the worker, no scene colour/depth capture.
vec2 interval(vec3 p,vec3 d,float width) {
    float step_len = clamp(width*0.16,0.013,0.087);
    float t = step_len;
    float last = 0.0;
    float inside = step_len;
    float ground = 0.0;
    for (int j=0;j<11;j++) {
        vec3 q = p+t*d;
        vec4 f = textureLod(heights,q.xy*map_scale+0.5,0.0);
        float free = min(f.b,min(q.z-f.r,f.g-q.z));
        if (free<0.0) {
            ground = step(q.z-f.r,min(f.g-q.z,f.b));
            t = mix(last,t,inside/(inside-free+0.00001));
            break;
        }
        inside = free;
        last = t;
        t += step_len;
        step_len *= 1.21;
    }
    return vec2(t,ground);
}

vec2 surface_uv(vec3 q) {
    return vec2(q.x-0.68*q.z,q.y+0.47*q.z);
}

vec3 silica(vec3 p, vec3 n, vec3 v, float width, vec3 body, float gloss, float grain,
        float pixel,float time) {
    vec3 d = transpose(frame)*refract(-v,n,0.65);
    if (on_bone) d=rotate_by(vec4(-spin.xyz,spin.w),d);
    vec2 path = interval(p,d,width);
    float t = path.x;
    vec3 foot = p+d*t;
    vec3 inner = mix(p,foot,0.44);
    vec2 uv = surface_uv(inner)*0.83+phase;
    vec4 deep = texture(ore,uv);
    vec4 wash = texture(ore,vec2(foot.x+0.59*foot.z,foot.y-0.46*foot.z)*0.47-phase);
    vec3 bed = texture(stone,foot.xy*0.79+phase).rgb;
    float veil = 0.28+0.62*deep.g+0.55*deep.b+0.25*wash.r;
    float density = 0.81+1.57*wash.g+0.35*deep.g;
    vec3 through = exp2(-t*vec3(28.2,4.74,2.38)*density);
    vec3 backing = mix(vec3(0.041,0.16,0.19),vec3(0.64,0.87,0.78),wash.r);
    backing *= 0.13+1.45*bed;
    vec3 transmitted = mix(vec3(0.065,0.225,0.28),backing,path.y);
    float scatter = 1.0-exp2(-t*6.79);
    vec3 glow = mix(vec3(0.001,0.034,0.138),vec3(0.002,0.57,0.51),smoothstep(0.15,0.84,deep.r));
    glow *= (0.09+0.85*veil*veil)*scatter;
    glow += vec3(0.044,0.18,0.22)*pow(clamp(veil-0.41,0.0,1.0),3.0)*scatter;
    float caustic = smoothstep(0.65,0.94,deep.g+0.28*wash.b)*deep.b;
    vec3 lit = transmitted*through+glow*vec3(0.9,0.78,1.04)+vec3(0.33,0.79,0.66)*caustic;
    vec3 out_light = mix(body,lit,gloss*(0.78+0.22*grain));
    if (effect>=2) out_light = inclusion(out_light,p,d,t,pixel,time);
    return out_light;
}

void fragment() {
    // Two oblique cuts through the same family of mineral fields. On a
    // steep face choose the cut with the least foreshortening. A third
    // direction keeps pits visible even at the intersection of both.
    vec3 surface = transpose(frame)*NORMAL;
    float f0 = abs(dot(surface,vec3(0.524,-0.362,0.771)));
    float f1 = abs(dot(surface,vec3(-0.644,0.439,0.625)));
    float choose = (1.0-smoothstep(0.12,0.57,f0))*smoothstep(-0.16,0.29,f1-f0);
    float edge_on = 1.0-smoothstep(0.061,0.39,max(f0,f1));
    vec2 at = surface_uv(site);
    vec2 uv = at*0.57+phase;
    vec2 other = vec2(site.x+1.03*site.z,site.y-0.70*site.z)*0.63-phase;
    vec2 cut = vec2(site.x-0.52*site.y,site.z+0.21*site.y);
    vec4 small = texture(ore,cut*1.41-phase);
    vec4 grit = texture(rind,cut*2.35+phase);
    vec4 stain = mix(texture(ore,uv),texture(ore,other),choose);
    vec4 pits = mix(texture(rind,uv),texture(rind,other),choose);
    stain = mix(stain,small,edge_on);
    pits = mix(pits,grit,edge_on);
    float pixel = length(fwidth(site))*0.59;
    float wall = 1.0-step(-0.2,UV.y);
    float level = UV.y+wall*2.0;
    float fresh = clamp(0.65*COLOR.b+0.39*wall+0.84*COLOR.a,0.0,1.0);
    float tone = 0.82*stain.r+0.21*small.g+0.28*COLOR.g-0.14;
    vec3 dark = vec3(0.002,0.044,0.118);
    vec3 light = vec3(0.035,0.44,0.82);
    vec3 chalk = vec3(0.29,0.68,0.79);
    if (palette==1) {
        dark = vec3(0.0015,0.029,0.054);
        light = vec3(0.016,0.374,0.24);
        chalk = vec3(0.23,0.67,0.59);
    } else if (palette==2) {
        dark = vec3(0.002,0.057,0.109);
        light = vec3(0.005,0.53,0.63);
        chalk = vec3(0.29,0.76,0.79);
    }
    float dry = 1.0-smoothstep(0.13,0.71,0.77*stain.g+0.34*small.r);
    float glass = clamp(0.24+0.29*stain.r+0.13*fresh-0.30*dry,0.02,0.86);
    if (palette==2) glass = clamp(0.91+0.16*fresh-0.31*dry,0.18,1.0);
    float film = smoothstep(0.14,0.89,tone);
    vec3 body = mix(dark,light,film);
    vec3 copper = mix(vec3(0.002,0.147,0.12),vec3(0.008,0.37,0.32),small.g);
    body = mix(body,copper,smoothstep(0.46,0.89,stain.g)*0.72);
    float lace = smoothstep(0.23,0.89,0.83*stain.b+0.36*small.b+0.19*stain.g);
    body = mix(body,chalk,clamp(0.54*lace+0.17*dry,0.0,0.84));
    vec2 scratches = pits.rg-0.5;
    vec3 coarse = vec3(scratches,mix(-0.68*scratches.x+0.47*scratches.y,
        1.03*scratches.x-0.70*scratches.y,choose));
    vec3 fine = vec3(grit.r-0.5,dot(grit.rg-0.5,vec2(-0.52,0.21)),grit.g-0.5);
    vec3 detail = frame*(mix(coarse,fine,edge_on)*(0.15+0.26*dry)+fine*(0.11+0.17*dry));
    // A rough cleavage scatters reflections even in the blue glass.
    detail += wall*frame*(0.17*fine+0.085*coarse);
    vec3 n = normalize(NORMAL+(detail-NORMAL*dot(NORMAL,detail))*(1.0-0.51*glass));
    float ao = clamp(0.13+0.96*COLOR.r,0.0,1.0);
    if (accessory.w>0.0) {
        float radius = length(site-accessory.xyz)/accessory.w;
        ao *= 0.32+0.68*smoothstep(0.36,1.47,radius+0.17*(stain.r-0.5));
    }
    ao *= 0.24+0.76*smoothstep(0.0,0.167,UV.x*level);
    // Dry unmineralised crust is opaque. Only silica has a transmitted path.
    if (palette==2 && glass>0.25 && UV.x>0.023) {
        body = silica(relief_site,n,VIEW,UV.x,body,glass,pits.b,pixel,TIME);
    }
    // Successive copper-rich and milky layers are exposed along the break.
    // An older layer swells around a nodule and thins to nothing along
    // the next patch. Keep the contact dark independently of the bands.
    float growth = UV.x*level+0.029*stain.r+0.013*small.g+0.005*grit.b;
    float ridge = dot(joint,site.xy);
    float band = growth+0.022*sin(14.1*growth+5.8*ridge+phase)
                      +0.052*stain.g+0.014*small.r;
    float scale = 1.0-smoothstep(0.011,0.042,fwidth(band));
    float dark_band = smoothstep(0.59,0.99,sin(band*114.0+phase)+0.37*sin(61.0*band));
    float milk_band = smoothstep(0.82,1.0,sin(band*64.0+phase+0.79));
    float vein = smoothstep(0.23,0.93,small.g+0.48*stain.r);
    float stratified = (0.87*wall+0.42*fresh*(1.0-wall))*(0.1+0.9*scale)*(0.27+0.73*vein);
    body = mix(body,body*vec3(0.37,0.39,0.61),dark_band*stratified);
    body = mix(body,chalk,0.24*milk_band*stratified*(0.4+0.86*small.r));
    body = mix(vec3(0.019,0.026,0.024),body,smoothstep(0.0,0.046,growth-0.021+0.019*small.r));
    float ink = smoothstep(0.16,0.58,stain.a+0.26*small.a+0.45*pits.a);
    ink *= clamp(0.81+0.2*dry+0.33*wear-0.61*glass,0.0,1.0);
    float rust = smoothstep(0.54,0.96,stain.a+0.37*small.a+0.69*pits.a-0.35*glass);
    body = mix(body,vec3(0.027,0.042,0.047),ink);
    body = mix(body,vec3(0.095,0.045,0.018),rust*0.91);
    body *= (0.48+0.62*pits.b+0.40*grit.b)*(1.0-0.84*pits.a)*(1.0-0.58*grit.a);
    float spec = glass*(1.0-0.71*ink)*(1.0-0.22*wall);
    vec3 reflection = bank_light(reflect(-VIEW,n));
    float grazing = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),4.0);
    float gloss = 0.16+0.71*spec;
    vec3 pulse = vec3(0);
    float metal = 0.0;
    if (effect==1) pulse = reflux(site,stain,small,TIME,VIEW,uv,other,choose,pixel,n,body,metal);
    ALBEDO = body*ao*0.76;
    NORMAL = n;
    METALLIC = metal;
    float rough = clamp(0.73-0.58*spec+0.12*(pits.b-0.5)+0.09*ink,0.095,0.96);
    ROUGHNESS = mix(rough,0.13+0.16*pits.b,metal);
    SPECULAR = mix(0.12+0.36*spec,0.5,metal);
    vec3 skin = reflection*(0.034+0.17*grazing)*gloss*gloss + body*spec*0.19;
    EMISSION = (skin*(1.0-metal)+pulse)*ao;
}

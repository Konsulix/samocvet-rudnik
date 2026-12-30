shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/astra/trilobite_vein.gdshaderinc"

#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/phantom.gdshaderinc"

uniform vec3 film_origin;
uniform vec4 silver_origin = vec4(0.0);
uniform vec3 silver_axis;
uniform bool molt = false;
uniform vec4 bedding = vec4(0.0);
uniform vec3 silt : source_color;
uniform sampler2D fields : filter_linear_mipmap,repeat_enable;
uniform int mineral = 0;
uniform vec3 offset;
uniform float worn = 0.6;
uniform vec3 lens : source_color;
uniform float fire = 0.0;
uniform float field_scale = 1.0;

varying vec3 place;
varying vec3 object_normal;

void vertex() {
    place = VERTEX*field_scale;
    object_normal = NORMAL;
}

vec4 measure(vec3 q, vec3 w) {
    return texture(fields, q.yz) * w.x + texture(fields, q.zx) * w.y
         + texture(fields, q.xy) * w.z;
}

// Two studio strips, the roof and the dark gap below them. The real
// environment map and the key light still supply the broad reflection.
vec3 studio_strip(vec3 r, float grain) {
    float blur = mix(0.17,0.043,grain);
    float key = smoothstep(0.65,0.94,dot(r,vec3(-0.57,0.71,0.41)));
    key *= 1.0-smoothstep(0.065,0.065+blur,abs(0.59*r.x+0.807*r.z));
    float edge = smoothstep(0.72,0.97,dot(r,vec3(0.80,0.46,-0.38)));
    edge *= 1.0-smoothstep(0.09,0.09+blur,abs(0.43*r.x+0.9*r.z));
    float slit = 1.0-smoothstep(0.02,0.02+blur,abs(r.y-0.18*r.x+0.37));
    return vec3(1.0,0.93,0.76)*key*1.76+vec3(0.71,0.82,1.0)*edge*1.42
         + vec3(0.29,0.34,0.39)*slit;
}

// Diffraction in a thin platelet seen through dark hydrated silica.
// Two submerged horizons are evaluated at different physical depths.
vec3 fire_band(float wave) {
    vec3 band = (vec3(wave)-vec3(606.0,522.0,459.0))/vec3(36.0,36.0,47.0);
    return exp(-band*band)*vec3(0.68,0.65,0.94);
}

void fragment() {
    vec3 w = object_normal * object_normal;
    w *= w;
    w /= max(0.00001,dot(w,vec3(1.0)));
    vec3 p = place + offset;
    vec4 stone = measure(p*0.52,w);
    vec4 spar = measure(p*1.52+0.27,w);
    float cavity = max(0.06, COLOR.r);
    float ridge = COLOR.g;
    float socket = COLOR.b;
    float glass = step(0.75,COLOR.a);
    float grain = step(0.52,COLOR.a)-glass;
    float whorl = step(0.25,COLOR.a) - glass - grain;
    float scar = smoothstep(0.038,0.167,COLOR.a)*(1.0-whorl-glass-grain);
    float crust = smoothstep(0.55,0.87,stone.r*0.72+spar.r*0.23+ridge*0.27+0.236*worn-0.085);
    float cut = (1.0-smoothstep(0.015,0.167,stone.a)) * smoothstep(0.27,0.65,spar.r);
    float fleck = smoothstep(0.64,0.93,spar.b)*smoothstep(0.35,0.6,stone.r);
    float pits = (1.0-smoothstep(0.04,0.206,spar.b)) * smoothstep(0.35,0.69,stone.r);
    float h = (stone.b*0.00121 + spar.b*0.00052 + spar.r*0.0028 + stone.r*0.0053 - cut*0.0031-pits*0.0020)
                * (0.28+worn) * (1.0-glass-grain);
    vec3 dx = dFdx(place);
    vec3 dy = dFdy(place);
    vec3 tx = cross(dy,object_normal);
    vec3 ty = cross(object_normal,dx);
    float det = dot(dx,tx);
    vec3 bump = (tx*dFdx(h)+ty*dFdy(h))*sign(det)/max(0.00000001,abs(det));
    mat3 to_view = mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX;
    to_view *= 1.0/length(to_view[0]);
    NORMAL = normalize(NORMAL - to_view*bump);
    float facing = clamp(dot(VIEW,NORMAL),0.0,1.0);
    float rough = 0.415 + 0.19*crust + (stone.r-0.5)*0.25;
    float metal = 0.17;
    vec3 glow = vec3(0.0);
    vec3 body = mix(vec3(0.009,0.014,0.021),vec3(0.042,0.057,0.066),stone.r);
    vec3 oxidized = mix(vec3(0.084,0.036,0.017), vec3(0.43,0.23,0.082),spar.r);
    if (mineral == 1) {
        // A mosaic of differently striated, intergrown cubic grains.
        // On exposed macrocrystals leave the true flat normals intact.
        vec3 cell = floor(16.0*place+stone.r*0.52+0.21*spar.g);
        vec3 tilt = fract(dot(cell,vec3(0.613,0.371,0.237))*vec3(1.0,1.71,2.29))-0.5;
        float crystal = smoothstep(0.34,0.74,stone.g+spar.g*0.25);
        float stria = sin(610.0*dot(place,vec3(0.63,0.21,0.74))+stone.a*2.7);
        NORMAL = normalize(NORMAL+to_view*tilt*(0.094+0.23*crystal)*(1.0-grain)*(1.0-glass));
        float brass = smoothstep(0.23,0.79,0.32*stone.b+0.39*stone.r+0.17*spar.g+0.16*ridge+0.10*cavity);
        body = mix(vec3(0.077,0.039,0.012),vec3(0.71,0.563,0.278),brass);
        body *= 0.31+0.43*spar.b+0.18*crystal;
        metal = 0.82+0.16*brass;
        rough = 0.295-0.16*brass+0.08*spar.b+0.032*stria;
        oxidized = mix(vec3(0.046,0.018,0.005),vec3(0.139,0.076,0.019),spar.r);
        vec3 window = studio_strip(reflect(-VIEW,NORMAL),max(grain,crystal));
        glow = window*vec3(1.0,0.81,0.43)*(0.16+0.32*brass+0.67*grain)*(1.0-glass);
    } else if (mineral == 2) {
        float amber = smoothstep(0.22,0.78,stone.r*0.68+stone.g*0.24+0.13*spar.r);
        float plate = 0.041+0.37*stone.r+0.31*amber-0.13*spar.b+ridge*0.41;
        body = mix(vec3(0.069,0.019,0.003),vec3(0.88,0.642,0.295),plate);
        body *= (0.55+0.45*cavity)*(0.71+0.43*stone.g+0.14*spar.g);
        body = mix(body,vec3(0.88,0.78,0.59),0.23*smoothstep(0.61,0.89,stone.b+0.21*ridge));
        body *= 1.0-0.32*smoothstep(0.71,0.91,stone.r+0.245*spar.b);
        metal = 0.03;
        rough = 0.38 + 0.12*spar.r;
    } else if (mineral == 3) {
        vec3 ray = refract(-VIEW,NORMAL,0.692);
        vec3 inside = transpose(to_view)*ray;
        vec3 travel = inside/max(0.46,-dot(ray,NORMAL));
        vec4 deep = measure((p+travel*0.096)*0.48+0.14,w);
        vec4 near = measure((p+travel*0.027)*0.93-0.28,w);
        vec3 axis = normalize(NORMAL+to_view*(deep.rgb-0.5)*0.49);
        vec3 axis2 = normalize(NORMAL+to_view*(near.brg-0.5)*0.59);
        float wave = (455.0+106.0*deep.g+60.0*stone.b+fire*0.51)*abs(dot(ray,axis));
        float wave2 = (471.0+122.0*near.b+34.0*spar.g+fire*0.56)*abs(dot(ray,axis2));
        float field = smoothstep(0.52,0.73,0.49*deep.r+0.29*stone.r+0.19*deep.b);
        float spot = smoothstep(0.615,0.78,near.g*0.32+near.r*0.43+stone.g*0.19);
        vec3 pool = vec3(0.003,0.009,0.024)+vec3(0.003,0.013,0.041)*deep.b;
        vec3 light = fire_band(wave)*field*vec3(0.48,0.67,0.84)*(0.21+0.51*deep.a);
        light = mix(light,fire_band(wave2)*(0.36+0.64*near.a),spot);
        body = pool+light*0.48;
        glow = light*0.109*(1.0-glass);
        metal = 0.14;
        rough = 0.18+0.14*spar.r;
        crust *= 0.30;
        fleck *= 0.21;
    }
    body = mix(body,vec3(0.56,0.359,0.149),0.28*whorl*ridge);
    body = mix(body,oxidized,crust*0.79);
    body += fleck*vec3(0.19,0.117,0.047);
    body *= 0.8+0.42*spar.r;
    body = mix(body,vec3(0.018,0.011,0.008),socket);
    body *= (1.0-cut*0.78)*(1.0-pits*0.65);
    metal *= (1.0-crust*0.64)*(1.0-socket);
    rough += 0.23*socket + 0.21*cut;
    if (grain > 0.5) {
        body = mix(vec3(0.23,0.121,0.038),vec3(0.84,0.69,0.38),ridge);
        metal = 0.91;
        rough = 0.107+0.067*stone.b;
    }
    if (scar>0.0) {
        vec3 weathered = mix(vec3(0.058,0.031,0.017),vec3(0.47,0.31,0.152),spar.r);
        body = mix(body,weathered,scar*0.83);
        rough = mix(rough,0.82,scar);
        metal *= 1.0-0.85*scar;
        glow *= 1.0-scar;
    }
    if (molt && glass<0.5) {
        vec4 veil = phantom_layer(1.0-cavity,0.14*(1.0-ridge),0.17*(1.0-stone.r),
            vec3(spar.rg,0.21*stone.b),vec3(0.31,0.42,0.52),0.62);
        body = mix(body,veil.rgb,veil.a*0.27);
    }
    if (silver_origin.w>0.0 && glass<0.5 && socket<0.19) {
        vec3 q = place-silver_origin.xyz;
        float extent = length(q-silver_axis*dot(q,silver_axis)*0.49);
        float vein = 1.0-smoothstep(0.09,0.31,extent+(stone.r-0.5)*0.31+(spar.b-0.5)*0.19);
        float clean = vein*(0.66+0.34*spar.r);
        body = mix(body,vec3(0.61,0.63,0.65),clean);
        metal = mix(metal,0.997,vein);
        rough = mix(rough,0.13+0.11*stone.g,vein);
        glow += studio_strip(reflect(-VIEW,NORMAL),0.71)*clean*0.80;
    }
    if (irid_area>0.0 && glass<0.5 && socket<0.19) {
        vec2 terrace = vec2(0.41*length(place-film_origin)+0.13*stone.g,irid_area);
        vec3 coat = rainbow(terrace,place.xy*2.1,facing,spar.rgb,offset.x*0.14,0.47);
        // Normalise the spectral peak before combining it with a metal
        // highlight. This film is a partial surface reflection, not a lamp.
        float peak = max(coat.r,max(coat.g,coat.b));
        vec3 hue = coat/max(peak,0.001);
        float coverage = smoothstep(0.0,0.19,peak);
        body = mix(body,body*0.47+hue*vec3(0.088,0.14,0.21),coverage);
        rough = mix(rough,0.245,0.5*coverage);
    }
    if (dot(bedding.xyz,bedding.xyz)>0.5 && glass<0.5) {
        // A low collar of sediment follows the real bedding plane. Leave
        // small islands of the surrounding rock in hollows and clefts.
        float level = dot(bedding,vec4(place,1.0));
        float tide = (stone.r-0.52)*0.119+(spar.r-0.47)*0.079;
        float cover = 1.0-smoothstep(0.029,0.093+0.048*worn,level-tide-0.048*scar);
        body = mix(body,silt*(0.39+0.78*stone.g+0.29*spar.b),cover*0.91);
        rough = mix(rough,0.86,cover);
        metal *= 1.0-cover;
        glow *= 1.0-cover;
    }
    if (seam.w>0.0) {
        vec4 vein = spar_vein(fields,place);
        body = mix(body,vein.rgb,vein.a);
        metal *= 1.0-vein.a;
        glow *= 1.0-vein.a;
        rough = mix(rough,0.49,vein.a);
    }
    if (glass > 0.5) {
        // A radial section of one calcite lens. Follow the refracted chord
        // to the mineralised back wall and attenuate the returned light.
        vec3 ray = refract(-VIEW,NORMAL,0.627);
        float path = -2.0*dot(NORMAL,ray);
        vec3 back = NORMAL + path*ray;
        float reflection = 0.04+0.96*pow(1.0-facing,5.0);
        vec3 return_light = exp(log(max(lens,vec3(0.015)))*path);
        body = return_light*(0.23+0.43*pow(max(0.0,dot(-back,VIEW)),6.0))*(1.0-reflection);
    }
    metal = mix(metal,0.19,glass);
    rough = mix(rough,0.195,glass);
    ALBEDO = body * pow(cavity,1.78);
    EMISSION = glow*cavity*cavity;
    AO = cavity;
    ROUGHNESS = clamp(rough+0.22*(1.0-cavity),0.11,0.95);
    METALLIC = metal;
    SPECULAR = mix(0.36,0.64,glass)*cavity;
}

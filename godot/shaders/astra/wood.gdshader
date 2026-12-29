// Silicified xylem. UV identifies a fibre in a trunk, UV2 gives its height
// and unwrapped azimuth. The front and the broken end cut the same strata.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform sampler2D rind : filter_linear_mipmap, repeat_enable;
uniform sampler2D checks : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec3 ink : source_color;
uniform vec3 heart : source_color;
uniform vec3 jasper : source_color;
uniform vec3 honey : source_color;
uniform vec3 chalcedony : source_color;
uniform vec3 ivory : source_color;
uniform vec3 husk : source_color;
uniform vec3 weathered : source_color;
uniform vec2 drift;
uniform vec2 pith;
uniform vec4 growth; // starting year, profile, density of rings, oxide front
uniform vec3 habit; // pigment drift, zone position, polish
uniform vec4 eye; // transverse position, height, radius, aspect
uniform vec2 cleavage;
uniform float aperture;
uniform float maturity;
uniform float coil;
uniform float silica;
uniform mat3 timber_axes;
uniform vec2 pocket;
varying flat mat3 grain_frame;
varying vec2 section;
#include "wood_opal.gdshaderinc"

void vertex() {
    section = CUSTOM0.xy;
    grain_frame = mat3(normalize(MODELVIEW_NORMAL_MATRIX*timber_axes[0]),
            normalize(MODELVIEW_NORMAL_MATRIX*timber_axes[1]),
            normalize(MODELVIEW_NORMAL_MATRIX*timber_axes[2]));
    along_plate = normalize(MODELVIEW_NORMAL_MATRIX*vec3(0.94,0.3,-0.16));
}

float sat(float v) {
    return clamp(v,0.0,1.0);
}

#include "wood_dusk.gdshaderinc"

// Derivatives of a height field on the actual chipped surface. This avoids
// assuming a tangent frame at the pith or along a transverse fracture.
vec3 relief_normal(vec3 n, vec3 dp, vec3 dq, float h) {
    vec3 a = cross(dq,n);
    vec3 b = cross(n,dp);
    float det = dot(dp,a);
    vec3 g = a*dFdx(h)+b*dFdy(h);
    return normalize(max(1.e-10,abs(det))*n - sign(det)*g);
}

void fragment() {
    vec3 dp = dFdx(VERTEX);
    vec3 dq = dFdy(VERTEX);
    vec3 facet = normalize(cross(dp,dq));
    facet *= sign(dot(facet,VIEW));
    vec2 p = UV;
    float z = UV2.x;
    float azimuth = UV2.y;
    float radius = length(p);
    vec2 space = p+z*vec2(0.137,-0.072);
    vec4 cloud = texture(mineral,0.48*space+drift);
    vec4 grit = texture(mineral,space.yx*1.72-drift+vec2(z*0.26,0.0));
    vec4 cambium = texture(rind,vec2(azimuth,0.172*z)+drift);
    vec4 streak = texture(rind,vec2(2.0*azimuth,0.122*z)+drift.yx);
    vec2 curl = texture(mineral,p*0.34+drift.yx+0.013*z).rg-vec2(0.46,0.56);
    float motes = cloud.a-0.47;
    float speck = grit.a-0.47;
    float stain = cloud.g-0.56;
    float plume = grit.g-0.55;

    // On the split face the living years were displaced by the embedded
    // branch. Its own rings are cut obliquely inside the enclosing lip.
    float cut = smoothstep(0.03,0.93,section.x);
    vec2 side = vec2(section.y,z);
    vec2 knot = (side-eye.xy)/vec2(1.0,max(1.0,eye.w));
    knot.x -= 0.13*knot.y+0.058*curl.x;
    knot.y += 0.061*curl.y+min(0.60,abs(knot.x))*0.14;
    float reach = length(knot)/max(0.01,eye.z);
    float socket = cut*step(0.1,eye.z);
    float bulge = (1.0-smoothstep(1.0,2.81,reach))*socket;
    float turn = -knot.x*bulge/max(1.0,reach*0.86);
    vec2 slip = vec2(-cleavage.y,cleavage.x);

    // The core strays off centre, tending back towards the contour of
    // the trunk in older wood. Growth and mineralisation have independent
    // coordinates so the red and blue replacement bands cut across years.
    vec2 q = p - pith*max(0.0,1.0-radius*radius) + 0.056*curl;
    q += slip*turn + cleavage*(0.092*bulge - 0.064*knot.y*bulge);
    // Mineral trapped while the tree was alive pushes the annual layers
    // outwards. No painted rim: the lip also exists in the mesh.
    if (dot(pocket,pocket)>0.0) {
        vec2 shift = p-pocket;
        q -= shift*(0.68-0.68*smoothstep(0.13,0.44,length(shift)));
    }
    float age = length(q);
    float ray = (cambium.b-0.52)*smoothstep(0.05,0.48,age);
    float ribbon = section.y+turn+0.031*curl.x;
    float silk = texture(rind,vec2(0.68*ribbon,0.079*z)+drift).b-0.51;
    ray = mix(ray,silk,cut);
    age += 0.018*curl.x+0.003*plume+0.004*ray+0.007*(cloud.r-0.46);
    vec2 date = vec2(age*growth.z+growth.x,growth.y);
    float ring = texture(rind,date).a;
    float fibre = texture(rind,vec2(2.07*date.x+0.025*curl.y,growth.y+0.25)).a;
    float timber = ring-0.514+0.40*(fibre-0.51);

    float entry = age + habit.x*(cloud.r-0.46) + 0.14*stain + 0.045*plume;
    float shell = entry*growth.w + 0.37*curl.x + growth.x;
    vec4 bands = texture(rind,vec2(shell*0.075,growth.y+0.4375));
    float terrace = sin(6.283185*shell);
    float rhythm = 0.52*terrace+0.81*(bands.a-0.52)+0.87*stain+0.38*plume;
    float core = smoothstep(0.065,0.21,entry+0.02*rhythm);
    float bright = smoothstep(-0.74,0.39,rhythm+0.33*timber);
    float gold = smoothstep(0.21,0.77,rhythm+0.2*timber+0.25*(entry-0.46));
    vec3 stone = mix(heart,jasper,bright);
    stone = mix(stone,honey,gold*0.91);
    stone = mix(mix(ink,heart,0.50),stone,0.35+0.65*core);

    // Smoky blue replacement and fine pale silica at the diffusion front.
    vec2 front = vec2(cos(6.283*drift.x),sin(6.283*drift.x));
    float width = 0.054+0.14*habit.x+0.05*habit.y-0.14*(1.0-maturity);
    float invasion = abs(entry-(0.52+0.21*habit.y))+dot(p,front)*0.20+0.093*stain-width;
    float flint = 1.0-smoothstep(-0.036,0.005,invasion);
    vec3 agate = mix(ink,chalcedony,smoothstep(-0.93,0.64,rhythm+0.52*timber));
    stone = mix(stone,agate,flint);
    float white = 1.0-smoothstep(0.002,0.012+0.012*cloud.g,abs(invasion));
    float lace = smoothstep(0.07,0.75,plume+stain+0.29*timber);
    white *= 0.33+0.42*lace;
    white += lace*(0.14+0.42*flint);
    // One uninterrupted winter winds from the pith through all the ages
    // of the tree. Resolve the phase with dot/cross instead of a branch
    // of atan, so there is no seam on either cut or at the circumference.
    float ridge = 0.0;
    if (abs(coil)>0.0) {
        float turns = abs(coil)*pow(max(0.0001,age),0.76)+growth.x;
        float theta = sign(coil)*6.283185*turns+0.33*stain+0.29*curl.y;
        vec2 tangent = vec2(cos(theta),sin(theta));
        vec2 outward = q/max(0.0001,length(q));
        vec2 wave = vec2(dot(outward,tangent),dot(outward,vec2(-tangent.y,tangent.x)));
        float boundary = 0.53+0.21*curl.y+0.34*(cloud.r-0.47)+0.13*plume;
        float front_line = wave.x-boundary;
        float fall = smoothstep(-0.88,0.41,wave.y+0.31*stain+0.54*timber);
        float warmth = smoothstep(-1.0,0.58,wave.x+0.82*stain+0.31*timber);
        vec3 amber = mix(heart,jasper,fall);
        amber = mix(amber,honey,smoothstep(0.28,0.84,0.74*warmth+0.25*fall+0.36*plume)*fall);
        vec3 cold = mix(ink,chalcedony,smoothstep(-0.42,0.65,wave.y+0.23*stain));
        cold = mix(cold,ivory,0.26*smoothstep(0.44,0.79,wave.y+0.39*stain));
        float silica_phase = smoothstep(-0.055,0.045,front_line);
        vec3 spun = mix(amber,cold,silica_phase);
        spun = mix(spun,ink,0.81*(1.0-smoothstep(0.018,0.13,abs(front_line+0.06))));
        ridge = (1.0-smoothstep(0.031,0.137,abs(front_line-0.064)));
        float visible = smoothstep(0.018,0.063,age)*(1.0-smoothstep(0.81,0.94,age));
        stone = mix(stone,spun,visible);
        white = mix(white,ridge*(0.55+0.19*fall)+lace*0.17,visible);
    }
    // Inside a thin shell, preserve a ribbon of the original heartwood
    // between the mineral lining and the outer band of lighter sapwood.
    float thin = smoothstep(0.51,0.55,aperture);
    float latewood = mix(age,mix(age,radius,0.62)-0.043,thin)+0.06*stain;
    stone = mix(stone,mix(heart,jasper,bright),thin*0.49);
    float last = smoothstep(0.788,0.837,latewood);
    float border = 1.0-smoothstep(0.0,0.017,abs(latewood-0.811));
    vec3 sap = mix(heart,mix(honey,ivory,0.13+0.28*bright),0.23+0.71*bright);
    stone = mix(stone,sap,last*0.81);
    stone = mix(stone,ink,0.83*border+0.14*last);
    float vein = cloud.b*(0.24+0.67*grit.r);
    stone = mix(stone,ivory,sat(white+vein*0.32));
    stone *= 0.92+1.61*timber+0.61*ray+0.45*motes+0.22*speck;
    float late = 1.0-smoothstep(0.095,0.305,ring);
    stone = mix(max(stone,vec3(0.0)),ink,0.54*late);
    float whorl = reach+0.084*stain+0.042*plume+0.26*curl.x;
    float core_ring = texture(rind,vec2(whorl*0.182+growth.x,growth.y+0.125)).a;
    vec3 heart_mix = mix(heart,chalcedony,smoothstep(0.48,0.80,whorl+0.12*stain));
    vec3 knotwood = mix(ink,heart_mix,smoothstep(0.14,0.48,whorl));
    knotwood = mix(knotwood,honey,0.67*smoothstep(0.3,0.66,core_ring+0.25*stain)*smoothstep(0.26,0.44,whorl));
    knotwood *= 0.18+1.23*core_ring+0.34*motes;
    float cambium_line = 1.0-smoothstep(0.99,1.08,whorl);
    float core_lip = 1.0-smoothstep(0.026,0.103,abs(whorl-1.03));
    stone = mix(stone,knotwood,socket*cambium_line);
    stone = mix(stone,ink,core_lip*socket);
    stone = mix(stone,ivory,(1.0-smoothstep(0.0,0.06,abs(whorl-1.15)))*socket*0.31);
    stone *= 1.0+cut*(0.91*silk-0.048);
    float bleached = smoothstep(0.46,0.81,cambium.b+0.33*stain);
    stone = mix(stone,mix(husk,ivory,sat(0.32+0.60*timber+0.23*silk)),cut*(0.06+0.23*bleached));

    float rough = COLOR.r;
    // Successive linings of chalcedony follow the *inner* outline. Where
    // the heart rotted away the last bands lap across the annual rings.
    float inner = max(0.0,-section.x);
    float rim = inner+inner*(0.27*stain+0.14*plume+0.09*speck+0.48*curl.x);
    float milk = smoothstep(0.22,0.28,rim);
    float stria = sin((24.0+9.0*drift.y)*rim+1.9*stain+growth.x);
    float caulk = smoothstep(0.79,0.95,rim);
    vec3 vein_stone = mix(ink,chalcedony,sat(0.44+0.29*stria+0.29*stain));
    vein_stone = mix(vein_stone,ivory,(0.084+(0.27+0.31*stain)*smoothstep(0.42,0.89,stria))*(1.0-caulk));
    vein_stone *= max(0.21,1.0+0.46*motes+0.63*speck+0.49*timber-0.19*caulk);
    vein_stone = mix(vein_stone,ivory,0.085*caulk*smoothstep(0.44,0.78,cloud.g+speck));
    stone = mix(stone,vein_stone,milk);
    // Refract into the same strata on the end grain and long splits.
    // Clouding limits the optical path; at a raw break the microfacets
    // scatter it before the second front can be distinguished.
    vec3 incoming = transpose(grain_frame)*refract(-VIEW,normalize(NORMAL),0.661);
    float order = sat(0.10+0.52*silica+0.27*flint+0.21*milk+0.31*opal_amount
            +0.34*stain+0.13*plume+0.18*white);
    float clarity = order*order*(1.0-0.89*rough)*(1.0-0.84*COLOR.g);
    float distance_in = (0.027+0.127*order)*min(1.0,0.35+0.76*maturity);
    vec3 buried = vec3(p,z)+incoming*distance_in;
    vec4 strata = texture(mineral,0.48*(buried.xy+buried.z*vec2(0.137,-0.072))+drift);
    float depth_year = (length(q+distance_in*incoming.xy)-length(q))*growth.z;
    float inner_ring = texture(rind,date+vec2(depth_year,0)).a;
    float inner_line = shell+growth.w*(depth_year/growth.z+habit.x*(strata.r-cloud.r));
    float inner_phase = 0.50+0.38*sin(6.283185*inner_line)+0.34*(inner_ring-0.5);
    vec3 beam = mix(heart,jasper,sat(inner_phase));
    beam = mix(beam,chalcedony,sat(flint+0.51*milk));
    beam = mix(beam,ivory,sat(0.36*strata.b+0.24*white+0.087*inner_phase));
    vec3 trans = exp(-distance_in*(1.0+2.7*(1.0-sat(order)))*(vec3(1.9)-stone));
    float exposed = (1.0-cambium_line*socket)*(1.0-0.62*ridge);
    stone = mix(stone,beam*trans,0.47*clarity*exposed);
    stone *= 1.0+clarity*(0.63*(inner_ring-0.51)+0.36*(strata.a-0.47));
    if (dusk.w>0.0) {
        stone = landscape(stone,p,z,age,curl,cloud,grit,timber,incoming,rough);
    }
    if (opal>0.0) {
        stone = iridescence(stone,p,z,age,VIEW,NORMAL,rough,cambium_line*socket,stain,plume,cloud.r,incoming);
    }
    float peel = smoothstep(0.06,0.79,COLOR.g+0.14*ray+0.18*stain);
    float split = 1.0-COLOR.a;
    float dry = 0.45*(grit.r-0.47)+0.77*speck;
    vec2 stress = texture(checks,0.5+0.466*p+0.003*curl+0.0015*(grit.rg-0.51)).rg;
    float fracture = sat(stress.r*1.47);
    float seam = sat(stress.g*(0.78+0.66*plume))*(0.42+0.58*smoothstep(0.14,0.57,radius));
    stone = mix(stone,mix(chalcedony,ivory,0.81+0.21*stain),seam*0.66);
    stone = mix(stone,ink*0.28,fracture*0.92);
    // Exposed, unsawn faces lose the contrast and the saturation of the
    // polished interior. Silica blooms preferentially along hairlines.
    float tone = dot(stone,vec3(0.262,0.606,0.132));
    vec3 dust = mix(husk,weathered,sat(0.17+0.46*cloud.r+0.46*dry+0.41*vein));
    vec3 weathering = mix(vec3(tone*0.86),dust,0.47);
    stone = mix(stone,weathering,rough*sat(0.37+0.28*dry+0.44*vein));
    float plate = cambium.g + 0.19*stain + 0.17*dry + 0.36*(streak.b-0.5);
    vec3 crust = mix(husk,weathered,smoothstep(0.19,0.77,plate));
    crust *= 0.58+0.51*cambium.r+0.73*ray+0.35*dry+0.83*(streak.b-0.52);
    crust = mix(crust,ink,0.68*(1.0-smoothstep(0.05,0.33,plate)));
    vec3 phloem = mix(husk,weathered,0.25+0.62*cambium.b+0.4*(streak.b-0.52));
    stone = mix(stone,phloem,rough*last*0.54);
    vec3 body = mix(stone*(1.0+rough*(dry*0.83-0.30)),crust,peel);
    float heal = (1.0-peel)*grit.b*(0.13+0.19*rough);
    body *= (1.0-0.88*split)*(1.0-heal);

    float raw = max(rough,peel);
    float shatter = raw*(0.46+0.54*order);
    float height = 0.00027*timber+0.00018*plume+0.00043*ridge-0.0019*fracture+0.00034*seam;
    height += raw*(0.0037*dry+0.008*ray)+peel*(0.041*(cambium.r-0.5)+0.009*streak.b);
    height += socket*(0.0012*core_ring-0.0014*core_lip)*cambium_line;
    height += shatter*(0.0025*dry+0.0008*speck)+0.00027*order*vein;
    float chisel = 0.044+0.59*shatter+0.20*split;
    vec3 norm = normalize(mix(NORMAL,facet,sat(chisel)));
    NORMAL = relief_normal(norm,dp,dq,height);
    float ao = COLOR.b;
    ALBEDO = body*ao*(0.74-0.12*peel);
    ROUGHNESS = clamp(0.32-0.19*order+habit.z+0.089*dry+0.036*late+0.49*raw+0.16*peel+0.39*fracture,0.12,0.94);
    SPECULAR = (0.235+0.22*order-0.12*raw-0.053*peel)*ao*(1.0-split);
    // Broad studio panels as reflected by a dielectric. A rough cut
    // scatters their image. No light is produced in the body of the log.
    vec3 refl = reflect(-VIEW,NORMAL);
    float fresnel = 0.041+0.78*pow(1.0-sat(dot(VIEW,NORMAL)),5.0);
    float blur = 0.042+0.41*ROUGHNESS;
    float card = 1.0-smoothstep(0.108,0.108+blur,abs(0.8*refl.x+0.6*refl.y+0.39));
    card *= smoothstep(-0.12,0.38,refl.y)*smoothstep(-0.4,0.39,refl.z);
    float ribbon_lamp = 1.0-smoothstep(0.04,0.04+blur,abs(0.88*refl.y-0.47*refl.x-0.40));
    ribbon_lamp *= smoothstep(0.09,0.82,refl.x)*smoothstep(-0.1,0.59,refl.z);
    vec3 panel = vec3(1.91,1.85,1.69)*card+vec3(1.37,1.64,1.92)*ribbon_lamp;
    float polish = (1.0-raw)*(1.0-split)*(1.0-fracture);
    float strip = (1.0-smoothstep(0.006,0.036+blur*0.45,abs(refl.x-0.15*refl.y-0.26)));
    strip *= smoothstep(-0.15,0.86,refl.z)*smoothstep(-0.21,0.44,refl.y);
    panel += vec3(2.07,2.38,2.47)*strip;
    EMISSION = panel*ao*fresnel*polish*polish*(0.64+1.29*order);
}

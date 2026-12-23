shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform sampler2D etch : repeat_enable, filter_linear_mipmap;
uniform sampler2D profile : repeat_disable, filter_linear;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D studio_map : repeat_enable, filter_linear;
uniform vec4 bed = vec4(1,1,0,0);
uniform vec3 pigment;
uniform vec3 crust;
uniform float bed_shift;
uniform bool free_crystal = false;
uniform vec4 cores[16];
uniform vec4 spins[16];
uniform vec4 widths[16];
uniform vec4 habits[16];
uniform vec4 cuts[64];
uniform vec4 well;
uniform int count;
uniform vec3 beryl_dye;
uniform float phase;
uniform int deposit = 0;
uniform bool zoned = false;
uniform bool fluted = false;

varying flat vec4 spin;
varying flat mat3 frame;
varying flat vec3 gravity;
varying vec4 cell;
varying vec3 site;
varying vec3 grown_n;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/common/enhydro.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/iris_veil.gdshaderinc"
#include "res://shaders/astra/common/dendrite.gdshaderinc"
#include "res://shaders/astra/aquamarine_ray.gdshaderinc"
#include "res://shaders/astra/aquamarine_inside.gdshaderinc"
#include "res://shaders/astra/skull_volume.gdshaderinc"

void vertex() {
    spin = CUSTOM1;
    grown_n = rotate_by(vec4(-spin.xyz,spin.w),NORMAL);
    cell = CUSTOM0;
    site = VERTEX;
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
                 normalize(m*rotate_by(spin,vec3(0,1,0))),
                 normalize(m*rotate_by(spin,vec3(0,0,1))));
    gravity = transpose(frame)*normalize(mat3(VIEW_MATRIX)*vec3(0,1,0));
}

// The ceiling, a dark flag below it, and two long white side lights.
// A finite distance keeps a reflection from covering a whole face at once.
vec3 atelier(vec3 r) {
    vec3 fill = bank_light(r);
    float dome = smoothstep(-0.15,0.93,r.y-r.x*0.24);
    float wall = smoothstep(0.39,0.88,-r.z+0.38*r.x);
    float softbox = panel(r,vec3(-0.24,0.84,0.486),vec3(0.89,0.0,0.45),vec2(0.36,0.11),0.11);
    float strip = panel(r,vec3(0.56,-0.36,0.745),vec3(0.8,0.0,-0.6),vec2(0.045,0.46),0.049);
    return fill*0.67+vec3(0.54,0.77,1.0)*dome*0.33+vec3(1.0,0.90,0.75)*(wall*0.15+2.4*softbox+2.0*strip);
}

// Pick up the game's actual softboxes, at both ends of a refracted path.
vec3 studio_sky(vec3 r) {
    vec2 uv = vec2(atan(r.x,-r.z)/6.2831853+0.5,acos(clamp(r.y,-1.0,1.0))/3.1415927);
    vec3 hdr = textureLod(studio_map,uv,0.0).rgb;
    return hdr/(1.0+0.128*hi(hdr));
}

// Deep, tapered channels are an etching habit on the long prism faces.
// The leading lip and the opposite cut catch different light on rotation.
vec3 flutes(vec2 uv, float height, float seed, float pixel, vec3 grain) {
    vec2 grid = vec2(uv.x*(3.46+seed*1.07)+seed*17.0,uv.y/height);
    float strip = floor(grid.x);
    float bias = fract((strip+2.5)*0.382+seed*3.1);
    float centre = 0.39+0.41*fract(17.2*bias+seed);
    float length_v = 0.089+0.38*bias;
    float end = abs(grid.y-centre)/length_v;
    float w = 0.062+0.30*fract(bias*7.3);
    float x = fract(grid.x)-0.47+0.18*(bias-0.5)+0.056*(grain.g-0.5);
    float pit = max(abs(x)/w,0.54*abs(x)/w+end);
    float aa = clamp(1.78*pixel/w,0.033,0.52);
    float eroded = 1.0-smoothstep(0.92-aa,1.0+aa,pit);
    float lip = 1.0-smoothstep(0.044,0.14+aa,abs(pit-0.94));
    float inner = 1.0-smoothstep(0.0,0.14+aa,abs(pit-0.62+0.075*grain.r));
    float softened = 0.14+0.86*smoothstep(0.27,0.62,grain.r+0.12*grain.g);
    return vec3(sign(x)*(0.068*eroded+0.20*lip+0.092*inner),eroded,lip+inner*0.43)*softened;
}

// Separate the cheap, cloudy young prisms before tracing reflected and
// transmitted rays through the rest of the specimen.
vec4 body_light(int id, vec3 p, vec3 d, vec3 view, float r, float seed, float haze,
        float pixel, vec3 pivot, vec3 grain, float wear, float time) {
    bool hero = id==0;
    float h = cell.w;
    vec4 liquid = vec4(0.0);
    float lens = 1.0;
    float depth = 0.0;
    float gas = 0.0;
    if (hero && deposit==5) {
        liquid = fluid(p-vec3(0,0.55*h,0),view,seed,ICE,d,lens,depth,gas);
    }
    bool on_bone = bone_origin.w>0.0;
    bool small = r<(on_bone ? 0.019 : 0.145) && !hero;
    vec4 hit = escape(p,d,id,!small);
    vec3 travel = rotate_by(spin,d)*r;
    float ground = ground_hit(site,travel,hit.w);
    bool buried = ground<hit.w;
    hit.w = min(hit.w,ground);
    vec3 back = p+hit.w*d;
    vec3 exit_site = site+travel*hit.w;
    vec3 wall = frame*hit.xyz;
    vec3 reflected = reflect(d,hit.xyz);
    bool shaft = hero && well.x>0.0 && !buried && dot(back.xz,hit.xz)<-0.09;
    float base_light = clamp(0.46+0.34*wall.y-0.28*wall.x+0.19*(frame*reflected).y,0.0,1.0);
    vec3 mid = p+d*hit.w*0.49;
    float level = mid.y/h;
    float lod = clamp(log2(pixel*149.0),0.31,4.9);
    vec3 cloud = textureLod(veils,(mid.xy+mid.z*vec2(0.64,-0.85))*0.31+seed,lod).rgb;
    float heel = free_crystal ? 0.0 : 1.0-smoothstep(0.014,0.39,level+0.13*(cloud.r-0.5));
    float snow = smoothstep(0.47,0.85,0.63*cloud.r+0.37*grain.g+0.14*haze);
    if (small) {
        if (on_bone) snow *= 0.24;
        vec3 t = exp2(-beryl_dye*hit.w*(0.51+r));
        vec3 ice = mix(t,ICE,0.039+0.27*haze+0.24*snow);
        vec3 light = ice*(0.025+0.46*base_light*base_light+0.14*cloud.g+0.27*snow);
        light += sqrt(t)*bank_light(frame*reflected)*0.068;
        if (buried) light = mix(light,pegmatite(exit_site)*t,0.54);
        return vec4(light*(1.0-0.41*heel),0.76+0.21*haze);
    }

    // One internally reflected segment. Only rays crossing the critical
    // angle pay for the second exit and another relief query.
    float turn = buried ? 0.0 : 1.0-smoothstep(0.747,0.809,dot(hit.xyz,d));
    vec3 normal = hit.xyz;
    vec3 last = d;
    float reach = hit.w;
    if (turn>0.0) {
        vec4 again = escape(back-0.001*hit.xyz,reflected,id,true);
        vec3 path = rotate_by(spin,reflected)*r;
        ground = ground_hit(exit_site,path,again.w);
        if (ground<again.w) {
            buried = true;
            again.w = ground;
        }
        exit_site += path*again.w*turn;
        reach += again.w*turn;
        last = normalize(mix(d,reflected,turn));
        normal = normalize(mix(hit.xyz,again.xyz,turn)+last*0.0001);
    }
    vec3 outside = refract(last,-normal,IOR);
    bool trapped = dot(outside,outside)<0.001;
    if (trapped) outside = reflect(last,normal);
    vec4 behind;
    if (buried) behind = vec4(pegmatite(exit_site),1.0);
    else behind = beyond(exit_site,rotate_by(spin,outside),id);
    if (on_bone && !trapped && r>0.043) {
        behind = exit_bone(exit_site,rotate_by(spin,outside),behind);
    }

    vec3 sky = normalize(frame*outside+0.26*pivot+0.15*r*(frame*(back-vec3(0,h*0.5,0))));
    vec3 glint = normalize(frame*reflected+0.28*pivot);
    vec3 back_grain = textureLod(veils,(back.xy+back.z*vec2(-0.63,0.51))*0.43-seed,lod+0.37).rgb;
    float amber = clamp(0.36+0.31*sky.y-0.17*sky.x+0.20*wall.y+0.21*back_grain.g,0.0,1.0);
    float variation = 0.71+0.35*cloud.r+0.24*back_grain.g;
    float water = min(7.5,reach)*(0.35+1.14*r)*variation;
    if (on_bone) water *= 1.32;
    vec3 absorption = beryl_dye*(0.86+0.23*seed);
    float frost = 0.0;
    if (zoned) {
        float layer = mix(level,p.y/h,0.48);
        frost = growth_zones(layer,cloud.r,seed,vec3(2.26,1.21,0.73),vec3(0.21,0.85,0.33),absorption);
    }
    vec3 trans = exp2(-absorption*water);
    float fringe = 0.5+0.5*dot(wall,vec3(-0.68,0.65,-0.24));
    float brilliance = 0.012+0.19*pow(amber,3.0)+0.091*fringe*fringe+0.027*base_light;
    vec3 room = vec3(0.81,0.93,1.0)*brilliance;
    room += (atelier(sky)*0.45+studio_sky(sky))*(0.16+0.15*turn+0.055*base_light);
    room += atelier(glint)*(0.063+0.085*turn)*(0.57+0.57*cloud.r);
    if (trapped) room *= 0.27+0.91*base_light;
    vec3 body = trans*mix(room,behind.rgb,behind.a);
    // Through the thin front wall the ray enters air, then meets the
    // *back* of the well. Resolve that opposite silhouette in the bore.
    if (shaft) {
        vec3 air = refract(d,-hit.xyz,IOR);
        float critical = smoothstep(0.759,0.84,dot(d,hit.xyz));
        if (dot(air,air)>0.01) {
            vec3 start = back-vec3(well.z,well.y,well.w);
            vec2 span = hex_segment(start,air,widths[0].xyz*(well.x+0.058),h-well.y);
            vec3 other = back+air*max(0.0,span.y);
            float down = max(0.0,h-other.y);
            vec3 scatter = textureLod(veils,(other.xy+0.51*other.z)*0.63+seed,lod+0.57).rgb;
            vec3 wall_color = exp2(-absorption*(0.39+0.31*scatter.g));
            wall_color *= (0.067+0.44*exp2(-2.2*down))*(0.64+0.73*scatter.r);
            float open = 1.0-smoothstep(0.001,0.047,down);
            body = mix(body,trans*wall_color,critical*(1.0-open));
        }
    }
    // Weak scattering in the body survives a long path and keeps blue
    // ends in deep shadow from turning black.
    body += sqrt(trans)*vec3(0.023,0.103,0.174)*(1.0-trans.r)*(0.15+0.54*fringe+0.75*turn);
    float ridge = rear_ridge(back,id);
    float highlight = 1.0-smoothstep(0.0,0.058+0.72*pixel,ridge);
    float echo = 1.0-smoothstep(0.0,0.012+pixel,abs(ridge-0.071));
    if (!buried) body += sqrt(trans)*ICE*(highlight*highlight*0.54+echo*0.079)*(0.21+0.66*fringe+0.29*back_grain.g);

    float fog = 1.0-exp2(-water*(0.004+0.043*haze+0.29*heel+snow*(0.082+0.81*haze)));
    fog = mix(fog,0.82,frost*smoothstep(0.0,0.8,water));
    float alpha = 0.83+0.15*turn+0.25*behind.a+0.21*fog;
    if (on_bone) alpha -= 0.19*(1.0-turn)*(1.0-behind.a);
    vec3 across = rotate_by(spins[id],vec3(0,0,1));
    across = normalize(vec3(across.z+0.00001,0,-across.x));
    if (hero && deposit!=0 && deposit!=5) {
        vec4 layer = inclusion(p,d,view,hit.w,h,across,seed,pixel,lod,absorption,time);
        body = mix(body,layer.rgb,layer.a);
        fog *= 1.0-0.78*layer.a;
        alpha += 0.43*layer.a;
    }
    if (liquid.a>0.0) {
        vec3 filter_color = exp2(-absorption*water*depth/max(reach,0.001));
        body = mix(body,body*lens+filter_color*(liquid.rgb+gas*(1.0-0.58*fog)),liquid.a);
        alpha = mix(alpha,0.98,liquid.a);
    }
    vec3 milk = mix(ICE,vec3(0.87,0.91,0.79),0.24*heel);
    float diffuse = clamp(0.12+0.39*base_light+0.21*cloud.g-0.18*behind.a,0.065,0.73);
    body = mix(body,milk*diffuse*mix(sqrt(trans),vec3(1),0.41),fog*0.72);
    body += ICE*cloud.b*water*0.157*(0.084+haze+0.22*wear);
    return vec4(body,alpha);
}

void fragment() {
    int id = int(round(UV.x));
    float r = UV.y;
    float seed = COLOR.r;
    float haze = COLOR.g;
    float wear = COLOR.a;
    float bevel = step(0.86,COLOR.b);
    float fracture = step(0.24,COLOR.b)*(1.0-step(0.41,COLOR.b));
    float inner = step(0.45,COLOR.b)-bevel;
    mat3 inv = transpose(frame);
    vec3 view = normalize(inv*VIEW);
    // (23.12) A flat top stands square to the axis: its pattern was laid by the last digits of the normal, and the phone's
    // coarse (16-bit) normals turned it a new way every frame. The normal comes from the vertices in the crystal's own
    // axes, the same at every turn, and a true top has its own fixed direction.
    vec3 n = normalize(grown_n);
    vec3 p = cell.xyz-n*(0.008+0.006*bevel);
    float pixel = clamp(length(fwidth(p))*0.52,0.001,0.093);
    float side = (1.0-smoothstep(0.04,0.22,abs(n.y)))*(1.0-bevel);
    vec3 u = abs(n.y)>0.99995 ? vec3(1,0,0) : normalize(vec3(n.z+0.0001,0,-n.x));
    vec3 v = cross(n,u);
    vec2 uv = vec2(dot(cell.xyz,u),dot(cell.xyz,v));
    vec2 offset = vec2(seed,haze)+vec2(n.z*0.33,n.x*0.29);
    vec3 grain = texture(veils,uv*0.37+offset).rgb;
    vec3 lines = texture(striae,uv.yx*vec2(0.117,0.29)+offset).rgb;
    vec4 pits = texture(etch,uv*mix(vec2(0.427),vec2(0.402,0.169),side)-offset);
    float crust_v = smoothstep(0.56,1.03,0.53*wear+0.62*grain.r+0.22*fracture+0.28*pits.b);
    float ridge = (0.25*lines.r+0.75*pits.a-0.502)*side;
    vec2 slope = (grain.rg-0.5)*(0.015+0.037*wear);
    slope += (pits.rg-0.502)*(0.032+0.076*wear+0.18*fracture+0.14*crust_v);
    slope.x += ridge*(0.127+0.248*wear);
    slope += vec2(uv.x,uv.y-0.5*cell.w*side)*(0.006+0.028*wear)*(seed-0.41);
    vec3 groove = vec3(0.0);
    if (fluted && side>0.5 && r>0.14) {
        groove = flutes(uv,cell.w,seed,pixel,grain);
        slope.x += groove.x;
    }
    // The impact starts near the old termination. The crack propagates
    // in shallow shell-shaped steps across the freshly exposed face.
    float scar = 0.0;
    if (fracture>0.5) {
        vec2 impact = vec2(0.39*(seed-0.44),cell.w*v.y-0.78*abs(n.y));
        vec2 q = (uv-impact)*vec2(0.91,1.08);
        float arc = length(q)+0.123*(grain.r-0.5)+0.023*(pits.r-0.5);
        float split = 28.0*arc+1.4*sin(11.9*arc+seed*3.1)+0.48*grain.g;
        float step_lip = pow(0.5+0.5*cos(split),6.0);
        float worn = smoothstep(0.18,0.64,grain.g+0.15*pits.b);
        scar = step_lip*worn*(1.0-smoothstep(0.035,0.084,pixel));
        slope += q/max(length(q),0.032)*(0.091*scar+0.093*sin(7.7*arc+seed));
        slope += (grain.rg-0.5)*0.15;
    }
    vec3 shift_n = (u*slope.x+v*slope.y)*smoothstep(0.026,0.34,dot(view,n));
    vec3 entry = normalize(n+shift_n*(0.27+0.16*wear));
    n = normalize(n+shift_n);
    vec3 d = refract(-view,entry,1.0/IOR);
    vec3 pivot = studio_normal(site-vec3(0,0.82,0));
    vec4 light = body_light(id,p,d,view,r,seed,haze,pixel,pivot,grain,wear,TIME);
    vec3 body = light.rgb;
    float alpha = light.a;
    float frost = clamp(crust_v*(0.039+0.19*pits.b)+fracture*(0.14+0.34*grain.r)+0.21*scar+0.018*inner,0.0,0.89);
    float cosine = clamp(dot(view,n),0.0,1.0);
    vec3 facing = frame*reflect(-view,n);
    float diffuse = max(0.07,0.19+0.26*grain.r+0.24*facing.y);
    body = mix(body,ICE*diffuse,frost);
    body *= 1.0-0.41*groove.y-0.067*wear*pits.b;
    alpha += 0.44*frost;
    float grazing = pow(1.0-cosine,5.0);
    vec3 direct = normalize(facing+0.42*pivot);
    vec3 spec = (atelier(direct)+0.48*studio_sky(direct))*(0.042+0.23*grazing)*(1.0-0.57*crust_v-0.19*fracture);
    spec *= mix(0.58,1.0,side);
    spec += ICE*(0.083*grazing+bevel*(0.013+0.39*max(0.0,facing.y)));
    spec += ICE*(abs(ridge)*(0.078+0.16*wear)+0.11*length(slope))*(0.27+0.67*grain.r);
    spec += ICE*groove.z*(0.071+0.18*grain.g+0.12*facing.x);
    spec += ICE*scar*(0.018+0.14*max(0.0,facing.y));
    if (irid_area>0.0) spec += rainbow(UV2,uv,cosine,grain,seed,0.55);
    // The vacant shaft has a small solid angle of sky. The back wall
    // sees less light with each descending ledge, while thin horizontal
    // shelves catch a ribbon of light through the opening.
    if (well.x>0.0 && id==0) {
        float depth = max(0.0,cell.w-cell.y);
        float sky = exp2(-3.12*depth);
        float lightwell = 0.146+0.854*sky;
        float shelf = pow(max(0.0,n.y),4.0);
        float interior = max(inner,bevel*(1.0-smoothstep(0.64,0.77,length(cell.xz))));
        vec3 blue = mix(vec3(0.18,0.64,0.88),vec3(0.74,0.96,1.0),sky);
        vec3 bounce = blue*(0.012+0.066*grain.r+0.22*shelf)*sqrt(lightwell);
        body = mix(body,blue*body*lightwell+bounce,interior);
        spec *= mix(1.0,0.072+0.69*lightwell+0.37*shelf,interior);
        alpha = mix(alpha,0.99,interior);
    }
    float shade = 1.0;
    if (bone_origin.w>0.0) {
        float rise = cell.y/max(1.0,cell.w);
        shade = 0.39+0.61*smoothstep(0.13,0.54,rise+0.08*(grain.g-0.5));
    }
    if (!free_crystal) {
        vec2 surface = textureLod(profile,0.5+site.xz/bed.xy,0.0).rg;
        float gap = site.y-dot(site.xz,bed.zw)-(max(surface.r,0.15)-0.5)/0.87;
        float contact = smoothstep(-0.032,0.79,gap/r+0.16*(grain.g-0.5));
        shade = 0.25+0.75*contact;
        vec3 root = ICE*(0.027+0.091*grain.r)+crust*(0.24+0.52*grain.g);
        body = mix(body,root,(1.0-contact)*(0.12+0.26*surface.g));
    }
    body /= 1.0+0.40*hi(body);
    ALPHA = clamp(alpha+0.46*grazing+0.47*hi(spec),0.59,0.995);
    ALBEDO = (body*shade+spec*(0.57+0.43*shade))/(0.14+0.86*ALPHA);
}

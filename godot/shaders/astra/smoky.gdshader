shader_type spatial;
// One depth-writing surface. Travel through the crystal analytically, then
// intersect the transmitted ray with the other prisms and the cleft below.
render_mode unshaded, cull_back;

uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D granite : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 profiles[160];
uniform vec4 crowns[160];
uniform vec4 strikes[160];
uniform vec4 impacts[24];
uniform bool damaged;
uniform vec4 roots[12];
uniform vec4 rotations[12];
uniform float lengths[12];
uniform int neighbors;
uniform int guest_type = 0;
uniform vec3 spar_centers[3];
uniform vec3 spar_sizes[3];
uniform vec4 spar_axes[3];
uniform float phase;
uniform float smoke_warmth;
uniform float smoke_density;
uniform bool morion;
uniform vec4 shelf;
uniform float burial;
uniform vec3 base_color;
varying vec3 site;
varying vec4 cell;
varying flat vec4 spin;
varying flat mat3 frame;

uniform float layer_y;
uniform float stem_y = -1.0;
uniform bool free_crystal = false;
uniform bool zoned = false;
#define ECLIPSE_MOTION 1.0
#include "res://shaders/astra/common/crystal.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/sprout.gdshaderinc"

#include "res://shaders/astra/common/planet.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    cell = CUSTOM0;
    site = VERTEX;
    spin = CUSTOM1;
}

// Normals to alternate m faces, 120 degrees apart. The opposing three
// correspond to the negative components. Clockwise order matches smoky_cut.
vec3 section(vec2 p) {
    return vec3(p.y,0.866025404*p.x-0.5*p.y,-0.866025404*p.x-0.5*p.y);
}

#include "res://shaders/astra/smoky_inside.gdshaderinc"

vec3 to3(vec3 w,float y) {
    return vec3(0.866025404*(w.y-w.z),y,w.x-0.5*(w.y+w.z));
}

vec3 outward(vec3 room,vec3 velocity) {
    return mix(vec3(1e4),max(vec3(0.0001),room)/max(velocity,vec3(0.0001)),step(vec3(0.0001),velocity));
}

// Positive exit from a convex intersection. The upper and lower r and z
// faces have opposite handedness. A fracture is a real additional plane.
void clip_impact(vec4 plane,vec3 p,vec3 d,inout vec3 n,inout float t) {
    float v = dot(plane.xyz,d);
    if (v>0.00001) {
        float at = (plane.w-dot(plane.xyz,p))/v;
        if (at<t) {
            n = plane.xyz;
            t = at;
        }
    }
}

vec4 traverse(vec3 p,vec3 d,float height,vec4 shape,vec4 apex,vec4 fracture,vec4 seam,int id) {
    vec3 walls = shape.xzy;
    vec3 coord = section(p.xz);
    vec3 drift = section(d.xz);
    vec3 nose = section(apex.xy);
    vec3 sides = (walls-sign(drift)*coord)/max(vec3(0.00001),abs(drift));
    vec3 a = outward(height-p.y-shape.w*(coord-nose),d.y+shape.w*drift);
    vec3 b = outward(height+apex.z-p.y+shape.w*(coord-nose),d.y-shape.w*drift);
    vec3 roof = min(a,b);
    vec3 dist = min(sides,roof);
    vec3 ny = step(roof,sides);
    vec3 nxz = mix(sign(drift),mix(vec3(-shape.w),vec3(shape.w),step(a,b)),ny);
    float base = p.y/max(0.00001,-d.y);
    if (apex.w>0.5) {
        vec3 c = outward(p.y+apex.z-shape.w*(coord+nose),-d.y+shape.w*drift);
        vec3 e = outward(p.y+shape.w*(coord+nose),-d.y-shape.w*drift);
        vec3 low = min(c,e);
        vec3 bottom = step(low,dist);
        nxz = mix(nxz,mix(vec3(-shape.w),vec3(shape.w),step(c,e)),bottom);
        ny = mix(ny,vec3(-1),bottom);
        dist = min(dist,low);
        base = 1e4;
    }
    float t = lo(dist);
    // Resolve ties at a vertex in a deterministic order.
    vec3 pick = dist.x<=t ? vec3(1,0,0) : (dist.y<=t ? vec3(0,1,0) : vec3(0,0,1));
    vec3 n = normalize(to3(nxz*pick,dot(ny,pick)));
    if (base<t && d.y<0.0) {
        n = vec3(0,-1,0);
        t = base;
    }
    float v = dot(fracture.xyz,d);
    float hit = (fracture.w-dot(fracture.xyz,p))/max(v,0.00001);
    if (v>0.00001 && hit<t) {
        n = fracture.xyz;
        t = hit;
    }
    float down = dot(seam.xyz,d);
    float cut = (seam.w-dot(seam.xyz,p))/max(down,0.00001);
    if (down>0.00001 && cut<t) {
        n = normalize(seam.xyz);
        t = cut;
    }
    if (damaged && id<12) {
        clip_impact(impacts[2*id],p,d,n,t);
        clip_impact(impacts[2*id+1],p,d,n,t);
    }
    return vec4(n,max(0.001,t));
}

// A dark gallery with pale sky and broad silk strips. Small changes of
// direction move the reflections across the cut, even on the long m faces.
vec3 gallery(vec3 r) {
    float sky = smoothstep(-0.49,0.92,r.y);
    float sash = smoothstep(0.18,0.62,abs(r.x+0.29*r.y));
    float high = panel(r,vec3(-0.47,0.73,-0.49),vec3(-0.723,0,0.691),vec2(0.41,0.34),0.11);
    float side = panel(r,vec3(0.91,0.18,-0.37),vec3(-0.376,0,-0.927),vec2(0.21,0.69),0.085);
    float low = panel(r,vec3(-0.89,-0.12,0.44),vec3(0.44,0,0.897),vec2(0.14,0.49),0.08);
    float sill = 1.0-smoothstep(0.036,0.124,abs(r.y+0.18*r.x+0.11));
    return vec3(0.028,0.037,0.063)*(0.49+1.91*sky)
        + vec3(0.39,0.484,0.617)*(0.092+sky*sky)*(0.14+0.86*sash)
        + vec3(1.0,0.85,0.65)*(1.18*high+0.81*low)
        + vec3(0.80,0.91,1.0)*(side+0.29*sill*sash);
}

vec3 reflectors(vec3 r) {
    float left = panel(r,vec3(-0.726,0.407,0.554),vec3(0.607,0,0.796),vec2(0.073,0.315),0.053);
    float right = panel(r,vec3(0.924,0.225,0.309),vec3(0.317,0,-0.949),vec2(0.051,0.47),0.036);
    float top = panel(r,vec3(-0.145,0.972,-0.184),vec3(0.989,0.148,0),vec2(0.46,0.071),0.036);
    float rim = smoothstep(0.68,0.96,-r.z+0.28*r.y);
    float skylight = panel(r,vec3(0.613,0.71,-0.342),vec3(-0.486,0,-0.874),vec2(0.165,0.26),0.093);
    // Soft diffusion from the ends, with the brighter strip off-centre.
    left *= 0.22+0.94*smoothstep(0.02,0.88,r.y);
    right *= 0.26+0.88*smoothstep(-0.15,0.62,0.56-r.y);
    float window = 1.0-smoothstep(0.013,0.071,abs(r.x-0.18*r.z+0.188));
    top *= 0.15+0.29*smoothstep(-0.46,0.19,r.x)+0.87*window;
    float slash = panel(r,vec3(-0.913,0.24,-0.331),vec3(-0.34,0,0.94),vec2(0.026,0.62),0.081);
    float velvet = smoothstep(0.05,0.86,r.y)*smoothstep(-0.87,0.08,-r.z);
    return vec3(1,0.929,0.834)*(left*8.15+0.148*rim)
          +vec3(0.59,0.789,1.0)*(right*8.7+top*5.82+skylight*2.36+0.36*velvet+0.023)
          +vec3(0.74,0.89,1.0)*slash*3.1;
}

// Re-enter the actual seeded layout, including the faceted outlines of
// neighbours. The remote terminations are simplified to concentric roofs.
vec4 beyond(vec3 origin,vec3 d,int owner,vec3 smoke) {
    float nearest = 10.0;
    vec4 result = vec4(0);
    float slope = d.y-dot(shelf.zw,d.xz);
    float floor_t = (dot(shelf.zw,origin.xz)-origin.y)/min(-0.0001,slope);
    vec3 ground = origin+d*clamp(floor_t,0.0,6.0);
    vec2 g = ground.xz/shelf.xy;
    if (!free_crystal && slope<0.0 && dot(g,g)<1.07) {
        nearest = max(0.0,floor_t);
        vec3 rock = textureLod(stone,ground.xz*vec2(0.48,0.51)+vec2(phase,-0.32*phase),1.6).rgb;
        vec3 grit = textureLod(granite,vec2(ground.x+0.48*ground.z,-0.15*ground.x-0.88*ground.z)*0.68+phase*0.68,1.6).rgb;
        float margin = 1.0-smoothstep(0.58,1.07,dot(g,g)+0.17*(rock.r-0.4));
        float contact = mix(0.36,1.0,smoothstep(0.0,0.39,floor_t));
        result = vec4(base_color*(0.24+1.64*rock)*(0.48+1.53*grit)*contact,0.79*margin);
    }
    for (int i=0;i<12;i++) {
        if (i>=neighbors) break;
        if (i==owner) continue;
        vec4 b = roots[i];
        vec4 q = rotations[i];
        vec3 p = rotate_by(vec4(-q.xyz,q.w),origin-b.xyz)/b.w;
        vec3 v = rotate_by(vec4(-q.xyz,q.w),d);
        vec3 x = section(p.xz);
        vec3 dx = section(v.xz);
        vec3 size = profiles[i].xzy;
        vec3 t0 = (-size-x)*reciprocal(dx);
        vec3 t1 = (size-x)*reciprocal(dx);
        float start = max(0.0,hi(min(t0,t1)));
        float end = lo(max(t0,t1));
        if (end<=start || start*b.w>=nearest) continue;
        vec3 point = p+v*start;
        if (damaged) {
            vec4 cut_a = impacts[2*i];
            vec4 cut_b = impacts[2*i+1];
            if (dot(cut_a.xyz,point)>cut_a.w || dot(cut_b.xyz,point)>cut_b.w) continue;
        }
        float z = lengths[i]-point.y;
        float edge = hi(abs(section(point.xz)));
        if (z<0.98*edge || point.y<0.0 || (crowns[i].w>0.5 && point.y<0.98*edge)) continue;
        nearest = start*b.w;
        float line = 1.0-smoothstep(0.012,0.105,abs(z-1.11*edge));
        float vertical = 1.0-smoothstep(0.04,0.34,min(end-start,1.0));
        vec3 m = section(point.xz)/size;
        float facet = step(0.99,abs(m.y))*0.15+step(0.99,abs(m.z))*0.39;
        float shade = 0.13+0.57*facet+0.56*vertical+0.63*line;
        vec3 mineral = mix(vec3(0.206,0.225,0.252),smoke,0.68)*shade;
        result = vec4(mineral,0.9);
    }
    // At a turn the companion also passes behind the glass. Clip against
    // its actual placement, with a soft boundary for the individual leaves.
    if (guest_type!=0 && (origin.y<0.72 || d.y<0.0)) {
        for (int j=0;j<3;j++) {
            vec4 q = spar_axes[j];
            vec4 inv = vec4(-q.xyz,q.w);
            vec3 p = rotate_by(inv,origin-spar_centers[j]);
            vec3 v = rotate_by(inv,d);
            vec3 s = spar_sizes[j];
            vec3 a = (-s-p)*reciprocal(v);
            vec3 b = (s-p)*reciprocal(v);
            float t = max(0.0,hi(min(a,b)));
            float far = lo(max(a,b));
            if (t>=min(nearest,far)) continue;
            nearest = t;
            vec3 pane = (p+t*v)/s;
            vec2 uv = vec2(pane.x+0.56*pane.z,pane.y-0.18*pane.z);
            vec3 grain = textureLod(stone,uv*vec2(0.16,0.28)+phase,2.4).rgb;
            vec3 pigment = guest_type==1 ? vec3(0.032,0.257,0.229) : vec3(0.424,0.393,0.379);
            float cleavage = smoothstep(0.94,1.0,abs(pane.z))+0.55*smoothstep(0.91,1.0,pane.y);
            float gloss = (0.51+0.62*grain.g+0.27*cleavage)*(0.65+0.36*pane.y);
            result = vec4(pigment*gloss,0.83*smoothstep(0.0,0.048,far-t));
        }
    }
    return result;
}

float edge_distance(vec3 p,float h,vec4 shape,vec4 apex) {
    vec3 gap = max(vec3(0),shape.xzy-abs(section(p.xz)));
    vec3 x = section(p.xz-apex.xy);
    float y = h-p.y;
    if (apex.w>0.5 && p.y<0.5*h) {
        x = -section(p.xz+apex.xy);
        y = p.y;
    }
    float top = abs(y-max(hi(x)*shape.w,hi(-x)*shape.w-apex.z));
    float other = max(min(gap.x,gap.y),min(gap.z,max(gap.x,gap.y)));
    return min(other,max(lo(gap),top*0.684));
}

void fragment() {
    if (grow_on>0.5 && grow_h < -999.0) discard;
    int id = int(floor(UV.x*0.5+0.0625));
    float bevel = mod(round(UV.x),2.0);
    float radius = UV.y;
    float h = cell.w;
    float seed = COLOR.r;
    float wear = COLOR.g;
    float broken = COLOR.b;
    float young = COLOR.a;
    float minor = 1.0-smoothstep(0.085,0.253,radius);
    vec4 shape = profiles[id];
    vec4 peak = crowns[id];
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 eye = normalize(transpose(frame)*-VIEW);
    vec3 face = cell.xyz;
    vec2 along = normalize(vec2(n.z+0.0001,-n.x));
    float side = 1.0-smoothstep(0.04,0.37,abs(n.y));
    float across = dot(face.xz,along);
    vec2 st = mix(face.xz,vec2(across,face.y),side);
    // Adjacent faces advance at different rates. Keep the striae transverse
    // but give each face its own spacing, interruptions and etched patches.
    float facet = fract(seed*13.7+dot(n,vec3(2.15,3.8,1.71)));
    vec4 striae = texture(fields,st*vec2(0.46,0.21+0.16*facet)+vec2(seed+facet,phase+0.63*seed));
    float frost = young*smoothstep(0.42,0.89,wear*0.74+0.41*facet+0.16*broken)
            *smoothstep(0.33,0.76,striae.r+0.28*striae.g+0.24*broken);
    float steps = (striae.b-0.48)*side;
    // The alpha channel contains triangular pits that read as outlines at card zoom.
    float etched = 0.065*striae.g*wear*(0.71-0.55*side+1.25*frost);
    float scars = broken*(striae.r-0.5+striae.g*0.53);
    vec2 warp = vec2(0.027*across+0.021*(striae.r-0.5),steps*0.164+0.012*(face.y-0.52*h));
    warp *= wear+0.17;
    warp += frost*vec2(0.17*(striae.g-0.23),0.28*steps+0.085*(striae.r-0.5));
    warp += vec2(0.086,-0.128)*etched+vec2(-0.183,0.21)*scars;
    vec3 normal = normalize(n+vec3(warp.x*along.x,warp.y,warp.x*along.y));
    vec3 ray = refract(eye,normal,0.648);
    vec3 start = face-0.011*n;
    bool stem = id==1 && stem_y>0.0;
    bool living = (id==0 || stem) && anomaly>=0.0;
    vec3 core = start-vec3(0,stem ? stem_y : layer_y,0);
    vec4 drop = vec4(0.0);
    float gain = 1.0;
    float front_depth = 0.0;
    float gas_light = 0.0;
    if (id==0 && cavity.w>0.0) {
        drop = fluid(core,-eye,seed,mix(vec3(0.74,0.79,0.89),vec3(1.0,0.66,0.37),smoke_warmth),
                     ray,gain,front_depth,gas_light);
    }
    vec3 basal = rotate_by(vec4(-spin.xyz,spin.w),vec3(shelf.z,-1.0,shelf.w));
    float elevation = site.y-dot(site.xz,shelf.zw);
    vec4 seam = free_crystal ? vec4(0,0,0,100) : vec4(basal,dot(basal,face)+(burial+elevation)/radius);
    vec4 hit = traverse(start,ray,h,shape,peak,strikes[id],seam,id);
    vec3 far_point = start+ray*hit.w;
    // A second, differently weathered facet contributes to the split and
    // slight warping of a rear image. Travel still ends at its growth plane.
    vec2 away = normalize(vec2(hit.z+0.0001,-hit.x));
    vec2 rear_uv = vec2(dot(far_point.xz,away),far_point.y);
    vec4 aged = texture(fields,mix(rear_uv,far_point.xz,abs(hit.y))*vec2(0.432,0.271)-seed);
    vec2 relief = (vec2(aged.r,aged.b)-vec2(0.5,0.45))*vec2(0.064,0.092)*(wear+0.07);
    vec3 rear = normalize(hit.xyz+vec3(relief.x*away.x,relief.y,relief.x*away.y));
    vec3 bounce = reflect(ray,rear);
    float incidence = dot(ray,rear);
    float internal = 1.0-smoothstep(0.738,0.798,incidence);
    vec4 next = traverse(far_point-0.002*hit.xyz,bounce,h,shape,peak,strikes[id],seam,id);
    vec3 last = far_point+bounce*next.w;
    vec3 escaped = refract(ray,-rear,1.543);
    vec3 again = refract(bounce,-next.xyz,1.543);
    vec3 echo = reflect(bounce,next.xyz);
    // At the critical angle the emerging ray grazes the far facet. Continue
    // from that tangent across the narrow rough transition into reflection.
    if (dot(again,again)<0.2) {
        float c = dot(bounce,next.xyz);
        vec3 tangent = normalize(bounce-c*next.xyz);
        again = mix(echo,tangent,smoothstep(0.713,0.762,c));
    }
    if (dot(escaped,escaped)<0.2) escaped = normalize(ray-incidence*rear);
    vec3 travel = normalize(mix(escaped,again,internal)+0.0001*ray);
    vec3 exit_point = mix(far_point,last,internal);
    float length_in = min(7.5,hit.w+internal*next.w);
    vec3 mid = start+0.48*ray*hit.w;
    vec2 uv0 = vec2(mid.x+0.44*mid.z,mid.y-0.32*mid.z)*vec2(0.276,0.19)+seed;
    vec2 uv1 = vec2(far_point.z-0.71*far_point.x,far_point.y+0.45*far_point.z)*0.164-seed;
    vec4 cloud = texture(fields,uv0);
    vec4 plume = texture(fields,uv1);
    vec3 tail = start+ray*(0.241*hit.w);
    vec4 curl = texture(fields,vec2(tail.x-0.39*tail.z,tail.y+0.51*tail.z)*vec2(0.216,0.092)
            +vec2(0.095*plume.r,-0.048*cloud.r)+vec2(0.76*seed,phase));
    float fume = 0.41*cloud.r+0.27*plume.r+0.32*curl.r;
    float flow = smoothstep(0.42,0.86,curl.r+0.41*(cloud.r-0.47));
    float level = clamp((mid.y+0.42*hi(abs(section(mid.xz)))+0.33*(fume-0.5))/h,0.0,1.0);
    if (peak.w>0.5) level = 0.46+0.54*abs(level*2.0-1.0);
    float band = smoothstep(0.46+0.15*seed,0.83+0.06*seed,level+0.102*(fume-0.5));
    float warmth = clamp(smoothstep(0.11,0.94,smoke_warmth)+0.21*(seed-0.5)+0.34*(cloud.r-0.5),0.0,1.0);
    vec3 dye = mix(vec3(0.769,0.852,0.861),vec3(0.457,0.777,1.164),warmth);
    float depth = smoke_density*(0.47+1.83*radius)*(0.763+0.459*seed)*(0.368+1.14*fume+0.32*flow*wear);
    float growth_stage = level+0.093*(plume.r-0.49)+0.048*mid.x+0.23*(seed-0.5);
    float zone = smoothstep(0.45,0.49,growth_stage)-smoothstep(0.50,0.585,growth_stage);
    depth *= 0.379+0.482*smoothstep(0.11,0.64,level)+1.051*band+0.34*zone*wear;
    // A broken curtain of denser colour, following the original growth
    // front through the middle of the prism. It attenuates the entire ray.
    float curtain = smoothstep(0.44,0.79,plume.r+0.37*(curl.r-0.50));
    float middle = smoothstep(0.14,0.45,level)*(1.0-smoothstep(0.61,0.93,level));
    depth *= 1.0+0.34*middle*(curtain-0.15)*(0.41+wear)*(1.0-minor);
    // Irregular colour fronts within the small prisms, sampled along the
    // refracted chord. Clear pockets can pass through a dark termination.
    float stain = smoothstep(0.29,0.74,cloud.r+0.47*(curl.r-0.5)+0.21*mid.x);
    float tint = 0.52+0.81*fract(seed*7.13)+0.88*(stain-0.42)+0.58*middle*curtain;
    depth *= mix(1.0,clamp(tint,0.29,1.97),young);
    if (morion) depth *= mix(1.36,2.17,smoothstep(0.145,0.76,level));
    depth *= 1.0-0.206*minor;
    vec3 absorption = dye*depth;
    float milk_band = 0.0;
    if (zoned) {
        float z = peak.w>0.5 ? abs(2.0*mid.y/h-1.0) : mid.y/h;
        milk_band = growth_zones(z,fume,seed,vec3(1.05,1.98,2.65),vec3(0.38,0.65,0.91),absorption);
    }
    float hue = 0.0;
    if (living) {
        absorption = 0.693147*eclipse_density(-eye,ray,absorption*1.442695,hue);
    }
    vec3 trans = exp(-absorption*length_in);
    vec3 first = frame*hit.xyz;
    vec3 turn = frame*bounce;
    vec3 after = frame*travel;
    vec3 lamp = gallery(after);
    vec3 smoke = mix(vec3(0.176,0.161,0.162),vec3(0.367,0.178,0.077),warmth);
    float obstruction = 0.0;
    if (radius>0.086) {
        vec3 remote = site+rotate_by(spin,exit_point-face)*radius;
        vec4 scene = beyond(remote,rotate_by(spin,travel),id,smoke);
        lamp = mix(lamp,scene.rgb,scene.a);
        obstruction = scene.a;
    }
    float window = clamp(0.53+0.39*turn.y-0.34*first.x+0.22*first.y,0.02,1.0);
    vec3 glint = gallery(turn);
    float rim = edge_distance(far_point,h,shape,peak);
    float rim2 = edge_distance(last,h,shape,peak);
    float strand = pow(1.0-smoothstep(0.002,0.085,rim),2.0);
    float lace = 1.0-smoothstep(0.007,0.109,rim2);
    lamp += (0.04+0.46*internal)*glint*(0.13+0.87*window);
    vec3 silk = mix(vec3(0.623,0.791,1.027),vec3(1.07,0.877,0.632),warmth);
    float clear_edge = (0.32+0.78*smoothstep(0.21,0.65,aged.r+0.16*aged.g))*(1.0-0.39*young);
    lamp += silk*(strand+0.61*lace*internal)*(0.063+0.69*window)*(0.53+0.99*aged.r)*clear_edge;
    lamp += vec3(0.87,0.846,0.824)*(0.042+0.294*window*window)*(1.0-0.76*obstruction);
    lamp += vec3(0.74,0.817,0.987)*minor*(0.029+0.136*turn.y*turn.y);
    vec3 body = trans*lamp + (1.0-trans)*smoke*(0.138+0.22*window)*exp(-depth*1.18);
    float cusp = exp(-rim*26.0)*(0.13+0.96*glint.r)*(0.33+0.86*aged.r);
    vec3 fire = mix(vec3(0.47,0.585,0.803),vec3(0.673,0.362,0.099),0.81*warmth+0.14*flow);
    body += fire*cusp*clear_edge*exp(-absorption*hit.w*0.68);
    vec3 luster = mix(vec3(0.321,0.358,0.443),vec3(0.546,0.359,0.16),warmth);
    body += luster*flow*(0.051+0.16*curl.g)*wear*exp(-0.49*depth*hit.w);
    // Glacial milk at the foot and isolated healed wisps on the optical chord.
    float milk = (1.0-smoothstep(0.0,0.405,level))*(0.32+0.93*fume);
    float veil = smoothstep(0.29,0.87,plume.g)*0.63+0.31*cloud.g;
    body += mix(vec3(0.63,0.66,0.745),vec3(0.89,0.736,0.542),warmth)*(
            0.146*milk+(0.131*wear+0.03)*veil)*(0.24+0.76*window)*exp(-0.54*depth*hit.w);
    if (zoned) body += milk_band*vec3(0.26,0.183,0.107)*(0.48+veil)*exp(-0.49*depth*hit.w);
    float pixel = clamp(length(fwidth(cell.xyz))*0.54,0.002,0.096);
    if (radius>0.078) body = inside_quartz(body,start,ray,hit.w,h,id,absorption,seed,wear,pixel);
    // The common layers use base-two extinction. In smoky quartz the
    // chord and its absorption coefficient are both in prism radii.
    vec3 attenuation = absorption*1.442695;
    if (living) {
        body = eclipse(body,core,ray,hit.w,1.0,attenuation*hit.w,silk,0.15*veil,hue,seed);
    }
    if (drop.a>0.0) {
        vec3 wet = (drop.rgb+gas_light*(1.0-0.26*veil))*exp(-absorption*front_depth);
        body = mix(body,body*gain+wet,drop.a);
    }
    float height = clamp(face.y/h,0.0,1.0);
    // Same folded ledge as Layout.top, including small second-generation feet.
    float lift = elevation-0.038*sin(4.1*site.x+phase+1.6*site.z)
                    -0.026*sin(7.7*site.z-2.1*site.x+phase*2.7);
    if (limonite) {
        float penetration = min(hit.w*0.5,0.09+0.12*broken);
        vec3 step_in = rotate_by(spin,ray)*penetration*radius;
        float rise = lift+step_in.y-dot(step_in.xz,shelf.zw);
        stain_crystal(site+step_in,rise,radius,broken,bevel,(frame*n).y,silk,
                      attenuation,penetration,veil,body);
    }
    float touch = smoothstep(-0.028,0.086+radius*0.68,lift);
    float ao = free_crystal ? 1.0 : mix(0.056,1.0,touch);
    float grazing = 1.0-clamp(dot(normal,-eye),0.0,1.0);
    float fresnel = 0.043+0.68*pow(grazing,4.7);
    vec3 reflected = frame*reflect(eye,normal);
    vec3 shift = frame*face*radius;
    vec3 r = normalize(reflected+shift*0.59);
    vec3 spec = reflectors(r)*fresnel*(0.73+0.47*striae.r);
    // Retain narrow edge lights while easing the widest panel reflections
    // on weathered prism faces. Growth steps interrupt their trailing edge.
    float diffusion = side*(1.0-bevel)*smoothstep(0.07,0.45,hi(spec));
    spec *= 1.0-diffusion*(0.075+wear*(0.093+0.16*striae.g+0.11*abs(steps)));
    spec += vec3(0.648,0.764,0.929)*(0.093*pow(grazing,4.0)+bevel*(0.005+0.132*max(0.0,r.y)));
    spec += vec3(0.86,0.91,1.0)*(abs(steps)*0.128+0.122*etched)*wear*(0.39+0.61*height);
    spec += vec3(0.625,0.63,0.69)*broken*(0.039+0.247*striae.g+0.126*striae.r);
    float edge_light = smoothstep(0.22,0.66,striae.r+0.27*striae.g);
    spec *= mix(1.0,0.32+0.76*edge_light,bevel);
    spec *= 1.0-0.74*frost;
    vec3 scatter = vec3(0.61,0.623,0.657)*(0.24+0.16*(frame*n).y+0.26*striae.g+0.23*etched);
    body = mix(body,scatter,0.66*frost);
    if (irid_area>0.0) {
        float sheen = 0.45+0.29*smoothstep(0.02,0.36,hi(body));
        spec += rainbow(UV2,st,1.0-grazing,striae.rgb,seed,sheen);
    }
    if (planet_id>0 && id==planet_host) {
        planet_trace(body,site,rotate_by(spin,ray),rotate_by(spin,eye),hit.w*radius,attenuation*hit.w);
    }
    ALBEDO = max(vec3(0.001),body*ao*(1.0-fresnel)+spec*(0.34+0.66*ao));
    if (grow_on>0.5) {
        float edge = 1.0-smoothstep(0.01,0.12,edge_distance(face,h,shape,peak));
        ALBEDO += sprout_light(site,edge+bevel,VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
    }
}

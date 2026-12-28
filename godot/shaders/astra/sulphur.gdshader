shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform float iris_radius;
uniform sampler2D iris_cloud : repeat_enable, filter_linear_mipmap;
uniform sampler2D iris_detail : repeat_enable, filter_linear_mipmap;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform vec4 habit[48];
uniform vec4 trims[48];
uniform vec4 inclusions[48];
uniform vec3 scars[144];
uniform vec4 centers[48];
uniform vec4 axes[48];
uniform vec4 neighbours[48];
uniform vec4 path_frame[48];
uniform float cycle;
uniform bool free_growth;
uniform bool suspended;
uniform vec4 aperture;
uniform vec4 terrace_widths;
uniform vec4 terrace_floors;
uniform vec2 pit_drift;
uniform sampler2D melt : repeat_disable, filter_linear;
uniform vec4 melt_grid;

varying vec3 site;
varying vec3 cell;
varying flat vec4 spin;
varying flat mat3 frame;
varying float contact;
varying flat vec4 coil_path;
varying flat float coil_front;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/sulphur_wall.gdshaderinc"
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/iris_veil.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/sulphur_ray.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    int owner = int(round(UV.x));
    site = VERTEX;
    if (suspended && owner<9) {
        // Keep each fragment rigid. Rotate its optical axes with its
        // facets, and delay the eight small oscillations down the plume.
        float k = float(owner);
        float phase = TIME*(owner==0 ? 0.94 : 1.17+0.054*k)+cycle+1.79*k;
        float amplitude = owner==0 ? 0.034 : 0.116;
        float angle = amplitude*sin(phase+0.56);
        float c = cos(angle);
        float s = sin(angle);
        mat3 turn = mat3(vec3(c,s,0),vec3(-s,c,0),vec3(0,0,1));
        vec3 center = centers[owner].xyz;
        vec3 sway = vec3(0.018*cos(phase*0.81),0.029*sin(phase),0.017*cos(phase+0.18));
        VERTEX = center+turn*(site-center)+sway;
        NORMAL = turn*NORMAL;
        m = m*turn;
    }
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    cell = CUSTOM0.xyz;
    spin = CUSTOM1;
    coil_path = path_frame[owner];
    coil_front = 0.502-0.437*cos(0.6283185*TIME+cycle);
    contact = 1.0;
    for (int k=0; k<4; ++k) {
        int j = int(neighbours[owner][k]);
        if (j<0) break;
        vec4 peer = centers[j];
        vec3 q = abs(rotate_by(axes[j],site-peer.xyz))/peer.w;
        float shell = max(dot(q,habit[j].xyz),max(hi(q*trims[j].xyz),q.x+q.z*habit[j].w));
        contact = min(contact,0.32+0.68*smoothstep(0.83,1.36,shell));
    }
}

// Intersect the actual rasterised upper or lower break. The initial
// plane follows the local dip. Refine twice from measured elevations.
uniform bool on_bone = false;
float rock_depth(vec3 p, vec3 d, float limit) {
    if (on_bone) return 9.0;
    if (free_growth) return 9.0;
    float fall = dot(d.xz,tilt)-d.y;
    float altitude = p.y-dot(p.xz,tilt);
    vec2 bounds = column(p.xz);
    if (p.y<=bounds.x && p.y>=bounds.y) return 0.0001;
    float sign_y = fall<0.0 ? -1.0 : 1.0;
    float inv_y = sign_y/max(abs(fall),0.075);
    float t = clamp((altitude+(fall<0.0 ? 0.51 : 0.0))*inv_y,0.0,limit);
    for (int j=0; j<2; ++j) {
        vec3 q = p+t*d;
        vec2 levels = column(q.xz);
        float target = fall<0.0 ? levels.g : levels.r;
        if (levels.r<levels.g) return 9.0;
        float next = t+(q.y-target)*inv_y;
        if (next<0.0 || next>limit) return 9.0;
        t = next;
    }
    return t;
}

vec3 floor_light(vec3 p) {
    vec3 grain = textureLod(rock,p.xz*0.51-offset_uv,1.47).rgb;
    float level = max(0.03,grain.g*1.97-0.36);
    vec4 cover = textureLod(bed,p.xz/map_width+0.5,0.0);
    vec3 soil = fresh*level*vec3(0.88,0.75,0.54)+vec3(0.023,0.012,0.001);
    soil = mix(soil,vec3(0.16,0.245,0.31),max(0.0,-cover.a));
    return mix(soil,vec3(0.81,0.65,0.023),max(0.0,cover.a))*cover.b;
}

// A ray leaving a clear face can see through to the underlying stone
// and to tilted neighbours. Trace their primary dipyramids and flat
// terminations. Their secondary facets are below this angular resolution.
vec3 through_cluster(vec3 p, vec3 d, int owner, float stop, vec3 background) {
    vec3 out_light = background;
    float best = stop;
    for (int k=0; k<4; k++) {
        int j = int(neighbours[owner][k]);
        if (j<0) break;
        vec4 c = centers[j];
        vec3 delta = p-c.xyz;
        float depth = clamp(-dot(d,delta),0.0,best);
        vec3 miss = delta+d*depth;
        if (dot(miss,miss)>3.6*c.w*c.w) continue;
        vec3 q = rotate_by(axes[j],delta)/c.w;
        vec3 v = rotate_by(axes[j],d);
        vec3 h = habit[j].xyz;
        vec2 interval = fossil(q*h,v*h,1.0,best/c.w);
        vec3 inv = reciprocal(v);
        vec3 m = -q*inv;
        vec3 box = abs(inv)/trims[j].xyz;
        float a = max(interval.x,hi(m-box));
        float b = min(interval.y,lo(m+box));
        if (b<=a) continue;
        vec3 at = q+a*v;
        vec3 n = normalize(sign(at)*h);
        vec3 world_n = rotate_by(vec4(-axes[j].xyz,axes[j].w),n);
        float light = max(0.0,dot(studio_normal(world_n),vec3(-0.49,0.84,0.23)));
        float hue = inclusions[j].x;
        vec3 gold = vec3(1.0,0.81-0.47*hue,0.035);
        float brightness = (0.14+0.86*light)*(0.72+0.28*smoothstep(-0.04,0.46,p.y+a*c.w));
        float amount = smoothstep(0.0,0.09,b-a);
        out_light = mix(background,brightness*gold,amount);
        best = a*c.w;
    }
    return out_light;
}

vec3 outside(vec3 p, vec3 dir, vec3 exit_normal, int owner) {
    vec3 d = rotate_by(spin,dir);
    float bed_t = rock_depth(p,d,3.2);
    vec3 ray = frame*dir;
    vec3 v = normalize(ray + 0.28*studio_normal(p));
    float up = 0.5+0.5*ray.y;
    float light = max(0.0,(frame*exit_normal).y);
    float wall = smoothstep(0.44,0.97,-v.z);
    vec3 sky = mix(vec3(0.05,0.033,0.022),vec3(0.93,1.03,1.13),up*up);
    sky = mix(sky,vec3(0.095,0.073,0.055),wall);
    vec3 back = sky+reflection(v)*(0.24+0.54*light)+vec3(0.12,0.12,0.06)*light;
    if (bed_t<4.0) back = floor_light(p+bed_t*d);
    if (centers[owner].w>0.145 && bed_t>0.0002) back = through_cluster(p,d,owner,bed_t,back);
    return back;
}

// Propagate a ray segment towards the observer. Optical density from
// the outer solution and the old growth add even across a reflection.
vec3 infuse(vec3 p, vec3 d, float span, vec4 h, vec4 trait, float lod, float phase,
           vec3 far_light, float illumination, float radius) {
    if (span<=0.00015) return far_light;
    vec3 mid = p+d*span*0.5;
    vec2 shift = vec2(phase,trait.z);
    // A clear chord has no noise painted across it. Turbidity is
    // restricted to late pockets, strongly dependent on the find.
    float syrup = trait.x;
    float fog = 0.0;
    float cloud = 0.5;
    if (trait.y>0.042 || coil_path.w>0.0) {
        vec2 sample_uv = (mid.xy+mid.z*vec2(0.46,-0.43))*0.22+shift;
        cloud = textureLod(fields,sample_uv,lod+1.23).b;
        fog = trait.y*smoothstep(0.26,0.87,cloud+0.12*mid.y);
    }
    vec2 core = vec2(0.0);
    if (coil_path.w>0.0 || radius>0.18) {
        core = fossil((p-vec3(0.02,0.09,0.03))*h.xyz,d*h.xyz,0.57+0.08*trait.z,span);
    }
    float inside = chord_length(core);
    float length_mm = (span+0.41*inside)*(0.42+0.79*sqrt(radius));
    vec3 density = vec3(0.176,0.227,4.76)+vec3(0.096,1.14,1.23)*syrup;
    if (trait.w<0.0) density.z *= 0.73;
    vec3 drop = exp(-density*length_mm);
    float top = smoothstep(-0.88,0.82,(frame*mid).y);
    vec3 sun = mix(vec3(0.94,0.52,0.003),vec3(1.37,1.31,0.012),top);
    sun.g *= 1.0-syrup*0.43;
    sun *= illumination;
    float scatter = 1.0-exp(-(0.096+1.42*fog)*span-0.085*inside);
    vec3 body = mix(far_light*drop,sun*sqrt(drop),scatter);
    if (trait.w!=0.0) {
        body = deposit(p,d,h.xyz,span,lod,trait,density,shift,body,illumination);
    }
    if (coil_path.w>0.0 && inside>0.0) {
        // The liquid coil_front moves through an unbroken *solid* whorl.
        // Integrate only the old core, with absorption through the
        // overlying glass. The external reflection remains colourless.
        vec3 sample_at = p+d*(core.x+core.y)*0.5;
        float distance_along = dot(coil_path.xyz,sample_at)+coil_path.w;
        float delta = abs(coil_front-distance_along);
        float heat = 1.0-smoothstep(0.013,0.171,delta);
        float molten = heat*(1.0-exp(-3.3*inside));
        vec3 light = vec3(1.23,0.31,0.022)*heat;
        light *= exp(-density*core.x)*(0.51+0.74*cloud);
        vec3 warmth = body*vec3(1.04,0.34,0.07)+light;
        body = mix(body,warmth,molten);
    }
    if (coil_path.w<0.0) {
        // A bruised volume between two brittle poles. Clip two incipient
        // cleavages to the stressed part of this refracted segment.
        vec3 rel = p-coil_path.xyz;
        float nearest = -dot(rel,d);
        vec3 off = rel+nearest*d;
        float half_span = sqrt(max(0.0,0.31-dot(off,off)));
        vec2 zone = clamp(vec2(nearest-half_span,nearest+half_span),vec2(0),vec2(span));
        float crushed = chord_length(zone);
        if (crushed>0.0) {
            vec3 q = rel+d*clamp(nearest,0.0,span);
            float stress = 1.0-smoothstep(0.04,0.53,length(q));
            vec3 tilt_a = vec3(0.51-0.7*trait.z,1,-0.41);
            vec3 tilt_b = vec3(-0.49,1,0.27+0.28*phase);
            vec3 cut = rel+d*zone.x;
            vec2 a = feather(cut,d,normalize(tilt_a),-0.21,crushed,2.4,shift,lod);
            vec2 b = feather(cut,d,normalize(tilt_b),-0.33,crushed,2.7,shift.yx,lod);
            vec4 patch = textureLod(fields,(q.xy+q.z*vec2(0.38,0.71))*0.84+shift,lod);
            vec3 absorb = exp(-vec3(2.46,9.12,19.7)*crushed*stress*(0.52+patch.b));
            body = body*absorb+vec3(0.83,0.267,0.003)*(1.0-absorb)*stress;
            vec3 powder = a.x*exp(-density*a.y)+b.x*exp(-density*b.y);
            body += vec3(1.14,0.92,0.41)*powder*exp(-density*zone.x);
        }
    }
    if (radius>0.13 && (trait.y>0.028 || trait.z>0.28)) {
        vec2 dust = feather(p,d,normalize(vec3(0.32,0.38,1.0)),trait.z*0.29-0.21,span,1.0,shift,lod);
        vec3 particles = dust.x*exp(-density*dust.y);
        if (trait.y>0.18) {
            vec2 trail = feather(p,d,normalize(vec3(-0.55,0.92,-0.62)),phase-0.49,span,1.45,shift.yx,lod+0.16);
            particles += trail.x*exp(-density*trail.y);
        }
        body += vec3(1.12,0.95,0.41)*particles*(0.113+trait.y)*illumination;
    }
    return body;
}

void fragment() {
    mat3 inv = transpose(frame);
    vec3 eye = normalize(inv*VIEW);
    vec3 face = normalize(inv*NORMAL);
    int id = int(round(UV.x));
    vec4 h = habit[id];
    vec4 s = trims[id];
    mat3 chips = mat3(scars[id*3],scars[id*3+1],scars[id*3+2]);
    vec4 trait = inclusions[id];
    float wear = COLOR.g;
    float ridge = smoothstep(0.72,0.9,COLOR.b);
    float scar = 1.0-smoothstep(0.03,0.27,abs(COLOR.b-0.51));
    vec3 u = normalize(cross(face,abs(face.y)<0.975 ? vec3(0,1,0) : vec3(1,0,0)));
    vec3 w = cross(face,u);
    vec2 uv = vec2(dot(cell,u),dot(cell,w));
    vec2 shift = COLOR.ar;
    vec4 marks = texture(fields,uv*vec2(0.44,0.36)+shift);
    vec4 pits = texture(fields,uv*vec2(0.23,0.16)-shift.yx);
    float rough = clamp(0.68*wear+0.49*scar+0.21*pits.a,0.0,1.0);
    vec2 bend = (marks.rg-0.5)*(0.027+0.14*rough*rough) + (pits.rg-0.5)*(0.013+0.064*rough);
    bend += uv*(0.48-COLOR.r)*(0.019+wear*0.078);
    vec3 normal = normalize(face + (u*bend.x+w*bend.y)*smoothstep(0.02,0.28,dot(face,eye)));
    float pixel = max(length(dFdx(cell)),length(dFdy(cell)));
    float lod = clamp(log2(max(0.001,pixel)*205.0),0.0,6.0);
    vec3 ray = refract(-eye,normal,0.548);
    bool hollow = id==0 && aperture.z>0.0;
    vec3 start = hollow ? cell-0.002*face : cell*0.992;
    vec4 end = boundary(start,ray,h,s,chips);
    if (hollow) end = recess(start,ray,s.z,aperture,terrace_widths,terrace_floors,pit_drift,end);
    vec3 next = start+end.w*ray;
    vec3 out_dir = refract(ray,-end.xyz,1.825);
    float total_reflection = 1.0-step(0.1,dot(out_dir,out_dir));
    float light = 0.77+0.44*(frame*normal).y+0.17*(frame*normal).z;
    vec3 lamp;
    vec3 step_root = rotate_by(spin,ray);
    float floor_t = rock_depth(site,step_root,end.w*UV.y);
    float weld = 0.0;
    if (melt_grid.z>0.0 && id<2) {
        // A wetted fracture has no crystal/air interface. Use the actual
        // ray exit in the same thickness field that encloses the melt.
        vec3 hit = centers[id].xyz+rotate_by(spin,next*UV.y);
        vec2 wet = textureLod(melt,(hit.xy-melt_grid.xy)*melt_grid.zw,0.0).rg;
        weld = wet.g-(hit.z-wet.r)*(hit.z-wet.r);
    }
    if (floor_t<4.0) {
        lamp = floor_light(site+floor_t*step_root);
        end.w = floor_t/UV.y;
    } else if (weld>0.0) {
        lamp = mix(vec3(0.99,0.77,0.021),vec3(0.56,0.204,0.003),smoothstep(0.0,0.019,weld));
    } else if (total_reflection>0.5) {
        vec3 inner = reflect(ray,end.xyz);
        vec3 from = next-end.xyz*0.001;
        vec4 second = boundary(from,inner,h,s,chips);
        if (hollow) second = recess(from,inner,s.z,aperture,terrace_widths,terrace_floors,pit_drift,second);
        vec3 last = refract(inner,-second.xyz,1.825);
        bool stuck = dot(last,last)<0.1;
        if (stuck) last = reflect(inner,second.xyz);
        vec3 pos = next+second.w*inner;
        lamp = outside(centers[id].xyz+rotate_by(spin,pos*UV.y),last,second.xyz,id);
        if (stuck) lamp *= vec3(0.43,0.34,0.18);
        lamp = infuse(next,inner,second.w,h,trait,lod+0.63,COLOR.a,lamp,0.72+0.38*(frame*end.xyz).y,UV.y);
    } else {
        lamp = outside(centers[id].xyz+rotate_by(spin,next*UV.y),out_dir,end.xyz,id);
    }
    vec3 body = infuse(start,ray,end.w,h,trait,lod,COLOR.a,lamp,light,UV.y);
    if (melt_grid.z>0.0 && id<2) {
        // Trace the onset of the melt inside the cleavage. Strands
        // narrow into the parent instead of meeting a flat red wall.
        float closing = dot(ray,chips[0]);
        float t = closing>0.0 ? min(end.w,(1.0-dot(start,chips[0]))/closing) : 0.0;
        t = clamp(t,0.12*end.w,0.92*end.w);
        vec3 local = start+ray*t;
        float gap = max(0.0,0.18-sign(chips[0].x)*local.x);
        if (gap<0.58) {
            vec3 q = centers[id].xyz+rotate_by(spin,local*UV.y);
            vec4 patch = textureLod(melt,(q.xy-melt_grid.xy)*melt_grid.zw,0.0);
            float wet = abs(q.z-patch.r);
            float liquid = (1.0-smoothstep(0.015,0.58,gap))*(1.0-smoothstep(0.06,0.42,wet));
            liquid *= 1.0-smoothstep(0.62,1.19,abs(patch.a));
            vec2 flow = vec2(gap*0.46,patch.a*0.51+wet*1.46);
            flow.x += 0.061*sin(TIME*1.35+cycle);
            vec4 heat = textureLod(fields,flow+offset_uv,lod+0.8);
            vec3 resin = body*vec3(0.86,0.48,0.22)+vec3(0.42,0.177,0.003)*(0.39+heat.b+heat.a);
            body = mix(body,resin,liquid*(0.86-0.18*heat.b)*exp(-t*0.28));
        }
    }
    if (iris_radius>0.0 && UV.y>=iris_radius && end.w>0.035) {
        // A healed feather hung across the older dipyramid. Only the
        // part encountered before the first exit can diffract light.
        vec3 across = normalize(vec3(1,0,trait.z*0.54-0.27));
        float pole = 1.0/s.y;
        vec4 veil = iris_veil(iris_cloud,iris_detail,pole*2.0,vec3(1,0.93,0.62),1.08,
                start+vec3(0,pole,0),ray,end.w,across,trait.z,true,lod+0.49);
        float depth = clamp(-dot(start,ray),0.0,end.w);
        vec3 cover = exp(-vec3(0.18,0.27+trait.x,1.38)*depth);
        body = mix(body,body*0.48+veil.rgb*cover,veil.a*0.79);
    }
    vec3 r = normalize(frame*reflect(-eye,normal)+0.48*studio_normal(site-vec3(0,0.46,0)));
    float fresnel = pow(1.0-clamp(dot(eye,normal),0.0,1.0),5.0);
    vec3 gloss = reflection(r)*(0.052+0.18*fresnel)*(1.0-0.52*rough);
    gloss += vec3(0.86,0.93,1.0)*(0.088*fresnel+ridge*(0.012+0.098*max(0.0,r.y)));
    gloss += (marks.a+0.5*pits.a)*rough*vec3(0.128,0.117,0.092)*(1.0+0.6*r.y);
    if (irid_area>0.0 && (UV2.y>0.0 || irid_area>=0.9999)) {
        float cosine = clamp(dot(eye,normal),0.0,1.0);
        // A continuous film is still transparent. Attenuate its broad
        // reflection so only grazing faces eclipse the yellow body.
        float strength = mix(0.92,0.14+0.12*(1.0-cosine),smoothstep(0.51,1.0,irid_area));
        gloss += rainbow(UV2,uv,cosine,vec3(marks.b,pits.b,marks.a),COLOR.r,strength);
    }
    float depth = on_bone ? (cell.y+0.74)*UV.y : free_growth ? 3.0 : site.y-column(site.xz).x;
    float ao = contact*(0.24+0.76*smoothstep(-0.011,min(0.19,UV.y*0.52),depth));
    if (coil_path.w<0.0) ao *= 0.61+0.39*smoothstep(0.0,0.18,length(cell-coil_path.xyz));
    if (hollow && cell.z*s.z> -0.15) {
        vec2 pit = abs((cell.xy-aperture.xy)/aperture.zw);
        float deep = 1.0-smoothstep(-0.21,1.0,cell.z*s.z);
        ao *= 1.0-0.57*deep*(1.0-smoothstep(0.54,1.02,pit.x+pit.y));
    }
    ALBEDO = body*ao + gloss*mix(0.35,1.0,ao);
}

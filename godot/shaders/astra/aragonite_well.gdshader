shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 dye;
uniform vec3 pearl;
uniform vec3 core_tint;
uniform float phase;
uniform float wear;
uniform int n_cores;
uniform vec4 cores[20];
uniform vec4 poles[20];
// The common exit-ray routines also support specimens on a matrix.
uniform sampler2D map_y;
uniform sampler2D chips_map;
uniform mat3 bed_axes;
uniform vec3 bed_dims = vec3(0);
uniform vec3 patina;
uniform float bed_offset;

varying flat vec4 spin;
varying flat mat3 frame;
varying vec3 site;
varying vec3 cut_n;
varying vec4 cell;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/aragonite_ray.gdshaderinc"

void vertex() {
    spin = CUSTOM1;
    cell = CUSTOM0;
    site = VERTEX;
    cut_n = rotate_by(vec4(-spin.xyz,spin.w),NORMAL);
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
                 normalize(m*rotate_by(spin,vec3(0,1,0))),
                 normalize(m*rotate_by(spin,vec3(0,0,1))));
}

// The two cone generators through a pair of opposed facets. Tighten
// the interval of the ray that stays inside all six planes at once.
void clip_three(inout vec2 span, vec3 a, vec3 speed) {
    vec3 t = -a*reciprocal(speed);
    span.x = max(span.x,hi(mix(t,vec3(-800.0),step(vec3(0.0),speed))));
    span.y = min(span.y,lo(mix(vec3(800.0),t,step(vec3(0.0),speed))));
}

vec3 flank(vec3 p) {
    vec3 a = sections(p);
    vec3 r = abs(a);
    vec3 pick = r.x>=max(r.y,r.z) ? vec3(1,0,0) : (r.y>=r.z ? vec3(0,1,0) : vec3(0,0,1));
    return to_face(pick*sign(a));
}

// Compact an unbounded series of terraces into a finite twin. The ray
// exits the smooth bounding cone somewhere between two successive rims.
// Their log-distance gives the adjacent pair directly, without marching.
vec4 descent(vec3 p, vec3 d, float reach, float pixel, float lod, float now) {
    float depth = cell.w-0.42;
    float mouth = 0.735;
    vec2 span = vec2(0.0,reach);
    float h = (p.y-0.09)/depth;
    float v = d.y/depth;
    float roof = (1.0-h)*(v<0.0 ? -1.0 : 1.0)/max(abs(v),0.0001);
    if (v<0.0) span.x=max(span.x,roof);
    else span.y=min(span.y,roof);
    vec3 a = sections(p);
    vec3 b = sections(d);
    clip_three(span,a-mouth*h,b-mouth*v);
    clip_three(span,-a-mouth*h,-b-mouth*v);
    if (span.y<=span.x) return vec4(0.0);
    bool inner = v<0.0 && span.x<=roof+0.0001;
    float hit = inner ? span.y : span.x;
    vec3 q = p+hit*d;
    vec3 wall = flank(q);
    float scale = clamp(h+hit*v,0.0004,1.0);
    vec2 uv = vec2(dot(q,cross(AXIS,wall)),dot(q,wall))/scale;
    float level = -log2(scale);
    float width = 0.465+0.096*phase;
    vec3 rough = textureLod(cloud,uv*vec2(0.6,2.4)+vec2(phase,0.23*level),lod).rgb;
    float step_id = level/width-now*0.153+phase+0.17*(rough.r-0.5);
    float top = exp2(width*fract(step_id))*scale;
    float foot = top*exp2(-width);
    float shelf = (h-foot)/max(0.001,-v);
    vec4 side = vec4(0.0,1.0,0.0,shelf);
    if (inner) {
        triplet(side,a,b,mouth*top,0.0,d.y);
        hit = clamp(side.w,span.x,reach);
        q = p+hit*d;
        wall = flank(q);
    }
    float distance_v = hi(abs(sections(q)));
    float across = dot(q,cross(AXIS,wall))/max(0.008,distance_v);
    float part = clamp((distance_v/mouth-foot)/(top-foot),0.0,1.0);
    float along = clamp((h+hit*v-foot)/(top-foot),0.0,1.0);
    float terrace = inner ? (abs(side.y)>0.5 ? 1.0 : 0.0) : 0.0;
    float t = mix(1.0-along,part,terrace);
    float seam = abs(across+0.13*(rough.g-0.5));
    float lip = exp2(-12.0*t);
    float dust = 0.23*rough.b+0.77*rough.r;
    float facet = 0.64+0.36*dot(frame*wall,normalize(vec3(0.72,-0.65,0.24)));
    vec3 steps = textureLod(striae,vec2(across*0.61+phase,t*0.119+level*0.19),lod).rgb;
    float split = smoothstep(0.0,0.066,seam);
    float glint = exp2(-26.0*abs(t-0.23-0.12*(dust-0.5)));
    float ledge = 0.035+0.54*terrace*(1.0-smoothstep(0.0,0.84,t));
    ledge += 0.64*lip+0.096*(1.0-t)+glint*(0.37+steps.b);
    ledge *= facet*(0.21+0.79*split)*(0.58+0.91*steps.b);
    float lag = smoothstep(0.022,0.38,top);
    vec3 mineral = mix(core_tint,pearl,0.09+0.70*lip+0.16*steps.b);
    vec3 gold = vec3(1.12,0.52,0.183);
    vec3 ore = mix(mineral,gold,0.74*smoothstep(0.38,0.61,dust)*glint);
    vec3 deep = mix(vec3(0.003,0.008,0.021),core_tint*0.096,scale);
    float resolvable = smoothstep(pixel*1.6,pixel*7.7,top);
    vec3 return_v = deep+ore*(0.01+ledge)*(0.18+0.92*lag)*resolvable;
    return_v *= exp2(-0.15*dye*hit);
    float path = smoothstep(0.0,0.088,span.y-span.x);
    return vec4(return_v,inner ? 0.98*path : 0.65*path);
}

void fragment() {
    vec3 p = cell.xyz;
    vec3 normal = normalize(cut_n);
    vec3 tangent = normalize(cross(abs(normal.y)<0.88 ? AXIS : vec3(0,0,1),normal));
    vec3 up = cross(normal,tangent);
    vec2 uv = vec2(dot(p,tangent),dot(p,up))*vec2(0.52,0.23)+vec2(COLOR.g,phase);
    vec4 grain = texture(striae,uv);
    vec4 fog = texture(cloud,vec2(p.x+0.22*p.y,p.z-0.45*p.y)*0.46+phase);
    float pixel = max(length(dFdx(p)),length(dFdy(p)));
    float lod = clamp(log2(max(pixel,0.002)*201.0),0.22,5.6);
    vec2 slope = (grain.rg-0.5)*(0.035+0.054*wear)+0.014*sin(uv*5.2);
    vec3 local = normalize(normal+tangent*slope.x+up*slope.y);
    vec3 n = frame*local;
    vec3 ray = refract(-VIEW*frame,local,1.0/IOR);
    vec4 end_v = boundary(p,ray,cell.w,UV2.x,UV2.y);
    vec3 mid = p+ray*end_v.w*0.51;
    vec4 mist = textureLod(cloud,mid.zy*vec2(0.43,0.21)+mid.x*0.22+COLOR.g,lod);
    vec3 key = normalize(vec3(-0.68,0.76,0.54));
    vec2 shadow = shelter(site,rotate_by(spin,key*frame),rotate_by(spin,normal),int(round(UV.y)));
    float bright = clamp(0.55+0.67*dot(key,n),0.07,1.0);
    float age = smoothstep(0.03,1.0,mid.y/cell.w+0.2*(mist.r-0.5));
    float silk = 0.51*mist.b+0.49*grain.b;
    vec3 pigment = mix(core_tint,pearl,0.13+0.76*age);
    vec3 through = exp2(-dye*end_v.w*(0.56-0.38*age));
    vec3 body = pigment*sqrt(through)*(0.11+0.49*bright+0.24*silk+0.25*mist.r);
    body += pearl*(0.14*fog.a+0.076*silk*silk);
    vec4 well = descent(p,ray,end_v.w,pixel,lod,TIME);
    body = mix(body,well.rgb,well.a);
    body *= (0.25+0.75*shadow.x)*(0.54+0.46*shadow.y);
    vec3 mirror = reflect(-VIEW,n);
    float fresnel = 0.056+0.38*pow(1.0-clamp(dot(n,VIEW),0.0,1.0),4.6);
    vec3 gloss = bank_light(mirror)*fresnel*(0.33+0.43*grain.a+0.26*shadow.y);
    ALBEDO = body*(1.0-fresnel)+gloss/(1.0+hi(gloss)*0.46);
}

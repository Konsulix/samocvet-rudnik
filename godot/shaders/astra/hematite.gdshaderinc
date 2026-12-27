uniform sampler2D tent : repeat_enable, filter_linear_mipmap;
uniform sampler2D steps : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float phase;
uniform float steel;
uniform float wear = 0.0;
uniform float exposure = 1.0;
uniform vec3 ground = vec3(0.19,0.11,0.065);
#include "res://shaders/astra/hematite_shadow.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"

varying vec3 site;
varying flat vec4 basis_role;
varying vec4 habit;

void vertex() {
    site = VERTEX;
#ifdef HEM_PULSE
    draw_ratio = open_fault(VERTEX,NORMAL,TIME+phase*3.0);
#endif
    basis_role = vec4(normalize(mat3(MODELVIEW_MATRIX)*CUSTOM0.xyz),CUSTOM0.w);
    habit = CUSTOM1;
}

// A finite radiance field. The same light moves across a whole face, then
// breaks at a rim. Store sqrt(L/8), so the narrow windows can reflect white.
vec3 light_field(vec3 direction, float lod, float flag) {
    vec3 r = normalize(direction);
    vec2 uv = vec2(0.5+atan(r.x,r.z)*0.15915494,0.5-asin(clamp(r.y,-1.0,1.0))*0.31830989);
    float band = 0.0014*exp2(lod);
    uv.y = clamp(uv.y,band,1.0-band);
    vec3 lamp = textureLod(tent,uv,lod).rgb;
    // The top strip is flagged: a white plane must retain a black return
    // when it swings through the overhead light.
    float blur = band*0.92;
    float top = 0.91*r.y+0.29*r.x-0.18*r.z;
    float blade = smoothstep(0.39-blur,0.44+blur,top)*(1.0-smoothstep(0.57-blur,0.79+blur,top));
    float lift = smoothstep(0.64-blur,0.85+blur,r.y);
    vec3 silk = mix(vec3(0.94,0.965,1.0),vec3(0.39,0.45,0.54),lift);
    // A broken skylight above a dark return. Facets turning through
    // this band go from cold steel through blue-black to a thin gold edge.
    float fold = top+0.12*r.z-0.09*r.x;
    float wing = smoothstep(0.69-blur,0.81+blur,fold);
    vec3 upper = mix(vec3(0.47,0.56,0.68),vec3(0.98,0.91,0.79),wing);
    float slit = 1.0-smoothstep(0.008,0.045+blur,abs(fold-0.752));
    vec3 incident = lamp*lamp*8.0*(1.0-flag*blade)*silk;
    return incident*mix(vec3(1.0),upper,flag)+slit*vec3(0.51,0.42,0.32);
}

#ifdef HEM_MIRROR
#include "res://shaders/astra/hematite_false_mirror.gdshaderinc"
#endif

// Gradually exchange the environment for light returned by another face.
// Alpha coverage and distance soften the silhouette of the secondary ray.
vec3 neighbour(vec3 light, vec3 n, vec3 ray, mat3 view, float blur, out float open_ray) {
    vec3 start = site*voxel.w+voxel.xyz+1.34*HEM_STEP*n;
    vec3 d = ray*HEM_STEP;
    vec4 near = vec4(0.0);
    float pass = 1.0;
    for (int i=0; i<9; i++) {
        if (pass<0.028) break;
        float t = float(i);
        vec3 q = start+d*(1.02+t*(0.91+0.094*t));
        if (max(max(abs(q.x-0.5),abs(q.y-0.5)),abs(q.z-0.5))>0.49) break;
        vec4 tap = textureLod(field,q,0.0);
        float weight = pass*(1.0-t*0.066);
        near += tap*weight;
        pass *= 1.0-tap.a;
    }
    open_ray = 1.0;
    if (near.a<0.008) return light;
    vec3 sum = near.rgb-vec3(0.5)*near.a;
    vec3 other = sum*inversesqrt(max(0.00001,dot(sum,sum)));
    vec3 bounce = light_field(view*(reflect(ray,other)+site*0.29),blur+1.14,0.91);
    float mirror = smoothstep(0.125,0.39,length(sum)/max(0.01,near.a));
    vec3 second = mix(ground*0.62,0.013+0.21*bounce,mirror);
    open_ray = 1.0-min(near.a*1.18,0.96);
    return mix(light,second,min(near.a*1.18,0.96));
}

vec3 tarnish(float depth) {
    vec3 c = mix(vec3(0.41,0.18,0.04),vec3(0.37,0.057,0.055),smoothstep(0.12,0.33,depth));
    c = mix(c,vec3(0.19,0.056,0.29),smoothstep(0.28,0.47,depth));
    c = mix(c,vec3(0.037,0.12,0.41),smoothstep(0.44,0.64,depth));
    c = mix(c,vec3(0.039,0.34,0.35),smoothstep(0.57,0.82,depth));
    return mix(c,vec3(0.32,0.34,0.095),smoothstep(0.82,1.,depth));
}

// A broken column exposes successive silver skins over maroon streak.
// The fibre direction crosses a broad planar sole without polar UVs.
vec3 cut_ore(vec2 uv, float height, float seed, vec4 roughness, vec4 etch,
        vec3 n, vec3 lamp, vec3 sight) {
    float slant = uv.x + 0.087*uv.y + 0.029*(roughness.a-0.5);
    vec4 bundle = texture(steps,vec2(0.18*uv.y+seed,slant*1.7));
    float fibers = 0.85*(bundle.g-0.5)+1.4*(bundle.a-0.5)+0.87*(bundle.b-0.48);
    float fringe = sin(345.0*slant+13.0*bundle.a+1.3*height);
    fibers += 0.17*fringe*(1.0-smoothstep(0.002,0.008,fwidth(uv.x)));
    float r = height+0.15*(roughness.a-0.5)+0.066*(etch.b-0.5);
    float band = sin(r*27.0+1.77*sin(19.0*r+seed*3.0)+fibers+5.0*slant);
    float luster = 0.79+0.13*band+0.97*(etch.b-0.5)+0.38*(roughness.a-0.5)+fibers;
    float dark = smoothstep(0.43,0.75,r+0.33*(roughness.b-0.5));
    float oxide = smoothstep(0.12,0.75,dark+0.19*band+0.73*(etch.a-0.5)+0.23*fibers);
    vec3 core = mix(vec3(0.029,0.011,0.013),vec3(0.206,0.037,0.018),roughness.a);
    vec3 blood = mix(core,vec3(0.042,0.008,0.009),0.66*oxide);
    float daylight = 0.54+0.62*max(dot(n,normalize(vec3(-0.49,0.8,0.65))),0.0);
    float metal = smoothstep(0.33,0.69,r+fibers*0.23-0.046*band+0.31*(roughness.a-0.52));
    metal += 0.43*smoothstep(0.26,0.51,r)*smoothstep(0.69,1.0,band)*oxide;
    vec3 exposed = blood*daylight*(0.78+0.41*luster);
    exposed += vec3(0.059,0.048,0.047)*pow(clamp(dot(n,sight),0.0,1.0),5.0)*abs(fibers);
    vec3 silk = lamp*vec3(0.09,0.089,0.101)+vec3(0.031,0.032,0.039);
    return mix(exposed,silk,min(1.0,metal))*max(0.19,luster);
}

// Light passing through a stack of thin red lamellae. Trace to two
// depths on the refracted path. The earlier, softer growth is seen
// through the nearer sheet. Its projected position moves with the eye.
vec3 blood_mica(vec2 uv, vec3 view_dir, vec3 n, vec3 t, vec3 b,
        float thickness, float edge, float salt, float erosion, float flare) {
    vec3 d = refract(-view_dir,n,0.39);
    float cosine = max(0.32,-dot(n,d));
    float path = min(0.14,thickness*2.0)/cosine;
    vec2 shift = vec2(dot(d,t),dot(d,b))*path;
    vec2 far_uv = (uv+shift)*vec2(1.47,0.61)+salt;
    vec2 near_uv = (uv+0.36*shift)*vec2(0.72,1.21)-salt;
    vec4 far_layer = texture(steps,far_uv,0.87);
    vec4 near_layer = texture(steps,near_uv,0.34);
    float cleave = smoothstep(0.37,0.69,near_layer.a+0.22*(far_layer.b-0.5));
    float dense = smoothstep(0.34,0.72,far_layer.a+0.28*(near_layer.b-0.5));
    float depth = (0.32+0.61*cleave+0.39*dense+min(path*4.8,0.31))*(1.0-0.51*edge);
    depth *= 0.86+0.29*erosion;
    vec3 transmitted = exp(-vec3(3.74,15.2,20.4)*depth);
    vec3 scatter = vec3(0.051,0.0024,0.0016)*(0.29+far_layer.a)*cleave;
    return (transmitted*(0.36+0.31*flare+0.26*near_layer.b)+scatter)*(0.79+0.56*salt);
}

void fragment() {
    mat3 mv = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    mat3 view = mv*inversesqrt(dot(mv[0],mv[0]));
    vec3 t = basis_role.xyz-dot(basis_role.xyz,NORMAL)*NORMAL;
    if (dot(t,t)<0.00001) {
        t = cross(NORMAL,abs(NORMAL.y)<0.86?vec3(0,1,0):vec3(1,0,0));
    }
    t = normalize(t);
    vec3 b = normalize(cross(NORMAL,t));
    float role = basis_role.w;
    float bevel = 1.0-step(0.5,abs(role-1.0));
    float side = 1.0-step(0.5,abs(role-2.0));
    bool broken = abs(role-3.0)<0.5;
    bool dome = abs(role-4.0)<0.5;
    bool section = abs(role-5.0)<0.5;
    float worn = min(1.0,COLOR.g+0.12*wear);
    float salt = COLOR.r;
    float layer = COLOR.b;
    float radius = habit.x;
    float leaf = habit.y;
    float thickness = habit.z;
    vec2 xy = UV*vec2(0.94,1.0+2.6*side);
    if (section) xy = vec2(UV.x*2.0,UV.y*0.6);
    vec2 anchor = vec2(salt,layer)*1.47;
    vec4 growth;
    vec4 fine;
    vec4 stain;
    if (dome) {
        vec3 p = site+vec3(phase,salt,layer);
        vec3 a = transpose(view)*NORMAL;
        vec3 wt = a*a;
        wt /= dot(wt,vec3(1.0));
        growth = texture(steps,p.xy*0.96)*wt.z+texture(steps,p.zy*0.96)*wt.x+texture(steps,p.xz*0.96)*wt.y;
        fine = texture(steps,p.xy*3.52+p.z*0.79);
        stain = texture(steps,p.yz*0.53+p.x*0.19);
    } else {
        growth = texture(steps,xy*0.53+anchor);
        fine = texture(steps,xy*1.96+anchor.yx);
        stain = texture(steps,xy*0.29+vec2(phase,0.2)+0.27*anchor);
    }
    float cloud = 0.58*stain.a+0.27*growth.a+0.15*fine.a;
    float rough = clamp(0.23*worn+0.84*cloud+0.18*growth.b-0.08,0.0,1.0);
    float pits = max(0.0,0.57-growth.b)+0.4*max(0.0,0.54-fine.b);
    vec2 slope = (growth.rg-0.5)+0.47*(fine.rg-0.5)+0.19*(stain.rg-0.5);
    float shell = (1.0-smoothstep(0.0,0.9,1.0-radius));
    float flutes = sin(UV.y*691.0+stain.a*6.0)*(1.0-smoothstep(0.001,0.005,fwidth(UV.y)));
    float line = radius*(153.0+74.0*layer)+2.4*sin(radius*27.0+salt*13.0)+1.7*growth.a+0.67*fine.a;
    float ridges = smoothstep(0.26,0.78,radius)*smoothstep(0.08,0.48,salt);
    ridges *= (1.0-smoothstep(1.0,4.0,fwidth(line)))*(1.0-bevel)*(1.0-side);
    float step_edge = sin(line)*ridges*smoothstep(0.26,0.71,cloud)*0.46;
    vec2 bow = (0.023+0.062*worn)*xy*vec2(1.0,0.4);
    vec2 flow = slope*(0.025+0.066*rough*worn+0.052*shell);
    flow += 0.024*step_edge*normalize(UV+vec2(0.00007));
    flow.y += side*0.061*flutes;
    flow += bow+vec2(0.031,0.053)*(stain.a-0.5)*worn;
    // Preserve the broad, continuous steel table. Striae live on the
    // stepped girdle, with only a few dissolution pits on the window.
    if (role<0.5) {
        float fringe = smoothstep(0.82,1.0,radius);
        float relief = 0.10+fringe*0.30+0.51*smoothstep(0.20,0.38,pits);
        flow = mix(bow*0.88+0.013*(stain.ba-0.5),flow,relief);
    }
    if (dome) flow = slope*(0.047+0.041*worn)+0.025*(stain.ba-0.5);
    if (section) flow = slope*vec2(0.29,0.078);
    if (broken) {
        float ledge = sin((UV.x+0.38*UV.y)*18.0+salt*21.0+0.9*growth.a);
        flow = 0.58*slope+0.44*(stain.ba-0.5)+vec2(0.39,0.15)*ledge;
    }
    vec3 n = normalize(NORMAL+t*flow.x+b*flow.y);
    vec3 local_n = transpose(view)*NORMAL;
    vec3 key = transpose(view)*normalize(vec3(-0.49,0.78,0.58));
    float ao = contacts(site,local_n,key)*COLOR.a;
    vec3 ray = reflect(-VIEW,n);
    vec3 local_ray = transpose(view)*ray;
    float nv = clamp(dot(n,VIEW),0.0,1.0);
    float fresnel = pow(1.0-nv,5.0);
    float lod = clamp(1.12+2.9*rough*worn+0.64*side+0.78*pits-0.33*bevel,0.4,4.7);
    if (dome) lod = 2.25+rough*1.34+1.37*(1.0-smoothstep(0.06,0.26,radius));
    if (role<0.5) lod = 2.45+rough*1.9+0.41*worn;
    if (section) lod = 4.81;
    vec3 sky = light_field(ray+view*site*(dome?0.42:0.67),lod,dome?0.49:0.94);
    float open_ray = 1.0;
    if (!section && !broken) sky = neighbour(sky,local_n,local_ray,view,lod,open_ray);
    vec3 graphite = mix(vec3(0.077,0.083,0.104),vec3(0.272,0.293,0.337),
        clamp(steel*0.54+salt*0.32+0.23*(1.0-cloud)+0.095*bevel,0.0,1.0));
    graphite *= mix(vec3(0.872,0.962,1.098),vec3(1.09,1.01,0.955),layer*0.92);
    float oxide = smoothstep(0.57,0.815,cloud+0.096*shell+0.036*worn);
    graphite = mix(graphite,vec3(0.224,0.121,0.073),oxide*0.54);
    if (habit.w>0.0 && !section) {
        float bath = 0.51*radius+0.27*layer+0.23*salt+0.84*(cloud-0.51)+0.24*(1.0-nv);
        if (dome) bath += 0.16-0.49*radius+0.23*sin(site.y*6.0+phase*6.28)+0.18*site.x;
        float mask = habit.w*smoothstep(0.25,0.625,cloud+0.18*radius);
        // The broad blue-green heat bloom belongs to hematite. The
        // shared interference colours shimmer through its thin edges.
        vec3 first_order = rainbow(vec2(0.,1.),xy,nv,growth.rgb,layer,0.075);
        graphite = mix(graphite,tarnish(bath)+first_order,mask*(dome?0.79:1.0));
    }
    float trace = clamp(1.0+0.69*(growth.b-0.52)+0.23*(fine.b-0.49)-0.15*pits+0.077*flutes*side+0.12*step_edge,0.33,1.38);
    if (role<0.5) {
        trace = mix(1.0,trace,0.19+0.44*smoothstep(0.68,1.0,radius));
        graphite *= mix(vec3(0.61,0.69,0.82),vec3(0.91,0.94,1.0),cloud);
    }
    float red = clamp(leaf*(0.96+0.23*radius+0.38*(growth.a-0.5)),0.0,1.0);
    graphite = mix(graphite,vec3(0.097,0.055,0.061),red);
    vec3 metal = mix(graphite,vec3(0.84,0.88,0.96),fresnel);
    if (dome) {
        metal *= vec3(0.281,0.307,0.34)*mix(0.78,1.15,salt);
        trace = clamp(0.81+0.97*(fine.b-0.46)+0.45*(stain.a-0.43)+0.54*(growth.b-0.49),0.38,1.37);
    }
    vec3 light = sky*metal*trace;
    light /= 1.0+mix(0.73,0.29,max(fresnel,bevel))*light;
#ifndef HEM_PULSE
    if (red>0.01) {
        float edge = smoothstep(0.28,1.0,radius);
        vec3 through = blood_mica(UV,VIEW,n,t,b,thickness,edge,salt,worn,bevel+nv);
        light += through*red*red;
    }
#endif
    // A soft return from the upper left brings out the overlapping
    // leaves in a dark whorl while keeping the undersides black.
    float fill = smoothstep(-0.3,0.82,dot(n,vec3(-0.48,0.73,0.49)));
    vec3 silk = mix(vec3(0.006,0.0075,0.011),vec3(0.009,0.0015,0.0011),red);
    light += vec3(0.004,0.0045,0.0054)+silk*fill*(dome?0.17:1.0);
    if (section) light = cut_ore(UV,radius,layer,growth,fine,n,sky,VIEW);
#ifdef HEM_MIRROR
    if (role < -0.5) {
        vec3 face_normal = transpose(view)*normalize(mix(NORMAL,n,0.11));
        vec3 outgoing = reflect(transpose(view)*(-VIEW),face_normal);
        light = mix(light,lost_vein(site,outgoing,face_normal,view,light,fresnel,trace),open_ray);
    }
#endif
#ifdef HEM_PULSE
    if (section) {
        vec4 grit = texture(steps,site.xy*1.73+site.z*0.67);
        light = min(light,vec3(0.29,0.16,0.13))*(0.39+0.59*grit.b);
        light += vec3(0.061,0.009,0.004)*(0.28+grit.a);
    }
    if (leaf>0.0) {
        // The narrowest part shows the streak. The iron running back
        // into each lip is thick enough to carry a cold metal reflection.
        float flank = abs(dot(cleft.xyz,site))/cleft.w;
        float skin = smoothstep(0.40,1.47,flank+0.45*(stain.a-0.48)+0.26*(growth.b-0.5));
        float depth = mix(0.42,1.48,skin)+0.32*(growth.a-0.5)+0.18*(fine.b-0.5);
        vec3 body = exp(-vec3(2.8,11.8,18.3)*depth*draw_ratio/max(0.34,0.38+0.62*nv));
        vec3 spec = sky*mix(vec3(0.104,0.057,0.048),vec3(0.179,0.191,0.218),skin);
        spec *= (0.67+fresnel*5.0)*trace;
        light = (body*(0.39+0.87*fill)+spec/(1.0+spec*0.49)+vec3(0.022,0.002,0.001))*trace;
    }
#endif
    if (broken) {
        // Fresh, granular specular iron. Oxide follows the stepped fault.
        float seam = sin(27.0*UV.y+8.0*UV.x+2.7*stain.a+growth.b);
        float grit = clamp(0.41+0.86*(fine.b-0.44)+0.96*(growth.a-0.5),0.0,1.0);
        float iron = smoothstep(0.32,0.71,grit+0.21*seam);
        vec3 fresh = mix(vec3(0.032,0.023,0.025),vec3(0.091,0.017,0.008),grit);
        light = mix(fresh,vec3(0.038,0.043,0.058)+sky*0.091,iron);
        light *= (0.32+0.85*fill)*(0.42+grit+0.18*seam);
    }
    light *= exposure*ao;
    NORMAL = n;
    ALBEDO = (role<0.5?0.018:0.049)*metal*ao;
    if (dome) ALBEDO *= 0.16;
    if (section) ALBEDO *= 0.19;
    ROUGHNESS = section ? 0.74 : clamp(0.22+lod*0.055,0.19,0.54);
    METALLIC = section ? 0.46 : 1.0;
#ifdef HEM_PULSE
    if (section) {
        ROUGHNESS = 0.79;
        METALLIC = 0.28;
    }
#endif
    if (broken) {
        ROUGHNESS = 0.63+0.19*cloud;
        METALLIC = 0.92;
    }
    EMISSION = light;
    if (role>6.5) {
        float patina = 0.35*salt+0.36*layer+0.5*cloud+0.12*(fine.b-0.5);
        float face = smoothstep(0.28,0.96,patina);
        vec3 amber = mix(vec3(0.142,0.038,0.012),vec3(0.63,0.324,0.11),face);
        float rim = smoothstep(0.71,0.95,radius);
        amber = mix(amber,vec3(0.86,0.65,0.39),0.24*rim+0.35*face*face);
        float thin = (1.0-smoothstep(1.0,3.8,fwidth(line)))*sin(line);
        float sheen = clamp(0.91+0.082*thin+0.39*(growth.b-0.5)+0.44*(fine.b-0.5),0.39,1.24);
        ALBEDO = amber*ao*sheen*0.39;
        EMISSION = sky*(0.024+0.038*rim+0.14*fresnel)*ao+amber*ao*0.031;
        ROUGHNESS = 0.49+0.21*cloud;
        METALLIC = 0.0;
    }
}

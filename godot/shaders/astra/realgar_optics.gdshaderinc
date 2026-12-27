uniform sampler2D fields : filter_linear_mipmap, repeat_enable;
uniform int mark;
uniform int major;
uniform int sections;

#ifdef ONE_BLOOD
uniform float tide;
uniform vec2 slosh;
varying flat vec3 up;
#endif

#include "res://shaders/astra/realgar_ray.gdshaderinc"

varying vec3 site;
varying vec4 local_point;
varying flat vec4 spin;
varying flat vec3 facet;
varying flat mat3 to_view;
varying flat vec4 cell;
varying flat vec4 diagonals;
varying float split_surface;

float corner(vec3 p) {
    p = abs(p);
    return max(min(p.x,p.y),min(p.z,max(p.x,p.y)));
}

void vertex() {
#ifdef ONE_BLOOD
    up = normalize(vec3(MODEL_MATRIX[0].y+slosh.x,MODEL_MATRIX[1].y,MODEL_MATRIX[2].y+slosh.y));
#endif
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    local_point = CUSTOM0;
    spin = CUSTOM1;
    facet = to_axes(spin,NORMAL);
    int id = int(UV.x+0.5);
    cell = texelFetch(hulls,ivec2(0,id),0);
    diagonals = texelFetch(hulls,ivec2(1,id),0);
    split_surface = 0.0;
    // Thin, uneven regrowth curls the silhouette a little at the
    // pinacoid junctions. Keep the ideal lattice for optical depth.
    if (id<major && UV.y>0.125) {
        vec3 p = CUSTOM0.xyz;
        float y = (p.y+dot(p.xz,cell.xy))/CUSTOM0.w;
        vec3 q = vec3(p.x+p.z*cell.z,2.0*y-1.0,p.z/cell.w);
        float edge = smoothstep(0.39,0.93,corner(q));
        vec2 st = vec2(p.x+0.79*p.z,p.y-0.37*p.x+0.56*p.z)*0.42+COLOR.r;
        vec4 cut = textureLod(fields,st,3.8);
        float appetite = 0.15+0.85*COLOR.g;
        float groove = -0.084*edge*smoothstep(0.13,0.61,cut.a);
        float shift = (cut.b-0.5)*(0.035+0.084*edge)+groove;
        float bow = (y-0.5)*(COLOR.r-0.46)*0.181+0.037*sin(4.2*y+COLOR.r*4.9);
        vec3 offset = vec3(p.x*(shift+bow),shift*q.y,p.z*(shift+0.61*bow));
        if (id<sections) {
            // Same irregular break on both halves of a fissure. The
            // inside and outside ends of the parent keep their finish.
            vec3 bottom = texelFetch(hulls,ivec2(9,id),0).xyz;
            float high = (id==sections-1) ? 8.0 : abs((1.0-y)*CUSTOM0.w);
            float low = (id==0) ? 8.0 : abs(dot(bottom,p));
            float seam = float(id)+(high<low ? 1.0 : 0.0);
            vec2 uv = p.xz*0.44+vec2(0.31,0.74)*seam;
            vec4 rift = textureLod(fields,uv,3.54);
            split_surface = 1.0-smoothstep(0.006,0.206,min(high,low));
            offset.y += split_surface*((rift.b-0.49)*0.20+(rift.r-0.5)*0.087+
                    0.064*(smoothstep(-0.04,0.043,p.x+p.z*0.58+0.11*rift.g)-0.5));
            appetite = max(appetite,0.78);
        }
        VERTEX += rotate_q(spin,offset)*UV.y*appetite;
    }
    site = VERTEX;
}

// A soft strip has edges, so a specular response can cross an entire
// growth face while the next face remains dark.
float panel(vec3 r, vec3 axis, vec3 along, vec2 size, float blur) {
    vec2 a = abs(vec2(dot(r,along),dot(r,cross(along,axis))));
    float edge = max(a.x-size.x,a.y-size.y);
    return smoothstep(-blur,blur,-edge)*smoothstep(0.25,0.56,dot(r,axis));
}

vec3 reflection(vec3 r, float rough) {
    float softness = 0.042+0.28*rough;
    float key = panel(r,vec3(-0.49,0.61,0.62),vec3(0.79,0,0.61),vec2(0.47,0.157),softness);
    float arch = panel(r,vec3(0.23,0.89,-0.39),vec3(0.86,0,0.51),vec2(0.65,0.16),softness);
    float rim = panel(r,vec3(0.93,0.17,0.33),vec3(-0.33,0,0.94),vec2(0.085,0.64),softness);
    float strip = panel(r,vec3(-0.82,0.15,-0.55),vec3(-0.56,0,0.83),vec2(0.14,0.66),softness);
    vec3 silk = vec3(0.73,0.77,0.87)*(0.004+0.022*smoothstep(-0.41,0.59,r.y));
    return silk+(1.0-rough*0.68)*(vec3(1.0,0.91,0.81)*(key*0.52+arch*0.9)
            +vec3(0.73,0.84,1.0)*rim*0.5+vec3(1.0,0.81,0.64)*strip*0.88);
}

vec3 backlight(vec3 r) {
    float window = smoothstep(0.54,0.986,dot(r,vec3(-0.32,0.61,-0.72)));
    float lamp = smoothstep(0.64,0.98,dot(r,vec3(0.81,0.19,-0.55)));
    float hall = 0.045+0.29*smoothstep(-0.47,0.58,r.y)+1.71*window+1.23*lamp;
    return hall*vec3(1.0,0.82,0.71);
}

void clip_roof(inout vec2 span, vec3 origin, vec3 ray, vec3 axis, float top) {
    float v = dot(ray,axis);
    float t = (top-dot(origin,axis))/(v<0.0 ? min(v,-0.00001) : max(v,0.00001));
    if (v>0.0) span.y = min(span.y,t);
    else span.x = max(span.x,t);
}

// A former, smaller generation terminated inside the present crystal.
// The ray crosses its dusted pinacoids and four inclined roof planes.
// Highlights sit on those buried seams, behind the absorbing red rind.
vec3 phantom(vec3 p, vec3 d, float reach, float h, float tint, vec3 sigma) {
    vec3 n = vec3(cell.x,1.0,cell.y);
    vec3 a = vec3(p.x+cell.z*p.z,dot(p,n),p.z);
    vec3 v = vec3(d.x+cell.z*d.z,dot(d,n),d.z);
    float top = h*(0.66+0.11*tint);
    float scale = clamp(h*0.39,0.24,1.0);
    vec3 size = vec3(0.69,top*0.455,cell.w*0.68);
    vec2 span = box_hit(a-vec3(0,0.545*top,0),v,size);
    clip_roof(span,a,v,vec3(0.77*scale,1,0),top);
    clip_roof(span,a,v,vec3(-0.77*scale,1,0),top);
    clip_roof(span,a,v,vec3(0,1,0.65*scale),top);
    clip_roof(span,a,v,vec3(0,1,-0.65*scale),top);
    span = vec2(max(0.0,span.x),min(reach,span.y));
    if (span.y<=span.x) return vec3(0);
    vec3 hit = a+v*span.x;
    vec2 uv = vec2(hit.x+hit.z*0.71,hit.y-hit.z*0.39)*0.43+tint;
    vec4 flakes = textureLod(fields,uv,1.8);
    float ceiling = top-hit.y-scale*max(abs(hit.x)*0.77,abs(hit.z)*0.65);
    float wall = min(size.x-abs(hit.x),size.z-abs(hit.z));
    float cap = 1.0-smoothstep(0.009,0.083,ceiling);
    float outer = 1.0-smoothstep(0.019,0.093,max(wall,ceiling));
    float inner = 1.0-smoothstep(0.0,0.033,abs(ceiling-0.134+0.053*flakes.b));
    float stratum = smoothstep(0.08,0.4,(hit.y/top))*smoothstep(0.0,0.057,span.y-span.x);
    // Patches of old growth are clearer than their neighbours. Break
    // the bright seam into translucent ridges on its buried surface.
    float grain = smoothstep(0.20,0.77,flakes.b+0.26*flakes.a+0.19*(flakes.r-0.5));
    float grit = 0.31+0.46*grain+0.42*flakes.b+0.60*flakes.a;
    vec3 color = vec3(0.28,0.023,0.007)*(0.12+0.58*flakes.a) +
            vec3(1.18,0.29,0.032)*(0.45*cap+0.87*outer+0.42*inner);
    return color*exp(-sigma*span.x*0.72)*stratum*grit;
}

// Even when a facet approaches total internal reflection, preserve
// the tangent limit of its outgoing ray and blend reflected energy.
vec3 exit_ray(vec3 d, vec3 n) {
    float v = dot(d,n);
    float vertical = sqrt(max(0.0,1.0-3.3489*(1.0-v*v)));
    return normalize(1.83*(d-v*n)+vertical*n);
}

#ifdef ONE_BLOOD
#include "res://shaders/astra/realgar_meniscus.gdshaderinc"
#endif

void fragment() {
    int id = int(UV.x+0.5);
    float radius = UV.y;
    vec3 p = local_point.xyz;
    float h = local_point.w;
    float roll = COLOR.r;
    float wear = COLOR.g;
    float heat = COLOR.b;
    float chip = COLOR.a;
    float level = (p.y+dot(p.xz,cell.xy)) / h;
    vec3 grain = abs(facet.y)>0.88 ? vec3(0,0,1) : vec3(0,1,0);
    vec3 u = normalize(cross(grain,facet));
    vec3 v = cross(facet,u);
    vec2 face = vec2(dot(p,u),dot(p,v))*vec2(0.31,0.27)+vec2(roll,3.8*roll);
    vec4 growth = texture(fields,face);
    vec2 slopes = 2.0*growth.rg-1.0;
    float aspect = smoothstep(0.21,0.82,growth.b);
    float broken = split_surface*smoothstep(0.54,0.97,abs(facet.y));
    float scuff = min(1.0,wear*(0.28+0.72*aspect)+chip*0.19+0.54*broken);
    vec2 bow = (vec2(p.x+p.z,p.y-h*0.5))*0.008*wear;
    vec3 loc = vec3(p.x+p.z*cell.z,2.0*level-1.0,p.z/cell.w);
    float edge = smoothstep(0.69,0.99,corner(loc));
    float worn = smoothstep(0.42,0.94,growth.a+0.24*(growth.b-0.5));
    vec2 slope = slopes*(0.013+0.117*scuff+wear*edge*(0.041+0.37*worn)+0.29*broken)+bow;
    vec3 n = normalize(facet+u*slope.x+v*slope.y);
    vec3 nview = to_view*rotate_q(spin,n);
    float nv = clamp(dot(nview,VIEW),0.0,1.0);
    vec3 in_dir = to_axes(spin,transpose(to_view)*(-VIEW));
    vec3 ray = refract(in_dir,n,0.545);
    vec4 rear = escape(p,ray,id,h,cell,diagonals);
    float dist = rear.w;
    vec3 hit = p+ray*dist;
    float incidence = dot(ray,rear.xyz);
    float tir = 1.0-smoothstep(0.8,0.87,incidence);
    vec3 out1 = rotate_q(spin,exit_ray(ray,rear.xyz));
    vec3 out2 = out1;
    vec3 end = hit;
    float return_path = 0.0;
    if (tir>0.0) {
        vec3 bounced = reflect(ray,rear.xyz);
        vec4 second = escape(hit-0.0002*rear.xyz,bounced,id,h,cell,diagonals);
        return_path = second.w;
        end += bounced*return_path;
        out2 = rotate_q(spin,exit_ray(bounced,second.xyz));
    }
    vec3 out_dir = tir>0.5 ? out2 : out1;
    vec3 back = site+rotate_q(spin,(tir>0.5 ? end : hit)-p)*radius;

    // Interrupt the optical path before sampling any buried structures.
    vec3 into_bed = rotate_q(spin,ray);
    float buried = 0.0;
    if (bed_y(site+into_bed*dist*radius)<0.19 && bed_y(into_bed)<-0.08) {
        float rock_t = ground(site,into_bed)/radius;
        buried = smoothstep(0.0,0.12,dist-rock_t);
        dist = min(dist,max(rock_t,0.002));
    }
    vec3 mid = p+ray*(0.51*dist);
    vec2 cloud_uv = vec2(mid.x+0.39*mid.z, mid.y-mid.z*0.62)*0.33+roll;
    vec4 cloudy = textureLod(fields,cloud_uv,1.9);
    vec4 mottled = textureLod(fields,cloud_uv*2.83+0.82*mid.z,1.35);
    float fog = mix(cloudy.b,mottled.b,0.32);
    float old = (mid.y+dot(cell.xy,mid.xz)+0.23*abs(mid.x))/h;
    float fold = old+0.138*(cloudy.b-0.5)+0.024*(mottled.b-0.5);
    float band = smoothstep(0.19,0.28,fold)*(1.0-smoothstep(0.64,0.94,fold));
    float hot = clamp(heat+(fog-0.5)*0.59+0.19*(band-0.49),0.0,1.0);
    float scale = (0.61+1.08*radius)*(0.85+0.35*wear);
    vec3 dye = mix(vec3(0.91,5.83,4.59),vec3(0.29,2.53,5.12),hot*hot);
    vec3 sigma = scale*dye*(0.56+0.76*fog+0.25*(1.0-band));
    float top = textureLod(bed_map,0.5+site.xz/cover,0.0).r;
    float contact = mix(0.29,1.0,smoothstep(-0.025,0.05+radius*0.49,site.y-top));
    vec3 lamp1 = backlight(to_view*out1);
    vec3 lamp2 = backlight(to_view*out2);
    vec3 lit_path = mix(lamp1,lamp2,tir);
    vec3 env = scene_light(id,site,back,out_dir,lit_path,contact);
    env = mix(env,lit_path,4.0*tir*(1.0-tir));
#ifdef ONE_BLOOD
    // Both legs can cross the surface, even when the entrance face
    // is dry. Keep the two optical depths independent.
    float altitude = dot(site-vec3(0,tide,0),up)/radius+0.24;
    vec3 vertical = to_axes(spin,up);
    vec2 side = section_at(mid);
    float wet = smoothstep(0.54,1.04,max(abs(side.x),abs(side.y))+0.21*(fog-0.5)+0.08*cloudy.a);
    vec3 clear_dye = vec3(0.42,0.66,1.29)*scale*(0.62+fog)+sigma*0.56*wet;
    vec3 red_dye = sigma;
    vec3 rebound = sigma;
    if (return_path>0.0) {
        vec3 bounce = reflect(ray,rear.xyz);
        vec3 water = pool(hit,bounce,return_path,altitude+rear.w*dot(vertical,ray),vertical);
        rebound = mix(sigma,clear_dye,water.x);
    }
    vec3 liquid = pool(p,ray,dist,altitude,vertical);
    sigma = mix(sigma,clear_dye,liquid.x);
    env *= mix(vec3(1),vec3(0.53,0.55,0.63),liquid.x);
    vec3 light = env*mix(vec3(1),0.65*exp(-rebound*return_path),tir);
#else
    vec3 light = env*mix(vec3(1),0.65*exp(-sigma*return_path),tir);
#endif
    if (buried>0.0) {
        light = mix(light,wall_color(site+into_bed*dist*radius)*0.43,buried);
    }
    vec3 t = exp(-sigma*dist);
    vec3 body = t*light;
    // Reddish return from the absorbing, cloudy body and flecks
    // caught on a slanted cleavage sheet inside this path.
    float lit = smoothstep(-0.81,0.94,dot(to_view*rotate_q(spin,rear.xyz),vec3(-0.33,0.68,-0.65)));
    vec3 resin = mix(vec3(0.074,0.0007,0.0058),vec3(0.427,0.019,0.0009),hot*hot);
#ifdef ONE_BLOOD
    resin = mix(resin,mix(vec3(0.063,0.048,0.051),resin,0.39*wet),liquid.x);
#endif
    float density = 1.0-exp(-2.2*dist*scale);
    float scattering = (0.24+lit*0.71)*(0.38+fog+0.28*band+0.39*cloudy.a)*density;
    body += resin*scattering*(0.78+0.22*t.r);
#ifdef ONE_BLOOD
    if (liquid.z>0.0)
        body = interface_light(body,p,ray,liquid,vertical,clear_dye,red_dye,roll);
    if (liquid.x>0.0 && id<major && radius>0.15 && (id==0 || roll>0.39)) {
        float side_sign = (roll>0.5 ? -1.0 : 1.0);
        vec3 center = vec3((roll-0.5)*0.83,h*(0.651+0.109*roll),0.13*cell.w);
        float size = min(0.346,cell.w*0.46)*(id==0 ? 0.87+0.27*roll : 0.79*roll-0.15);
        clot(body,center,size,p,ray,dist,altitude,vertical,clear_dye);
        vec3 small = center+vec3(side_sign*1.13,-0.77,0.61)*size;
        clot(body,small,0.33*size,p,ray,dist,altitude,vertical,clear_dye);
        if (id==0)
            clot(body,small+vec3(0.31*side_sign,0.44,0.25)*size,0.142*size,
                    p,ray,dist,altitude,vertical,clear_dye);
    }
#endif
    vec3 sheet = vec3(0.39,-0.14,1.0);
    float mid_t = (0.13+0.31*(roll-0.5)-dot(p,sheet))/(dot(ray,sheet)+0.00001);
    vec3 vein = p + ray*clamp(mid_t,0.0,dist);
    vec4 flakes = textureLod(fields,vein.xy*vec2(0.45,0.31)+roll*3.0,1.2);
    float split = smoothstep(0.0,0.12,min(mid_t,dist-mid_t));
    float veil = split*flakes.a*(0.14+0.77*wear);
    body += veil*exp(-sigma*clamp(mid_t,0.0,dist))*vec3(0.71,0.32,0.096);
    // A partly healed cleavage crosses the first sheet at an angle.
    // Sample only the intersection of its finite lens with this ray.
    vec3 cleave = normalize(vec3(0.48-roll,0.82,0.63-0.31*roll));
    float seam_y = (0.17+0.66*roll)*h;
    float s = (seam_y*cleave.y-dot(p,cleave))/(dot(ray,cleave)+0.00001);
    vec3 seam = p+ray*clamp(s,0.0,dist);
    vec2 cleave_uv = vec2(seam.x+0.19*seam.y,seam.z-0.62*seam.y);
    vec4 feathers = textureLod(fields,cleave_uv*vec2(0.37,0.64)+roll,1.5);
    float fringe = 0.39*feathers.b+0.89*feathers.a+0.52*feathers.g;
    float mica = smoothstep(0.48,1.04,fringe)*smoothstep(0.0,0.064,min(s,dist-s));
    float reflectance = smoothstep(0.09,0.85,dot(to_view*rotate_q(spin,reflect(ray,cleave)),vec3(-0.49,0.61,0.62)));
    mica *= wear*(0.11+0.59*reflectance)*(1.0-smoothstep(0.46,0.99,length(seam.xz)));
    body = body*(1.0-0.36*mica)+mica*vec3(0.73,0.38,0.13)*exp(-sigma*clamp(s,0.0,dist));
    vec2 cut_uv = vec2(hit.x-0.63*hit.z,hit.y+0.48*hit.z)*vec2(0.37,0.24)+roll;
    vec4 far_side = textureLod(fields,cut_uv,1.27);
    float crack = smoothstep(0.21,0.92,far_side.a+0.22*far_side.b)*(1.0-buried);
    body = body*(1.0-0.34*crack*wear) + (0.18+0.82*wear)*crack*t*vec3(0.36,0.24,0.12);
    vec3 ancient = p;
    float intact = h;
    float generation = roll;
    if (id<sections) {
        vec2 segment = texelFetch(hulls,ivec2(10,id),0).xy;
        ancient.y += segment.x;
        intact = segment.y;
        level = (level*h+segment.x)/intact;
        generation = 0.47;
    }
    if (mark==2 && id<major && radius>0.086)
        body += phantom(ancient,ray,dist,intact,generation,sigma);
    float dust = 0.0;
    vec3 sulfur = vec3(0);
    if (mark==1 && id<major && radius>0.067) {
        // The soft orange rind crosses edges in object space. Its
        // powder has separate grit along each face's two growth axes.
        vec3 q = ancient*0.416+vec3(roll,roll*2.39,roll*3.71);
        float scars = texture(fields,q.xy).b+texture(fields,q.zy).b+
                texture(fields,q.xz*1.52).b;
        vec4 salt = texture(fields,face*1.94);
        vec4 grit = texture(fields,face*5.31);
        float deposit = level+0.36*(scars-1.42)+0.28*(salt.b-0.48)
                +0.19*(grit.a-0.14)+0.12*(roll-0.48);
        dust = smoothstep(0.816,1.061,deposit)*(0.52+0.31*grit.r+0.16*salt.a);
        sulfur = mix(vec3(0.42,0.047,0.004),vec3(0.77,0.297,0.012),
                smoothstep(0.78,1.27,deposit))*(0.28+0.62*growth.r+0.39*grit.b);
        vec3 crust = normalize(n+0.85*(u*(grit.r-0.5)+v*(grit.g-0.5)));
        nview = normalize(mix(nview,to_view*rotate_q(spin,crust),dust));
    }
    float fresnel = pow(1.0-nv,3.5);
    vec3 refl = reflection(reflect(-VIEW,nview),scuff);
    vec3 spec = refl*(0.183+1.14*fresnel+chip*0.55)*(1.0-0.92*dust);
    float shade = contact*(0.71+0.29*smoothstep(-0.17,0.29,bed_y(site)));
    NORMAL = nview;
    ALBEDO = mix(resin*(0.073+0.09*wear),sulfur,dust)*shade;
    EMISSION = (body*(1.0-0.63*fresnel)*(1.0-dust)+spec)*shade;
    ROUGHNESS = 0.207+0.208*scuff+0.46*dust;
    SPECULAR = (0.229-0.16*dust)*shade;
}

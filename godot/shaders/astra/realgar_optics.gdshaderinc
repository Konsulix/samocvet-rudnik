uniform sampler2D fields : filter_linear_mipmap, repeat_enable;
uniform int mark;
uniform int major;
uniform int sections;
uniform int shards_from;

#ifdef ONE_BLOOD
uniform float tide;
uniform vec3 surface_up = vec3(0,1,0);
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
        float fracture = texelFetch(hulls,ivec2(10,id),0).z;
        if (fracture>0.5) {
            // Displace by the distance to the cut, including adjoining
            // vertices of unbroken side faces. This keeps the lip closed.
            vec4 cut_a = texelFetch(hulls,ivec2(6,id),0);
            float gap = abs(dot(cut_a.xyz,p)-cut_a.w);
            if (fracture>1.5) {
                vec4 cut_b = texelFetch(hulls,ivec2(7,id),0);
                gap = min(gap,abs(dot(cut_b.xyz,p)-cut_b.w));
            }
            if (fracture>2.5) gap = min(gap,(1.0-y)*CUSTOM0.w);
            split_surface = 1.0-smoothstep(0.015,0.19,gap);
            vec4 splinter = textureLod(fields,(p.xz+0.33*p.y)*0.54+COLOR.r,3.54);
            float tear = (splinter.b-0.61)*0.26+0.098*(splinter.r-0.5);
            offset.y += tear*split_surface*min(1.0,fracture*0.43);
        }
        if (id<sections) {
            // Same irregular break on both halves of a fissure. The
            // inside and outside ends of the parent keep their finish.
            vec3 bottom = texelFetch(hulls,ivec2(9,id),0).xyz;
            float high = (id==sections-1) ? 8.0 : abs((1.0-y)*CUSTOM0.w);
            float low = (id==0) ? 8.0 : abs(dot(bottom,p));
            float seam = float(id)+(high<low ? 1.0 : 0.0);
            vec2 uv = p.xz*0.44+vec2(0.31,0.74)*seam;
            vec4 rift = textureLod(fields,uv,3.54);
            split_surface = max(split_surface,1.0-smoothstep(0.006,0.206,min(high,low)));
            offset.y += split_surface*((rift.b-0.49)*0.20+(rift.r-0.5)*0.087+
                    0.064*(smoothstep(-0.04,0.043,p.x+p.z*0.58+0.11*rift.g)-0.5));
            appetite = max(appetite,0.78);
        }
        VERTEX += rotate_q(spin,offset)*UV.y*appetite;
    }
    // A whole slice drifts as one solid. No vertex-dependent phase,
    // and no movement at the planted heel or the surrounding shoots.
    if (sections>0 && id>0 && (id<sections || (id>=shards_from && id<major))) {
        float size = id<sections ? 0.011+0.002*float(id) : 0.021;
        float phase = TIME*(0.78+0.22*COLOR.r)+float(id)*1.69;
        VERTEX += size*vec3(sin(phase),0.51*cos(phase*1.21),0.67*cos(phase));
    }
    site = VERTEX;
}

#include "res://shaders/astra/realgar_light.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"

#ifdef ONE_BLOOD
#include "res://shaders/astra/realgar_meniscus.gdshaderinc"
#endif

#ifdef LIVING_DRUSE
#include "res://shaders/astra/common/sprout.gdshaderinc"
#endif

void fragment() {
#ifdef LIVING_DRUSE
    if (grow_h < -999.0 || site.y>grow_h) discard;
#endif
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
    float cleavage = 1.0-step(0.047,abs(chip-0.27));
    float broken = max(cleavage,split_surface*smoothstep(0.54,0.97,abs(facet.y)));
    float scuff = min(1.0,wear*(0.28+0.72*aspect)+chip*0.19+0.54*broken);
    vec2 bow = (vec2(p.x+p.z,p.y-h*0.5))*0.008*wear;
    vec3 loc = vec3(p.x+p.z*cell.z,2.0*level-1.0,p.z/cell.w);
    float edge = smoothstep(0.69,0.99,corner(loc));
    float worn = smoothstep(0.42,0.94,growth.a+0.24*(growth.b-0.5));
    vec2 slope = slopes*(0.064+0.097*scuff+wear*edge*(0.041+0.37*worn)+0.29*broken)+bow;
    // Growth striae interrupt the window instead of varnishing an entire face.
    vec4 step_grain = texture(fields,face*vec2(1.52,0.23)+roll*0.71);
    float ledge = smoothstep(0.31,0.74,step_grain.b+0.28*growth.a);
    slope.x += (step_grain.r-0.5)*(0.057+0.25*ledge);
    float cap = smoothstep(0.44,0.94,abs(facet.y));
    slope += (step_grain.rg-0.5)*cap*0.16;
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
    // A sub-grain has too little projected area to resolve a return
    // path. Trace its entrance normally and stop at the first wall.
    if (radius<0.064) tir = 0.0;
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
    if (!floating && bed_y(site+into_bed*dist*radius)<0.19 && bed_y(into_bed)<-0.08) {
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
    // Denser, sulphide-rich layers alternate with clear red windows.
    // The sample follows the ray, so neighbouring faces see the same band.
    vec2 slip_uv = vec2(mid.x+0.39*mid.z,mid.y+dot(cell.xy,mid.xz));
    vec4 seam_grain = textureLod(fields,slip_uv*vec2(0.18,0.32)+roll,2.1);
    float lode = smoothstep(0.33,0.89,seam_grain.b+0.34*mottled.a+0.28*(fog-0.5));
    float book = smoothstep(0.21,0.71,cloudy.a+0.33*cloudy.b+0.11*mottled.a);
    float scale = (0.68+0.98*radius)*(0.97+0.16*wear);
    vec3 dye = mix(vec3(1.09,5.34,4.22),vec3(0.56,2.93,5.16),hot*hot);
    vec3 sigma = scale*dye*(0.51+0.79*fog+0.24*(1.0-band));
    sigma += vec3(0.87,0.72,0.43)*lode*lode;
    sigma += vec3(0.35,0.23,0.18)*book;
    // Two sulphide-rich lamellae separate a honey-red tip from a
    // dark, cloudy core. Sample along the refracted chord, never at UV.
    float milk = 0.0;
    float zone = 0.0;
    if (mark==3 && id<major) {
        zone = (mid.y+dot(mid.xz,cell.xy)+0.23*abs(mid.x)+0.19*abs(mid.z))/h;
        if (id<sections) {
            vec2 old_stem = texelFetch(hulls,ivec2(10,id),0).xy;
            zone = (zone*h+old_stem.x)/old_stem.y;
        }
        vec3 bands = vec3(0.0);
        milk = growth_zones(zone,fog,roll,vec3(2.42,1.96,2.24),vec3(-0.15,-0.45,0.04),bands);
        vec3 amber = vec3(0.51,1.71,4.14)*scale*(0.68+0.74*fog);
        sigma = max(vec3(0.13),mix(sigma,amber,smoothstep(0.53,0.78,zone))+bands);
    }
    float top = floating ? -4.0 : textureLod(bed_map,0.5+site.xz/cover,0.0).r;
    float contact = mix(0.29,1.0,smoothstep(-0.025,0.05+radius*0.49,site.y-top));
    vec3 lamp1 = backlight(to_view*out1);
    vec3 lamp2 = backlight(to_view*out2);
    vec3 lit_path = mix(lamp1,lamp2,tir);
    vec3 env = lit_path;
    if (radius>0.048 && buried<0.999)
        env = scene_light(id,site,back,out_dir,lit_path,contact);
    env = mix(env,lit_path,4.0*tir*(1.0-tir));
#ifdef ONE_BLOOD
    // Both legs can cross the surface, even when the entrance face
    // is dry. Keep the two optical depths independent.
    float altitude = dot(site-vec3(0,tide,0),surface_up)/radius+0.24;
    vec3 vertical = to_axes(spin,surface_up);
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
    vec3 resin = mix(vec3(0.067,0.0016,0.0045),vec3(0.275,0.016,0.0021),hot*hot);
#ifdef ONE_BLOOD
    resin = mix(resin,mix(vec3(0.063,0.048,0.051),resin,0.39*wet),liquid.x);
#endif
    float density = 1.0-exp(-2.2*dist*scale);
    float scattering = (0.24+lit*0.71)*(0.38+fog+0.28*band+0.39*cloudy.a)*density;
    body += resin*scattering*(0.76+0.24*t.r)*(1.04-0.39*lode);
    if (mark==3 && id<major) {
        vec3 under = vec3(0.094,0.006,0.009)*(0.42+0.53*seam_grain.b+0.36*cloudy.a);
        body = mix(body,under,milk*density*0.68);
        float honey = smoothstep(0.68,0.83,zone);
        body += vec3(0.25,0.046,0.002)*honey*density*(0.27+0.64*fog)*lit;
        float trace = 1.0-smoothstep(0.009,0.056,abs(zone-0.577+0.032*(fog-0.5)));
        body += vec3(0.76,0.21,0.038)*exp(-sigma*dist*0.31)*trace*(0.27+0.82*cloudy.b);
    }
    float cut_light = cap*(0.18+0.82*lit)*(0.21+0.79*seam_grain.b);
    body += vec3(0.28,0.018,0.002)*cut_light*density*(1.0-0.72*lode);
#ifdef ONE_BLOOD
    if (liquid.z>0.0)
        body = interface_light(body,p,ray,liquid,vertical,clear_dye,red_dye,roll);
    if (liquid.x>0.0 && id<major && radius>0.15 && (id==0 || roll>0.39)) {
        float side_sign = (roll>0.5 ? -1.0 : 1.0);
        vec3 center = vec3((roll-0.5)*0.83,h*(0.651+0.109*roll),0.13*cell.w);
        float size = min(0.346,cell.w*0.46)*(id==0 ? 0.87+0.27*roll : 0.79*roll-0.15);
        // From below the meniscus the red portion filters the view.
        // The nearest lens wins, whichever side of the prism is up.
        vec2 cross_section = section_at(p);
        float red_length = altitude<RISE*dot(cross_section,cross_section) ? liquid.y : 0.0;
        float visible = exp(-max(0.0,red_length)*(red_dye.r+2.9));
        float reach = dist;
        clot(body,center,size,p,ray,reach,altitude,vertical,clear_dye,visible);
        vec3 small = center+vec3(side_sign*1.13,-0.77,0.61)*size;
        clot(body,small,0.33*size,p,ray,reach,altitude,vertical,clear_dye,visible);
        if (id==0)
            clot(body,small+vec3(0.31*side_sign,0.44,0.25)*size,0.142*size,
                    p,ray,reach,altitude,vertical,clear_dye,visible);
    }
#endif
    if (broken>0.01) {
        float grit = smoothstep(0.22,0.84,growth.b+0.49*growth.a);
        body = mix(body,body*(0.51+0.59*grit)+vec3(0.204,0.033,0.011)*grit,broken);
    }
    vec3 sheet = vec3(0.39,-0.14,1.0);
    float mid_t = (0.13+0.31*(roll-0.5)-dot(p,sheet))/(dot(ray,sheet)+0.00001);
    vec3 vein = p + ray*clamp(mid_t,0.0,dist);
    vec4 flakes = textureLod(fields,vein.xy*vec2(0.45,0.31)+roll*3.0,1.2);
    float split = smoothstep(0.0,0.12,min(mid_t,dist-mid_t));
    float veil = split*flakes.a*(0.39+0.57*wear);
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
    mica *= (0.51+0.49*wear)*(0.16+0.82*reflectance)*(1.0-smoothstep(0.46,0.99,length(seam.xz)));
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
        generation = 0.47;
    }
    if (mark==2 && id<major && radius>0.086)
        body += phantom(ancient,ray,dist,intact,generation,sigma);
    if (mark==1 && id<major && radius>0.067) {
        bool down = dot(vec3(cell.x,1.0,cell.y),ray)<0.0;
        float offset = 0.046*(generation-0.5);
        // Keep the deeper generation behind the bright upper chase.
        body = sun_dust(body,ancient,ray,dist,intact,generation,sigma,
                (down ? 0.77 : 0.91)+offset,down ? 1.0 : -1.0,down ? 0.81 : 1.24);
        body = sun_dust(body,ancient,ray,dist,intact,generation,sigma,
                (down ? 0.91 : 0.77)+offset,down ? -1.0 : 1.0,down ? 1.24 : 0.81);
        body += dust_flakes(ancient,ray,dist,intact,generation,sigma,1.0);
        body += dust_flakes(ancient,ray,dist,intact,generation,sigma,-1.0);
    }
    float fresnel = pow(1.0-nv,3.5);
    vec3 refl = reflection(reflect(-VIEW,nview),scuff);
    // The studio's punctual lamps used to add a second, unbounded
    // white GGX response. Keep a single strip reflection with a soft
    // shoulder. Only very narrow edges can catch its brightest part.
    float flash = (0.227+0.78*fresnel+chip*0.79)*(0.58+0.62*ledge+0.49*growth.a);
    vec3 spec = refl*flash;
    float flash_line = smoothstep(0.26,0.67,abs(step_grain.r-0.5)+0.31*growth.a);
    spec *= 0.81+0.32*step_grain.b+0.56*flash_line;
    spec *= mix(vec3(1.0,0.72,0.59),vec3(1.0,0.95,0.9),max(chip,edge));
    // Retain a translucent red shoulder beneath an oblique termination.
    spec *= mix(vec3(1),vec3(0.86,0.39,0.27),cap*(1.0-chip));
    spec /= 1.0+spec*mix(2.12,0.49,max(chip,edge));
    spec += vec3(0.65,0.49,0.31)*chip*chip*(0.018+0.21*ledge*ledge)*(0.29+0.71*nv);
    if (irid_area>0.0 && (UV2.y>0.0 || irid_area>=0.9999)) {
        vec3 colors = rainbow(UV2,face*2.67,nv,growth.rgb,roll,0.96);
        vec3 film = colors*(0.38+0.61*ledge+0.32*refl);
        spec += film/(1.0+film*(1.62+0.87*irid_area));
        body *= 1.0-0.24*min(1.0,high3(colors));
    }
    float shade = contact*(floating ? 1.0 : 0.71+0.29*smoothstep(-0.17,0.29,bed_y(site)));
    NORMAL = nview;
    ALBEDO = resin*(0.051+0.072*wear)*(0.68+0.52*growth.b)*shade;
    body *= vec3(0.95,1.0,1.0);
    body += vec3(0.11,0.031,0.009)*book*lit*exp(-sigma*dist*0.32);
    EMISSION = (body*(1.0-0.63*fresnel)+spec)*shade;
#ifdef LIVING_DRUSE
    EMISSION += sprout_light(site,fresnel,transpose(to_view)*VIEW);
#endif
    ROUGHNESS = 0.207+0.208*scuff;
    SPECULAR = 0.0;
}

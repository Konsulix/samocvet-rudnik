shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform sampler2D mist : repeat_enable, filter_linear_mipmap;
uniform float grade;
uniform float density;
varying vec3 site;
varying flat vec3 lattice_normal;
varying vec4 cell;
varying flat vec4 spin;
varying flat mat3 frame;
#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/common/sprout.gdshaderinc"
#include "res://shaders/astra/rhodo_light.gdshaderinc"
#include "res://shaders/astra/rhodo_ground.gdshaderinc"
#include "res://shaders/astra/rhodo_ray.gdshaderinc"
#include "res://shaders/astra/rhodo_records.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    // The local face must stay fixed even on devices storing the
    // normal at half precision. Derive the etched axes before the turn.
    lattice_normal = rotate_by(vec4(-CUSTOM1.xyz,CUSTOM1.w),NORMAL);
    site = VERTEX;
    cell = CUSTOM0;
    spin = CUSTOM1;
}

// A material cleavage inside the solid, seen along the refracted
// segment. It disappears where the crystal truncates that segment.
// xy = reflected and extinct fractions of a cleavage island, z = ray
// distance. Fracture fronts stop at one another in the lattice.
vec3 fissure(vec3 p, vec3 d, float distance, vec3 axis, float level, float salt, float lod) {
    vec3 n = normalize(axis);
    float v = dot(n,d);
    float t = (level-dot(n,p))*sign(v)/max(0.0001,abs(v));
    if (t<=0.0 || t>=distance) return vec3(0.0);
    vec3 at = p+d*t;
    vec3 u = normalize(cross(n,abs(n.z)<0.92 ? vec3(0,0,1) : vec3(1,0,0)));
    vec2 xy = vec2(dot(at,u),dot(at,cross(n,u)));
    vec2 uv = xy*vec2(0.275,0.41)+salt;
    vec3 c = textureLod(mist,uv,lod).rgb;
    float level_v = dot(xy,vec2(0.28+0.37*salt,0.85))-0.88*(salt-0.53);
    float seam = level_v+0.19*(c.r-0.53)+0.047*(c.g-0.46)+0.021*c.b;
    float fringe = 0.006+0.0025*exp2(lod);
    float eye = smoothstep(0.04,0.15,min(t,distance-t));
    float crack = 1.0-smoothstep(fringe*0.19,fringe*1.6,abs(seam));
    float split = 1.0-smoothstep(0.001,fringe,abs(seam+0.034+0.097*c.r));
    float plates = smoothstep(0.27,0.79,c.r+0.28*c.g-0.13);
    float field = smoothstep(-0.21,0.0,seam)*(1.0-smoothstep(0.0,0.58,seam))*plates;
    float flecks = max(0.0,c.b-0.05)*(0.35+0.93*field);
    float strength = smoothstep(-0.54,0.86,(frame*reflect(d,n)).y);
    float silver = (0.32*crack+0.16*split+field*(0.059+0.13*c.g)+flecks)*(0.19+0.93*strength);
    float dark = smoothstep(-fringe,0.0,seam)*(1.0-smoothstep(0.0,0.06,seam));
    float gap = dark*(0.38+0.39*c.r)+(field*0.56+crack*0.35)*(1.0-strength);
    return vec3(eye*silver,eye*gap,t);
}

vec3 carbonate(vec3 v, vec3 n, float wear, float salt, float lod, vec2 id) {
    int owner = int(round(id.x));
    float size = id.y;
    int j = owner*8;
    mat3 a = half_set(j);
    mat3 b = half_set(j+3);
    vec3 p = cell.xyz*0.99994;
    const float ior = 1.68;
    vec3 d = refract(-v,n,1.0/ior);
    vec4 far = last_face(p,d,j,a,b);
    vec3 dir = rotate_by(spin,d);
    vec2 floor_v = floor_hit(site,dir,far.w*size);
    bool buried = floor_v.x<far.w*size;
    float first = min(far.w,floor_v.x/size);
    vec3 x = p+d*first;
    vec3 outgoing = refract(d,-far.xyz,ior);
    vec3 bounce = reflect(d,far.xyz);
    float second = 0.0;
    vec3 y = x;
    vec3 normal_v = far.xyz;
    vec3 final_dir = d;
    if (!buried && dot(outgoing,outgoing)<0.001) {
        vec4 wall = last_face(x-far.xyz*0.00017,bounce,j,a,b);
        vec3 enter = site+dir*(first*size);
        floor_v = floor_hit(enter,rotate_by(spin,bounce),wall.w*size);
        buried = floor_v.x<wall.w*size;
        second = min(wall.w,floor_v.x/size);
        y += bounce*second;
        outgoing = refract(bounce,-wall.xyz,ior);
        normal_v = wall.xyz;
        final_dir = bounce;
    }
    vec3 end = site+rotate_by(spin,y-p)*size;
    vec3 mirror = frame*reflect(final_dir,normal_v);
    float tir = 1.0-step(0.001,dot(outgoing,outgoing));
    float ricochet = smoothstep(0.0,0.12,second);
    vec3 look = mix(frame*outgoing,mirror,tir);
    float sky = clamp(0.51+0.43*look.y-0.18*look.x-0.10*look.z,0.0,1.0);
    float key = clamp(0.46+dot(frame*normal_v,vec3(-0.19,0.49,-0.23))+0.18*mirror.y,0.01,1.0);
    vec3 back = vec3(0.021,0.009,0.027)+vec3(0.86,0.83,0.91)*(0.012+0.59*sky*sky*sky);
    back *= 0.23+0.83*key;
    back += (0.008+0.047*ricochet)*rhodo_light(normalize(mirror+frame*y*0.24),wear);
    vec3 wine = mix(vec3(0.97,0.245,0.348),vec3(0.47,0.009,0.024),grade);
    vec4 through = vec4(0.0);
    if (buried) through = vec4(beneath(end,floor_v.y),1.0);
    else if (tir<0.5) through = outside_hit(end,rotate_by(spin,outgoing),owner,wine);
    back = mix(back,through.rgb,through.a);
    // Difference in Mn concentration between the old seed and the rim.
    vec3 mid = mix(p,x,0.51);
    vec3 cloud = textureLod(mist,(mid.xy+mid.z*vec2(-0.31,0.52))*0.34+salt,lod).rgb;
    vec3 dust = textureLod(mist,(x.zy+x.x*vec2(0.43,0.77))*0.37-salt,lod+0.31).rgb;
    vec3 seed_pos = vec3(0.15*(salt-0.5),0.14*(salt-0.61),0.045);
    float radius = record_kind==3 ? 0.49+0.16*salt : 0.65+0.11*salt;
    vec2 span = volume_span(p-seed_pos,d,a,b,radius);
    float inner = inside(span,first);
    float shell = inside(volume_span(p-seed_pos,d,a,b,radius+0.037),first)-inner;
    if (second>0.0) inner += inside(volume_span(x-seed_pos,bounce,a,b,radius),second);
    float length_v = first+second;
    // Mn-rich pockets sit at two depths. A pale healed cloud in front
    // of the core should remain pale even if the rear facet goes dark.
    vec3 drift = mix(p,x,0.21);
    vec3 bloom = textureLod(mist,(drift.xy+vec2(0.63,-0.19)*drift.z)*0.226+vec2(salt,-salt),lod+0.4).rgb;
    float pool = smoothstep(0.19,0.86,0.68*cloud.r+0.71*bloom.r-0.32*dust.r);
    float grade_v = clamp(0.08+grade*0.82+0.39*(salt-0.51)+0.57*(pool-0.47),0.0,1.0);
    float scale = (0.28+1.63*size)*density*(0.79+0.33*cloud.r+0.18*dust.g);
    float travel = length_v*scale;
    float depth = (length_v*0.69+inner*(0.72+0.81*pool))*scale;
    vec3 absorption = mix(vec3(0.19,1.18,0.92),vec3(0.71,4.27,3.04),grade_v);
    vec3 filter_v = exp2(-absorption*depth);
    if (record_kind==3) {
        vec3 rim_v = absorption*0.21+vec3(0.018,0.033,0.041);
        vec3 heart = vec3(1.35,6.7,5.1);
        filter_v = exp2(-scale*(rim_v*(length_v-inner)+heart*inner));
    }
    if ((record_kind==2 || record_kind==4) && owner==0) filter_v = sqrt(filter_v);
    float scatter = (1.0-exp2(-travel*1.19))*(0.92-0.47*through.a);
    vec3 body = back*filter_v;
    float fill = 0.047+0.36*key*key+0.084*sky+0.079*(cloud.g-0.46);
    vec3 pigment = mix(vec3(1.0,0.29,0.36),vec3(0.51,0.012,0.041),smoothstep(0.07,0.95,grade_v));
    float seed_shadow = smoothstep(0.0,1.48,inner)*pool;
    body += pigment*scatter*max(0.024,fill)*(1.09-0.62*seed_shadow);
    float milk = smoothstep(0.56,1.08,0.41*dust.r+0.34*bloom.g+0.23*(1.0-bloom.r)+0.23*wear);
    vec3 pearl = mix(vec3(1.0,0.82,0.77),wine,0.22);
    float froth = (1.0-exp2(-travel*milk*(0.25+wear)*1.21));
    body = mix(body,(0.19+0.58*key)*pearl*sqrt(filter_v+0.097),0.68*froth);
    body += pearl*min(0.36,shell)*(0.12+0.25*cloud.g)*wear;
    if (size>0.106 && first>0.04) {
        vec3 crack = fissure(p,d,first,a[0]+0.28*a[2],0.56-0.7*salt,salt,lod);
        vec3 split = fissure(p,d,first,a[1]+a[2]*0.55,0.77*salt-0.41,1.0-salt,lod);
        vec3 wedge = fissure(p,d,first,a[2]-0.36*a[0],0.32+0.24*salt,0.19+0.64*salt,lod);
        float flaws = smoothstep(0.11,0.32,size)*(0.22+0.87*wear);
        body *= 1.0-min(0.84,flaws*(crack.y+split.y+wedge.y));
        vec3 dye = absorption*(scale*0.76);
        body += pearl*flaws*(crack.x*exp2(-dye*crack.z)+split.x*exp2(-dye*split.z)+wedge.x*exp2(-dye*wedge.z));
    }
    body += vec3(0.94,0.61,0.67)*(0.091*cloud.b+0.06*dust.b)*wear*scatter;
    if (record_kind==1 && size>0.119) {
        vec4 band = bands(p,d,first,planes[j+1].w,absorption*scale*0.61,cloud.g,0.237*(salt-0.51));
        body = mix(body,band.rgb*(0.51+0.39*key)+0.13*body,band.a*smoothstep(0.081,0.222,size));
    } else if ((record_kind==2 || record_kind==4) && owner==0) {
        vec3 dye = absorption*scale*(record_kind==2 ? 0.48 : 0.26);
        vec4 stain = inclusion(p,d,first,dye,salt,lod);
        if (second>0.0 && stain.a<0.92) {
            vec4 echo = inclusion(x,bounce,second,dye,salt,lod+0.54);
            body = mix(body,echo.rgb*exp2(-dye*first),0.64*echo.a);
        }
        body = mix(body,stain.rgb,stain.a);
        body += 0.044*stain.a*pearl*(dust.b+cloud.b)*wear;
    } else if (record_kind==3 && size>0.104) {
        float core = smoothstep(0.01,0.31,inner);
        vec3 glaze = vec3(1.0,0.48,0.51)*(0.65+0.35*cloud.r);
        body += (1.0-core)*glaze*scatter*(0.12+0.21*key);
        vec3 deep_wine = vec3(0.072,0.001,0.008)*(0.29+0.59*key+cloud.g*0.52);
        body = mix(body,body*vec3(0.249,0.111,0.173)+deep_wine,core*0.97);
        float chord = inside(span,first);
        if (chord>0.0) {
            vec3 near = p-seed_pos+d*max(0.0,span.x);
            vec3 rear = p-seed_pos+d*min(first,span.y);
            vec4 facing = cherry_shell(near,a,b,radius,cloud);
            vec4 away = cherry_shell(rear,a,b,radius,dust);
            away.rgb *= exp2(-chord*scale*vec3(1.35,6.7,5.1));
            vec4 coat = phantom_pair(facing,away,chord);
            float frost = 0.013+0.212*(1.0-smoothstep(0.01,0.48,chord));
            body += coat.rgb*coat.a*frost*exp2(-absorption*scale*max(span.x,0.0)*0.23);
        }
        body += glaze*min(0.38,shell)*(0.49+0.57*key+0.34*cloud.r);
    }
    return body;
}

void fragment() {
    if (grow_on>0.5 && grow_h< -999.0) discard;
    vec3 v = normalize(VIEW*frame);
    vec3 n = normalize(lattice_normal);
    vec3 tangent = normalize(cross(n,abs(n.y)>0.97 ? vec3(1,0,0) : vec3(0,1,0)));
    vec3 bit = cross(n,tangent);
    vec2 xy = vec2(dot(cell.xyz,tangent),dot(cell.xyz,bit));
    float wear = COLOR.g;
    float salt = COLOR.r;
    float break_v = 1.0-smoothstep(0.07,0.16,abs(COLOR.b-0.55));
    float edge = smoothstep(0.82,0.93,COLOR.b);
    vec3 grain = texture(skin,xy*vec2(0.33,0.29)+COLOR.ar).rgb;
    vec3 hills = texture(skin,xy*vec2(0.09,0.11)-COLOR.ra).rgb;
    float chalk = smoothstep(0.72,1.11,grain.b*0.66+hills.b*0.38+wear*0.12+0.16*break_v);
    vec2 bend = xy*(COLOR.a-0.51)*(0.023+0.052*wear);
    bend += (grain.rg-0.502)*(0.036+0.141*wear*wear+0.098*chalk+0.11*break_v);
    bend += (hills.rg-0.502)*(0.017+0.052*wear);
    n = normalize(n+(tangent*bend.x+bit*bend.y)*smoothstep(0.05,0.29,dot(n,v)));
    float pixel = max(length(dFdx(cell.xyz)),length(dFdy(cell.xyz)));
    float lod = clamp(log2(188.0*pixel),0.0,3.8);
    vec3 inside_v = carbonate(v,n,wear,salt,lod,UV);
    if (break_v>0.5) {
        float scars = smoothstep(0.23,0.81,0.68*grain.b+0.65*hills.b);
        inside_v = mix(inside_v,vec3(0.58,0.28,0.249)*(0.35+0.63*grain.b),0.11+0.38*scars);
    }
    vec3 r = frame*reflect(-v,n);
    vec3 catch_dir = normalize(r+studio_normal(site-vec3(0.0,0.51,0.0))*0.78);
    vec3 bank = rhodo_light(catch_dir,0.7*wear+0.3*chalk);
    bank *= (0.62+0.38*smoothstep(0.188,0.432,UV.y))*(0.71+0.48*hills.b+0.19*grain.g);
    float rim = pow(1.0-clamp(dot(n,v),0.0,1.0),5.0);
    vec3 shine = bank*(0.048+0.13*rim)*(1.0-0.52*chalk-0.32*wear-0.13*break_v);
    shine += vec3(0.72,0.83,1.0)*(0.104*rim+edge*(0.011+0.071*max(0.0,r.y)));
    shine += vec3(0.96,0.78,0.76)*(0.057*chalk+0.016*break_v+0.087*length(bend))*(0.63+0.34*r.y);
    if (irid_area>0.0) {
        vec3 film = rainbow(UV2,xy*2.39,dot(n,v),vec3(grain.b,hills.b,grain.g),salt,0.465);
        shine += film*vec3(1.0,0.75,0.88)*(0.91+0.31*r.y);
    }
    float h = free_crystal ? 1.0 : site.y-terrain(site.xz).y;
    float contact = 0.35+0.65*smoothstep(-0.01,0.14,h);
    ALBEDO = inside_v*contact+shine*(0.57+0.43*contact);
    if (grow_on>0.5) ALBEDO += sprout_light(site,rim,rotate_by(spin,v));
}

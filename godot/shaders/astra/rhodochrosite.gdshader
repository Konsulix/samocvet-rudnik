shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform sampler2D mist : repeat_enable, filter_linear_mipmap;
uniform float grade;
uniform float density;
varying vec3 site;
varying vec4 cell;
varying flat vec4 spin;
varying flat mat3 frame;
#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/rhodo_ground.gdshaderinc"
#include "res://shaders/astra/rhodo_ray.gdshaderinc"
#include "res://shaders/astra/rhodo_records.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    cell = CUSTOM0;
    spin = CUSTOM1;
}

// A material cleavage inside the solid, seen along the refracted
// segment. It disappears where the crystal truncates that segment.
vec2 fissure(vec3 p, vec3 d, float distance, vec3 axis, float level, float salt, float lod) {
    vec3 n = normalize(axis);
    float v = dot(n,d);
    float t = (level-dot(n,p))*sign(v)/max(0.0001,abs(v));
    if (t<=0.0 || t>=distance) return vec2(0.0);
    vec3 at = p+d*t;
    vec3 u = normalize(cross(n,abs(n.z)<0.92 ? vec3(0,0,1) : vec3(1,0,0)));
    vec2 uv = vec2(dot(at,u),dot(at,cross(n,u)))*0.43+salt;
    vec3 c = textureLod(mist,uv,lod).rgb;
    float rim = smoothstep(0.0,0.07,min(t,distance-t));
    float crack = smoothstep(0.48,0.93,c.x*0.51+c.y*0.62);
    float strength = 0.21+0.79*max(0.0,(frame*reflect(d,n)).y);
    return vec2((crack*(0.16+c.b)+0.48*c.b)*strength*rim,t);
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
    back += (0.008+0.047*ricochet)*bank_light(normalize(mirror+frame*y*0.24));
    vec3 wine = mix(vec3(1.0,0.19,0.324),vec3(0.66,0.003,0.012),sqrt(grade));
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
    float grade_v = clamp(grade+0.28*(salt-0.51)+0.19*(dust.r-0.53),0.0,1.0);
    float scale = (0.24+1.79*size)*density*(0.76+0.34*cloud.r+0.18*dust.g);
    float travel = length_v*scale;
    float depth = (length_v*0.61+inner*0.94)*scale;
    vec3 absorption = mix(vec3(0.12,0.96,0.69),vec3(0.35,3.92,2.84),grade_v);
    vec3 filter_v = exp2(-absorption*depth);
    if (record_kind==3) {
        vec3 rim_v = absorption*0.21+vec3(0.018,0.033,0.041);
        vec3 heart = vec3(1.35,6.7,5.1);
        filter_v = exp2(-scale*(rim_v*(length_v-inner)+heart*inner));
    }
    if (record_kind==2 && owner==0) filter_v = sqrt(filter_v);
    float scatter = (1.0-exp2(-travel*1.52))*(0.88-0.52*through.a);
    vec3 body = back*filter_v;
    float fill = 0.033+0.38*key*key+0.094*sky+0.085*(cloud.g-0.46);
    body += mix(wine,vec3(1.0,0.245,0.32),0.36*cloud.r*(1.0-grade))*scatter*max(0.02,fill);
    float milk = smoothstep(0.69,1.24,0.41*dust.r+0.37*cloud.g+0.19*cloud.r+0.28*wear);
    vec3 pearl = mix(vec3(1.0,0.81,0.85),wine,0.25);
    float froth = (1.0-exp2(-travel*milk*wear*0.94));
    body = mix(body,(0.20+0.67*key)*pearl*sqrt(filter_v+0.07),0.61*froth);
    body += pearl*min(0.42,shell)*(0.11+0.25*cloud.g)*wear;
    vec2 crack = fissure(p,d,first,a[0]+0.24*a[2],0.56-0.7*salt,salt,lod);
    vec2 split = fissure(p,d,first,a[1]+a[2]*0.55,0.77*salt-0.41,1.0-salt,lod);
    body += pearl*wear*(crack.x*exp2(-absorption*scale*crack.y)+split.x*exp2(-absorption*scale*split.y));
    body += vec3(0.92,0.47,0.48)*(0.058*cloud.b+0.04*dust.b)*wear*scatter;
    if (record_kind==1 && size>0.119) {
        vec4 band = snow(p,d,first,planes[j+1].w,absorption*scale*0.61,cloud.g,0.237*(salt-0.51));
        body = mix(body,band.rgb*(0.51+0.39*key)+0.13*body,band.a*smoothstep(0.081,0.222,size));
    } else if (record_kind==2 && owner==0) {
        vec4 stain = black_oxide(p,d,first,absorption*scale*0.49,lod);
        if (second>0.0) {
            vec4 echo = black_oxide(x,bounce,second,absorption*scale*0.49,lod);
            body = mix(body,echo.rgb,0.64*echo.a);
        }
        body = mix(body,stain.rgb,stain.a);
        body += 0.079*stain.a*pearl*(dust.b+cloud.b)*wear;
    } else if (record_kind==3) {
        float core = smoothstep(0.01,0.39,inner);
        vec3 glaze = vec3(1.0,0.42,0.56)*(0.56+0.44*cloud.r);
        body += (1.0-core)*glaze*scatter*(0.089+0.149*key);
        vec3 wine_v = vec3(0.102,0.0016,0.011)*(0.29+0.59*key+cloud.g*0.52);
        body = mix(body,body*vec3(0.33,0.17,0.29)+wine_v,core*0.92);
        body += glaze*min(0.32,shell)*(0.32+0.56*key+0.36*cloud.r);
    }
    return body;
}

void fragment() {
    vec3 v = normalize(VIEW*frame);
    vec3 n = normalize(NORMAL*frame);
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
    bend += (grain.rg-0.502)*(0.018+0.099*wear*wear+0.098*chalk+0.11*break_v);
    bend += (hills.rg-0.502)*(0.017+0.052*wear);
    n = normalize(n+(tangent*bend.x+bit*bend.y)*smoothstep(0.05,0.29,dot(n,v)));
    float pixel = max(length(dFdx(cell.xyz)),length(dFdy(cell.xyz)));
    float lod = clamp(log2(188.0*pixel),0.0,3.8);
    vec3 inside_v = carbonate(v,n,wear,salt,lod,UV);
    vec3 r = frame*reflect(-v,n);
    vec3 catch_dir = normalize(r+studio_normal(site-vec3(0.0,0.51,0.0))*0.78);
    float key = panel(catch_dir,vec3(-0.74,0.47,0.48),vec3(0.544,0,0.839),vec2(0.043,0.38),0.055);
    float tall = panel(catch_dir,vec3(0.93,0.27,0.25),vec3(0.26,0,-0.966),vec2(0.034,0.45),0.041);
    float sky = panel(catch_dir,vec3(0.05,0.94,-0.34),vec3(0.995,0,0.09),vec2(0.41,0.056),0.048);
    vec3 bank = vec3(0.21,0.26,0.36)*(0.11+smoothstep(0.17,0.92,catch_dir.y));
    float panel_gain = 0.62+0.38*smoothstep(0.188,0.432,UV.y);
    bank += (vec3(1.0,0.92,0.76)*key*6.8+vec3(0.71,0.88,1.0)*(7.2*tall+4.4*sky))*panel_gain;
    float rim = pow(1.0-clamp(dot(n,v),0.0,1.0),5.0);
    vec3 shine = bank*(0.048+0.13*rim)*(1.0-0.52*chalk-0.32*wear-0.13*break_v);
    shine += vec3(0.72,0.83,1.0)*(0.16*rim+edge*(0.018+0.109*max(0.0,r.y)));
    shine += vec3(0.96,0.78,0.76)*(0.057*chalk+0.016*break_v+0.087*length(bend))*(0.63+0.34*r.y);
    float h = site.y-terrain(site.xz).y;
    float contact = 0.35+0.65*smoothstep(-0.01,0.14,h);
    ALBEDO = inside_v*contact+shine*(0.57+0.43*contact);
}

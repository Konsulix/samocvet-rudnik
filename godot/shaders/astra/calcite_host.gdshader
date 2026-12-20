shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/astra/calcite_hull.gdshaderinc"
#include "res://shaders/astra/calcite_lode.gdshaderinc"

#include "res://shaders/astra/common/limonite_rock.gdshaderinc"
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D bed_profile : repeat_disable, filter_linear;
uniform float wall;
varying vec3 site;
varying vec3 axis;
varying float contact;
varying flat mat3 basis;

void vertex() {
    site = VERTEX;
    axis = NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX);
    basis = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    contact = proximity(site,-1);
    // Sample one actual height: bilinear filtering across a cliff would
    // project a narrow false shadow all the way down its side.
    ivec2 texel = clamp(ivec2((0.5+site.xz/shelf.xy)*128.0),ivec2(0),ivec2(127));
    vec2 bed = texelFetch(bed_profile,texel,0).rg;
    float fall = abs(site.y-(bed.x*255.0-106.0)/84.0);
    contact *= 1.0-0.81*bed.y*(1.0-smoothstep(0.017,0.085,fall))*smoothstep(-0.16,0.43,axis.y);
    if (wall>0.0) {
        float rise = site.y-dot(site.xz,vec2(shelf.z,-shelf.w));
        float recess = 1.0-smoothstep(0.04,wall,rise);
        contact *= 1.0-0.54*recess*smoothstep(-0.28,0.29,axis.y)*(1.0-smoothstep(-0.22,0.51,site.z/shelf.y));
    }
}

void fragment() {
    vec3 n = normalize(axis);
    vec3 q = site*vec3(0.55,0.69,0.59)+phase;
    vec3 w = n*n;
    w *= w;
    w /= max(0.0001,dot(w,vec3(1)));
    vec3 scan = texture(stone,q.yz).rgb*w.x+texture(stone,q.xz).rgb*w.y+texture(stone,q.xy).rgb*w.z;
    vec2 fold = vec2(q.x+q.z*0.62,q.y+q.x*0.24-0.46*q.z);
    float deep = texture(stone,fold*vec2(1.47,2.1)).g;
    vec2 a = texture(relief,q.yz*1.48).xy*2.0-1.0;
    vec2 b = texture(relief,q.xz*1.48).xy*2.0-1.0;
    vec2 c = texture(relief,q.xy*1.48).xy*2.0-1.0;
    vec3 t = vec3(0,a.x,a.y)*w.x+vec3(b.x,0,b.y)*w.y+vec3(c.x,c.y,0)*w.z;
    vec3 bump = basis*(t-dot(n,t)*n);
    vec3 cut = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    cut *= sign(dot(NORMAL,cut));
    NORMAL = normalize(mix(NORMAL,cut,0.26+0.16*COLOR.a)+bump*(0.69+0.46*COLOR.r));
    vec3 albedo = host_colour(site,scan,deep,COLOR.r,COLOR.g);
    vec2 profile = texture(bed_profile,0.5+site.xz/shelf.xy).rg;
    float dy = abs(site.y-(profile.r*255.0-106.0)/84.0);
    float small = profile.g*(1.0-smoothstep(0.016,0.071,dy))*smoothstep(-0.08,0.31,n.y);
    float shadow = (0.16+0.84*contact)*(0.14+0.86*COLOR.b)*(1.0-0.58*small);
    if (limonite) {
        float bed = site.y-dot(site.xz,vec2(shelf.z,-shelf.w));
        stain_rock(bed,contact,small,1.0-COLOR.b,scan,deep,COLOR.a,COLOR.r,1.0-COLOR.g,albedo,shadow);
    }
    ALBEDO = albedo*shadow*clamp(0.74+0.42*bump.y-0.43*bump.x,0.28,1.25);
    ROUGHNESS = 0.86+0.12*COLOR.r;
    SPECULAR = 0.083*contact;
}

shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/astra/alex_bed.gdshaderinc"
#include "res://shaders/astra/common/limonite_rock.gdshaderinc"
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;

uniform vec4 pocket;
varying vec3 bed_p;
varying flat vec3 bed_n;
varying flat vec3 du;
varying flat vec3 dv;
varying float contact;

void vertex() {
    bed_p = strata*VERTEX;
    bed_n = strata*NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX)*transpose(strata);
    du = normalize(m*vec3(1.0,0.0,0.54));
    dv = normalize(m*vec3(-0.15,1.0,-0.73));
    contact = 1.0;
    if (pocket.w>0.0) contact = smoothstep(0.15,1.36,length(VERTEX-pocket.xyz)/pocket.w);
    for (int i=0; i<12; ++i) {
        if (centres[i].w<=0.0) break;
        vec3 delta = VERTEX-centres[i].xyz;
        vec3 reach = abs(spin_by(spins[i],delta));
        vec3 a = sizes[i].xyz;
        vec3 r = max(vec3(0.0),reach-a*vec3(0.86,0.89,0.88));
        float dist = length(r);
        float penumbra = max(0.076,a.y*0.51);
        contact = min(contact,smoothstep(0.0,penumbra,dist));
    }
}

void fragment() {
    vec3 p = bed_p*0.54+crop.z;
    vec3 f = bed_n*bed_n;
    f *= f;
    f /= max(0.0001,dot(f,vec3(1.0)));
    vec3 scan = f.x*texture(ore,p.yz).rgb + f.y*texture(ore,p.xz).rgb + f.z*texture(ore,p.xy).rgb;
    vec2 uv = vec2(p.x+0.54*p.z,p.y-0.73*p.z-0.15*p.x);
    vec3 marble = texture(vein,uv*vec2(0.73,1.21)).rgb;
    vec3 bump = texture(relief,uv*1.63).xyz*2.0-1.0;
    vec3 d = du*bump.x+dv*bump.y;
    // A second scale of grit breaks up broader, cleaved faces.
    vec3 dust = texture(ore,uv*vec2(1.54,2.63)).rgb;
    scan = 0.63*scan+0.37*dust;
    NORMAL = normalize(NORMAL+(d-NORMAL*dot(d,NORMAL))*0.61);
    vec3 color = stone_color(bed_p,scan,marble,COLOR.r,COLOR.g);
    float layer = 0.5+0.5*sin(fold_at(bed_p)*53.0+2.7*marble.r+crop.z);
    float side = smoothstep(-0.67,0.10,bed_p.y);
    color *= clamp(0.764+0.31*bump.z+0.47*bump.y-0.38*bump.x,0.21,1.51);
    float spot = 0.52+0.66*layer;
    if (COLOR.b>0.22) {
        vec3 schiller = mix(vec3(0.112,0.120,0.132),vec3(0.30,0.193,0.091),COLOR.r);
        float sheen = smoothstep(0.56,0.88,COLOR.b);
        float striae = smoothstep(0.04,0.48,dust.r+0.47*marble.g);
        vec3 flake = schiller*(0.17+1.03*COLOR.g)*(0.33+0.71*striae+0.44*bump.y);
        color = mix(color,flake,0.58+0.29*sheen);
        color *= 0.31+0.91*COLOR.g;
    }
    float light = (0.092+0.908*contact)*(0.53+0.49*side);
    if (limonite) {
        stain_rock(bed_p.y,contact,1.0-side,1.0-layer,scan,dust.r,
                   0.5-0.5*bump.y,layer,marble.r,color,light);
    }
    ALBEDO = color*light;
    ROUGHNESS = 0.91-0.17*spot-0.23*COLOR.b;
    SPECULAR = (0.069+0.087*spot+0.14*COLOR.b)*light;
}

shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/astra/galena_light.gdshaderinc"
uniform mat3 strata;
uniform vec3 shift;
uniform vec4 fresh : source_color;
uniform vec4 rind : source_color;
uniform float lamination = .5;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : repeat_enable, filter_linear_mipmap;

varying vec3 site;
varying vec3 local_n;
varying vec3 ground;
varying float contact;

void vertex() {
    site = strata*VERTEX + shift;
    ground = VERTEX;
    local_n = strata*NORMAL;
    contact = min(guest_shadow(VERTEX),root_shadow(VERTEX));
    for (int i=0;i<8;i++) {
        vec4 c = centers[i];
        if (c.w<=0.0) break;
        vec4 size = spans[i];
        vec3 p = unspin(spins[i],VERTEX-c.xyz+vec3(-.018,.036,.012));
        float a = gap_to(p,size.xyz,c.w);
        if (tablets[i]>0.) a = max(a,(abs(p.x+p.y+p.z)-size.x*tablets[i])*.57735);
        float d = smoothstep(-.061,.059+.416/size.w,a);
        contact = min(contact,d);
    }
}

vec3 split(sampler2D scan, vec3 w, vec3 p) {
    return texture(scan,p.zy).rgb*w.x+texture(scan,p.xz).rgb*w.y+texture(scan,p.xy).rgb*w.z;
}

void fragment() {
    vec3 n = abs(normalize(local_n));
    vec3 w = n*n;
    w *= w;
    w /= max(.001,w.x+w.y+w.z);
    vec3 tile = site*vec3(.91,1.12,.97);
    // Dry, granular fractures. The same normal field is projected on
    // all three axes and projected back into the plane of the rock.
    vec3 outcrop = split(stone,w,tile);
    vec3 fines = split(stone,w,tile*3.13+vec3(.21,.56,.67));
    vec2 a = 2.*texture(relief,tile.zy).rg-1.;
    vec2 b = 2.*texture(relief,tile.xz).rg-1.;
    vec2 c = 2.*texture(relief,tile.xy).rg-1.;
    vec3 rough = vec3(0.,a.y,a.x)*w.x + vec3(b.x,0.,b.y)*w.y + vec3(c,0.)*w.z;
    vec3 face = normalize(local_n);
    rough -= dot(rough,face)*face;
    vec3 slope = transpose(strata)*rough;
    mat3 camera = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    NORMAL = normalize(NORMAL+.87*(camera*slope)*inversesqrt(dot(camera[0],camera[0])));
    float layer = dot(outcrop,vec3(.27,.53,.2))-.464;
    float grit = dot(fines,vec3(.27,.53,.2))-.464;
    float height = site.y + .078*layer+.032*grit;
    float shear = sin(height*29.+2.13*layer)+.32*sin(height*76.);
    float edge = 1.-smoothstep(.023,.16,abs(shear+.34*layer));
    float quartz = edge*smoothstep(-.09,.18,layer+.43*grit)*lamination;
    float crust = smoothstep(.16,1.03,COLOR.r+.65*grit+.78*layer+.15*shear*lamination);
    vec3 color = mix(fresh.rgb,rind.rgb,crust);
    float rust = smoothstep(.115,.36,outcrop.r-outcrop.b+.24*grit);
    color *= mix(vec3(1.),vec3(1.05,.879,.716),rust);
    float light = clamp(.686+1.74*layer+1.29*grit+.079*shear*lamination+.231*(COLOR.g-.5),.225,1.38);
    vec2 at = .5+ground.xz*roof_scale;
    vec3 surface = textureLod(roof,at,.54).rgb;
    float blocked = .48*surface.g+.34*textureLod(roof,at,1.83).g+.18*textureLod(roof,at,3.0).g;
    float shade = blocked*(1.-smoothstep(.027,.22,surface.r-.65-ground.y));
    float ao = (.212+.788*contact)*pow(COLOR.a,1.21)*COLOR.b*(1.0-.68*shade);
    vec3 grain = mix(color,fresh.rgb,.18*smoothstep(.04,.21,grit)+.47*quartz);
    float pit = .78+.22*smoothstep(-.215,.096,layer+grit*.72);
    ALBEDO = grain*(light+.126*quartz)*ao*pit;
    ROUGHNESS = .87+.103*crust;
    SPECULAR = .093*ao;
}

shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/astra/trilobite_vein.gdshaderinc"

uniform sampler2D sediment : filter_linear_mipmap,repeat_enable;
uniform sampler2D boulder : filter_linear_mipmap,repeat_enable;
uniform sampler2D spar : filter_linear_mipmap,repeat_enable;
uniform sampler2D contact : filter_linear_mipmap,repeat_disable;
uniform vec3 rock : source_color;
uniform vec3 oxide : source_color;
uniform vec3 fresh : source_color;
uniform vec2 grain;
uniform vec2 strike;
uniform float uv_scale;
uniform mat4 undo;

varying vec3 pos;
varying vec3 norm;
varying vec3 place;

void vertex() {
    place = VERTEX;
    pos = (undo*vec4(VERTEX,1.0)).xyz;
    norm = mat3(undo)*NORMAL;
}

vec3 blend_map(sampler2D tx, vec3 q, vec3 weight) {
    return texture(tx,q.xy).rgb*weight.z + texture(tx,q.yz).rgb*weight.x
            + texture(tx,q.zx).rgb*weight.y;
}

void fragment() {
    vec3 n = normalize(norm);
    vec3 w = n*n;
    w *= w;
    w /= max(0.001,dot(w,vec3(1.0)));
    vec3 p = pos+vec3(grain,grain.y-grain.x);
    vec3 chips = blend_map(boulder,p*0.36,w);
    vec3 grit = blend_map(sediment,p.zxy*0.48,w.zxy);
    vec3 waves = blend_map(spar,p*0.32,w);
    float side = COLOR.a;
    float clay = dot(chips,vec3(0.51,0.36,0.13));
    float powder = dot(grit,vec3(0.37,0.41,0.22));
    float breakage = clamp((clay-0.60)*3.65+0.54,0.0,1.0);
    float width = pos.z+0.049*dot(pos.xy,strike)+0.051*(waves.r-0.5)+0.013*(clay-0.43);
    float layer = abs(fract(10.27*width+0.27*waves.r)-0.5);
    float lamina = side*(1.0-smoothstep(0.01,0.096,layer));
    float crust = smoothstep(0.18,1.04,COLOR.g*0.76+0.54*(1.0-waves.r)+0.23*(1.0-breakage));
    float edge = clamp(1.25*side+0.47*waves.r-0.45*crust-0.16,0.0,1.0);
    float dist = dot(pos.xy,strike)+0.13*waves.r+0.016*clay;
    float crack = abs(fract(0.906*dist+0.3*grain.x)-0.5);
    float cut = (1.0-smoothstep(0.002,0.011,crack))*smoothstep(0.36,0.64,waves.r);
    float relief = (0.010+0.007*side)*clay+0.008*powder-0.002*cut-0.0016*lamina;
    vec3 dx = dFdx(pos);
    vec3 dy = dFdy(pos);
    vec3 tx = cross(dy,n);
    vec3 ty = cross(n,dx);
    float det = dot(dx,tx);
    vec3 bump = (tx*dFdx(relief)+ty*dFdy(relief))*sign(det)/max(0.00000001,abs(det));
    vec3 facet = normalize(cross(dx,dy))*sign(det);
    vec3 local = normalize(mix(n,facet,0.23+0.53*side)-bump);
    NORMAL = normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*transpose(mat3(undo))*local);
    vec2 uv = pos.xy*uv_scale+0.5;
    float shadow = textureLod(contact,uv,1.12).r;
    float penumbra = textureLod(contact,uv+vec2(-0.006,0.007),2.88).r;
    float shade = COLOR.r*(1.0-COLOR.b*min(0.92,shadow*0.59+penumbra*0.49));
    vec3 albedo = mix(rock,oxide,crust*0.81);
    albedo = mix(albedo,fresh,edge*(0.62+0.31*breakage));
    albedo *= (0.41+0.86*breakage)*(0.59+0.85*powder);
    albedo *= (0.81+0.31*waves.r)*(1.0-lamina*0.26-cut*0.59);
    if (seam.w>0.0) {
        vec4 vein = spar_vein(spar,place);
        albedo = mix(albedo,vein.rgb,vein.a*0.93);
    }
    ALBEDO = albedo*pow(shade,1.44);
    AO = shade;
    SPECULAR = 0.145*shade;
    ROUGHNESS = 0.94-0.12*breakage;
}

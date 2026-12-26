shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D tent : repeat_enable, filter_linear_mipmap;
uniform sampler2D steps : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float phase;
uniform float steel;
uniform float exposure = 1.0;
uniform vec3 ground = vec3(0.19,0.11,0.065);
#include "res://shaders/astra/hematite_shadow.gdshaderinc"

varying vec3 site;
varying flat vec4 basis_role;
varying vec4 habit;

void vertex() {
    site = VERTEX;
    basis_role = vec4(normalize(mat3(MODELVIEW_MATRIX)*CUSTOM0.xyz),CUSTOM0.w);
    habit = CUSTOM1;
}

// A finite radiance field. The same light moves across a whole face, then
// breaks at a rim. Store sqrt(L/8), so the narrow windows can reflect white.
vec3 light_field(vec3 direction, float lod) {
    vec3 r = normalize(direction);
    vec2 uv = vec2(0.5+atan(r.x,r.z)*0.15915494,0.5-asin(clamp(r.y,-1.0,1.0))*0.31830989);
    float band = 0.0014*exp2(lod);
    uv.y = clamp(uv.y,band,1.0-band);
    vec3 lamp = textureLod(tent,uv,lod).rgb;
    return lamp*lamp*8.0;
}

// Gradually exchange the environment for light returned by another face.
// Alpha coverage and distance soften the silhouette of the secondary ray.
vec3 neighbour(vec3 light, vec3 n, vec3 ray, mat3 view, float blur) {
    vec3 start = site*voxel.w+voxel.xyz+1.34*HEM_STEP*n;
    vec3 d = ray*HEM_STEP;
    vec4 near = vec4(0.0);
    float pass = 1.0;
    for (int i=0; i<9; i++) {
        float t = float(i);
        vec4 tap = textureLod(field,start+d*(1.02+t*(0.91+0.094*t)),0.0);
        float weight = pass*(1.0-t*0.066);
        near += tap*weight;
        pass *= 1.0-tap.a;
    }
    vec3 sum = near.rgb-vec3(0.5)*near.a;
    vec3 other = sum*inversesqrt(max(0.00001,dot(sum,sum)));
    vec3 bounce = light_field(view*(reflect(ray,other)+site*0.29),blur+1.14);
    float mirror = smoothstep(0.125,0.39,length(sum)/max(0.01,near.a));
    vec3 second = mix(ground*0.62,0.013+0.21*bounce,mirror);
    return mix(light,second,min(near.a*1.18,0.96));
}

vec3 tarnish(float depth) {
    vec3 c = mix(vec3(0.41,0.18,0.04),vec3(0.37,0.057,0.055),smoothstep(0.12,0.33,depth));
    c = mix(c,vec3(0.19,0.056,0.29),smoothstep(0.28,0.47,depth));
    c = mix(c,vec3(0.037,0.12,0.41),smoothstep(0.44,0.64,depth));
    c = mix(c,vec3(0.039,0.34,0.35),smoothstep(0.57,0.82,depth));
    return mix(c,vec3(0.32,0.34,0.095),smoothstep(0.82,1.,depth));
}

void fragment() {
    mat3 mv = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    mat3 view = mv*inversesqrt(dot(mv[0],mv[0]));
    vec3 t = normalize(basis_role.xyz-dot(basis_role.xyz,NORMAL)*NORMAL);
    vec3 b = normalize(cross(NORMAL,t));
    float role = basis_role.w;
    float bevel = 1.0-step(0.5,abs(role-1.0));
    float side = 1.0-step(0.5,abs(role-2.0));
    float worn = COLOR.g;
    float salt = COLOR.r;
    float layer = COLOR.b;
    float radius = habit.x;
    float leaf = habit.y;
    float powder = habit.z;
    vec2 xy = UV*vec2(0.94,1.0+2.6*side);
    vec2 anchor = vec2(salt,layer)*1.47;
    vec4 growth = texture(steps,xy*0.53+anchor);
    vec4 fine = texture(steps,xy*1.96+anchor.yx);
    vec4 stain = texture(steps,xy*0.29+vec2(phase,0.2)+0.27*anchor);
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
    vec3 n = normalize(NORMAL+t*flow.x+b*flow.y);
    vec3 local_n = transpose(view)*NORMAL;
    vec3 key = transpose(view)*normalize(vec3(-0.49,0.78,0.58));
    float ao = contacts(site,local_n,key)*COLOR.a;
    vec3 ray = reflect(-VIEW,n);
    vec3 local_ray = transpose(view)*ray;
    float nv = clamp(dot(n,VIEW),0.0,1.0);
    float fresnel = pow(1.0-nv,5.0);
    float lod = clamp(1.12+2.9*rough*worn+0.64*side+0.78*pits-0.33*bevel,0.4,4.7);
    vec3 sky = light_field(ray+view*site*0.33,lod);
    sky = neighbour(sky,local_n,local_ray,view,lod);
    vec3 graphite = mix(vec3(0.091,0.101,0.124),vec3(0.316,0.332,0.363),
        clamp(steel*0.54+salt*0.32+0.23*(1.0-cloud)+0.095*bevel,0.0,1.0));
    graphite *= mix(vec3(0.86,0.955,1.13),vec3(1.07,0.998,0.907),layer*0.87);
    float oxide = smoothstep(0.57,0.815,cloud+0.096*shell+0.036*worn);
    graphite = mix(graphite,vec3(0.224,0.121,0.073),oxide*0.54);
    if (habit.w>0.0) {
        float bath = 0.51*radius+0.27*layer+0.23*salt+0.84*(cloud-0.51)+0.24*(1.0-nv);
        float mask = habit.w*smoothstep(0.25,0.625,cloud+0.18*radius);
        graphite = mix(graphite,tarnish(bath),mask);
    }
    float trace = clamp(1.0+0.69*(growth.b-0.52)+0.23*(fine.b-0.49)-0.15*pits+0.077*flutes*side+0.12*step_edge,0.33,1.38);
    float red = clamp(leaf*(0.43+0.74*radius+0.68*(growth.a-0.5)),0.0,1.0);
    graphite = mix(graphite,vec3(0.093,0.031,0.024),red);
    vec3 metal = mix(graphite,vec3(0.84,0.88,0.96),fresnel);
    vec3 light = sky*metal*trace;
    light /= 1.0+0.37*light;
    // Thin hematite transmits the red end of the spectrum. Thickness
    // grows with distance from the broken edge and at grazing incidence.
    float path = (1.0-0.55*radius+0.29*(stain.a-0.5))/max(0.36,0.73+0.27*nv);
    vec3 passed = exp(-vec3(2.65,10.6,14.4)*path);
    light += passed*red*red*(0.071+0.91*cloud+0.19*bevel)*(0.48+0.52*nv);
    light += vec3(0.004,0.0045,0.0054);
    light *= exposure*ao;
    NORMAL = n;
    ALBEDO = mix(0.049*metal,vec3(0.31,0.034,0.018),powder)*ao;
    ROUGHNESS = mix(clamp(0.22+lod*0.055,0.19,0.54),0.94,powder);
    METALLIC = 1.0-powder;
    EMISSION = light*(1.0-powder);
}

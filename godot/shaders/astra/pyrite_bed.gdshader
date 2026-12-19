shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D boulder : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D cracks : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
uniform vec3 up;
uniform vec4 solids[8];
uniform vec4 spins[8];
uniform vec4 cuts[8];
uniform vec4 solar;
uniform vec4 barite;
uniform vec4 pockets[6];
uniform mat3 strata;
uniform vec3 base;
uniform vec2 strike;
uniform float phase;

varying vec3 site;
varying vec3 local_n;
varying flat vec3 u;
varying flat vec3 v;
varying float contact;

vec3 unspin(vec4 q, vec3 w) {
    return w+2.0*cross(q.xyz,cross(q.xyz,w)-q.w*w);
}

// Contact follows the actual growth planes rather than a round shadow.
// The upper bed is subdivided finely enough to interpolate it per vertex.
void vertex() {
    site = strata*VERTEX;
    local_n = strata*NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX)*transpose(strata);
    u = normalize(m*vec3(1.0,0.0,0.41));
    v = normalize(m*vec3(-0.17,1.0,-0.83));
    contact = 1.0;
    for (int i=0;i<8;i++) {
        vec4 c = solids[i];
        if (c.w<=0.0) break;
        vec4 cut = cuts[i];
        vec3 p = abs(unspin(spins[i],VERTEX-c.xyz+0.078*c.w*up));
        vec3 norm = p+cut.y*p.yzx;
        float d = max(max(norm.x,norm.y),norm.z)-c.w*cut.z;
        if (cut.x>0.92) d = max(d,max(max(p.x,p.y),p.z)-c.w);
        d = max(d,(dot(p,vec3(1.0))-cut.w*c.w)*0.58);
        contact = min(contact,smoothstep(-0.033,0.052+c.w*0.49,d));
    }
    for (int i=0;i<6;i++) {
        vec4 bud = pockets[i];
        if (bud.w<=0.0) break;
        contact = min(contact,smoothstep(0.76,2.1,length(VERTEX-bud.xyz)/bud.w));
    }
    if (solar.w>0.0) {
        float gap = length(site.xz-solar.xz)-solar.w;
        contact *= mix(1.0,smoothstep(-0.22,0.028,gap),smoothstep(-0.164,-0.05,site.y));
    }
    if (barite.w>0.0) {
        contact *= smoothstep(0.25,1.37,length(VERTEX-barite.xyz)/barite.w);
    }
}

float mean3(vec3 a) { return dot(a,vec3(0.27,0.52,0.21)); }

void fragment() {
    vec3 n = normalize(local_n);
    vec3 p = site * vec3(0.52,0.71,0.60) + phase;
    vec3 weights = n*n;
    weights *= weights;
    weights /= dot(weights,vec3(1.0));
    vec3 scan = weights.x*texture(boulder,p.zy).rgb + weights.y*texture(boulder,p.xz).rgb
        + weights.z*texture(boulder,p.xy).rgb;
    vec2 uv = vec2(p.x+0.41*p.z,p.y-0.83*p.z-0.17*p.x);
    vec3 fissure = texture(cracks,uv*0.94).rgb;
    vec3 dust = texture(grit,uv*1.27).xyz*2.0-1.0;
    vec3 slope = u*dust.x+v*dust.y;
    NORMAL = normalize(NORMAL+(slope-dot(slope,NORMAL)*NORMAL)*0.74);
    float flake = mean3(scan);
    float split = mean3(fissure);
    float fresh = smoothstep(0.08,0.93,COLOR.r+0.75*(split-0.24));
    float layer = site.y+dot(site.xz,strike)+0.087*(split-0.25)+0.204*(flake-0.13);
    float kink = sin(3.57*site.x-2.67*site.z+phase)+0.37*sin(7.43*site.z+0.43*phase);
    layer += 0.048*kink+0.009*dust.x;
    float band = sin(layer*32.1+phase)+0.36*sin(layer*97.6+0.25*phase)+0.27*sin(layer*11.3);
    float shell = 0.55*layer+0.174*site.z-0.138*site.x+0.1*split+0.03*phase;
    float vein = 1.0-smoothstep(0.002,0.032,abs(shell+0.18));
    float slip = 1.0-smoothstep(0.0,0.016,abs(sin((layer-0.28)*8.15+phase))*0.136);
    float clay = smoothstep(0.102,0.254,scan.r-scan.b+0.064*(dust.y+split));
    vec3 earthy = mix(base,vec3(0.106,0.063,0.032),clay*0.48);
    vec3 colour = mix(earthy,base*1.09+0.012,fresh);
    colour = mix(colour,vec3(0.354,0.324,0.257),vein*(0.37+split));
    colour *= clamp(0.15+4.18*flake,0.19,1.59)*clamp(0.38+2.06*split,0.21,1.49);
    colour *= clamp(0.91+0.112*band-0.43*slip+0.51*dust.y-0.42*dust.x,0.28,1.39);
    colour *= (0.27+0.85*COLOR.g+0.055*COLOR.b);
    float shade = smoothstep(-0.41,0.053,site.y);
    colour *= mix(vec3(0.76,0.77,0.72),vec3(0.42,0.53,0.48),shade);
    ALBEDO = colour*(0.029+0.971*contact*contact);
    SPECULAR = 0.053+0.059*fresh;
    ROUGHNESS = 0.91-0.17*fresh;
}

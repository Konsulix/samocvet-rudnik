shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_lambert;

#include "res://shaders/astra/sulphur_wall.gdshaderinc"
uniform sampler2D blocks : repeat_enable, filter_linear_mipmap;
uniform vec4 centers[48];
uniform int count;
uniform vec3 crust;
uniform vec3 rust;
uniform vec3 strata;
uniform float bowl;
uniform vec2 radii;
varying vec3 site;
varying vec3 plane;
varying float ao;
varying float top;

void vertex() {
    site = VERTEX;
    plane = NORMAL;
    top = dot(vec3(-tilt.x,1.0,-tilt.y),site);
    float dim = 1.0;
    float shadow = 1.0;
    for (int j=0; j<min(count,24); j++) {
        vec4 peer = centers[j];
        vec3 delta = peer.xyz-site;
        vec3 lamp = vec3(-0.49,0.81,0.31);
        float along = clamp(dot(delta,lamp),0.0,peer.w*1.65);
        float v = length(delta-lamp*along);
        shadow = min(shadow,0.48+0.52*smoothstep(peer.w*0.49,peer.w*1.12+0.119,v));
        dim = min(dim,0.12+0.88*smoothstep(0.45*peer.w,1.07*peer.w+0.098,length(delta)));
    }
    ao = dim*(0.39+0.61*shadow);
}

void fragment() {
    vec3 n = normalize(plane);
    vec3 blend = n*n;
    blend *= blend;
    blend /= dot(blend,vec3(1.0));
    vec3 p = site*0.63;
    vec3 vein = texture(blocks,p.zy+offset_uv).rgb*blend.x
          + texture(blocks,p.xz-offset_uv.yx).rgb*blend.y
          + texture(blocks,p.xy+offset_uv.yx).rgb*blend.z;
    vec3 q = site*0.51;
    vec3 grit = texture(rock,q.zy+offset_uv.yx).rgb*blend.x
          + texture(rock,q.xz-offset_uv).rgb*blend.y
          + texture(rock,q.xy+offset_uv).rgb*blend.z;
    vec3 chip = texture(rock,vec2(p.x-p.z,p.y+0.84*p.z)*2.12+offset_uv).rgb;
    float h = dot(strata,site)+0.183*(grit.r-0.45)+0.058*(vein.r-0.65);
    float strat = (sin(h*23.0+offset_uv.x*16.0)+0.43*sin(h*43.0-1.2))*(0.69-0.39*bowl);
    float dust = smoothstep(0.21,0.88,COLOR.g*0.58+0.35*grit.b+0.11*strat+0.28*(0.58-COLOR.r));
    float speck = smoothstep(0.19,0.38,1.63*(grit.r-grit.b)+0.23*strat+chip.r*0.27-0.14);
    float fracture = clamp((vein.g-0.41)*2.29,0.06,1.45);
    float amber = speck*(0.04+0.43*dust)*smoothstep(0.11,0.65,grit.r+offset_uv.x*0.48-0.29);
    vec3 clay = mix(mix(fresh,crust,dust),rust,amber);
    float layers = 1.0+0.069*strat+0.22*(1.0-smoothstep(0.0,0.016,abs(h+0.19)));
    float value = max(0.2,(grit.g+chip.g*0.36)*2.49-0.29);
    value *= mix(0.26+1.12*fracture,0.93,0.41*dust);
    value *= mix(0.58,1.07,smoothstep(-0.68,-0.01,top))*(0.32+0.97*COLOR.r);
    vec3 tint = clay*value*layers;
    vec4 cover = textureLod(bed,site.xz/map_width+0.5,0.0);
    float upper = 1.0-smoothstep(0.08,0.19,abs(site.y-cover.r));
    float shadow = mix(1.0,cover.b*(1.0-0.82*abs(cover.a)),upper);
    float throat = 1.0-smoothstep(0.16,0.62,length(site.xz/radii)+0.31*(grit.x-0.45));
    shadow *= 1.0-0.88*bowl*throat*upper;
    tint *= ao*shadow;
    tint += vec3(0.052,0.036,0.002)*(1.0-ao)*ao*max(n.y,0.0)*shadow;
    ALBEDO = tint;
    ROUGHNESS = 0.96;
    SPECULAR = 0.0;
    AO = 0.48+0.52*ao;
}

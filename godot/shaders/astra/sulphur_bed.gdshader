shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_lambert;

#include "res://shaders/astra/sulphur_wall.gdshaderinc"
uniform sampler2D blocks : repeat_enable, filter_linear_mipmap;
uniform sampler2D chisel : repeat_enable, filter_linear_mipmap;
uniform vec4 centers[48];
uniform int count;
uniform vec3 crust;
uniform vec3 rust;
uniform vec3 strata;
uniform float bowl;
uniform bool overhang;
uniform vec2 radii;
varying vec3 site;
varying vec3 plane;
varying flat mat3 axes;
varying float ao;
varying float top;

void vertex() {
    site = VERTEX;
    plane = NORMAL;
    axes = mat3(MODELVIEW_MATRIX);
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
    vec3 blend = mix(vec3(UV.x,max(0.0,1.0-UV.x-UV.y),UV.y),n*n,0.17);
    blend *= blend;
    blend /= dot(blend,vec3(1.0));
    vec3 p = site*0.43;
    vec3 vein = texture(blocks,p.zy+offset_uv).rgb*blend.x
          + texture(blocks,p.xz-offset_uv.yx).rgb*blend.y
          + texture(blocks,p.xy+offset_uv.yx).rgb*blend.z;
    vec3 q = site*0.54;
    vec3 grit = texture(rock,q.zy+offset_uv.yx).rgb*blend.x
          + texture(rock,q.xz-offset_uv).rgb*blend.y
          + texture(rock,q.xy+offset_uv).rgb*blend.z;
    vec2 nx = texture(chisel,q.zy+offset_uv.yx).rg*2.0-1.0;
    vec2 ny = texture(chisel,q.xz-offset_uv).rg*2.0-1.0;
    vec2 nz = texture(chisel,q.xy+offset_uv).rg*2.0-1.0;
    vec3 wrinkle = vec3(0,-nx.y,nx.x)*blend.x+vec3(ny.x,0,-ny.y)*blend.y+vec3(nz.x,-nz.y,0)*blend.z;
    vec3 chip = texture(rock,vec2(p.x-p.z,p.y+0.84*p.z)*2.36+offset_uv).rgb;
    float h = dot(strata,site)+0.076*(grit.r-0.45)+0.041*(vein.r-0.65);
    float strat = (sin(h*23.0+offset_uv.x*16.0)+0.43*sin(h*43.0-1.2))*(0.69-0.39*bowl);
    float dust = smoothstep(0.21,0.88,COLOR.g*0.57+0.38*grit.b+0.11*strat+0.29*(0.58-COLOR.r));
    float speck = smoothstep(0.19,0.38,1.63*(grit.r-grit.b)+0.23*strat+chip.r*0.27-0.14);
    float fracture = clamp((vein.g-0.41)*2.29,0.06,1.45);
    float amber = speck*(0.04+0.43*dust)*smoothstep(0.11,0.65,grit.r+offset_uv.x*0.48-0.29);
    vec3 clay = mix(mix(fresh,crust,dust),rust,amber);
    float seam = abs(h+0.19+offset_uv.x*0.24+0.068*(chip.r-0.53));
    float layers = 1.0+0.057*strat+0.32*(1.0-smoothstep(0.001,0.013,seam));
    float value = clamp((grit.g+chip.g*0.45)*2.3-0.31,0.27,1.66);
    value *= mix(0.44+0.77*fracture,0.94,0.27*dust);
    value *= mix(0.58,1.07,smoothstep(-0.68,-0.01,top))*(0.32+0.97*COLOR.r);
    vec3 tint = clay*value*layers;
    vec4 cover = textureLod(bed,site.xz/map_width+0.5,0.0);
    float upper = COLOR.b;
    float shadow = mix(1.0,cover.b*(1.0-0.82*abs(cover.a)),upper);
    float throat = 1.0-smoothstep(0.16,0.62,length(site.xz/radii)+0.31*(grit.x-0.45));
    shadow *= 1.0-0.88*bowl*throat*upper;
    tint *= ao*shadow;
    tint += vec3(0.052,0.036,0.002)*(1.0-ao)*ao*max(n.y,0.0)*shadow;
    vec3 bump = n+(0.56+0.32*dust)*(wrinkle-dot(wrinkle,n)*n);
    NORMAL = normalize(axes*bump);
    ALBEDO = tint;
    EMISSION = 0.046*tint;
    if (overhang) {
        // The underside picks up the filtered light of the yellow
        // dipyramids below it. Keep the unoccupied rim in cool shade.
        float bounce = upper*(0.15+0.85*cover.b)*(1.0-ao)*value;
        EMISSION += vec3(0.079,0.049,0.006)*bounce*(0.53+0.47*ao);
    }
    ROUGHNESS = 0.96;
    SPECULAR = 0.0;
    AO = 0.48+0.52*ao;
}

// The same host, seen directly and through the peridot's rear facets.
uniform int host = -1;
uniform mat3 bed_inv;
uniform vec3 bed_size;
uniform vec3 bed_seed;
uniform sampler2D bed_top : repeat_disable, filter_linear;
uniform sampler2D grit_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D cleft_map : repeat_enable, filter_linear_mipmap;
// Shared by the actual and refracted lava. One slot per crystal.
uniform vec4 radius[64];
uniform vec4 slopes[64];
uniform vec4 corner[64];
uniform vec4 anchors[64];
uniform vec4 reverse_spin[64];

float upper_surface(vec3 p) {
    vec2 uv=p.xz/(2.96*bed_size.xz)+vec2(0.5);
    float h=textureLod(bed_top,uv,0.0).r;
    return (h*255.0-193.0)*bed_size.y/79.0;
}

float bed_limit(vec3 origin,vec3 ray,float limit) {
    if (host<0) return 32.0;
    vec3 p=bed_inv*origin;
    vec3 d=bed_inv*ray;
    if (d.y>=-0.009 || p.y+limit*d.y>0.38*bed_size.y) return 32.0;
    float t=clamp(-p.y/d.y,0.0,limit);
    t=clamp((upper_surface(p+t*d)-p.y)/d.y,0.0,limit);
    float h=upper_surface(p+t*d);
    if (h< -2.37*bed_size.y) return 32.0;
    return max(0.0,(h-p.y)/d.y);
}

vec3 minerals(float fresh,float warm,float brightness) {
    vec3 heart=vec3(0.122,0.146,0.172);
    vec3 skin=vec3(0.123,0.095,0.071);
    if (host==1) {
        heart=vec3(0.47,0.437,0.373);
        skin=vec3(0.217,0.15,0.111);
    } else if (host==2) {
        heart=vec3(0.247,0.14,0.103);
        skin=vec3(0.092,0.051,0.047);
    }
    vec3 base=mix(skin,heart,fresh);
    return mix(base,vec3(0.25,0.116,0.041),warm*0.31)*brightness;
}

vec3 foot_colour(vec3 point) {
    vec3 p=bed_inv*point;
    vec3 ground=textureLod(grit_map,p.xz*0.48+bed_seed.xy,2.4).rgb;
    float vein=textureLod(cleft_map,p.xz*0.72+bed_seed.zy,2.4).g;
    return minerals(0.75,0.30,0.64*ground.g*vein*3.1);
}

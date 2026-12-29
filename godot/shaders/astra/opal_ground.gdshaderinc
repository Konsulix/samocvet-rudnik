uniform sampler2D boulder : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D bumps : repeat_enable, filter_linear_mipmap;
uniform mat3 strata;
uniform vec3 rock_shift;
uniform vec3 fresh;
uniform vec3 heart;
uniform vec3 crust;

vec3 grains(vec3 p, vec3 w) {
    return texture(boulder,p.zy).rgb*w.x+texture(boulder,p.xz).rgb*w.y+texture(boulder,p.xy).rgb*w.z;
}

vec3 ground(vec3 sample_point, vec3 geometric_normal, vec4 data, vec2 uv, bool seam, inout vec3 normal) {
    vec3 n = normalize(geometric_normal);
    vec3 w = n*n;
    w = w*w / max(0.00001,dot(w,w));
    vec3 p = sample_point*0.328+rock_shift;
    vec3 scan = grains(p,w);
    vec3 grit = grains(2.85*p.yzx,w.yzx);
    vec4 dust = texture(silt,(sample_point.xy+sample_point.z*vec2(-0.49,0.84))*0.73+rock_shift.yz);
    vec3 plate = texture(bumps,p.zy).bgr-vec3(1.0,0.5,0.5);
    plate = plate*w.x+(texture(bumps,p.xz).rbg-vec3(0.5,1.0,0.5))*w.y
        +(texture(bumps,p.xy).rgb-vec3(0.5,0.5,1.0))*w.z;
    plate -= dot(plate,n)*n;
    float split = smoothstep(0.03,0.24,scan.g+0.12*grit.b);
    float flux = 0.74*scan.r+0.85*grit.g+0.37*dust.b;
    float cover = smoothstep(0.18,0.81,data.g+0.59*(dust.r-0.5)+0.79*(scan.r-0.24));
    float bed = uv.y+0.067*(dust.g-0.5)+0.041*(scan.g-0.2)+0.023*(dust.b-0.5);
    float band = abs(sin(18.9*bed+rock_shift.x*5.3+2.7*dust.r));
    float thread = (1.0-smoothstep(0.013,0.119,band))*smoothstep(0.21,0.64,dust.g);
    float joint = smoothstep(0.007,0.226,uv.x-0.017*dust.g);
    float contact = 1.0-smoothstep(0.002,0.053,uv.x-0.015*dust.b);
    float clay = smoothstep(0.31,0.75,dust.r+0.43*scan.g-0.32*grit.r);
    vec3 matrix = mix(fresh,heart,0.25+0.65*clay);
    float opened = 1.0-smoothstep(0.08,0.367,data.g+0.19*dust.g);
    matrix = mix(matrix,fresh*(0.76+0.31*scan.g),opened*0.69);
    matrix = mix(matrix,crust,cover*(0.39+0.57*split));
    matrix = mix(matrix,fresh*1.65,thread*0.45);
    matrix = mix(matrix,heart*0.73,data.b*0.56);
    float value = clamp(2.12*flux-0.054,0.31,1.57)*(0.56+0.54*split);
    value = mix(value,0.68+0.33*dust.g+0.27*grit.b,opened*0.51);
    float occlusion = data.r*(0.65+0.35*joint)*(1.0-0.49*contact);
    if (seam) {
        float lips = 1.0-smoothstep(0.0,0.036,abs(bed+0.018));
        float echo = 1.0-smoothstep(0.002,0.014,abs(bed-0.057+0.062*(dust.g-0.5)));
        matrix = mix(matrix,vec3(0.49,0.35,0.205),lips*0.46+echo*0.68);
        occlusion = data.r*(0.57+0.43*smoothstep(-0.02,0.097,bed));
    } else {
        float suture = abs(uv.x-0.047+0.051*(dust.r-0.5)+0.081*(scan.g-0.18)+0.034*(dust.b-0.4));
        float ochre = (1.0-smoothstep(0.004,0.022,suture))*smoothstep(0.22,0.61,dust.r);
        matrix = mix(matrix,vec3(0.54,0.39,0.22),ochre*0.44);
    }
    normal = normalize(normal+frame*transpose(strata)*plate*(0.21+0.52*cover));
    return matrix*value*occlusion*0.73;
}

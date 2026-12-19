uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform float phase;
uniform int rock_type;
uniform vec4 shelf;
uniform vec4 bedding;
uniform vec4 joint;

// Fresh slate, ferruginous dolomite and shell limestone. The crust
// runs over the cut, while the finer filled joints go right through it.
vec3 host_colour(vec3 p, vec3 grain, float silt, float weather, float mottling) {
    float l = dot(grain,vec3(0.31,0.57,0.12));
    float size = clamp(l*2.7+0.12*mottling,0.0,1.0);
    float h = dot(bedding,vec4(p,1.0))+0.135*(silt-0.18)+0.031*(mottling-0.5);
    float vein = dot(joint,vec4(p.x,p.y-dot(p.xz,vec2(shelf.z,-shelf.w)),p.z,1.0));
    vein += 0.081*(l-0.17)+0.074*(silt-0.2);
    float fault = (1.0-smoothstep(0.004,0.023,abs(vein)))*smoothstep(0.23,0.81,mottling);
    float lime = (1.0-smoothstep(0.003,0.017,abs(vein+0.041)))*smoothstep(0.05,0.37,silt);
    float band = smoothstep(-0.061,0.13,h+0.23*(silt-0.17));
    float ooze = smoothstep(0.17,0.44,grain.r-grain.b+0.27*mottling-0.3*silt);
    vec3 body = mix(vec3(0.028,0.036,0.051),vec3(0.19,0.225,0.242),size);
    vec3 rind = mix(vec3(0.095,0.082,0.064),vec3(0.29,0.25,0.205),size);
    vec3 iron = vec3(0.18,0.066,0.028);
    if (rock_type==1) {
        body = mix(vec3(0.081,0.032,0.023),vec3(0.32,0.15,0.077),size);
        rind = mix(vec3(0.094,0.070,0.065),vec3(0.33,0.278,0.25),size);
        iron = vec3(0.32,0.088,0.026);
    } else if (rock_type==2) {
        body = mix(vec3(0.143,0.118,0.084),vec3(0.57,0.50,0.414),size);
        rind = mix(vec3(0.138,0.114,0.093),vec3(0.39,0.32,0.273),size);
        iron = vec3(0.27,0.142,0.064);
    }
    vec3 color = mix(body,rind,weather*(0.6+0.38*mottling));
    color = mix(color,iron,0.54*ooze*band);
    color *= (0.63+0.35*band)*(0.28+3.45*l)*(0.51+2.0*silt);
    color *= 1.0-0.52*fault;
    return mix(color,vec3(0.41,0.36,0.29),0.66*lime);
}

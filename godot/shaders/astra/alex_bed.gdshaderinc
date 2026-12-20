// Root -> exposed bed. The two scans are shared with the view through glass.
uniform mat3 strata;
uniform vec4 crop;
uniform int palette;
uniform sampler2D ore : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D vein : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 centres[12];
uniform vec4 sizes[12];
uniform vec4 spins[12];

vec3 spin_by(vec4 rot, vec3 v) {
    return v+2.0*cross(rot.xyz,cross(rot.xyz,v)+rot.w*v);
}

float fold_at(vec3 p) {
    return p.y+crop.w*p.x+0.12*p.z+0.059*sin(4.5*p.x+2.6*p.z+crop.z);
}

vec3 stone_color(vec3 p, vec3 scan, vec3 breakage, float fresh, float cut) {
    float sand = dot(scan,vec3(0.31,0.56,0.13));
    float crack = dot(breakage,vec3(0.23,0.49,0.28));
    float f = fold_at(p)+0.029*(crack-0.32)+0.067*(sand-0.18);
    float field = sin(f*41.0+crack*3.1)+0.65*sin(f*102.0+2.3*crop.z)+0.48*sin(f*25.6);
    float lamina = smoothstep(-1.06,1.12,field+2.3*(crack-0.28));
    float salt = smoothstep(0.38,0.68,crack+0.32*sand);
    float oxidation = smoothstep(0.034,0.19,breakage.r-breakage.b+scan.r*0.20);
    float seam = 1.0-smoothstep(0.004,0.051,abs(f+0.18+0.064*sin(p.z*6.7+crop.z)+0.052*sand));
    vec3 husk = vec3(0.078,0.068,0.059);
    vec3 bedrock = vec3(0.071,0.081,0.106);
    vec3 light = vec3(0.206,0.209,0.226);
    if (palette==1) {
        husk = vec3(0.204,0.157,0.108);
        bedrock = vec3(0.202,0.174,0.148);
        light = vec3(0.50,0.456,0.358);
    } else if (palette==2) {
        husk = vec3(0.187,0.095,0.046);
        bedrock = vec3(0.105,0.062,0.054);
        light = vec3(0.319,0.219,0.136);
    }
    vec3 stratum = mix(bedrock,light,0.77*lamina+0.22*salt);
    vec3 color = mix(husk,stratum,clamp(fresh*0.47+0.34+crack*0.69,0.0,1.0));
    color = mix(color,vec3(0.216,0.111,0.046),0.73*oxidation*(1.0-fresh*0.73));
    color = mix(color,vec3(0.492,0.426,0.321),seam*(0.39+0.61*salt));
    color *= (0.32+2.32*sand)*(0.42+1.93*crack)*(0.86+0.24*fresh);
    color *= 0.62+smoothstep(0.035,0.30,crack)*0.38;
    return color*(0.79+0.36*cut);
}

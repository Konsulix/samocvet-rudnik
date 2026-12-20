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
    float stroke = (39.0+17.0*sin(crop.z))*f+1.19*breakage.g+0.62*sin(4.3*p.x+crop.z);
    float field = sin(stroke+2.0*crack)+0.52*sin(stroke*2.39+2.3*crop.z)+0.36*sin(f*23.6);
    float lamina = smoothstep(-1.06,1.12,field+2.3*(crack-0.28));
    float salt = smoothstep(0.38,0.68,crack+0.32*sand);
    float oxidation = smoothstep(0.11,0.27,breakage.r-breakage.b+scan.r*0.17);
    float seam = 1.0-smoothstep(0.001,0.034,abs(f+0.18+0.064*sin(p.z*6.7+crop.z)+0.052*sand));
    float split = 1.0-smoothstep(0.002,0.026,abs(f+0.13+0.053*sin(p.z*6.7+crop.z)+0.056*sand));
    vec3 husk = vec3(0.056,0.051,0.050);
    vec3 bedrock = vec3(0.021,0.030,0.041);
    vec3 light = vec3(0.125,0.150,0.174);
    if (palette==1) {
        husk = vec3(0.156,0.141,0.121);
        bedrock = vec3(0.103,0.093,0.091);
        light = vec3(0.478,0.447,0.368);
    } else if (palette==2) {
        husk = vec3(0.115,0.069,0.039);
        bedrock = vec3(0.062,0.035,0.031);
        light = vec3(0.266,0.145,0.075);
    }
    float lenses = smoothstep(0.09,0.54,crack+0.41*sand);
    float bedding = 0.29+0.33*smoothstep(-0.77,0.72,cos(crop.z));
    vec3 stratum = mix(bedrock,light,bedding*lamina+(0.76-bedding)*lenses+0.18*salt);
    vec3 color = mix(husk,stratum,clamp(fresh*0.62+0.34+crack*0.71,0.0,1.0));
    color = mix(color,vec3(0.171,0.071,0.028),0.60*oxidation*(1.0-fresh*0.65));
    color = mix(color,vec3(0.319,0.283,0.228),seam*(0.39+0.46*salt));
    color *= (1.0-0.46*split)*(0.29+2.61*sand)*(0.30+2.11*crack)*(0.83+0.22*fresh);
    color *= 0.53+smoothstep(0.035,0.33,crack)*0.47;
    return color*(0.79+0.36*cut);
}

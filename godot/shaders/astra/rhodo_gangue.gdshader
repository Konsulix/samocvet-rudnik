shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D map_bed : repeat_disable, filter_linear;
uniform sampler2D mist : repeat_enable, filter_linear_mipmap;
varying vec3 site;

void vertex() {
    site = VERTEX;
}

void fragment() {
    vec4 bed = texture(map_bed,site.xz*0.3125+0.5);
    float h = max(0.0,site.y-bed.x);
    float light = clamp(0.46+dot(NORMAL,vec3(-0.41,0.31,0.22)),0.0,1.0);
    float height = clamp(h/max(0.021,UV.x),0.0,1.0);
    float contact = 0.21+0.79*smoothstep(-0.007,0.068,h);
    contact *= 0.43+0.57*smoothstep(-0.01,0.17,bed.w-site.y);
    vec3 vein = texture(mist,site.xy*1.76+site.z*vec2(-1.3,1.06)+COLOR.g).rgb;
    float spark = pow(max(0.0,dot(reflect(-VIEW,NORMAL),vec3(-0.58,0.69,0.43))),18.0);
    float fresnel = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),4.0);
    vec3 shade = mix(vec3(0.21,0.27,0.36),vec3(0.91,0.91,0.88),0.31*height+0.36*vein.r+0.27*COLOR.r);
    float energy = (0.045+0.34*light*light+0.065*vein.g)*(0.56+0.51*height);
    if (COLOR.b>0.5) {
        shade = mix(vec3(0.61,0.045,0.062),vec3(0.91,0.33,0.41),COLOR.r);
        energy *= 0.62+0.69*abs(NORMAL.z);
        fresnel += 0.31*vein.r;
    }
    vec3 silver = vec3(0.89,0.94,1.0)*(0.095*fresnel+spark*0.23+vein.b*0.025);
    ALBEDO = contact*(shade*energy+silver);
}

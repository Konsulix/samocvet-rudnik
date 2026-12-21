shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform int mineral;
uniform vec3 origin;
uniform vec3 up;
uniform float radius;
uniform float salt;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;

varying vec3 local;
void vertex() {
    local = (VERTEX-origin)/radius;
}

vec3 copper(vec3 r) {
    float x = 0.94*r.x-0.321*r.y;
    float y = 0.94*r.y+0.321*r.x;
    float key = (1.-smoothstep(0.081,0.28,abs(y-0.48)))*smoothstep(-0.74,0.13,r.z);
    float side = 1.-smoothstep(0.046,0.155,abs(x-0.31*r.z+0.21));
    float high = 1.-smoothstep(0.031,0.086,abs(x+0.53*y-0.64));
    return vec3(0.089,0.053,0.036)+vec3(0.48,0.41,0.36)*smoothstep(-0.28,0.89,r.y)
        + vec3(1.,0.88,0.77)*(key*1.67+side*0.83)+vec3(1.37,1.58,1.87)*high;
}

void fragment() {
    float y = dot(local,up);
    float ao = mix(0.153,1.,smoothstep(-0.13,0.76,y));
    float rim = 1.0-clamp(dot(VIEW,NORMAL),0.,1.);
    if (mineral==2) {
        float silk = (0.32+0.71*COLOR.r+0.33*COLOR.b)*(0.89+0.54*COLOR.g);
        float light = clamp(0.35+0.57*NORMAL.y-0.27*NORMAL.x+0.46*rim,0.18,1.38);
        vec3 hue = mix(vec3(0.15,0.002,0.009),vec3(0.544,0.018,0.009),COLOR.r);
        ALBEDO = hue*silk*ao*0.67;
        EMISSION = (hue*silk*light*0.73+vec3(0.13,0.017,0.014)*rim)*ao;
        METALLIC = 0.19;
        SPECULAR = 0.23;
        ROUGHNESS = 0.54;
    } else {
        vec2 st = vec2(local.x+0.61*local.z,local.y-0.73*local.z);
        vec4 field = texture(relief,st*0.59+salt);
        float p = field.b+0.27*(COLOR.r-0.5);
        vec3 n = normalize(NORMAL+(field.rgb-0.5)*0.27);
        NORMAL = n;
        if (mineral==0) {
            float patina = smoothstep(0.56,0.86,p+0.17*(1.-ao)+0.089*COLOR.b);
            vec3 tint = mix(vec3(0.65,0.131,0.039),vec3(1.0,0.437,0.216),COLOR.r);
            vec3 light = copper(reflect(-VIEW,n));
            vec3 stain = mix(vec3(0.12,0.046,0.027),vec3(0.028,0.117,0.084),smoothstep(0.73,1.,p));
            ALBEDO = mix(tint*0.29,stain,patina)*ao;
            METALLIC = 1.-0.74*patina;
            ROUGHNESS = 0.27+0.23*patina;
            EMISSION = mix(tint,vec3(1),0.32*pow(rim,4.0))*light*ao*(1.-patina*0.94)*0.82;
        } else {
            float lat = UV.y+0.26*field.b+0.146*sin(UV.x*3.0+COLOR.r*4.2);
            float band = 0.41+0.132*sin(lat*8.6+COLOR.r*6.28)+0.061*sin(18.0*lat)+0.47*(p-0.58);
            float pile = 0.25+0.58*field.r+0.17*sin(UV.x*39.0+lat*3.7);
            vec3 hue = mix(vec3(0.002,0.019,0.011),vec3(0.013,0.226,0.11),band);
            ALBEDO = hue*(0.47+pile)*ao*(0.23+p);
            EMISSION = vec3(0.004,0.039,0.022)*ao*rim;
            ROUGHNESS = 0.78;
            SPECULAR = 0.19;
            METALLIC = 0.;
        }
    }
}

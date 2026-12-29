shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D tide : filter_linear_mipmap, repeat_enable;
uniform bool warm;
varying vec3 site;

void vertex() {
    site=VERTEX;
}

void fragment() {
    vec4 mist=texture(tide,site.xy*2.7+site.z*vec2(-1.9,1.58));
    vec3 base=warm?vec3(0.048,0.026,0.019):vec3(0.009,0.021,0.044);
    vec3 tip=warm?vec3(0.69,0.427,0.174):vec3(0.37,0.626,0.72);
    float reaches_light=smoothstep(-0.14,0.92,UV.x);
    float tint=0.26*COLOR.r+0.21*COLOR.b+0.31*mist.r+0.25*reaches_light;
    float twin=1.0-smoothstep(0.018,0.051,abs(UV.x-0.64+0.18*COLOR.r));
    float cloud=smoothstep(0.29,0.95,tint+0.061*twin);
    vec3 reflection=reflect(-VIEW,NORMAL);
    float window=1.0-smoothstep(0.11,0.19,abs(reflection.x+0.54)+0.5*abs(reflection.y-0.42));
    float flash=window*smoothstep(0.31,0.59,reflection.z);
    float shade=0.19+0.72*reaches_light+0.09*COLOR.b;
    ALBEDO=mix(base,tip,cloud)*COLOR.g*shade;
    SPECULAR=0.48*shade;
    ROUGHNESS=0.162+0.177*mist.g;
    EMISSION=(mix(tip,vec3(1.0),0.64)*flash*COLOR.g*0.84+tip*cloud*0.045)*shade;
}

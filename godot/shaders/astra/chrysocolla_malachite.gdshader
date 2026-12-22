shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D rind : repeat_enable, filter_linear_mipmap;
uniform float phase;
varying flat vec3 fibre;
varying vec3 site;

void vertex() {
    // A flat axis per splinter, packed as two octahedral coordinates.
    vec2 f = UV*2.0-1.0;
    vec3 n = vec3(f,1.0-abs(f.x)-abs(f.y));
    n.xy -= sign(n.xy)*max(0.0,-n.z);
    fibre = normalize(mat3(MODELVIEW_MATRIX)*n);
    site = VERTEX;
}

float silk(vec3 direction, vec3 strand, vec3 eye, float width) {
    vec3 h = normalize(direction+eye);
    float s = dot(h,strand);
    return exp2(-width*s*s);
}

void fragment() {
    if (UV.x<0.0) {
        vec3 q = (COLOR.rgb-0.5)/0.46;
        vec2 uv = vec2(q.x-0.39*q.z,q.y+0.69*q.z)*0.46+phase;
        vec4 grit = texture(rind,uv);
        float radius = length(q+vec3(0.13-COLOR.a*0.36,-0.23,0.17));
        float layer = radius+0.044*sin(6.7*q.x+4.1*q.z)+0.036*cos(10.3*q.y+6.1*q.x+phase);
        layer += 0.048*(grit.b-0.5);
        float pulse = 0.43+0.27*sin(23.5*layer+COLOR.a*6.28)+0.24*cos(48.0*layer+1.79);
        float veil = 0.5+0.5*cos(98.0*layer+0.77);
        float lum = (0.13+0.84*pulse)*(0.47+0.53*veil);
        float silk_line = smoothstep(0.75,1.0,0.64*veil+pulse*0.52);
        vec3 fine = mix(vec3(0.001,0.022,0.009),vec3(0.018,0.192,0.061),lum);
        fine = mix(fine,vec3(0.106,0.37,0.22),silk_line*0.57);
        vec3 radial = mix(vec3(0.001,0.012,0.007),vec3(0.013,0.091,0.032),grit.b);
        vec3 tone = mix(radial,fine,0.29+0.71*UV.y);
        ALBEDO = tone*(0.51+0.86*grit.b)*(1.0-0.69*grit.a);
        ROUGHNESS = 0.49-0.24*UV.y+0.21*grit.a;
        SPECULAR = 0.19+0.16*UV.y;
    } else {
        float h = COLOR.b;
        vec2 uv = vec2(site.x+site.y*0.41,site.z-site.y*0.84)+phase;
        vec4 grain = texture(rind,uv*1.93);
        float streak = 0.39*COLOR.g+0.21*COLOR.r+0.25*grain.b+0.15*COLOR.a;
        vec3 dark = vec3(0.0007,0.015,0.006);
        vec3 tip = mix(vec3(0.001,0.044,0.016),vec3(0.019,0.24,0.086),streak*streak);
        float edge = smoothstep(0.82,1.0,h);
        vec3 tone = mix(dark,tip,smoothstep(0.21,1.11,h-0.18+0.39*streak));
        float folia = 0.5+0.5*cos(24.1*h+3.1*COLOR.r);
        tone *= (0.28+0.41*folia+0.80*streak)*(1.0-0.68*grain.a);
        float light = silk(vec3(-0.74,0.47,0.48),fibre,VIEW,124.0);
        light += 0.39*silk(vec3(0.48,0.91,0.11),fibre,VIEW,41.0);
        float face = abs(dot(VIEW,fibre));
        float velvet = (1.0-face*face)*light*streak*(0.21+0.82*h);
        ALBEDO = tone;
        ROUGHNESS = 0.26+0.18*COLOR.g+0.18*edge;
        SPECULAR = 0.12+0.043*COLOR.a;
        EMISSION = vec3(0.085,0.51,0.29)*velvet*(0.23+0.68*COLOR.g)+tone*(0.07+0.13*edge);
    }
}

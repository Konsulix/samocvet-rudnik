shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D pattern : repeat_enable, filter_linear_mipmap;
uniform vec3 host;
uniform vec3 ore;
uniform vec4 strike;
uniform vec3 bedding;
varying vec3 site;
varying vec3 axis;
varying flat mat3 to_view;

void vertex() {
    site=VERTEX;
    axis=NORMAL;
    mat3 m=mat3(MODELVIEW_MATRIX);
    to_view=mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

vec3 scan(vec2 p) {
    vec2 g=texture(relief,p).rg*vec2(2.0,-2.0)+vec2(-1,1);
    return vec3(g,dot(texture(stone,p).rgb,vec3(0.25,0.65,0.1)));
}

void fragment() {
    vec3 n=normalize(axis);
    vec3 w=n*n;
    w*=w;
    w/=dot(w,vec3(1));
    vec3 p=site*0.81;
    vec3 a=scan(p.yz);
    vec3 b=scan(p.xz);
    vec3 c=scan(p.xy);
    vec3 slope=vec3(w.y*b.x+w.z*c.x,w.x*a.x+w.z*c.y,w.x*a.y+w.y*b.y);
    float grain=dot(w,vec3(a.z,b.z,c.z));
    vec2 uv=vec2(p.x-0.64*p.z,p.y+0.58*p.z);
    vec3 flakes=texture(pattern,uv*2.7).rgb-0.5;
    float layer=dot(site,bedding)+0.093*flakes.x+0.045*grain;
    float split=abs(fract(layer*13.8)-0.5);
    float ledge=smoothstep(0.02,0.08+fwidth(layer)*7.0,split);
    float vein=abs(dot(vec4(site,1.0),strike)+0.11*flakes.y+0.035*grain);
    float edge=1.0-smoothstep(0.016,0.055+fwidth(vein),vein);
    vec3 rock=mix(host,host*vec3(1.7,1.3,1.08),smoothstep(-0.4,0.34,flakes.x));
    rock=mix(rock,vec3(0.196,0.089,0.035),COLOR.b);
    rock=mix(rock,ore*2.5,edge);
    rock+=vec3(0.21,0.16,0.116)*(1.0-smoothstep(0.0,0.013,abs(vein-0.045)));
    float value=clamp(0.12+4.9*grain+0.44*flakes.z,0.21,2.1);
    ALBEDO=rock*value*COLOR.r*COLOR.g*(0.62+0.38*ledge);
    NORMAL=normalize(to_view*(n+(slope-dot(slope,n)*n)*1.24));
    ROUGHNESS=0.86-edge*0.33;
    SPECULAR=0.13+0.21*edge;
}

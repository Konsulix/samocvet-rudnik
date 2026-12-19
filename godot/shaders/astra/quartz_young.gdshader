shader_type spatial;
render_mode unshaded, cull_back;

// The fine druse writes opaque depth. The last colour in the ray comes
// from the bed or from light scattered at a rear face.
uniform sampler2D layers : repeat_enable, filter_linear_mipmap;
uniform sampler2D geometry : repeat_disable, filter_nearest;
uniform float tint;
uniform vec3 rock_color;
uniform vec4 bed;
varying flat vec4 bud_width;
varying flat vec4 bud_crown;
varying flat vec4 bud_chip;

#include "res://shaders/astra/quartz_optics.gdshaderinc"

void vertex() {
    frame = optical_frame(mat3(MODELVIEW_MATRIX),CUSTOM1);
    site = VERTEX;
    cell = CUSTOM0;
    spin = CUSTOM1;
    int index = int(round(UV.x));
    bud_width = texelFetch(geometry,ivec2(0,index),0);
    bud_crown = texelFetch(geometry,ivec2(1,index),0);
    bud_chip = texelFetch(geometry,ivec2(2,index),0);
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 d = transpose(frame)*refract(-VIEW,n,1.0/IOR);
    vec3 p = mix(cell.xyz,vec3(0,0.5*cell.w,0),0.011);
    vec4 hit = escape(p,d,bud_width,bud_crown,bud_chip);
    vec3 rear = p+d*hit.w;
    vec3 mirror = frame*reflect(d,hit.xyz);
    float bounce = 1.0-smoothstep(0.724,0.787,dot(d,hit.xyz));
    vec3 mark = texture(layers,(rear.xy+vec2(0.68,-0.46)*rear.z)*0.27+COLOR.r).rgb;
    float height = clamp(cell.y/cell.w,0.0,1.0);
    float cover = site.y-dot(site.xz,bed.zw);
    float contact = smoothstep(0.05,0.52,height)*smoothstep(-0.094,0.09,cover);
    float gap = rim_gap(rear,bud_width,bud_crown,bud_chip,cell.w);
    float edge = 1.0-smoothstep(0.004,0.14,gap);
    vec3 r = reflect(-VIEW,n);
    float key = clamp(0.39-0.27*n.x+0.29*n.y+0.24*mirror.y+0.24*(mark.g-0.5),0.0,1.0);
    vec3 ice = mix(vec3(0.57,0.78,1.0),vec3(0.97,0.90,0.79),tint*0.86);
    float rim = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),4.0);
    float light = 0.024+0.166*key*key+0.16*edge+0.101*mark.r;
    float size = smoothstep(0.017,0.081,UV.y);
    vec3 bright = studio(normalize(mirror+frame*rear*0.097))*(0.035+0.067*bounce);
    vec3 body = mix(rock_color*0.75,ice*light+bright,0.52+0.44*height);
    body += ice*(0.021+0.20*mark.b+0.081*COLOR.g*mark.g)*min(hit.w,2.1);
    vec3 spec = studio(r)*(0.041+0.034*rim)+ice*(0.20*rim+0.14*COLOR.b);
    ALBEDO = ((0.60+0.40*size)*body+spec)*(0.34+0.63*contact);
}

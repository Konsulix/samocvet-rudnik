shader_type spatial;
render_mode unshaded, cull_back;

// The fine druse writes opaque depth. The last colour in the ray comes
// from the bed or from light scattered at a rear face.
uniform sampler2D layers : repeat_enable, filter_linear_mipmap;
uniform sampler2D geometry : repeat_disable, filter_nearest;
uniform sampler2D profile : repeat_disable, filter_linear;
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
    // Resolve the foot against the same surface the mesh was grown on.
    // The local constraint also darkens an overhang beyond the bed.
    vec2 sample_bed = texture(profile,0.5+site.xz/(2.52*bed.xy)).rg;
    float relief = (sample_bed.r-0.5)/1.75;
    float gap_above = (cover-relief)/max(0.03,UV.y);
    float root = min(gap_above,cell.y-0.85)+0.48*(mark.g-0.5);
    float contact = smoothstep(-0.16,1.36,root);
    float salt = (1.0-smoothstep(0.02,0.66,root))*smoothstep(0.31,0.92,mark.r+mark.b);
    float gap = rim_gap(rear,bud_width,bud_crown,bud_chip,cell.w);
    float edge = 1.0-smoothstep(0.004,0.14,gap);
    vec3 r = reflect(-VIEW,n);
    float key = clamp(0.39-0.27*n.x+0.29*n.y+0.24*mirror.y+0.24*(mark.g-0.5),0.0,1.0);
    vec3 ice = mix(vec3(0.57,0.78,1.0),vec3(0.97,0.90,0.79),tint*0.86);
    float rim = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),4.0);
    float light = 0.016+0.172*key*key+0.115*edge+0.090*mark.r;
    float size = smoothstep(0.017,0.081,UV.y);
    vec3 bright = studio(normalize(mirror+frame*rear*0.097))*(0.035+0.067*bounce);
    vec3 body = mix(rock_color*0.75,ice*light+bright,0.52+0.44*height);
    body += ice*(0.021+0.20*mark.b+0.081*COLOR.g*mark.g)*min(hit.w,2.1);
    vec3 spec = studio(r)*(0.041+0.034*rim)+ice*(0.20*rim+0.14*COLOR.b);
    vec3 crumb = rock_color*(0.53+mark.g+1.6*mark.b);
    body = mix(body,crumb,0.12*(1.0-contact)+0.48*salt);
    body *= mix(0.71,1.06,0.42*COLOR.r+0.58*height);
    vec3 crystal = (0.62+0.39*size)*body+spec*(0.43+0.57*contact);
    ALBEDO = crystal*(0.165+0.835*contact)*(1.0-0.38*sample_bed.g*(1.0-contact));
    ALBEDO += crumb*0.095*(1.0-contact);
}

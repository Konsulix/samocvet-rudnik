shader_type spatial;
render_mode unshaded, cull_back;

// The fine druse writes opaque depth. The last colour in the ray comes
// from the bed or from light scattered at a rear face.
uniform sampler2D layers : repeat_enable, filter_linear_mipmap;
uniform sampler2D growth : repeat_enable, filter_linear_mipmap;
uniform sampler2D geometry : repeat_disable, filter_nearest;
uniform sampler2D profile : repeat_disable, filter_linear;
uniform float quartz_tint;
uniform float phase;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
#include "res://shaders/astra/common/limonite.gdshaderinc"
uniform vec3 rock_color;
uniform vec4 bed;
uniform bool free_crystal = false;
varying flat vec4 bud_width;
varying flat vec4 bud_crown;
varying flat vec4 bud_chip;

#include "res://shaders/astra/quartz_optics.gdshaderinc"

#include "res://shaders/astra/common/rainbow.gdshaderinc"

#include "res://shaders/astra/common/sprout.gdshaderinc"

varying vec3 grown_n;

void vertex() {
    frame = optical_frame(mat3(MODELVIEW_MATRIX),CUSTOM1);
    site = VERTEX;
    cell = CUSTOM0;
    spin = CUSTOM1;
    grown_n = rotate_by(vec4(-spin.xyz,spin.w),NORMAL);
    int index = int(round(UV.x));
    bud_width = texelFetch(geometry,ivec2(0,index),0);
    bud_crown = texelFetch(geometry,ivec2(1,index),0);
    bud_chip = texelFetch(geometry,ivec2(2,index),0);
}

void fragment() {
    if (grow_on>0.5 && grow_h< -999.0) discard;
    // (23.12) A flat top stands square to the axis: its pattern was laid by the last digits of the normal, and the phone's
    // coarse (16-bit) normals turned it a new way every frame. The normal comes from the vertices in the crystal's own
    // axes, the same at every turn, and a true top has its own fixed direction.
    vec3 face = normalize(grown_n);
    vec3 u = abs(face.y)>0.99995 ? vec3(1,0,0) : normalize(vec3(face.z+0.00001,0,-face.x));
    vec3 v = cross(face,u);
    vec2 uv = vec2(dot(cell.xyz,u),dot(cell.xyz,v));
    vec2 shift = COLOR.rg+face.xz*0.32;
    vec3 grain = texture(growth,uv*vec2(0.23,0.135)+shift).rgb;
    vec3 pits = texture(layers,uv*0.34-shift).rgb;
    float bevel = step(0.85,COLOR.b);
    float scar = step(0.25,COLOR.b)-bevel;
    float etch = smoothstep(0.55,0.92,0.49*COLOR.a+0.58*pits.r+0.31*scar);
    float step_y = (grain.r-0.502)*(1.0-smoothstep(0.05,0.24,abs(face.y)));
    vec3 slope = u*(grain.g-0.502)+v*(pits.g-0.5);
    slope = slope*(0.041+0.21*etch+0.13*scar)+v*step_y*0.38;
    vec3 n = normalize(frame*(face+slope));
    vec3 d = transpose(frame)*refract(-VIEW,normalize(frame*(face+0.48*slope)),1.0/IOR);
    vec3 p = mix(cell.xyz,vec3(0,0.5*cell.w,0),0.011);
    vec4 hit = escape(p,d,bud_width,bud_crown,bud_chip,cell.w);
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
    if (grow_on>0.5 || free_crystal) gap_above = cell.y-0.94;
    float root = min(gap_above,cell.y-0.85)+0.48*(mark.g-0.5);
    float contact = smoothstep(-0.16,1.36,root);
    float salt = (1.0-smoothstep(0.02,0.66,root))*smoothstep(0.31,0.92,mark.r+mark.b);
    float gap = rim_gap(rear,bud_width,bud_crown,bud_chip,cell.w);
    float edge = 1.0-smoothstep(0.004,0.14,gap);
    vec3 r = reflect(-VIEW,n);
    float key = clamp(0.39-0.27*n.x+0.29*n.y+0.24*mirror.y+0.24*(mark.g-0.5),0.0,1.0);
    vec3 ice = mix(vec3(0.57,0.78,1.0),vec3(0.97,0.90,0.79),quartz_tint*0.86);
    float rim = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),4.0);
    // The rear facet can return a dark window even behind a frosted face.
    // Suspended bubbles follow an older growth front inside this chord.
    vec3 mid = p+0.51*d*hit.w;
    vec3 field = texture(layers,(mid.zy+vec2(-0.66,0.38)*mid.x)*0.32-COLOR.r).rgb;
    vec3 ax = axes(mid-vec3(bud_crown.x,0,bud_crown.y)*0.63);
    float tier = (mid.y+hi(max(ax*bud_crown.z,-ax*bud_crown.w)))/cell.w;
    float band = 1.0-smoothstep(0.02,0.16,abs(tier-0.49-0.28*field.r));
    float snow = smoothstep(0.42,0.90,0.56*field.r+0.27*mark.g+0.39*COLOR.g);
    float density = 0.023+COLOR.g*(0.09+0.39*band+snow*(0.24+0.58*COLOR.g));
    float milk = 1.0-exp2(-density*min(hit.w,3.0));
    float light = 0.008+0.108*key*key+0.18*edge*key+0.041*mark.r;
    float size = smoothstep(0.017,0.081,UV.y);
    vec3 bright = studio(normalize(mirror+frame*rear*0.097))*(0.046+0.076*bounce);
    vec3 body = mix(rock_color*0.75,ice*light+bright,0.52+0.44*height);
    body = mix(body,ice*(0.17+0.39*key+0.18*field.g),milk);
    body += ice*(0.14*mark.b+0.21*field.b)*min(hit.w,2.1);
    float frost = clamp(etch*(0.22+grain.b)+scar*(0.26+0.36*pits.g),0.0,0.93);
    body = mix(body,ice*(0.15+0.36*key+0.25*pits.g),frost);
    vec3 spec = studio(r)*(0.04+0.068*rim)*(1.0-0.75*frost);
    spec += ice*(0.11*rim+0.16*bevel*key+abs(step_y)*0.31+0.17*length(slope));
    vec3 crumb = rock_color*(0.53+mark.g+1.6*mark.b);
    body = mix(body,crumb,0.12*(1.0-contact)+0.48*salt);
    if (limonite) {
        float depth = min(0.5*hit.w,0.092+0.14*scar);
        vec3 layer = site+rotate_by(spin,d)*(depth*UV.y);
        stain_crystal(layer,cover-relief,UV.y,scar,bevel,key,ice,vec3(density),depth,COLOR.g,body);
    }
    body *= mix(0.71,1.06,0.42*COLOR.r+0.58*height);
    vec3 crystal = (0.62+0.39*size)*body+spec*(0.43+0.57*contact);
    ALBEDO = crystal*(0.165+0.835*contact)*(1.0-0.38*sample_bed.g*(1.0-contact));
    if (irid_area>=1.0) ALBEDO += rainbow(vec2(0),uv,dot(VIEW,n),pits,COLOR.r,0.67)*contact;
    if (grow_on>0.5) ALBEDO += sprout_light(site,edge+bevel,VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
    ALBEDO += crumb*0.095*(1.0-contact);
}

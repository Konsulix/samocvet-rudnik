shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D steps : repeat_enable, filter_linear_mipmap;
varying flat vec4 spin;
varying flat mat3 frame;
varying vec4 cell;
varying vec3 site;
varying vec3 grown_n;
#include "res://shaders/astra/common/optics.gdshaderinc"

void vertex() {
    spin = CUSTOM1;
    grown_n = rotate_by(vec4(-spin.xyz,spin.w),NORMAL);
    cell = CUSTOM0;
    site = VERTEX;
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
                 normalize(m*rotate_by(spin,vec3(0,1,0))),
                 normalize(m*rotate_by(spin,vec3(0,0,1))));
}

void fragment() {
    // (23.12) A flat top stands square to the axis: its pattern was laid by the last digits of the normal, and the phone's
    // coarse (16-bit) normals turned it a new way every frame. The normal comes from the vertices in the crystal's own
    // axes, the same at every turn, and a true top has its own fixed direction.
    vec3 n = normalize(grown_n);
    vec3 u = abs(n.y)>0.99995 ? vec3(1,0,0) : normalize(vec3(n.z+0.001,0,-n.x));
    vec3 v = cross(n,u);
    vec2 uv = vec2(dot(cell.xyz,u),dot(cell.xyz,v));
    float mica = COLOR.g;
    vec2 weather = mix(uv*vec2(0.78,0.147)+n.xz,site.xy*3.9-site.z*vec2(1.38,1.97),mica);
    vec3 field = texture(grain,weather+COLOR.r).rgb;
    vec4 ripple = texture(steps,uv*vec2(0.24,0.056)+COLOR.r+vec2(n.z,n.x)*0.63);
    float line = mix(ripple.a,ripple.r,0.16+0.52*abs(n.y))-0.502;
    vec2 pitch = mix(vec2(line*0.38,0.043*(field.g-0.5)),0.134*(field.rg-0.5),mica);
    vec3 face = normalize(NORMAL+frame*(u*pitch.x+v*pitch.y));
    vec3 lamp = reflect(-VIEW,face);
    float edge = 1.0-max(0.0,dot(face,VIEW));
    vec3 bank = bank_light(lamp);
    float light = clamp(0.52+0.43*face.y-0.19*face.x+0.24*(field.r-0.5),0.17,1.0);
    float sky = smoothstep(-0.74,0.95,lamp.y-0.48*lamp.x);
    vec3 col;
    if (mica>0.5) {
        float folio = COLOR.b;
        vec3 muscovite = mix(vec3(0.82,0.401,0.089),vec3(0.844,0.799,0.633),COLOR.r);
        vec3 bronze = vec3(0.049,0.029,0.015);
        float ledge = smoothstep(0.56,0.91,cell.y/cell.w);
        float stain = smoothstep(0.30,0.77,field.r*0.83+0.25*field.g);
        float weight = 0.023+0.083*light+0.037*ledge+0.12*folio+0.08*field.g;
        col = mix(bronze,muscovite,weight*COLOR.a)*(0.27+0.53*light);
        float film = 0.5+0.5*cos(24.8*field.g+11.2*COLOR.r+uv.y);
        float flash = smoothstep(0.33,1.06,sky+0.27*(field.r-0.5)+0.38*(ripple.g-0.5));
        vec3 pearl = mix(muscovite,vec3(0.77,0.91,1.0),0.36*film+0.14);
        col += pearl*(0.13+0.26*folio)*(bank*0.94+vec3(flash*flash*1.33));
        col += muscovite*ledge*(0.035+0.18*field.g+0.089*sky)*(1.0-folio);
        col *= (0.51+0.53*COLOR.a)*(0.68+0.43*stain+0.39*field.b);
    } else {
        float stria = abs(line)*2.37;
        float foot = smoothstep(0.01,0.49,cell.y/cell.w);
        col = (vec3(0.003,0.003,0.005)+vec3(0.11,0.094,0.073)*stria*stria)*light;
        col += vec3(0.071,0.084,0.103)*(0.035+0.29*sky+0.21*stria)*(0.35+0.65*light);
        float silk = smoothstep(0.48,0.79,abs(lamp.x)+0.41*(field.g-0.5));
        col += vec3(0.16,0.19,0.22)*silk*silk*(0.14+0.36*field.g+0.26*stria);
        col += bank*(0.091+0.18*edge*edge)*(0.44+0.52*field.g+0.46*stria);
        col += vec3(0.09,0.104,0.127)*edge*edge*edge;
        col *= 0.29+0.71*foot;
    }
    ALBEDO = col/(1.0+0.41*hi(col));
}

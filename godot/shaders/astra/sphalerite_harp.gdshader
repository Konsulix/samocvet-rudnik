shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform float phase;
varying float stroke;
void vertex() {
    // A transverse standing wave. Both ends are nodes. Give adjacent
    // filaments different partials and let the disturbance die away.
    float turn=fract(TIME*.125+phase-.27*UV.y);
    float attack=smoothstep(.0,.021,turn)*exp(-turn*6.1);
    float vibration=sin(6.2831853*turn*(15.+floor(12.*UV.y)));
    float envelope=sin(PI*UV.x)*(.87+.34*cos(PI*3.*UV.x));
    VERTEX.y+=.004*attack*envelope*vibration;
    VERTEX.z+=.003*attack*sin(PI*2.*UV.x)*cos(turn*TAU*22.);
    stroke=attack*envelope*vibration;
}

void fragment() {
    vec3 n=normalize(NORMAL);
    vec3 r=reflect(-VIEW,n);
    float socket=1.-smoothstep(.024,.135,min(UV.x,1.-UV.x));
    // Polished electrum. A black flag separates the cool window from
    // the reflection of the warm ore below. The narrow glint travels
    // along the wire when it rings, even at sub-pixel displacement.
    float band=r.y-.36*r.x+.19*stroke+.15*(UV.x-.5);
    float bank=smoothstep(.17,.55,band);
    float strip=1.-smoothstep(.032,.16,abs(band-.53));
    float flash=exp2(-26.*abs(r.x+.18*r.y+1.43*(UV.x-.42)+stroke+.31*(COLOR.r-.5)));
    vec3 alloy=mix(vec3(.81,.47,.16),vec3(.83,.73,.54),.05+.81*COLOR.r);
    vec3 bounce=vec3(.23,.103,.057)*smoothstep(.23,.66,-band);
    vec3 light=bounce+vec3(.017,.024,.038)+vec3(.27,.34,.49)*bank;
    light+=vec3(1.28,1.18,.92)*strip+vec3(1.5,1.31,1.18)*flash;
    float flag=abs(UV.x-.5-.17*r.x+.32*(COLOR.g-.5));
    light*=.17+.83*smoothstep(.01,.19,flag);
    ALBEDO=.39*alloy*(1.-.72*socket);
    METALLIC=.99;
    ROUGHNESS=.168+.21*socket;
    SPECULAR=.51;
    EMISSION=light*alloy*(1.-.81*socket);
}

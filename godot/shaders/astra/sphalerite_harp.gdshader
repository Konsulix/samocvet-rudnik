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
    float bank=smoothstep(.09,.44,band);
    float strip=1.-smoothstep(.038,.19,abs(band-.53));
    float flash=exp2(-26.*abs(r.x+.18*r.y+1.43*(UV.x-.42)+stroke+.31*(COLOR.r-.5)));
    vec3 alloy=mix(vec3(.78,.49,.21),vec3(.81,.73,.58),.25+.71*COLOR.r);
    vec3 bounce=vec3(.24,.102,.041)*smoothstep(.23,.66,-band);
    vec3 light=bounce+vec3(.037,.045,.06)+vec3(.64,.74,.96)*bank;
    light+=vec3(1.47,1.34,1.08)*strip+vec3(1.9,1.81,1.59)*flash;
    ALBEDO=alloy*(1.-.72*socket);
    METALLIC=.99;
    ROUGHNESS=.168+.21*socket;
    SPECULAR=.51;
    EMISSION=light*alloy*(1.-.81*socket);
}

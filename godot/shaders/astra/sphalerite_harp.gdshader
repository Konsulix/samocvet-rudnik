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
    VERTEX.y+=.018*attack*envelope*vibration;
    VERTEX.z+=.011*attack*sin(PI*2.*UV.x)*cos(turn*TAU*22.);
    stroke=attack*envelope;
}

void fragment() {
    vec3 n=normalize(NORMAL);
    vec3 r=reflect(-VIEW,n);
    float weather=COLOR.g*.66+COLOR.r*.27;
    float band=smoothstep(.39,.92,r.y-r.x*.41+.14*stroke);
    float sun=1.-smoothstep(.12,.27,abs(r.y+.26*r.x-.25));
    vec3 copper=mix(vec3(.71,.347,.071),vec3(.29,.091,.018),weather);
    float wire=.64+.46*COLOR.b;
    ALBEDO=copper;
    METALLIC=.79;
    ROUGHNESS=.29+.21*weather;
    SPECULAR=.31;
    EMISSION=copper*wire*(.24+.56*band+.57*stroke)+vec3(1.,.71,.32)*sun*.81;
}

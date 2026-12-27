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
    float tail=1.-smoothstep(.018,.19,min(UV.x,1.-UV.x));
    float weather=clamp(COLOR.g*.43+COLOR.r*.22+tail*.37,0.,1.);
    float band=smoothstep(.39,.92,r.y-r.x*.41+.14*stroke);
    float sun=1.-smoothstep(.12,.27,abs(r.y+.26*r.x-.25));
    vec3 copper=mix(vec3(.592,.266,.058),vec3(.209,.069,.021),weather);
    float wire=(.58+.57*COLOR.b)*(1.-.49*tail);
    float seam=.5+.5*sin(33.*UV.x+21.*COLOR.r+7.*COLOR.b);
    ALBEDO=copper*(1.-.39*tail)*(.81+.22*seam);
    METALLIC=.79;
    ROUGHNESS=.256+.28*weather+.085*seam;
    SPECULAR=.27;
    EMISSION=copper*wire*(.142+.49*band+.56*stroke)
            +vec3(1.,.71,.32)*sun*(.23+.46*seam)*(1.-.72*tail);
}

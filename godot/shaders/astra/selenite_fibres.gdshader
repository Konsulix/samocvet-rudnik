// The elbow is a dense aggregate of translucent parallel needles.
// Colour comes from attenuation through a bundle. The window response
// follows its longitudinal tangent, including the little side cleavages.
shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D tissue : repeat_enable, filter_linear_mipmap;
uniform vec3 dye;
varying vec3 fibre;
varying vec3 state;
varying float course;
varying flat float edge;

void vertex() {
    fibre = normalize(mat3(MODELVIEW_MATRIX)*vec3(UV2,COLOR.a*2.0-1.0));
    edge = floor(UV.y*0.5);
    course = UV.y-edge*2.0;
    state = COLOR.rgb;
}

float silk(vec3 direction,vec3 half_light,float power) {
    float q = dot(direction,half_light);
    return exp2(-power*q*q);
}

void fragment() {
    vec2 uv = vec2(UV.x,course*0.44+state.r);
    vec4 ply = texture(tissue,uv*vec2(0.89,1.39));
    vec4 thread = texture(tissue,uv*vec2(1.65,0.27)+state.r);
    vec4 fracture = texture(tissue,uv*vec2(1.48,2.64)+state.r);
    float strand = clamp(0.55+(0.53*ply.r+0.47*thread.r-0.51)*1.6+0.43*(thread.b-0.50),0.0,1.0);
    float spall = smoothstep(0.54,0.91,fracture.a+0.31*(thread.g-0.44));
    float speck = smoothstep(0.54,0.82,ply.a*0.7+thread.g*0.43);
    vec3 n = normalize(NORMAL);
    vec3 t = normalize(fibre);
    vec3 side = cross(t,n);
    n = normalize(n+side*((strand-0.5)*0.46+(ply.b-0.49)*0.22));
    t = normalize(t+n*((thread.g-0.50)*0.28+0.17*(ply.r-0.50)+0.16*spall));
    vec3 key = vec3(-0.57,0.68,0.46);
    vec3 east = vec3(0.78,0.26,0.57);
    vec3 rim = vec3(0.28,0.71,-0.65);
    vec3 half_key = normalize(key+VIEW);
    float k = max(0.0,dot(key,n));
    float l = max(0.0,dot(east,n));
    float r = max(0.0,dot(rim,n));
    float glancing = 1.0-clamp(dot(n,VIEW),0.0,1.0);
    float thickness = (0.28+0.96*state.b+0.45*(1.0-strand))*(0.6+0.64*state.r);
    vec3 trans = exp2(-dye*thickness);
    vec3 pearl = mix(trans,sqrt(trans),0.44)*vec3(0.916,0.97,1.0);
    vec3 studio = vec3(0.12,0.16,0.23)*(0.47+0.41*n.y+0.31*strand);
    float wrapped = 0.073+0.22*k+0.15*l+0.17*r;
    float opacity = smoothstep(0.01,0.34,min(course,1.0-course));
    vec3 color = mix(trans*studio,pearl*wrapped*(0.25+1.48*strand),0.36+0.53*opacity);
    float flash = silk(t,half_key,168.0)*(0.24+0.51*k);
    flash += silk(t,normalize(east+VIEW),120.0)*(0.16+0.47*l);
    flash += silk(t,normalize(rim+VIEW),73.0)*(0.077+0.39*r);
    float grain = (0.086+1.21*strand)*(0.66+0.34*thread.g);
    color += mix(pearl,vec3(1.0,0.96,0.85),0.41)*flash*grain*0.72;
    color += pearl*(0.098*speck+0.083*glancing*glancing+0.081*state.g);
    color *= (0.93+0.31*fracture.g-0.36*spall);
    color *= (0.31+0.69*state.g)*(0.88+0.21*ply.g);
    if (edge>0.5) color *= 0.69+0.41*strand;
    color += vec3(1.0,0.96,0.89)*(0.44*pow(max(0.0,dot(half_key,n)),92.0));
    ALBEDO = max(vec3(0.0),color);
}

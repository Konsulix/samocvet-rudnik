shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D tissue : repeat_enable, filter_linear_mipmap;
uniform sampler2D terrain : repeat_disable, filter_linear;
uniform vec3 dye;
varying vec3 site;
varying vec3 fibre;
varying float course;
varying flat float edge;
varying vec3 state;

void vertex() {
    site = VERTEX;
    fibre = normalize(mat3(MODELVIEW_MATRIX)*vec3(UV2,COLOR.a*2.0-1.0));
    edge = floor(UV.y*0.5);
    course = UV.y-edge*2.0;
    state = COLOR.rgb;
}

// Forward scattering in close-packed parallel fibres. The flash across
// the whole bundle moves with the half vector of each elongated source.
float satin(vec3 h,vec3 t,float width) {
    float q = dot(h,t);
    return exp2(-width*q*q);
}

void fragment() {
    vec2 uv = vec2(UV.x*0.89,course*1.41+state.r);
    vec4 ply = texture(tissue,uv);
    vec4 hair = texture(tissue,uv*vec2(1.71,1.37)-state.r);
    vec4 layers = texture(tissue,uv*vec2(0.39,3.8)+vec2(0.1*course,0.27*UV.x));
    float strand = clamp(0.69*ply.r+0.31*hair.r+0.41*(layers.r-0.5),0.0,1.0);
    float ledge = smoothstep(0.51,0.68,layers.a+0.22*(hair.g-0.5));
    float tear = smoothstep(0.59,0.89,ply.a)*smoothstep(0.31,0.62,layers.g);
    vec3 n = normalize(NORMAL);
    vec3 t = normalize(fibre);
    vec3 across = cross(t,n);
    n = normalize(n+across*((strand-0.50)*0.36+(ply.b-0.5)*0.18)+t*(0.16*tear+0.09*ledge));
    t = normalize(t+n*((ply.g-0.50)*0.17+0.042*(hair.b-0.50)-0.07*ledge));
    vec3 key = vec3(-0.57,0.68,0.46);
    vec3 fill = vec3(0.78,0.26,0.57);
    vec3 back = vec3(0.28,0.71,-0.65);
    float k = max(0.0,dot(n,key));
    float l = max(0.0,dot(n,fill));
    float rim = max(0.0,dot(n,back));
    float glancing = 1.0-max(0.0,dot(n,VIEW));
    float front = satin(normalize(key+VIEW),t,132.0);
    float east = satin(normalize(fill+VIEW),t,78.0);
    float vault = satin(normalize(back+VIEW),t,31.0);
    float sheen = dot(n,normalize(key+VIEW));
    float gloss = pow(max(0.0,sheen),58.0);
    float veil = smoothstep(0.22,0.81,ply.g+0.23*(strand-0.48));
    float depth = (0.38+0.87*state.b+0.63*(1.0-strand)+0.29*veil)*(0.66+0.47*state.r);
    vec3 tr = exp2(-depth*mix(dye,vec3(0.49,0.43,0.39),0.34));
    vec3 pearl = mix(sqrt(tr),tr,0.52)*vec3(1.0,0.99,0.96);
    float brightness = 0.077+0.29*k+0.19*l+0.25*rim;
    float nap = 0.12+1.50*strand+0.42*(veil-0.5)+0.41*(hair.b-0.5);
    float splits = smoothstep(0.62,0.81,layers.b)*smoothstep(0.21,0.61,ply.g);
    vec3 color = brightness*pearl*nap;
    color += mix(pearl,vec3(0.79,0.91,0.98),0.34)*(0.036+0.068*veil+0.029*hair.b);
    color += tr*(0.028+0.091*state.g)*(0.67+0.52*hair.g);
    float sheen_scale = (0.24+0.88*strand)*(0.39+0.69*veil);
    color += mix(sqrt(tr),vec3(1.0,0.96,0.89),0.64)*(front*(0.22+0.73*k)
            +east*(0.16+0.41*l)+vault*(0.09+0.57*rim))*sheen_scale;
    color += vec3(0.98,0.97,1.0)*(0.13*gloss+0.12*glancing*glancing+0.26*splits);
    color *= (0.91+0.28*layers.g-0.18*ledge)*(1.0-0.39*tear);
    float clay = smoothstep(0.44,0.82,ply.g+0.43*(layers.a-0.5))
            *(0.21+0.69*(1.0-smoothstep(0.0,0.39,course)));
    color = mix(color,color*vec3(0.72,0.42,0.24),clay);
    float lip = smoothstep(0.0,1.0,edge);
    color *= mix(1.0,0.43+0.58*ply.g+0.23*strand,lip);
    if (edge>1.5) color = mix(color,tr*(0.34+0.42*ply.b),0.39);
    float ground = texture(terrain,site.xz/vec2(3.2,2.4)+0.5).r;
    float contact = mix(0.19,1.0,smoothstep(-0.008,0.24,site.y-ground));
    float occlusion = 0.22+0.78*state.g;
    ALBEDO = max(color,vec3(0))*occlusion*contact*(0.62+0.38*smoothstep(0.0,0.19,course));
}

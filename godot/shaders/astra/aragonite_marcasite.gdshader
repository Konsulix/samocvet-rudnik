shader_type spatial;
render_mode cull_back, unshaded;

uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform float age;

float lightbox(vec3 r,vec3 key,vec3 t,vec2 size) {
    vec2 uv = abs(vec2(dot(r,t),dot(r,cross(key,t))));
    vec2 v = 1.0-smoothstep(size,size+vec2(0.13),uv);
    return v.x*v.y*smoothstep(0.11,0.65,dot(r,key));
}

void fragment() {
    vec2 q = vec2(UV.y+0.29*abs(UV.x),UV.x*0.43)+COLOR.r;
    vec4 r = texture(striae,q*vec2(0.19,0.17));
    float spacing = 7.0+9.0*COLOR.g;
    float fold = sin(q.x*spacing*6.28);
    float crisp = 1.0-smoothstep(0.14,0.59,fwidth(q.x)*spacing);
    float seam = exp2(-5.4*abs(UV.x));
    vec3 n = normalize(NORMAL);
    vec3 across = normalize(cross(abs(n.y)>0.88 ? vec3(1,0,0) : vec3(0,1,0),n));
    n = normalize(n+across*(0.37*(r.r-0.5)+0.048*crisp*fold)
            +cross(n,across)*(0.35*(r.g-0.5)+0.14*seam));
    vec3 ray = reflect(-VIEW,n);
    float bright = lightbox(ray,vec3(-0.74,0.47,0.48),vec3(0.544,0,0.839),vec2(0.14,0.46));
    bright += 0.72*lightbox(ray,vec3(0.93,0.27,0.25),vec3(0.26,0,-0.966),vec2(0.13,0.46));
    bright += 0.79*lightbox(ray,vec3(-0.19,0.74,0.64),vec3(0.96,0,0.28),vec2(0.49,0.091));
    float glow = smoothstep(0.02,0.84,ray.y)+0.43*smoothstep(0.42,0.91,-ray.z);
    float patina = smoothstep(0.5,1.43,COLOR.g*0.6+r.a+age*0.48);
    vec3 metal = mix(vec3(0.93,0.571,0.192),vec3(0.46,0.373,0.214),patina);
    vec3 dim = metal*(0.059+0.15*max(0.0,n.y)+0.16*r.b*COLOR.b);
    vec3 cast = metal*(0.49*glow+0.91*bright);
    vec3 sheen = mix(cast,vec3(0.93,0.85,0.71),0.23*bright);
    float etch = (0.69+0.46*r.a+0.16*crisp*fold)*(0.77+0.34*COLOR.b);
    ALBEDO = (dim+sheen+metal*0.11*seam)*(0.12+0.88*smoothstep(0.09,0.73,UV.y))*etch;
}

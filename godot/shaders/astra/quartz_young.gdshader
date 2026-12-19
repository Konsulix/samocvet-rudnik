shader_type spatial;
render_mode unshaded, cull_back;

// The fine druse is milky and writes opaque depth. The last colour in the
// ray comes from the bed or diffuse light scattered at a rear face.
uniform sampler2D layers : repeat_enable, filter_linear_mipmap;
uniform float tint;
uniform vec3 rock_color;
uniform vec4 bed;
varying vec3 site;
varying vec4 cell;
varying flat mat3 frame;

vec3 rotate_by(vec4 q, vec3 v) {
    return v+2.0*cross(q.xyz,cross(q.xyz,v)+q.w*v);
}

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    cell = CUSTOM0;
}

vec3 axes(vec3 p) {
    return vec3(p.x,-0.5*p.x+0.8660254*p.z,-0.5*p.x-0.8660254*p.z);
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 d = transpose(frame)*refract(-VIEW,n,0.648);
    vec3 v = axes(d);
    vec3 p = axes(cell.xyz);
    vec3 travel = (0.879-sign(v)*p)/max(abs(v),vec3(0.0001));
    float path = max(0.0,min(min(travel.x,travel.y),travel.z));
    vec3 rear = cell.xyz+d*min(2.6,path);
    vec3 q = axes(rear);
    vec3 mark = texture(layers,(rear.xy+vec2(0.68,-0.46)*rear.z)*0.27+COLOR.r).rgb;
    float height = clamp(cell.y/cell.w,0.0,1.0);
    float cover = site.y-dot(site.xz,bed.zw);
    float contact = smoothstep(0.08,0.71,height)*smoothstep(-0.085,0.09,cover);
    float edge = smoothstep(0.61,0.898,max(min(abs(q.x),abs(q.y)),min(max(abs(q.x),abs(q.y)),abs(q.z))));
    vec3 r = reflect(-VIEW,n);
    float key = clamp(0.41-0.35*n.x+0.40*n.y+0.19*r.y+0.23*(mark.g-0.5),0.0,1.0);
    vec3 ice = mix(vec3(0.59,0.77,0.95),vec3(0.96,0.91,0.82),tint*0.86);
    float rim = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),4.0);
    float window = 1.0-smoothstep(0.020,0.18,abs(r.x+0.59+0.24*r.z));
    float light = 0.021+0.39*key*key+0.22*edge+0.11*mark.r;
    float sparkle = 0.63*window+0.48*smoothstep(0.85,0.98,r.y)+0.27*rim+0.29*COLOR.b;
    vec3 body = mix(rock_color*0.67,ice*light,0.31+0.66*height);
    float size = smoothstep(0.017,0.081,UV.y);
    body *= 0.71+0.57*COLOR.g+0.19*mark.g;
    ALBEDO = (body*(0.62+0.38*size)+sparkle*vec3(0.87,0.95,1.0))*(0.19+0.81*contact);
}

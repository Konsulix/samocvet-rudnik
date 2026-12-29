shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D terrain : repeat_disable, filter_linear;
uniform sampler2D tissue : repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying vec4 cell;
varying flat mat3 frame;

void vertex() {
    site = VERTEX;
    cell = CUSTOM0;
    vec4 q = CUSTOM1;
    mat3 m = mat3(MODELVIEW_MATRIX);
    vec3 x = vec3(1,0,0)+2.0*cross(q.xyz,cross(q.xyz,vec3(1,0,0))+q.w*vec3(1,0,0));
    vec3 y = vec3(0,1,0)+2.0*cross(q.xyz,cross(q.xyz,vec3(0,1,0))+q.w*vec3(0,1,0));
    frame = mat3(normalize(m*x),normalize(m*y),normalize(m*cross(x,y)));
}

vec4 endpoint(vec4 p,vec4 d,float end) {
    return mix(vec4(12.0),(vec4(end)-p)/max(d,vec4(0.0001)),step(vec4(0.0001),d));
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 p = cell.xyz;
    vec3 d = transpose(frame)*refract(-VIEW,n,0.51);
    p.z /= UV.x;
    d.z /= UV.x;
    vec4 a = vec4(p.x+p.z,p.x-p.z,-p.x+p.z,-p.x-p.z);
    vec4 b = vec4(d.x+d.z,d.x-d.z,-d.x+d.z,-d.x-d.z);
    vec4 horizon = endpoint(a,b,1.26);
    vec4 roof = endpoint(a*1.14+p.y,b*1.14+d.y,cell.w);
    vec4 base = endpoint(a*0.61-p.y,b*0.61-d.y,1.13);
    vec4 t = min(horizon,min(roof,base));
    float path = min(min(t.x,t.y),min(t.z,t.w));
    if (d.y>0.0001) path = min(path,(cell.w*UV.y-p.y)/d.y);
    path = max(0.0,path);
    vec3 spot = p+d*path*0.52;
    vec4 grain = texture(tissue,vec2(spot.x-spot.z*0.51,spot.y+0.38*spot.x)*0.31+COLOR.r);
    float key = max(0.0,dot(n,vec3(-0.58,0.71,0.39)));
    float fill = max(0.0,dot(n,vec3(0.85,0.41,0.29)));
    float shine = max(0.0,dot(n,normalize(VIEW+vec3(-0.58,0.71,0.39))));
    vec3 tr = exp2(-vec3(0.74,1.75,3.86)*path*(0.59+COLOR.b*0.67));
    vec3 ochre = mix(vec3(0.29,0.118,0.017),vec3(0.59,0.43,0.062),COLOR.g);
    vec3 light = ochre*(0.136+0.69*key+0.28*fill)*(0.30+1.23*grain.g);
    light += tr*vec3(0.23,0.21,0.083)*(0.18+0.72*grain.a);
    light *= 0.48+0.54*smoothstep(-0.41,0.91,p.y+grain.g*0.54);
    light += vec3(1.0,0.89,0.65)*(pow(shine,52.0)*0.25+0.046*pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0));
    float floor_y = texture(terrain,site.xz/vec2(3.2,2.4)+0.5).r;
    float foot = smoothstep(-0.01,0.082,site.y-floor_y);
    ALBEDO = light*(0.29+0.71*foot)*(0.76+0.24*COLOR.b);
}

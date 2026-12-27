shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D satin : repeat_enable, filter_linear_mipmap;
varying vec4 cell;
varying flat mat3 frame;

void vertex() {
    cell = CUSTOM0;
    vec4 q = CUSTOM1;
    mat3 m = mat3(MODELVIEW_MATRIX);
    mat3 b = mat3(vec3(1,0,0),vec3(0,1,0),vec3(0,0,1));
    for (int i=0; i<3; i++) {
        b[i] += 2.0*cross(q.xyz,cross(q.xyz,b[i])+q.w*b[i]);
    }
    frame = mat3(normalize(m*b[0]),normalize(m*b[1]),normalize(m*b[2]));
}

vec3 axes(vec3 p) {
    return vec3(0.866025*p.x+0.5*p.z,p.z,-0.866025*p.x+0.5*p.z);
}

vec3 bank(vec3 r) {
    float edge = smoothstep(0.80,0.985,abs(r.x+0.32*r.y));
    float main = smoothstep(0.64,0.86,r.y-0.21*r.x);
    float studio = 1.0-smoothstep(0.04,0.19,abs(r.x+r.y*0.26+0.46));
    return vec3(0.78,0.86,1.0)*(0.07+0.36*max(0.0,r.y)+edge*0.52)
        + vec3(1.0,0.94,0.79)*(main*1.41+studio*smoothstep(-0.2,0.3,r.y)*1.24);
}

vec3 wine(vec3 p, float h, vec3 view, vec3 n, float seed, float kind) {
    vec4 wood = texture(satin,vec2(p.x+0.34*p.z,p.z+0.85*p.y)*0.113+seed);
    n = normalize(n+vec3(wood.g-0.5,wood.r-0.5,wood.r-0.5)*0.092);
    vec3 ray = refract(-view,n,0.47);
    vec3 d = axes(ray);
    vec3 lengths = (0.881-axes(p)*sign(d))/max(abs(d),vec3(0.00001));
    float chord = min((ray.y>0.0 ? h-p.y : p.y)/max(0.0001,abs(ray.y)),
        min(lengths.x,min(lengths.y,lengths.z)));
    chord = clamp(chord,0.0,2.0);
    vec3 back = p+chord*ray;
    vec3 radial = abs(axes(p+ray*chord*0.31));
    float dist = max(radial.x,max(radial.y,radial.z))+0.084*(wood.b-0.5);
    float skin = smoothstep(0.31,0.72,dist+0.29*(seed-0.47));
    float gold = exp2(-abs(dist-0.37-0.31*seed)*23.0);
    vec3 tint = exp2(-vec3(1.33,5.92,9.82)*chord*(0.78+0.76*seed)*(1.26-0.59*skin));
    float stem = smoothstep(0.12,0.86,back.y/h);
    float scatter = 0.18+0.16*seed+0.25*stem+0.093*wood.a;
    float surface = 0.57+0.42*(frame*n).y;
    vec3 body = (vec3(0.132,0.003,0.003)+vec3(0.75,0.091,0.007)*tint*scatter*3.1)*surface;
    body += vec3(0.68,0.10,0.004)*(0.039+0.22*skin+0.17*gold)*(0.42+0.89*wood.b);
    body *= 1.0-0.66*step(2.5,kind);
    float edge = 1.0-step(0.18,abs(kind-1.0));
    vec3 spec = bank(frame*reflect(-view,n));
    return body+spec*(0.065+0.098*edge)+edge*vec3(0.019,0.009,0.006);
}

vec3 brass(vec3 p, vec3 view, vec3 n, float seed, float kind) {
    vec2 uv = vec2(p.x+0.71*p.y,p.z-0.83*p.y);
    vec4 film = texture(satin,uv*0.18+seed);
    vec4 rib = texture(satin,vec2(p.y,p.x+0.45*p.z)*0.091+seed);
    float bezel = step(1.5,kind);
    float tarnish = smoothstep(0.36,0.81,film.b+0.22*rib.a)*(1.0-0.8*bezel);
    n = normalize(n+(vec3(rib.g,rib.r,film.r)-0.5)*0.21);
    vec3 r = frame*reflect(-view,n);
    vec3 ore = mix(vec3(0.99,0.60,0.128),vec3(0.97,0.78,0.317),seed);
    vec3 oxide = mix(vec3(0.31,0.117,0.052),vec3(0.14,0.117,0.20),
        smoothstep(0.40,0.82,tarnish+0.25*(1.0-abs(dot(n,view)))));
    ore = mix(ore,oxide,tarnish*0.81);
    float stripe = smoothstep(0.811,0.889,abs(r.x-0.27*r.z));
    float bounce = 1.0-smoothstep(0.064,0.22,abs(r.y-0.38*r.x+0.38));
    vec3 radiance = bank(r)*(0.76+0.48*stripe+0.48*bezel);
    radiance += vec3(1.0,0.87,0.66)*bounce*(0.32+0.21*bezel);
    float groove = 0.91+0.38*rib.a-0.24*film.a;
    return ore*(0.097+0.91*radiance+0.19*stripe)*groove+vec3(0.012,0.011,0.019);
}

void fragment() {
    vec3 p = cell.xyz;
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 v = normalize(transpose(frame)*VIEW);
    float seed = COLOR.r;
    bool metal = COLOR.b>0.5;
    float root = metal ? smoothstep(-0.58,0.61,p.y) : smoothstep(0.26,0.91,p.y/cell.w);
    vec3 color;
    if (metal) color = brass(p,v,n,seed,UV.x);
    else color = wine(p,cell.w,v,n,seed,UV.x);
    ALBEDO = color*(0.25+0.75*root)/(1.0+0.39*max(color.x,max(color.y,color.z)));
}

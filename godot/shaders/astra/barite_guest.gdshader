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
    vec3 ray = refract(-view,n,0.47);
    vec3 d = axes(ray);
    vec3 lengths = (0.881-axes(p)*sign(d))/max(abs(d),vec3(0.00001));
    float chord = min((ray.y>0.0 ? h-p.y : p.y)/max(0.0001,abs(ray.y)),
        min(lengths.x,min(lengths.y,lengths.z)));
    chord = clamp(chord,0.0,2.0);
    vec3 tint = exp2(-vec3(0.91,5.92,9.82)*chord*(0.68+0.76*seed));
    vec3 back = p+chord*ray;
    float stem = smoothstep(0.12,0.86,back.y/h);
    float scatter = 0.19+0.20*seed+0.23*stem;
    float surface = 0.57+0.40*(frame*n).y;
    vec3 body = (vec3(0.26,0.009,0.003)+vec3(0.65,0.094,0.009)*tint*scatter*2.7)*surface;
    body += vec3(0.71,0.17,0.019)*smoothstep(0.80,0.98,length(back.xz))*0.29;
    body *= 1.0-0.58*step(2.5,kind);
    float edge = 1.0-step(0.18,abs(kind-1.0));
    vec3 spec = bank(frame*reflect(-view,n));
    return body+spec*(0.16+0.16*edge)+edge*vec3(0.072,0.026,0.019);
}

vec3 brass(vec3 p, vec3 view, vec3 n, float seed) {
    vec2 uv = vec2(p.x+0.71*p.y,p.z-0.83*p.y);
    vec4 film = texture(satin,uv*0.23+seed);
    vec4 rib = texture(satin,vec2(p.y,p.x+0.45*p.z)*0.12+seed);
    float tarnish = smoothstep(0.45,0.87,film.b+0.09*rib.a);
    n = normalize(n+vec3(rib.g,rib.r,film.r)*0.14-0.07);
    vec3 r = frame*reflect(-view,n);
    vec3 ore = mix(vec3(0.87,0.54,0.155),vec3(0.96,0.81,0.47),seed);
    ore = mix(ore,vec3(0.18,0.12,0.084),tarnish*0.81);
    vec3 radiance = bank(r);
    return ore*(0.13+0.57*radiance+0.071*rib.a)*(0.86+0.23*film.b)+vec3(0.015,0.018,0.022);
}

void fragment() {
    vec3 p = cell.xyz;
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 v = normalize(transpose(frame)*VIEW);
    float seed = COLOR.r;
    bool metal = COLOR.b>0.5;
    float root = metal ? smoothstep(-0.58,0.61,p.y) : smoothstep(0.26,0.91,p.y/cell.w);
    vec3 color;
    if (metal) color = brass(p,v,n,seed);
    else color = wine(p,cell.w,v,n,seed,UV.x);
    ALBEDO = color*(0.25+0.75*root)/(1.0+0.39*max(color.x,max(color.y,color.z)));
}

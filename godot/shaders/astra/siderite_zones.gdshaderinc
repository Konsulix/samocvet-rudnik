// The first generation of carbonate traps a fan of acicular iron oxide.
// Intersect three oblique planes in the sheared, unbent *physical* frame,
// then evaluate finite, tapered needles only within that part of the ray.
vec4 needles(vec3 start, vec3 ray, float reach, vec3 plane, vec2 root_v,
             float tilt, float salt, float lod, float density, vec3 k, vec3 light) {
    float speed = dot(plane,ray);
    float t = (salt*.29-dot(plane,start))*sign(speed)/max(.00001,abs(speed));
    if (t<=.0 || t>=reach) return vec4(0.);
    vec2 g = start.xy+ray.xy*t-root_v;
    g.x -= .013*sin(9.*g.y+salt);
    float length_v = length(g);
    if (g.y<=.0 || length_v>=.991) return vec4(0.);
    float theta = atan(g.x,g.y)-tilt;
    float arc = (theta+.879)*13.2;
    float blade = floor(arc);
    vec3 hash = fract(sin(vec3(11.13,77.46,41.28)*(blade+salt*13.72))*vec3(437.2,563.8,218.9));
    float height = (.472+.162*salt+.358*hash.y)*(1.-.626*theta*theta);
    float along = length_v/max(.02,height);
    float width = (.0062+.014*hash.x*hash.x)*(1.-.83*along);
    float cross_v = (fract(arc)-.24-.52*hash.z)*length_v/13.2;
    float aa = .00163*exp2(lod);
    float fillet = 1.-smoothstep(width-aa,width+aa,abs(cross_v));
    float alpha = fillet*smoothstep(-.003,aa,height-length_v)*(1.-smoothstep(.674,.956,abs(theta)));
    alpha *= smoothstep(.0,.032,min(t,reach-t))*mix(.53,1.,hash.x);
    float glint = smoothstep(.67,.971,.55*hash.y+.35*light.y+.48*light.z-.21*light.x);
    float glancing = smoothstep(-aa,aa,cross_v);
    vec3 oxide = vec3(.033,.014,.006)*(.43+hash.z);
    oxide += vec3(.87,.488,.144)*(.047+.94*glint)*glancing;
    return vec4(oxide*exp(-k*t*density),alpha);
}

vec3 iron_fan(vec3 body, vec3 p, vec3 r, float travel, float seed, float lod,
              float density, vec3 k, vec3 light) {
    vec3 start = vec3(.5*(p.x-p.y),.5*(p.x+p.y),p.z+habit.w*(bend(p.xy)+.23));
    vec3 ray = vec3(.5*(r.x-r.y),.5*(r.x+r.y),r.z);
    float hand = seed<.5 ? -1. : 1.;
    start.x *= hand;
    ray.x *= hand;
    vec2 stem = vec2(-.156+.157*phase,-.355+.102*seed);
    float lean = -.157+.341*phase;
    vec4 far_v = needles(start,ray,travel,vec3(-.22,-.16,1.),stem,-.24+lean,.087,lod,density,k,light);
    vec4 mid = needles(start,ray,travel,vec3(.317,-.34,1.),stem+vec2(.067,.038),.357+lean,.52,lod,density,k,light);
    vec4 near = needles(start,ray,travel,vec3(-.219,-.19,1.),stem+vec2(-.022,.032),.058+lean,.845,lod,density,k,light);
    body = mix(body,far_v.rgb,far_v.a);
    body = mix(body,mid.rgb,mid.a);
    return mix(body,near.rgb,near.a);
}

// Integrate two intervals of cloudy carbonate between nested rhomb
// sections. A dark pulse of iron was deposited just outside the seam.
vec3 banded(vec3 color, vec3 p, vec3 r, float distance_v, float seed,
            float density, float noise_v, float incident) {
    p.xy += vec2(.119,-.161)*(seed-.43);
    float core = .508+.174*seed+.027*(noise_v-.5);
    float inner = central_layer(p,r,core-.019,distance_v);
    float rim = central_layer(p,r,core+.029,distance_v);
    float ledge = central_layer(p,r,core+.106,distance_v);
    float flake = central_layer(p,r,core+.123,distance_v);
    float iron = max(.0,ledge-rim)*density;
    float milk = max(.0,rim-inner+.84*(flake-ledge))*density;
    vec3 seam = mix(vec3(.184,.072,.022),vec3(.942,.758,.467),noise_v);
    float light = .316+.52*incident;
    float scatter = .39+.55*smoothstep(.22,.62,noise_v);
    return mix(color*exp(-vec3(2.1,3.8,4.9)*iron),seam*light,scatter*(1.-exp(-3.9*milk)));
}

// Interference on an uneven weathering front. Only the specular return
// is coloured. Incidence and local film thickness both change the hue.
vec3 tarnish(vec3 light, vec3 g, vec3 r, float cosine, float seed, float etch, inout vec3 body, vec2 uv) {
    vec2 coord = uv*.174+seed+phase;
    vec3 map = texture(silt,coord).rgb;
    float actual = .78*map.r+.16*g.b+.06*map.g;
    float wet = smoothstep(.349,.644,actual+.187*cell.x+.053*g.g+.089*cell.y);
    float thickness = 212.+76.*actual+26.*cell.y+26.*seed;
    float projected = sqrt(.68+.32*cosine*cosine);
    vec3 phase_v = thickness*projected*23.46/vec3(638.,527.,442.);
    vec3 spectrum = .5+.5*cos(phase_v+.09);
    float strike = smoothstep(-.796,.627,r.y-.321*r.x+.136*r.z);
    vec3 iridescence = (.078+pow(spectrum,vec3(1.29))*vec3(.63,.724,.943));
    vec3 oxide = iridescence*(.026+.087*strike+.073*(1.-cosine));
    body *= 1.-wet*(.771-.169*etch);
    return mix(light,oxide+light*(.519+.74*iridescence),wet*(.88-.17*etch));
}

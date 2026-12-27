// The same pocket feeds two intersecting fractures. Copper salts
// darken as they cool. Only the advancing growth front catches gold.
uniform sampler2D vein_map : filter_linear_mipmap, repeat_disable;
uniform bool living = false;

vec4 deposit(vec3 p, vec3 d, float reach, vec3 plane, float leaf, float blur,
             float clock, vec3 absorb, float extra, out float t) {
    vec3 n = plane/radii;
    float rate = dot(d,n);
    t = (-0.1484375*plane.y-dot(n,p))/(rate+(rate<0.0 ? -0.00001 : 0.00001));
    if (t<=0.0 || t>=reach) return vec4(0);
    vec3 q = (p+d*t)/radii;
    vec2 uv = 0.5+0.50*q.xy;
    if (leaf>0.5) uv.x = 1.0-uv.x;
    float inside = 1.0-smoothstep(0.73,0.94,abs(q.z));
    inside *= smoothstep(0.0,0.029,min(t,reach-t));
    vec4 vein = textureLod(vein_map,vec2((uv.x+leaf)*0.5,uv.y),blur);
    if (vein.a<0.009) return vec4(0);
    float travel = vein.g/max(0.04,vein.r);
    float time = fract(clock-0.76*travel-0.12*leaf);
    float pulse = exp2(-36.0*abs(time-0.23));
    float flare = smoothstep(0.0,0.24,time)*(1.0-smoothstep(0.24,0.62,time));
    float grain = clamp(vein.b/max(0.11,vein.r),0.0,1.0);
    float warm = smoothstep(0.09,0.77,grain+flare*0.49+0.17*q.y);
    vec3 glint = in_view(reflect(d,normalize(n+vec3(grain-0.5,0.11,0.0))));
    vec3 metal = mix(vec3(0.088,0.036,0.016),vec3(0.99,0.58,0.23),warm);
    metal *= (0.50+0.43*glint.y+0.54*grain+0.42*flare)*(1.0-0.30*leaf);
    metal += vec3(1.0,0.81,0.47)*pulse*(0.62+1.04*grain);
    float aged = 1.0-smoothstep(0.12,0.91,travel)*(0.47-0.44*flare);
    float ink = smoothstep(0.024,0.83,vein.r)*aged;
    vec3 col = mix(vec3(0.049,0.023,0.015),metal,ink);
    float depth = extra+t;
    col *= exp2(-absorb*depth*0.82);
    float mask = (0.82*vein.r+0.25*vein.a)*(1.0-0.26*leaf)*aged;
    return vec4(col,inside*min(0.98,mask)*exp2(-0.49*depth));
}

vec3 mineral_front(vec3 body, vec3 p, vec3 d, float reach, float pixel, float clock,
                   vec3 absorb, float extra, inout float distance_to_salt) {
    float a;
    float b;
    float blur = clamp(log2(max(pixel,0.0001)*285.0)+0.34+extra,0.46,3.8);
    vec4 one = deposit(p,d,reach,vec3(0.34-phase*0.62,0.32,1),0.0,blur,clock,absorb,extra,a);
    vec4 two = deposit(p,d,reach,vec3(0.74,phase-0.61,1),1.0,blur+0.42,clock,absorb,extra,b);
    if (one.a>0.62) distance_to_salt = min(distance_to_salt,extra+a);
    if (two.a>0.62) distance_to_salt = min(distance_to_salt,extra+b);
    vec4 front = a<b ? one : two;
    vec4 rear = a<b ? two : one;
    return mix(mix(body,rear.rgb,rear.a),front.rgb,front.a);
}

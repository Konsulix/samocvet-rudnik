// Seven twinned crystals. Four rows per blade: centre and three inverse
// axes. Clip the reflected ray against four opposing pairs of planes.
// The nearest entry determines the visible face, its exit the red path.
uniform vec4 vein[56];
uniform vec3 midplane;

vec4 basal(vec3 p) {
    return vec4(p.x,p.y+0.38*p.x,p.y-0.38*p.x,p.z);
}

vec3 lost_vein(vec3 p, vec3 ray, vec3 normal, mat3 view, vec3 iron, float f, float trace) {
    bool reverse_side = dot(normal,midplane)<0.0;
    if (reverse_side) {
        ray = reflect(ray,midplane);
        p = reflect(p,midplane);
    }
    float nearest = 10.0;
    float length_in_ore = 0.0;
    float behind = 0.0;
    int first = -1;
    vec3 loc = vec3(0.0);
    for (int i=0; i<14; i++) {
        int base = 4*i;
        vec3 from = p-vein[base].xyz;
        vec3 x = vein[base+1].xyz;
        vec3 y = vein[base+2].xyz;
        vec3 z = vein[base+3].xyz;
        vec3 a = vec3(dot(x,from),dot(y,from),dot(z,from));
        vec3 b = vec3(dot(x,ray),dot(y,ray),dot(z,ray));
        vec4 direction = basal(b);
        vec4 inv = (2.0*step(vec4(0.0),direction)-1.0)/max(abs(direction),vec4(0.00001));
        vec4 mid = -basal(a)*inv;
        vec4 enter = mid-abs(inv);
        vec4 leave = mid+abs(inv);
        float lo = max(max(enter.x,enter.y),max(enter.z,enter.w));
        float hi = min(min(leave.x,leave.y),min(leave.z,leave.w));
        behind += max(hi-max(0.0,lo),0.0);
        if (lo>0.0 && hi>lo && lo<nearest) {
            nearest = lo;
            first = base;
            loc = a+b*lo;
            length_in_ore = hi-lo;
        }
    }

    vec3 silver = iron/(1.0+1.6*iron)*0.96;
    if (first < 0) return silver;
    vec3 x = vein[first+1].xyz;
    vec3 y = vein[first+2].xyz;
    vec3 z = vein[first+3].xyz;
    float habit_seed = vein[first].w;
    vec4 planes = basal(loc);
    float radius = max(abs(planes.x),max(abs(planes.y),abs(planes.z)));
    bool table = abs(planes.w)>radius;
    vec3 facet = z;
    if (!table) {
        if (abs(planes.x)>0.99997) facet = x;
        else facet = y+(abs(planes.y)>abs(planes.z)?0.38:-0.38)*x;
    }
    facet = normalize(facet);
    if (dot(facet,ray)>0.0) facet = -facet;
    vec2 uv = vec2(loc.x,loc.y*1.6)*0.34+habit_seed;
    vec4 etch = textureLod(steps,uv,1.94);
    vec4 stain = textureLod(steps,uv*0.39+0.72,1.1);
    float growth = 0.9+0.083*sin(117.0*radius+6.6*etch.a)*smoothstep(0.54,0.93,radius);
    float edge = smoothstep(0.62,1.0,radius+0.19*(stain.a-0.5));
    vec3 r = normalize(facet+0.089*(etch.rgb-0.5)+0.083*loc.x*normalize(x));
    float facing = clamp(dot(r,-ray),0.0,1.0);
    vec3 outgoing = reflect(ray,r);
    if (reverse_side) outgoing = reflect(outgoing,midplane);
    vec3 lamp = light_field(view*(outgoing+0.34*(p+nearest*ray)),2.78,0.85);
    float flakes = (0.62+0.47*stain.a+0.31*etch.b)*growth;
    float depth = mix(0.138,0.077,edge)+length_in_ore*(0.38+0.51*stain.a);
    depth += 0.34*max(0.0,behind-length_in_ore);
    vec3 red = exp(-vec3(8.7,48.0,74.0)*depth)*(0.42+0.79*habit_seed);
    vec3 glint = mix(vec3(0.117,0.074,0.074),vec3(0.45,0.47,0.55),pow(1.0-facing,4.0));
    vec3 bright = lamp*glint*(table?0.78:0.97);
    if (!table) {
        red *= 0.24;
        bright *= vec3(1.26,1.48,1.64)*(0.81+0.19*sin(loc.z*20.0+3.1*stain.a));
    }
    vec3 phantom = (red+bright/(1.0+bright*0.92))*flakes;
    float coating = 0.73+0.11*trace;
    return mix(silver,phantom*trace+0.029*iron,coating*(1.0-f));
}

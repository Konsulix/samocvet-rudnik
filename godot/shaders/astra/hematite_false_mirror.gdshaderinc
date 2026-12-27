// Seven twinned crystals. Four rows per blade: centre and three inverse
// axes. Clip the reflected ray against four opposing pairs of planes.
// The nearest entry determines the visible face, its exit the red path.
uniform vec4 vein[56];
uniform vec3 midplane;
uniform float back_depth;

const vec4 BEVEL = vec4(0.167,0.077,0.077,0.064);
const vec4 GIRDLE = vec4(1.0,1.0,1.0,0.916)+BEVEL*0.34;

vec4 basal(vec3 p) {
    return vec4(p.x,p.y+0.38*p.x,p.y-0.38*p.x,p.z);
}

// Intersection of four slabs. Parallel rays preserve the sign of the
// interval even when the tablet is almost edge-on in the reflection.
vec2 interval4(vec4 pos, vec4 direction, vec4 extent) {
    vec4 inv = (2.0*step(vec4(0.0),direction)-1.0)/max(abs(direction),vec4(0.00001));
    vec4 mid = -pos*inv;
    vec4 enter = mid-abs(inv)*extent;
    vec4 leave = mid+abs(inv)*extent;
    return vec2(max(max(enter.x,enter.y),max(enter.z,enter.w)),
                min(min(leave.x,leave.y),min(leave.z,leave.w)));
}

vec3 lost_vein(vec3 p, vec3 ray, vec3 normal, mat3 view, vec3 iron, float f, float trace) {
    bool reverse_side = dot(normal,midplane)<0.0;
    if (reverse_side) {
        ray = reflect(ray,midplane);
        p = reflect(p,midplane)-midplane*back_depth;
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
        vec4 origin = basal(a);
        vec4 direction = basal(b);
        vec2 body = interval4(origin,direction,vec4(1.0));
        if (body.y<=max(body.x,0.0)) continue;
        // Only a ray that crossed the prism pays for the smaller terminal
        // rhombohedra. Truncate the point obliquely on both sides.
        float bias = vein[base].w*0.32-0.16;
        origin.w = a.y+bias*a.x;
        direction.w = b.y+bias*b.x;
        vec2 high = interval4(origin+a.z*BEVEL,direction+b.z*BEVEL,GIRDLE);
        vec2 low = interval4(origin-a.z*BEVEL,direction-b.z*BEVEL,GIRDLE);
        float lo = max(max(low.x,high.x),body.x);
        float hi = min(min(low.y,high.y),body.y);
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
    float bias = habit_seed*0.32-0.16;
    vec4 planes = basal(loc);
    planes.w = loc.y+bias*loc.x;
    vec4 edges = abs(planes);
    vec4 cut = (edges+abs(loc.z)*BEVEL)/GIRDLE;
    vec4 scores = max(cut,vec4(edges.xyz,0.0));
    float radius = max(max(scores.x,scores.y),max(scores.z,scores.w));
    bool table = abs(loc.z)>radius;
    vec3 facet = z;
    if (!table) {
        // Fixed swizzles also work on mobile backends without dynamic
        // vector component access.
        vec4 slope = sign(planes*loc.z)*BEVEL*step(edges,cut);
        if (scores.x==radius) facet = x+slope.x*z;
        else if (scores.y==radius) facet = y+0.38*x+slope.y*z;
        else if (scores.z==radius) facet = y-0.38*x+slope.z*z;
        else facet = y+bias*x+slope.w*z;
    }
    facet = normalize(facet);
    if (dot(facet,ray)>0.0) facet = -facet;
    vec2 uv = vec2(loc.x,loc.y*1.6)*0.34+habit_seed;
    vec4 etch = textureLod(steps,uv,1.94);
    vec4 stain = textureLod(steps,uv*0.39+0.72,1.1);
    float growth = 0.94+0.093*sin(117.0*radius+6.6*etch.a)*smoothstep(0.54,0.93,radius);
    float edge = smoothstep(0.62,1.0,radius+0.19*(stain.a-0.5));
    vec3 r = normalize(facet+0.089*(etch.rgb-0.5)+0.083*loc.x*normalize(x));
    float facing = clamp(dot(r,-ray),0.0,1.0);
    vec3 outgoing = reflect(ray,r);
    if (reverse_side) outgoing = reflect(outgoing,midplane);
    vec3 lamp = light_field(view*(outgoing+0.34*(p+nearest*ray)),2.17,0.85);
    float flakes = (0.62+0.47*stain.a+0.31*etch.b)*growth;
    // Follow the reflected ray into the virtual blade. As in blood
    // mica, the oxide layers move at different rates beneath the rim.
    vec3 inside = refract(ray,r,0.39);
    float path = min(0.145,length_in_ore*0.84)/max(0.4,-dot(inside,r));
    vec2 shift = vec2(dot(inside,x),1.6*dot(inside,y))*path*0.34;
    vec4 near_ore = textureLod(steps,(uv+shift*0.23)*0.68+0.24,1.58);
    vec4 deep_ore = textureLod(steps,(uv+shift*0.87)*1.12+0.65,2.4+5.0*path);
    float band = smoothstep(0.29,0.77,0.61*near_ore.a+0.39*deep_ore.b);
    float depth = mix(0.143,0.069,edge)+length_in_ore*(0.37+0.51*stain.a);
    depth += 0.34*max(0.0,behind-length_in_ore);
    depth *= 0.75+0.97*band+0.19*deep_ore.a;
    vec3 red = exp(-vec3(8.35,44.0,72.0)*depth)*(0.39+0.91*habit_seed);
    red += vec3(0.048,0.0046,0.002)*near_ore.b*(1.0-band);
    vec3 glint = mix(vec3(0.115,0.067,0.065),vec3(0.45,0.47,0.55),pow(1.0-facing,4.0));
    vec3 bright = lamp*glint*(table?0.73:1.04);
    if (!table) {
        red *= 0.46;
        bright *= vec3(1.29,1.53,1.72)*(0.9+0.1*sin(loc.z*20.0+3.1*stain.a));
    }
    vec3 phantom = (red+bright/(1.0+bright*0.92))*flakes;
    float coating = (0.735+0.121*trace)*smoothstep(0.0,0.009,length_in_ore);
    return mix(silver,phantom*trace+0.029*iron,coating*(1.0-f));
}

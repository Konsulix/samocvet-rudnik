// Highlights are images of the same room in every facet. LOD turns a
// sharp lamp into a broad sheen on corroded faces. Root units are fixed
// even when the studio rescales the specimen to fit its card.
uniform sampler2D studio_map : repeat_disable, filter_linear_mipmap;
uniform vec2 roof_scale;
uniform sampler2D roof : repeat_disable, filter_linear_mipmap;
uniform float tablets[8];
uniform vec4 centers[8];  // xyz in root space, w = {111} plane intercept
uniform vec4 spans[8];    // half dimensions and inverse mean radius
uniform vec4 spins[8];    // unit quaternions, lattice to root
uniform vec3 ground_color = vec3(0.18,0.12,0.081);
uniform float ground_amount = 0.0;
uniform vec4 roots[12];
uniform vec4 guests[4];

float guest_shadow(vec3 p) {
    float least = 5.0;
    for (int i=0;i<4;i++) {
        vec4 c = guests[i];
        if (c.w<=.0) break;
        vec3 d = p-c.xyz;
        least = min(least,dot(d,d)/(c.w*c.w));
    }
    return .19+.81*smoothstep(.57,2.31,least);
}

float root_shadow(vec3 p) {
    float least = 5.0;
    for (int i=0;i<12;i++) {
        vec4 c = roots[i];
        if (c.w<=.0) break;
        vec3 d = p-c.xyz;
        least = min(least,dot(d,d)/(c.w*c.w));
    }
    return .13+.87*smoothstep(.86,3.98,least);
}

vec3 unspin(vec4 q, vec3 w) {
    return w + 2.0*cross(q.xyz, cross(q.xyz,w) - q.w*w);
}

vec3 silk(vec3 direction, float lod) {
    vec3 n = direction / dot(abs(direction),vec3(1.0));
    vec2 st = n.z >= 0.0 ? n.xy : (1.0-abs(n.yx))*sign(n.xy+vec2(.0000001));
    vec3 light = textureLod(studio_map,st*0.49+0.5,lod).rgb;
    return light*light*5.0;
}

vec3 room(vec3 d, vec3 p, mat3 view, float blur) {
    vec3 w = p - vec3(0.0,0.24,0.0);
    // Intersection with a finite sphere. A single broad face may see
    // both a black flag and a silk, with a different edge at each depth.
    float b = dot(w,d);
    float t = sqrt(max(0.01,b*b + 4.1 - dot(w,w))) - b;
    vec3 dir = normalize(view*(w+t*d));
    vec3 sky = silk(dir,blur);
    // A curved white ceiling and a low strip of warm bounce in the
    // studio. Only the lights move across the face when the card turns.
    float high = smoothstep(.02,.91,dir.y);
    float low = smoothstep(.29,.98,-dir.y);
    sky += vec3(.043,.061,.092)*(.4+high+.23*low);
    sky += vec3(.119,.143,.174)*high*high+vec3(.101,.077,.061)*low;
    // A long reflected strip gives the dark, downward-facing parts a
    // slim penumbra as they roll through the bottom of the studio.
    float line = dir.y+.39*dir.x-.31*dir.z+.54;
    float edge = .013+.006*blur;
    float silk_edge = 1.-smoothstep(.0,edge,abs(line-.021));
    float bounce = smoothstep(-.23,-.025,line)*(1.-smoothstep(.0,edge,line));
    sky += (1.45*silk_edge+.57*bounce)*vec3(.88,.954,1.13)*smoothstep(-.5,.56,dir.z);
    if (ground_amount<.5) return sky;
    float bed = smoothstep(0.18,0.68,-d.y-0.18*p.y);
    bed *= 1.0-smoothstep(0.58,1.31,length(p.xz+d.xz*(p.y+0.10)/max(-d.y,0.14)));
    return mix(sky,ground_color,bed*.65);
}

float gap_to(vec3 p, vec3 size, float trim) {
    vec3 h = abs(p);
    vec3 m = h - size;
    float dist = max(m.x,max(m.y,m.z));
    float cap = (dot(h,1.0/size)-trim)*min(size.x,min(size.y,size.z))*0.57735;
    return max(dist,cap);
}

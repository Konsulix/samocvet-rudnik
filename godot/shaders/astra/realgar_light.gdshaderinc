// A soft strip has edges, so a specular response can cross an entire
// growth face while the next face remains dark.
float panel(vec3 r, vec3 axis, vec3 along, vec2 size, float blur) {
    vec2 a = abs(vec2(dot(r,along),dot(r,cross(along,axis))));
    float edge = max(a.x-size.x,a.y-size.y);
    return smoothstep(-blur,blur,-edge)*smoothstep(0.25,0.56,dot(r,axis));
}

vec3 reflection(vec3 r, float rough) {
    float softness = 0.028+0.18*rough;
    float key = panel(r,vec3(-0.49,0.61,0.62),vec3(0.79,0,0.61),vec2(0.51,0.11),softness);
    float arch = panel(r,vec3(0.23,0.89,-0.39),vec3(0.86,0,0.51),vec2(0.57,0.12),softness);
    float rim = panel(r,vec3(0.93,0.17,0.33),vec3(-0.33,0,0.94),vec2(0.058,0.58),softness);
    float strip = panel(r,vec3(-0.82,0.15,-0.55),vec3(-0.56,0,0.83),vec2(0.092,0.58),softness);
    vec3 silk = vec3(0.86,0.66,0.61)*(0.011+0.061*smoothstep(-0.47,0.66,r.y));
    float sill = smoothstep(0.39,0.99,dot(r,vec3(-0.81,0.54,0.22)));
    float fill = smoothstep(0.73,0.98,dot(r,vec3(0.56,0.69,0.46)));
    silk += vec3(0.37,0.35,0.41)*sill+vec3(0.31,0.37,0.49)*fill;
    return silk+(1.0-rough*0.58)*(vec3(1.0,0.88,0.75)*(key*0.72+arch*0.76)
            +vec3(0.73,0.84,1.0)*rim*0.5+vec3(1.0,0.81,0.64)*strip*0.88);
}

vec3 backlight(vec3 r) {
    float window = smoothstep(0.54,0.986,dot(r,vec3(-0.32,0.61,-0.72)));
    float lamp = smoothstep(0.64,0.98,dot(r,vec3(0.81,0.19,-0.55)));
    float hall = 0.035+0.25*smoothstep(-0.47,0.58,r.y)+1.51*window+1.15*lamp;
    return hall*vec3(1.0,0.82,0.71);
}

#ifndef REALGAR_LEAF
void clip_roof(inout vec2 span, vec3 origin, vec3 ray, vec3 axis, float top) {
    float v = dot(ray,axis);
    float t = (top-dot(origin,axis))/(v<0.0 ? min(v,-0.00001) : max(v,0.00001));
    if (v>0.0) span.y = min(span.y,t);
    else span.x = max(span.x,t);
}

#include "res://shaders/astra/common/phantom.gdshaderinc"

// The shared deposit is carried on both sides of the actual skewed shell.
vec4 old_face(vec3 hit, float top, vec3 size, float scale, float seed, float depth, vec3 sigma) {
    vec2 uv = vec2(hit.x+hit.z*0.71,hit.y-hit.z*0.39)*0.43+seed;
    vec4 flakes = textureLod(fields,uv,1.58+min(1.7,depth*0.75));
    float roof = top-hit.y-scale*max(abs(hit.x)*0.77,abs(hit.z)*0.65);
    float wall = min(size.x-abs(hit.x),size.z-abs(hit.z));
    vec4 trace = phantom_layer(top-hit.y,roof,wall,flakes.bra,vec3(1.16,0.37,0.073),scale);
    float inner = 1.0-smoothstep(0.0,0.038,abs(roof-0.134+0.053*flakes.b));
    float mantle = smoothstep(0.012,0.15,depth)*smoothstep(0.08,0.4,hit.y/top);
    trace.a *= mantle*(0.39+0.61*smoothstep(0.18,0.69,flakes.b+0.46*flakes.a));
    trace.rgb += vec3(0.63,0.14,0.017)*inner;
    trace.rgb *= exp(-sigma*depth*0.67)*(0.16+0.84*(1.0-smoothstep(0.04,0.36,roof)));
    return trace;
}

// A former, smaller generation terminated inside the present crystal.
// The ray crosses its dusted pinacoids and four inclined roof planes.
// Highlights sit on those buried seams, behind the absorbing red rind.
vec3 phantom(vec3 p, vec3 d, float reach, float h, float tint, vec3 sigma) {
    vec3 n = vec3(cell.x,1.0,cell.y);
    vec3 a = vec3(p.x+cell.z*p.z,dot(p,n),p.z);
    vec3 v = vec3(d.x+cell.z*d.z,dot(d,n),d.z);
    float top = h*(0.66+0.11*tint);
    float scale = clamp(h*0.39,0.24,1.0);
    vec3 size = vec3(0.69,top*0.455,cell.w*0.68);
    vec2 span = box_hit(a-vec3(0,0.545*top,0),v,size);
    clip_roof(span,a,v,vec3(0.77*scale,1,0),top);
    clip_roof(span,a,v,vec3(-0.77*scale,1,0),top);
    clip_roof(span,a,v,vec3(0,1,0.65*scale),top);
    clip_roof(span,a,v,vec3(0,1,-0.65*scale),top);
    span = vec2(max(0.0,span.x),min(reach,span.y));
    if (span.y<=span.x) return vec3(0);
    vec4 entry = old_face(a+v*span.x,top,size,scale,tint,span.x,sigma);
    vec4 rear = old_face(a+v*span.y,top,size,scale,tint,span.y,sigma);
    vec4 pair = phantom_pair(entry,rear,span.y-span.x);
    return pair.rgb*pair.a;
}

// Amber crystallites trapped on two discontinuous growth horizons.
// Intersect them back to front and attenuate through the red overgrowth.
vec3 sun_dust(vec3 body, vec3 p, vec3 ray, float reach, float h,
        float seed, vec3 sigma, float height, float turn, float strength) {
    vec3 slope = vec3(cell.x+0.13*turn,1.0,cell.y-0.19*turn);
    float speed = dot(slope,ray);
    if (abs(speed)<0.0001) return body;
    float t = (height*h-dot(p,slope))/speed;
    if (t<=0.0 || t>=reach) return body;
    vec3 q = p+t*ray;
    vec2 xz = vec2(q.x+q.z*cell.z,q.z/cell.w);
    float lip = max(abs(xz.x),abs(xz.y));
    float fade = smoothstep(0.0,0.13,min(t,reach-t))*(1.0-smoothstep(0.73,0.97,lip));
    vec2 uv = vec2(q.x+0.31*q.z,q.z-0.16*q.x)+seed+turn;
    vec4 field = textureLod(fields,uv*0.28,2.4);
    vec4 grain = textureLod(fields,uv*1.17,1.19+min(1.35,0.97*t));
    float ore = field.b+0.39*field.a+0.34*(grain.b-0.5);
    float cluster = smoothstep(0.29,0.79,ore);
    float points = smoothstep(0.29,0.89,grain.a+0.41*grain.r);
    float flakes = cluster*(0.14+0.47*grain.b+0.53*points)+0.25*points;
    vec3 sand = mix(vec3(0.58,0.085,0.007),vec3(1.51,0.77,0.12),smoothstep(0.34,1.10,ore));
    vec3 lens = normalize(slope+vec3(grain.r-0.5,0.0,grain.g-0.5)*0.89);
    float glint = smoothstep(0.46,0.99,dot(to_view*rotate_q(spin,reflect(ray,lens)),vec3(-0.51,0.74,0.43)));
    sand *= (0.63+0.56*grain.g+points*(0.54+2.6*glint))*exp(-sigma*t*0.47);
    return mix(body,sand,min(0.96,flakes*fade*strength));
}
#endif

// Even when a facet approaches total internal reflection, preserve
// the tangent limit of its outgoing ray and blend reflected energy.
vec3 exit_ray(vec3 d, vec3 n) {
    float v = dot(d,n);
    float vertical = sqrt(max(0.0,1.0-3.3489*(1.0-v*v)));
    return normalize(1.83*(d-v*n)+vertical*n);
}

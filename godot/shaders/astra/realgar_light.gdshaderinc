// A soft strip has edges, so a specular response can cross an entire
// growth face while the next face remains dark.
float panel(vec3 r, vec3 axis, vec3 along, vec2 size, float blur) {
    vec2 a = abs(vec2(dot(r,along),dot(r,cross(along,axis))));
    float edge = max(a.x-size.x,a.y-size.y);
    return smoothstep(-blur,blur,-edge)*smoothstep(0.25,0.56,dot(r,axis));
}

vec3 reflection(vec3 r, float rough) {
    float softness = 0.028+0.18*rough;
    float key = panel(r,vec3(-0.49,0.61,0.62),vec3(0.79,0,0.61),vec2(0.51,0.079),softness);
    float arch = panel(r,vec3(0.23,0.89,-0.39),vec3(0.86,0,0.51),vec2(0.57,0.081),softness);
    float rim = panel(r,vec3(0.93,0.17,0.33),vec3(-0.33,0,0.94),vec2(0.058,0.58),softness);
    float strip = panel(r,vec3(-0.82,0.15,-0.55),vec3(-0.56,0,0.83),vec2(0.092,0.58),softness);
    vec3 silk = vec3(0.86,0.66,0.61)*(0.004+0.017*smoothstep(-0.41,0.59,r.y));
    return silk+(1.0-rough*0.68)*(vec3(1.0,0.88,0.75)*(key*0.72+arch*0.76)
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
    vec3 hit = a+v*span.x;
    vec2 uv = vec2(hit.x+hit.z*0.71,hit.y-hit.z*0.39)*0.43+tint;
    vec4 flakes = textureLod(fields,uv,1.8);
    float ceiling = top-hit.y-scale*max(abs(hit.x)*0.77,abs(hit.z)*0.65);
    float wall = min(size.x-abs(hit.x),size.z-abs(hit.z));
    float cap = 1.0-smoothstep(0.009,0.083,ceiling);
    float outer = 1.0-smoothstep(0.019,0.093,max(wall,ceiling));
    float inner = 1.0-smoothstep(0.0,0.033,abs(ceiling-0.134+0.053*flakes.b));
    float stratum = smoothstep(0.08,0.4,(hit.y/top))*smoothstep(0.0,0.057,span.y-span.x);
    // Patches of old growth are clearer than their neighbours. Break
    // the bright seam into translucent ridges on its buried surface.
    float grain = smoothstep(0.20,0.77,flakes.b+0.26*flakes.a+0.19*(flakes.r-0.5));
    float grit = 0.31+0.46*grain+0.42*flakes.b+0.60*flakes.a;
    vec3 color = vec3(0.28,0.023,0.007)*(0.12+0.58*flakes.a) +
            vec3(1.18,0.29,0.032)*(0.45*cap+0.87*outer+0.42*inner);
    return color*exp(-sigma*span.x*0.72)*stratum*grit;
}
#endif

// Even when a facet approaches total internal reflection, preserve
// the tangent limit of its outgoing ray and blend reflected energy.
vec3 exit_ray(vec3 d, vec3 n) {
    float v = dot(d,n);
    float vertical = sqrt(max(0.0,1.0-3.3489*(1.0-v*v)));
    return normalize(1.83*(d-v*n)+vertical*n);
}

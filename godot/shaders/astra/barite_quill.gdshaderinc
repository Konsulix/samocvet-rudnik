// A wind that blows inside solid spar. Two gold vanes meet along a
// curved shaft. Each vane is a moving quadratic surface, in units of
// the host crystal. The texture describes the unlit barbs, not a view.
uniform sampler2D vanes : filter_linear_mipmap, repeat_disable;
uniform vec4 plume = vec4(0.0);

float parabola(vec3 curve, float s) {
    return curve.x+s*(curve.y+s*curve.z);
}

vec2 intersection(float a, float b, float c) {
    if (abs(a)<0.00001) return vec2(abs(b)<0.000001 ? -1.0 : -c/b,-1.0);
    float det = b*b-4.0*a*c;
    if (det<0.0) return vec2(-1.0);
    float q = -0.5*(b+(b<0.0 ? -1.0 : 1.0)*sqrt(det));
    if (abs(q)<0.000001) return vec2(-0.5*b/a,-1.0);
    vec2 k = vec2(q/a,c/q);
    return vec2(min(k.x,k.y),max(k.x,k.y));
}

// Solve z = a(s) + (slope + twist*s)*x for the *internal* chord.
// The two solutions matter when looking down the quill from an end.
void vane(vec3 p, vec3 d, vec3 units, vec3 bow, vec3 spine, float side, float roll,
        float twist, float wind, float footprint, float extra, inout float nearest, inout vec4 result) {
    vec3 o = p*units+vec3(0,0.5,0);
    vec3 v = d*units;
    float slope = roll-side*0.47-0.5*twist;
    vec3 curve = bow-slope*spine;
    float a = curve.z*v.y*v.y+twist*v.x*v.y;
    float b = (curve.y+2.0*curve.z*o.y+twist*o.x)*v.y+(slope+twist*o.y)*v.x-v.z;
    float c = parabola(curve,o.y)+(slope+twist*o.y)*o.x-o.z;
    vec2 roots = intersection(a,b,c);
    float t = roots.x;
    vec3 q = o+v*t;
    float u = q.x-parabola(spine,q.y);
    if (t<0.0 || q.y<0.0 || q.y>1.0 || side*u<0.0 || abs(u)>0.66) {
        t = roots.y;
        q = o+v*t;
        u = q.x-parabola(spine,q.y);
    }
    if (t<0.0 || t>=nearest || q.y<0.0 || q.y>1.0 || side*u<0.0 || abs(u)>0.66) return;
    float flutter = sin(wind*1.37-7.4*q.y+0.31*side);
    float span = u*(1.03+0.077*flutter);
    vec2 uv = vec2((clamp(0.5+span/1.30,0.004,0.996)+plume.w)*0.5,q.y+0.024*span*flutter);
    float aa = max(footprint*abs(units.x),0.0025);
    float lod = clamp(log2(footprint*655.0),0.0,5.4);
    vec4 fibres = textureLod(vanes,uv,lod);
    vec3 cross_section = fibres.gba/max(0.001,fibres.r);
    float width = 0.029*(1.0-0.89*q.y)+0.006*(1.0-smoothstep(0.0,0.07,q.y));
    width *= smoothstep(-0.002,0.018,q.y);
    float stalk = 1.0-smoothstep(width-aa*0.70,width+aa*0.70,abs(u));
    float coverage = max(stalk,smoothstep(0.017,0.81,fibres.r));
    if (coverage<0.002) return;
    float shear = slope+twist*q.y;
    float bend = curve.y+2.0*curve.z*q.y+twist*q.x;
    vec3 normal = normalize(vec3(-shear,-bend,1.0)*units);
    if (dot(normal,d)>0.0) normal = -normal;
    float angle = (cross_section.z-0.50)*3.14159265;
    vec2 along = vec2(side*cos(angle),0.44*sin(angle));
    along = mix(along,vec2(spine.y+2.0*spine.z*q.y,1.0),stalk);
    vec3 tangent = normalize(vec3(along,dot(along,vec2(shear,bend)))/units);
    vec3 rib = normalize(cross(normal,tangent));
    float relief = mix(1.06*(cross_section.y-0.50),clamp(u/width,-1.0,1.0),stalk);
    normal = normalize(normal+rib*(relief+0.077*flutter));
    vec3 r = normalize(in_view(reflect(d,normal))+pose*site*0.26);
    vec3 filament = in_view(tangent);
    vec3 N = in_view(normal);
    float glint = pow(1.0-abs(dot(filament,vec3(-0.49,0.73,0.47))),5.0);
    float key = clamp(0.48-0.38*N.x+0.32*N.y+0.18*r.y,0.08,1.0);
    float strength = mix(0.18+0.87*cross_section.x,0.89,stalk);
    vec3 gold = mix(vec3(0.96,0.23,0.025),vec3(1.25,0.62,0.13),key);
    vec3 metal = gold*(key*0.85+0.21+glint*0.78)*strength;
    metal += vec3(1.0,0.72,0.30)*room(r,0.076)*(0.29+0.11*stalk);
    float barrel = clamp(u/max(width,0.0001),-1.0,1.0);
    float ridge = exp2(-5.3*abs(barrel+0.31));
    metal *= 1.0-0.31*stalk*smoothstep(-0.11,0.87,barrel);
    metal += vec3(0.96,0.79,0.42)*stalk*(0.14+0.68*ridge);
    nearest = t;
    result = vec4(metal*exp2(-dye*(extra+t)*0.53),coverage);
}

// At the exit face, test how much of a broad upper-left lamp is
// screened by the minute barbs. Minification integrates the penumbra.
float quill_shadow(vec3 back, vec3 d, vec3 units, vec3 bow, vec3 spine, float wind) {
    vec3 lamp = spin_by(undo(spin),transpose(pose)*vec3(-0.51,0.69,0.51));
    vec3 direction = normalize(0.43*lamp-0.73*d);
    if (back.z*direction.z>0.0 || abs(direction.z)<0.22) return 0.0;
    vec3 point = (back-direction*(back.z/direction.z))*units+vec3(0,0.5,0);
    float bend = parabola(bow,point.y)-0.43*abs(point.x-parabola(spine,point.y));
    point += direction*units*bend/(units.z*direction.z);
    if (point.y<0.0 || point.y>1.0) return 0.0;
    float u = point.x-parabola(spine,point.y);
    if (abs(u)>0.646) return 0.0;
    float ripple = sin(wind*1.37-7.4*point.y+0.31*sign(u));
    float span = u*(1.03+0.077*ripple);
    vec2 uv = vec2((clamp(0.5+span/1.30,0.052,0.948)+plume.w)*0.5,point.y+0.024*span*ripple);
    return textureLod(vanes,uv,5.1).r*smoothstep(0.16,0.66,abs(back.z*units.z));
}

vec4 quill_ray(vec3 p, vec3 d, float reach, float pixel, float wind, float extra,
        out float until, out float penumbra) {
    vec3 units = vec3(plume.x,0.659,1.0)/radii;
    float wave = 0.107*sin(wind);
    float crook = 0.52+0.157*cos(0.85*wind);
    vec3 spine = vec3(-0.46*plume.y,0.92*plume.y+crook,-crook+wave);
    vec3 bow = vec3(-0.14+plume.z,0.74+0.23*sin(1.17*wind),-0.66);
    float roll = 0.23*sin(wind-0.88);
    float twist = -0.36+0.13*cos(wind*0.91);
    vec4 result = vec4(0.0);
    float nearest = reach;
    vane(p,d,units,bow,spine,1.0,roll,twist,wind,pixel,extra,nearest,result);
    vane(p,d,units,bow,spine,-1.0,roll,twist,wind,pixel,extra,nearest,result);
    until = mix(reach,nearest,result.a);
    penumbra = extra>0.0 ? 0.0 : quill_shadow(p+d*reach,d,units,bow,spine,wind);
    return result;
}

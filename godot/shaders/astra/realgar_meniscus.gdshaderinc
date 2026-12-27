// One connected pigment reservoir, however far the crystals diverge.
// In each prism, capillary rise is quadratic in its skew cross-section.
// Intersect the actual refracted segment with that free surface.
const float RISE = 0.156;

vec2 section_at(vec3 p) {
    return vec2(p.x+cell.z*p.z,p.z/cell.w);
}

// Fraction in the clear phase, first contact, visibility of the seam.
vec3 pool(vec3 p, vec3 d, float reach, float level, vec3 vertical) {
    vec2 x = section_at(p);
    vec2 u = section_at(d);
    float a = max(RISE*dot(u,u),0.000001);
    float b = dot(vertical,d) - 2.0*RISE*dot(x,u);
    float c = level-RISE*dot(x,x);
    float discr = b*b+4.0*a*c;
    if (discr<=0.0) return vec3(0);
    float root = sqrt(discr);
    // Find the larger root in magnitude first to avoid subtracting
    // nearly equal numbers on a ray near the long prism axis.
    float q = 0.5*(b+(b<0.0 ? -root : root));
    vec2 span = vec2(q/a,-c/q);
    span = vec2(min(span.x,span.y),max(span.x,span.y));
    float clear = max(0.0,min(reach,span.y)-max(0.0,span.x));
    float hit = span.x>0.0 ? span.x : span.y;
    float visible = smoothstep(0.0,0.035,min(hit,reach-hit))*smoothstep(0.0,0.087,root);
    return vec3(clear/reach,hit,visible);
}

vec3 interface_light(vec3 body, vec3 p, vec3 d, vec3 liquid, vec3 vertical,
        vec3 clear_dye, vec3 red_dye, float seed) {
    vec3 hit = p+liquid.y*d;
    vec2 x = section_at(hit);
    vec3 normal = vertical-2.0*RISE*vec3(x.x,0.0,x.y/cell.w+cell.z*x.x);
    vec4 grit = textureLod(fields,hit.xz*0.52+hit.y*0.28+seed,1.64);
    normal = normalize(normal+vec3(grit.r-0.5,0,grit.g-0.5)*0.051);
    float incidence = dot(d,normal);
    vec3 before = exp(-liquid.y*(incidence<0.0 ? clear_dye : red_dye));
    vec3 glance = to_view*rotate_q(spin,reflect(d,normal));
    float f = pow(1.0-abs(incidence),3.0);
    vec3 gleam = reflection(glance,0.13)+backlight(glance)*0.55;
    float contact = smoothstep(0.68,0.96,max(abs(x.x),abs(x.y)));
    float salt = smoothstep(0.53,0.84,grit.b+0.34*grit.a);
    vec3 top = vec3(0.29,0.003,0.0008)*(0.48+grit.b) + gleam*(0.17+0.66*f);
    top += vec3(1.07,0.39,0.056)*(0.1+0.73*salt+contact*0.71);
    return mix(body,top*before,(0.68+0.29*f)*liquid.z);
}

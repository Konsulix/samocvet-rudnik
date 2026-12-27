// One connected pigment reservoir, however far the crystals diverge.
// In each prism, capillary rise is quadratic in its skew cross-section.
// Intersect the actual refracted segment with that free surface.
const float RISE = 0.39;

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
    float contact = smoothstep(0.82,0.99,max(abs(x.x),abs(x.y)));
    float salt = smoothstep(0.53,0.84,grit.b+0.34*grit.a);
    vec3 top = vec3(0.165,0.002,0.0008)*(0.48+grit.b) + gleam*(0.08+0.63*f);
    top += vec3(1.07,0.43,0.093)*(0.49*salt+contact*0.81);
    return mix(body,top*before,(0.81+0.17*f)*liquid.z);
}

// Coagulated red pigment trapped above the bath. Intersect the lens
// itself, so its highlights and its path through the clear fluid move
// independently of the face in front of it.
void clot(inout vec3 body, vec3 center, float size, vec3 p, vec3 ray, inout float reach,
        float altitude, vec3 vertical, vec3 dye, float visibility) {
    vec3 axes = vec3(1.0,0.84+0.09*abs(center.x),1.04);
    vec3 rel = (p-center)*axes;
    vec3 d = ray*axes;
    float a = dot(d,d);
    float b = dot(rel,d);
    float disc = b*b-a*(dot(rel,rel)-size*size);
    if (disc<=0.0) return;
    float half_chord = sqrt(disc);
    float t = (-b-half_chord)/a;
    if (t<=0.0 || t>=reach) return;
    vec3 hit = p+t*ray;
    vec2 x = section_at(hit);
    float high = altitude+t*dot(ray,vertical)-RISE*dot(x,x);
    if (high<=0.0) return;
    float visible = smoothstep(0.0,0.048,min(high,min(t,reach-t)));
    vec3 normal = normalize((hit-center)*axes*axes);
    vec3 r = to_view*rotate_q(spin,reflect(ray,normal));
    vec3 n = to_view*rotate_q(spin,normal);
    float grazing = 1.0-clamp(half_chord/size,0.0,1.0);
    float glint = smoothstep(0.956,0.997,dot(r,normalize(vec3(-0.36,0.69,0.62))));
    vec3 glass = vec3(0.077,0.0004,0.002);
    glass += vec3(0.92,0.019,0.003)*pow(max(0.0,-n.y),1.6);
    vec4 fleck = textureLod(fields,hit.xy*1.41+hit.z*0.38,1.66);
    glass *= 0.71+fleck.b*0.46+fleck.a*0.29;
    glass += reflection(r,0.15)*(0.15+grazing*0.47)+vec3(0.74,0.54,0.39)*glint;
    body = mix(body,glass*exp(-dye*t),visible*visibility*smoothstep(0.0,0.036,half_chord));
    reach = t;
}

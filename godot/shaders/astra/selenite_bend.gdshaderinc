// The unbent parent and every step are split into the same 54 courses.
// Deform the actual lamellae, including the optical frame. The opening
// and its first derivative vanish at both welds.
uniform vec3 weld;
uniform mat3 growth_axis;
uniform vec4 cleavage; // lower seam, crest, shoulder exponent, twist
uniform vec2 sides;    // chirality and lateral drift
uniform vec2 ribbons[5];
uniform float opening = 1.0;
varying mat3 bent;

vec3 sel_curve_at(vec3 p,vec2 leaf,float f) {
    float t = clamp((p.y-cleavage.x)/cleft_span,0.0,1.0);
    float u = t+cleavage.y*t*(1.0-t);
    float lift = f*pow(max(0.0,sin(3.14159265*u)),cleavage.z);
    float theta = f*cleavage.w*smoothstep(0.0,0.9,sin(3.14159265*t))*0.9;
    float z = p.z+leaf.x+leaf.y*lift*0.26;
    float x = p.x*(1.0-lift*0.19)+sides.y*lift;
    float c = cos(theta);
    float s = sin(theta);
    return vec3(c*x+s*z+sides.x*leaf.y*lift,p.y,c*z-s*x);
}

void unfurl(vec4 rest,inout vec3 pos,inout vec3 n,out mat3 axes) {
    int index = int(rest.w+0.5);
    float f = opening;
    vec2 leaf = ribbons[index];
    vec3 p = sel_curve_at(rest.xyz,leaf,f);
    vec3 dx = (sel_curve_at(rest.xyz+vec3(0.01,0,0),leaf,f)-p)*100.0;
    vec3 dy = (sel_curve_at(rest.xyz+vec3(0,0.0007,0),leaf,f)-sel_curve_at(rest.xyz-vec3(0,0.0007,0),leaf,f))/0.0014;
    float sx = max(0.01,length(dx));
    dx /= sx;
    vec3 dz = cross(dx,vec3(0,1,0));
    vec3 tangent = normalize(cross(dx,dy));
    vec3 norm = dx*(n.x/sx)+dz*n.z;
    norm.y = n.y-dot(norm,dy);
    n = growth_axis*normalize(norm);
    pos = weld+growth_axis*p;
    axes = growth_axis*mat3(dx,cross(tangent,dx),tangent);
}

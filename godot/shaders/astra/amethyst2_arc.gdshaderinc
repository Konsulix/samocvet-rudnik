uniform vec2 ellipse;

// The Crescent's cut is an open ellipse. Its longitudinal seam sits
// in the missing arc, and the second coordinate is axial distance.
vec3 unroll_arc(vec3 p) {
    vec2 q = p.xy/ellipse;
    float angle = dot(q,q)>0.000001 ? atan(q.y,q.x) : 0.44;
    return vec3(mod(angle-0.44,6.283185307)-3.141592654,0.94-length(q),p.z);
}

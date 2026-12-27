// The CPU clips a cube against two independent tetrahedra, the twelve
// dodecahedron faces and up to two cleavage planes. Keep those same
// half-spaces for refraction, transmission and the contact with the host.
uniform vec4 origins[24]; // centre and lattice unit
uniform vec4 frames[24];  // crystal -> specimen
uniform vec4 plus_t[24];
uniform vec4 minus_t[24];
uniform vec4 habits[24];  // elongation along [111], limit of {110}, weather, shade
uniform vec4 cuts[48];
uniform bool damaged = false;
uniform vec4 breaks[48];

vec3 turn(vec4 q, vec3 v) {
    return v+2.0*cross(q.xyz,cross(q.xyz,v)+q.w*v);
}
vec3 into(vec4 q, vec3 v) {
    return v+2.0*cross(q.xyz,cross(q.xyz,v)-q.w*v);
}
float hi(vec3 v) { return max(max(v.x,v.y),v.z); }
float lo(vec3 v) { return min(min(v.x,v.y),v.z); }
float max4(vec4 v) { return max(max(v.x,v.y),max(v.z,v.w)); }
float min4(vec4 v) { return min(min(v.x,v.y),min(v.z,v.w)); }

vec3 unwarp(vec3 p, float elongation) {
    return p+vec3(dot(p,vec3(1./3.))*(1./elongation-1.));
}
vec4 tetra(vec3 v) {
    float a=dot(v,vec3(1.));
    return vec4(a,2.*v-a);
}
vec3 diagonal(vec4 v) {
    return vec3(v.x+v.y-v.z-v.w,v.x-v.y+v.z-v.w,v.x-v.y-v.z+v.w);
}
float gap(vec3 p, int id) {
    vec4 h=habits[id];
    vec3 q=unwarp(into(frames[id],p-origins[id].xyz)/origins[id].w,h.x);
    vec3 qabs=abs(q);
    vec4 dn=tetra(q);
    float t=max(max4(dn-plus_t[id]),max4(-dn-minus_t[id]))*0.57735027;
    t=max(t,max(hi(qabs)-1.,(hi(qabs+qabs.yzx)-h.y)*0.707107));
    vec4 plane=cuts[2*id];
    t=max(t,dot(plane.xyz,q)-plane.w);
    plane=cuts[2*id+1];
    t=max(t,dot(plane.xyz,q)-plane.w);
    if (damaged) {
        vec4 a=breaks[2*id];
        vec4 b=breaks[2*id+1];
        t=max(t,max(dot(a.xyz,q)-a.w,dot(b.xyz,q)-b.w));
    }
    return t*origins[id].w*min(1.0,h.x);
}

float contacts(vec3 p, int except) {
    float shade=1.;
    for (int i=0; i<10; i++) {
        vec4 c=origins[i];
        if (c.w<=0.) break;
        if (i==except) continue;
        vec3 delta=p-c.xyz;
        float reach=c.w*(1.93*max(1.,habits[i].x)+0.4)+0.06;
        if (dot(delta,delta)>reach*reach) continue;
        float penumbra=0.024+0.418*c.w;
        shade=min(shade, gap(p,i)/penumbra);
    }
    return smoothstep(-0.15,1.,shade);
}

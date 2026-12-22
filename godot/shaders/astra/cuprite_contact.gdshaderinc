// The same oriented {100}/{111} envelopes shade the rock and the crystals.
// Centres and dimensions stay in specimen space as the card turns.
uniform bool casket;
uniform vec4 cores[10];
uniform vec4 dimensions[10];
uniform vec4 turns[10];
uniform vec4 fractures[16];

vec3 to_axes(vec4 q, vec3 v) {
    return v+2.0*cross(q.xyz,cross(q.xyz,v)-q.w*v);
}

float largest(vec3 v) {
    return max(v.x,max(v.y,v.z));
}

float separation(vec3 p, int index) {
    float gap = 1.0;
    for (int j=0; j<10; j++) {
        vec4 c = cores[j];
        if (c.w<=0.0) break;
        // The four cut sectors share a convex envelope. Counting any
        // one as a solid octahedron would black out the entire chamber.
        if (index==j || (casket && j>=1 && j<=4)) continue;
        vec3 delta = p-c.xyz;
        if (dot(delta,delta) > (c.w+0.38)*(c.w+0.38)) continue;
        vec4 shape = dimensions[j];
        vec3 q = to_axes(turns[j],delta)/shape.xyz;
        float d = max(largest(abs(q))-1.0,(dot(vec3(1.),abs(q))-shape.w)*0.57735);
        if (j<4 && d<0.44) {
            for (int k=0; k<4; k++) {
                vec4 cut = fractures[4*j+k];
                if (cut.w>8.0) break;
                d = max(d,dot(q,cut.xyz)-cut.w);
            }
        }
        float dist = d*min(shape.x,min(shape.y,shape.z));
        gap = min(gap,dist/(0.027+0.27*c.w));
        if (gap<0.001) break;
    }
    return smoothstep(-0.15,1.0,gap);
}

// Hull data is shared by transmitted light and soft contact shadows.
// Each axis describes three opposite pairs of planes in crystal space.
uniform vec4 cores[10];     // centre and radius
uniform vec4 spins[10];     // specimen -> crystal
uniform vec4 axes[30];      // xyz = normal / distance, w = bound and cleavage ratios
uniform vec4 chips[40];
uniform int count;

vec3 unspin(vec4 q, vec3 v) {
    return v+2.0*cross(q.xyz,cross(q.xyz,v)+q.w*v);
}

mat3 triplet(vec3 a) {
    vec2 b = -0.5*a.xz;
    vec2 c = vec2(a.z,-a.x)*0.866025404;
    return mat3(a,vec3(b.x+c.x,a.y,b.y+c.y),vec3(b.x-c.x,a.y,b.y-c.y));
}

mat3 primary(int i) {
    mat3 m = triplet(axes[3*i].xyz);
    m[1] *= axes[3*i+1].w;
    m[2] *= axes[3*i+2].w;
    return m;
}

float greatest(vec3 a) { return max(max(a.x,a.y),a.z); }
float least(vec3 a) { return min(min(a.x,a.y),a.z); }

float box_distance(vec3 p,int i) {
    vec3 q = max(abs(p*primary(i)),abs(p*triplet(axes[3*i+1].xyz)));
    q = max(q,abs(p*triplet(axes[3*i+2].xyz)));
    float a = dot(chips[4*i],vec4(p,-1.0));
    float b = dot(chips[4*i+1],vec4(p,-1.0));
    float c = dot(chips[4*i+2],vec4(p,-1.0));
    float d = dot(chips[4*i+3],vec4(p,-1.0));
    return max(greatest(q)-1.0,max(max(a,b),max(c,d)));
}

float proximity(vec3 point,int owner) {
    float gap = 1.0;
    for (int i=0; i<10; i++) {
        if (i>=count) break;
        if (i==owner) continue;
        vec4 c = cores[i];
        vec3 delta = point-c.xyz;
        float reach = axes[3*i].w+0.21;
        if (dot(delta,delta)>reach*reach) continue;
        vec3 p = unspin(spins[i],delta)/c.w;
        float a = box_distance(p,i);
        gap = min(gap,a*sqrt(c.w));
    }
    return smoothstep(-0.035,0.29,gap);
}

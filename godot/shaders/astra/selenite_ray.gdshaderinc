// The same tabular hull as SeleniteBlade. Steep bevels at either edge
// produce a much longer optical path than the broad cleavage face.
const float INDEX = 1.525;
const float SEEDLING = 1.0;
const float PETAL = 2.0;
const vec3 PEARL = vec3(0.91,0.986,1.0);
vec3 rotate_q(vec4 q,vec3 p) {
    return p+2.0*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

vec3 to_stone(vec3 v) {
#ifdef SELENITE_CURVE
    return bent*v;
#else
    return rotate_q(spin,v);
#endif
}

vec3 in_blade(vec3 v) {
#ifdef SELENITE_CURVE
    return transpose(bent)*v;
#else
    return rotate_q(vec4(-spin.xyz,spin.w),v);
#endif
}

void first_plane(inout vec4 hit,vec3 p,vec3 d,vec3 n,float offset) {
    float speed = dot(n,d);
    float t = (offset-dot(n,p))/max(0.00001,speed);
    if (speed>0.00001 && t<hit.w) {
        hit = vec4(n,t);
    }
}

vec4 escape(vec3 p,vec3 d) {
    float a = abs(tab.y);
    bool petal = lot.a==PETAL;
    float b = sign(tab.y)*(petal ? 0.39+a*0.68 : 1.9+0.7*a);
    float hip = local.w+abs(b)*(petal ? -0.52 : 0.63);
    vec3 dir = mix(vec3(-1.0),vec3(1.0),step(vec3(0.0),d));
    vec4 hit = vec4(dir.x,0,0,(1.0-dir.x*p.x)/max(abs(d.x),0.00001));
    first_plane(hit,p,d,vec3(0,0,dir.z),tab.x);
    first_plane(hit,p,d,vec3(-tab.y,1,0),local.w-a);
    first_plane(hit,p,d,vec3(b,1,0),hip);
    if (free_body) {
        first_plane(hit,p,d,vec3(tab.y,-1,0),0.0);
        first_plane(hit,p,d,vec3(-b,-1,0),abs(b)*0.63+a);
        first_plane(hit,p,d,vec3(tab.y,-1,1.18),bevel.z);
        first_plane(hit,p,d,vec3(tab.y,-1,-1.18),bevel.z);
        first_plane(hit,p,d,vec3(-b,-1,1.65),abs(b)*0.63+a+bevel.w);
        first_plane(hit,p,d,vec3(-b,-1,-1.65),abs(b)*0.63+a+bevel.w);
        float spall = tab.y+0.71*sign(tab.y);
        first_plane(hit,p,d,vec3(-spall,1,0.72),local.w-a+0.79-0.37*lot.b);
        first_plane(hit,p,d,vec3(spall,-1,-0.72),0.81-0.39*lot.b*(1.17-0.54*lot.r));
    } else {
        first_plane(hit,p,d,vec3(0.54*tab.y,-1,0),0.38+0.37*a);
        first_plane(hit,p,d,vec3(-1.85*sign(tab.y),-1,0),1.42);
    }
#ifndef SELENITE_CURVE
    if (wear>0.0) {
        float loss = wear<1.5 ? 0.045 : (wear<2.5 ? 0.145 : 0.29);
        float slope = sign(tab.y)*(0.26+0.21*lot.r);
        first_plane(hit,p,d,vec3(slope,1,0.66),local.w*(1.0-loss)+0.4*tab.x+0.03);
        first_plane(hit,p,d,vec3(-0.49*sign(tab.y),1,-0.61),local.w*(1.0-0.76*loss)+0.07);
    }
#endif
    first_plane(hit,p,d,vec3(1,taper,0.72),1.0+bevel.x);
    first_plane(hit,p,d,vec3(1,taper,-0.72),1.0+bevel.x);
    first_plane(hit,p,d,vec3(-1,-taper,0.72),1.0+bevel.y);
    first_plane(hit,p,d,vec3(-1,-taper,-0.72),1.0+bevel.y);
    first_plane(hit,p,d,vec3(-tab.y,1,1.18),local.w-a+bevel.z);
    first_plane(hit,p,d,vec3(-tab.y,1,-1.18),local.w-a+bevel.z);
    first_plane(hit,p,d,vec3(b,1,1.65),hip+bevel.w);
    first_plane(hit,p,d,vec3(b,1,-1.65),hip+bevel.w);
    return vec4(normalize(hit.xyz),max(hit.w,0.00001));
}

// The second closest plane, not the closest one, marks a real ridge.
// In particular a broad slanted end is never one solid white highlight.
float edge_distance(vec3 p) {
    float a = abs(tab.y);
    bool petal = lot.a==PETAL;
    float b = sign(tab.y)*(petal ? 0.39+a*0.68 : 1.9+0.7*a);
    float x = 1.0-abs(p.x);
    float z = tab.x-abs(p.z);
    float width = p.x>0.0 ? bevel.x-taper*p.y : bevel.y+taper*p.y;
    float chamfer = 0.81*(x+width-0.72*abs(p.z));
    float cap = local.w-a-p.y+tab.y*p.x;
    float turn = local.w+abs(b)*(petal ? -0.52 : 0.63)-p.y-b*p.x;
    if (free_body) {
        cap = min(cap,p.y-tab.y*p.x);
        turn = min(turn,p.y+b*p.x+abs(b)*0.63+a);
    }
    vec3 da = vec3(x,cap*0.71,turn*0.37);
    vec3 db = vec3(z,(cap+bevel.z-1.18*abs(p.z))*0.56,(turn+bevel.w-1.65*abs(p.z))*0.31);
    vec3 near_v = min(da,db);
    vec3 far_v = max(da,db);
    float inner = min(near_v.x,near_v.y);
    float outer = min(near_v.z,chamfer);
    float second = min(max(inner,outer),min(max(near_v.x,near_v.y),max(near_v.z,chamfer)));
    return min(second,min(far_v.x,min(far_v.y,far_v.z)));
}

// Finite studio windows reflected in the entry and exit planes. The
// backdrop is dark in the camera direction and cool on the upper vault.
float panel(vec3 r,vec3 axis,vec3 tangent,vec2 extent,float blur) {
    vec2 a = abs(vec2(dot(r,tangent),dot(r,cross(axis,tangent))));
    vec2 k = 1.0-smoothstep(extent,extent+blur,a);
    return k.x*k.y*smoothstep(0.12,0.70,dot(r,axis));
}

vec3 windows(vec3 r,float blur,float slit) {
    float north = panel(r,vec3(-0.67,0.47,0.574),vec3(0.65,0,0.76),vec2(0.119*slit,0.43),blur);
    float east = panel(r,vec3(0.858,0.21,0.465),vec3(0.477,0,-0.878),vec2(0.056*slit,0.59),blur*0.68);
    float roof = panel(r,vec3(0.21,0.86,-0.464),vec3(0.91,0,0.412),vec2(0.62,0.10),blur);
    float low = panel(r,vec3(0.22,-0.59,0.777),vec3(0.96,0,-0.273),vec2(0.38,0.038),blur);
    float dome = smoothstep(-0.24,0.78,r.y+0.20*r.z-0.18*r.x);
    vec3 room = vec3(0.087,0.122,0.17)*(0.33+3.1*dome);
    room += vec3(1.0,0.914,0.80)*(north*10.6+low*1.52);
    room += vec3(0.72,0.91,1.0)*(east*9.7+roof*6.86);
    return room;
}

vec3 gallery(vec3 r,float blur) {
    return windows(r,blur,1.0);
}

// Intersect the refracted view with the other principal blades, in
// specimen space. Each slab is clipped at its sloping termination.
vec4 through_cluster(vec3 p,vec3 d,int self_id,out vec4 primary) {
    primary = vec4(0.0);
    float bottom = free_body ? 0.0 : -0.19;
    float closest = 6.0;
    vec4 echo = vec4(0.0);
    int which = -1;
    for (int i=0;i<12;i++) {
        if (i>=count) break;
        if (i==self_id) continue;
        vec4 form = forms[i];
        vec4 root = roots[i];
        vec3 a = rotate_q(turns[i],p-root.xyz)/root.w;
        vec3 u = rotate_q(turns[i],d);
        vec3 o = vec3(a.x,a.z,a.y-a.x*form.z);
        vec3 v = vec3(u.x,u.z,u.y-u.x*form.z);
        vec3 rec = mix(vec3(-1.0),vec3(1.0),step(vec3(0.0),v))/max(abs(v),vec3(0.00005));
        vec3 q = (vec3(-1.0,-form.y,bottom)-o)*rec;
        vec3 t = (vec3(1.0,form.y,form.x-abs(form.z))-o)*rec;
        vec3 near_v = min(q,t);
        vec3 far_v = max(q,t);
        float lo = max(max(near_v.x,near_v.y),max(0.0,near_v.z));
        float hi = min(min(far_v.x,far_v.y),far_v.z);
        if (hi>lo && lo*root.w<closest) {
            closest = lo*root.w;
            echo = vec4(a+u*lo,hi-lo);
            which = i;
        }
    }
    if (which<0) return vec4(0.0);
    if (which==0) primary=echo;
#ifdef SELENITE_BRINE
    // Sign identifies the second arm of a twin behind a smaller blade.
    if (which==1) primary=vec4(echo.xyz,-echo.w);
#endif
    vec4 form = forms[which];
    float seam = min(1.0-abs(echo.x),0.65*(form.x-abs(form.z)-echo.y+echo.x*form.z));
    float edge = 1.0-smoothstep(0.0,0.086,seam);
    vec3 nap = textureLod(tissue,echo.xy*vec2(0.46,0.137)+form.w,2.4).rgb;
    float light = 0.034+0.30*nap.r*nap.r+0.12*nap.g+edge*0.37;
    vec3 tint = exp2(-dye*echo.w*roots[which].w*2.7);
    return vec4(PEARL*tint*light,smoothstep(0.0,0.08,echo.w));
}

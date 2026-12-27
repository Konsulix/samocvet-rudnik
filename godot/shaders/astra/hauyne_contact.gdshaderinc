// Directional distance to the lava. Adjacent tiles share their border
// vertices. The origin of the six charts is inside the rock, so a ray
// through the centre only needs its first, descending interval.
vec4 section(vec3 p) {
    vec3 a = abs(p);
    vec3 c = p;
    float face = 0.0;
    if (a.y>max(a.x,a.z)) {
        c = p.yzx;
        face = 1.0;
    } else if (a.z>a.x) {
        c = p.zxy;
        face = 2.0;
    }
    float radius = max(0.0001,abs(c.x));
    vec2 grid = vec2(face,c.x<0.0 ? 1.0 : 0.0);
    vec2 coord = (grid+0.5)*grid_edge+0.5*(grid_edge-1.0)*c.yz/radius;
    vec4 stamp = textureLod(boulder,coord/(grid_edge*vec2(3.0,2.0)),0.0);
    return vec4(radius-stamp.r*(255.0/172.0),stamp.gba);
}

// Two regula falsi estimates are enough to land on a chipped face at card
// scale. 'delta' is the entire refracted segment, not a unit direction.
vec4 touch(vec3 a, vec3 delta, float clearance, out float fraction) {
    fraction = 1.0;
    float hi = clamp(-dot(a,delta)/max(0.000001,dot(delta,delta)),0.0,1.0);
    vec3 end = a+delta*hi;
    if (hi<0.0001 || dot(end,end)>2.7) return vec4(0.0);
    float below = section(end).x;
    if (below>0.042) return vec4(0.0);
    float t = hi*clearance/max(clearance-below,clearance);
    float gap = section(a+delta*t).x;
    if (gap>0.0) {
        t += (hi-t)*gap/max(gap-below,gap);
    } else {
        t *= clearance/(clearance-gap);
    }
    fraction = t;
    vec3 p = a+t*delta;
    vec4 rock = section(p);
    vec3 point = p*stone_size*etch_offset.w+etch_offset.xyz;
    vec3 w = pow(abs(p),vec3(3.0));
    w /= max(0.001,dot(w,vec3(1)));
    vec3 grit = scan3(basalt,point*0.88,w);
    vec3 slab = scan3(scarp,point*0.48-0.15,w);
    vec3 material = stone_color(grit,slab,rock.y,rock.w,p.y*stone_size.y);
    float lambert = clamp(0.50+dot(p,vec3(-0.25,0.61,0.21)),0.19,1.0);
    vec3 light = material*rock.z*lambert;
    return vec4(light,1.0-smoothstep(-0.034,0.042,below));
}

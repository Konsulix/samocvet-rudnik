// All distances in this file are measured along a ray in crystal units.
// When the ray misses a finite layer it contributes exactly zero.
float segment(vec2 ends_v,float length_v) {
    return max(0.0,min(length_v,ends_v.y)-max(0.0,ends_v.x));
}

vec4 fern(vec3 p,vec3 d,float distance,vec3 light) {
    vec3 rel = (p-focus)*plume;
    vec3 rate = d*plume;
    if (abs(rate.z)<0.0001) return vec4(0);
    float t = -rel.z/rate.z;
    if (t<=0.0 || t>=distance) return vec4(0);
    vec2 uv = vec2(0.5,0.54)+rel.xy+rate.xy*t;
    vec3 colony = textureLod(fern_map,uv,0.74).rgb;
    float amount = ink_pattern.z<0.5 ? colony.r : (ink_pattern.z<1.5 ? colony.g : colony.b);
    float width = smoothstep(0.0,0.089,min(t,distance-t));
    float edge = smoothstep(0.022,0.29,amount);
    vec3 dust = mix(vec3(0.32,0.153,0.046)*light,vec3(0.006,0.003,0.009),smoothstep(0.07,0.51,amount));
    return vec4(dust,width*edge*(0.39+0.61*amount));
}

float white_band(vec3 p,vec3 d,float distance,float haze) {
    vec3 n = normalize(vec3(ink_pattern.x*1.4,1.0,ink_pattern.w));
    float rate = dot(n,d);
    float inv = (rate<0.0 ? -1.0 : 1.0)/max(abs(rate),0.0001);
    float h = dot(n,p)+(haze-0.58)*0.23;
    float mid = (0.32-h)*inv;
    float w = (0.074+0.13*haze)*abs(inv);
    float a = segment(mid+vec2(-w,w),distance);
    float b = segment(mid+0.31*inv+vec2(-w,w)*0.18,distance);
    float c = segment(mid-0.42*inv+vec2(-w,w)*0.27,distance);
    return 1.0-exp2(-a*3.1-b*5.2-c*2.9);
}

// Evaluate both intersections at their real positions. The remaining
// distance fades a wall as a chip or the host rock cuts through it.
vec4 relic(vec3 p,vec3 d,vec3 center,float t,float depth,mat3 old,float size,vec3 extinction) {
    if (t<=0.0 || t>=depth) return vec4(0);
    vec3 q = p+d*t-center;
    vec3 edge = abs(q*old);
    float ridge = size-(edge.x+edge.y+edge.z-greatest(edge)-least(edge));
    vec3 grain = textureLod(veils,(q.xy+vec2(0.47,-0.63)*q.z)*0.63+ink_pattern.x,0.7).rgb;
    float below = max(0.0,size*cell.w-q.y);
    vec3 tint = deposit==1 ? mix(vec3(0.36,0.028,0.011),vec3(1.0,0.31,0.046),grain.r)
                          : (deposit==4 ? vec3(0.12,0.63,0.21) : vec3(0.75,0.92,1.0));
    vec4 layer = phantom_layer(below,below/cell.w,ridge,grain,tint,size);
    layer.a = max(layer.a,0.21+0.47*grain.b+0.24*(1.0-smoothstep(0.01,0.12,ridge)));
    layer.a *= smoothstep(0.0,0.054,min(t,depth-t));
    layer.rgb *= exp2(-0.67*t*extinction);
    return layer;
}

// A healed split parallel to the back cleavage. At its front, tiny
// air gaps flash in patches. The two rays meet the same stepped edge
// at different places. The front follows the longer edge of the rhomb.
vec4 cleavage(vec3 p,vec3 d,float distance,mat3 a,float salt,float wear) {
    float rate = dot(d,a[0]);
    if (abs(rate)<0.0001) return vec4(0);
    float t = dot(a[0],focus-p)/rate;
    if (t<=0.0 || t>=distance) return vec4(0);
    vec3 n = normalize(a[0]);
    bool along = length(a[1])<length(a[2]);
    vec3 u = normalize(cross(n,along!=(ink_pattern.y<0.293) ? a[2] : a[1]));
    vec3 v = cross(n,u);
    vec3 q = p+d*t-focus;
    vec2 uv = vec2(dot(q,u),dot(q,v));
    if (v.y<0.0) uv.y = -uv.y;
    if (ink_pattern.z>1.5) uv.y = -uv.y;
    if (ink_pattern.w<0.0) uv.x = -uv.x;
    uv.y -= ink_pattern.x*0.52+0.036;
    vec3 grain = textureLod(veils,uv*vec2(0.55,0.93)+salt,0.79).rgb;
    vec3 cracks = textureLod(terraces,uv*vec2(0.37,0.48)-ink_pattern.yw,0.92).rgb;
    float x = uv.x+0.78*ink_pattern.x;
    float h = uv.y+0.052*(grain.g-0.5)+0.029*(cracks.r-0.5);
    h += floor((4.0+2.6*ink_pattern.z)*x+grain.r*0.83)*0.027+ink_pattern.w*1.6*x;
    h += 1.4*ink_pattern.x*min(0.0,x+0.12);
    float front = smoothstep(0.0,0.084,min(t,distance-t));
    float reach = 1.0-smoothstep(0.15,0.94,x+0.12-0.37*grain.r);
    float edge = 1.0-smoothstep(0.005,0.023,abs(h));
    float width = 0.017+0.46*max(0.0,grain.r-0.29*x-0.11)+0.26*wear;
    float leaf = smoothstep(0.008,0.051,h)*(1.0-smoothstep(0.0,width,h));
    float steep = abs(rate)/length(a[0]);
    float spacing = (h+0.067*grain.g)*(1.0+8.9*ink_pattern.y)*steep+1.24*ink_pattern.w;
    vec3 film = vec3(0.51)+0.43*cos(vec3(5.4,6.6,8.1)*(spacing+0.42));
    float flash = 0.41+0.57*max(0.0,(frame*reflect(d,n)).y);
    float silver = edge*(0.61+0.73*grain.r)+leaf*(0.51+3.1*cracks.b);
    vec3 gleam = mix(film,vec3(0.86,0.95,1.0),0.29+0.49*edge);
    float gap = smoothstep(0.063,0.48,grain.r+1.41*cracks.b+0.27*grain.g);
    float amount = front*reach*min(0.96,silver*(0.37+0.67*gap));
    return vec4(gleam*flash,amount);
}

// A discontinuous healed fissure running parallel to a cleavage plane.
// Bright scraps change with the incident ray rather than the screen.
vec3 fissure(vec3 p,vec3 d,float distance,float salt,float wear,vec3 light) {
    vec3 n = normalize(vec3(1,0.536,0));
    float rate = dot(d,n);
    if (abs(rate)<0.007) return vec3(0);
    float t = (salt-0.49-dot(p,n))/rate;
    if (t<=0.0 || t>=distance) return vec3(0);
    vec3 q = p+d*t;
    vec2 uv = vec2(q.z,q.y-0.536*q.x)*vec2(0.36,0.21)+salt;
    vec3 a = textureLod(veils,uv,0.59).rgb;
    vec3 b = textureLod(veils,uv*vec2(0.97,3.8)-salt,0.83).rgb;
    float gate = smoothstep(0.35,0.79,a.r+0.17*b.r-0.21*abs(q.y+0.38));
    float dust = 0.56*a.b+0.31*b.b+0.17*smoothstep(0.5,0.91,b.g);
    float sparkle = 0.2+0.8*max(0.0,(frame*reflect(d,n)).y);
    float front = smoothstep(0.0,0.13,min(t,distance-t));
    return light*front*gate*(dust+0.047*a.g)*(0.27+1.53*wear)*sparkle;
}

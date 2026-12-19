// All distances in this file are measured along a ray in crystal units.
// When the ray misses a finite layer it contributes exactly zero.
float segment(vec2 ends_v,float length_v) {
    return max(0.0,min(length_v,ends_v.y)-max(0.0,ends_v.x));
}

vec4 fern(vec3 p,vec3 d,float distance,vec3 light) {
    vec3 n = normalize(vec3(ink.x,ink.w,1));
    float rate = dot(d,n);
    if (abs(rate)<0.0001) return vec4(0);
    float t = -(dot(p,n)+ink.y)/rate;
    if (t<=0.0 || t>=distance) return vec4(0);
    vec3 u = normalize(cross(vec3(0,1,0),n));
    vec3 v = cross(n,u);
    vec3 q = p+t*d;
    vec2 uv = vec2(dot(q,u),-dot(q,v));
    if (group==1) {
        float s = sign(rotate_by(spin,vec3(0,1,0)).x);
        uv = mat2(vec2(0.86,0.51*s),vec2(-0.51*s,0.86))*uv;
        uv *= vec2(0.32,0.53);
    } else {
        uv *= group==4 ? vec2(0.411,0.374) : vec2(0.535,0.359);
    }
    uv += group==4 ? vec2(0.5,0.485) : vec2(0.5,0.58);
    vec3 colony = textureLod(oxide,uv,0.51).rgb;
    float amount = ink.z<0.5 ? colony.r : (ink.z<1.5 ? colony.g : colony.b);
    float width = smoothstep(0.0,0.089,min(t,distance-t));
    float edge = smoothstep(0.022,0.29,amount);
    vec3 dust = mix(vec3(0.32,0.153,0.046)*light,vec3(0.006,0.003,0.009),smoothstep(0.07,0.51,amount));
    return vec4(dust,width*edge*(0.39+0.61*amount));
}

float white_band(vec3 p,vec3 d,float distance,float haze) {
    vec3 n = normalize(vec3(ink.x*1.4,1.0,ink.w));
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

// The ghost is a previous set of growth faces under the clear shell.
// Two nested intervals give an actual thickness, including the rear wall.
vec4 ghost(vec2 shell,vec2 kernel,float distance,vec3 speck,float strength) {
    float a = segment(shell,distance);
    float b = segment(kernel,distance);
    float grain = 0.66*speck.x+0.34*speck.y;
    float iron = (1.0-exp2(-max(0.0,a-b)*6.7))*(0.49+0.49*smoothstep(0.31,0.78,grain));
    float lip = smoothstep(0.0,0.072,a)*(1.0-smoothstep(0.02,0.39,b));
    vec3 rust = mix(vec3(0.20,0.014,0.006),vec3(0.99,0.26,0.027),grain)*strength;
    return vec4(rust+lip*vec3(0.38,0.17,0.032),min(0.95,iron+lip*0.52));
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

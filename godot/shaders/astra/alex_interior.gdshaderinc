// The crystal's pinacoid is local XY. Intersect each separate inclusion
// with the segment *inside* the solid and absorb light on its way out.
uniform sampler2D silk : repeat_disable, filter_linear_mipmap;
uniform int core;

float internal_plane(vec3 p,vec3 d,vec3 plane,float offset) {
    float speed = dot(plane,d);
    return (offset-dot(plane,p))/(speed<0.0 ? min(speed,-0.0001) : max(speed,0.0001));
}

float inside_ray(float t,float span) {
    return smoothstep(0.0,0.055,min(t,span-t));
}

vec3 chatoyancy(vec3 p,vec3 d,vec3 eye,float span,vec3 sigma,float salt,vec3 body) {
    // The aligned tubes run across x. The narrow, bright return sweeps
    // perpendicular to them. Different depths catch it at different x.
    float a = internal_plane(p,d,vec3(-0.094,0.062,1.0),0.32);
    float b = internal_plane(p,d,vec3(-0.131,0.079,1.0),-0.18);
    vec3 u = p+d*clamp(a,0.0,span);
    vec3 v = p+d*clamp(b,0.0,span);
    float h = texture(silk,0.5+u.xy*0.47).b;
    float j = texture(silk,0.5+v.xy*vec2(-0.43,0.49)).b;
    float shift = -0.84*eye.x+0.33*(salt-0.5);
    float x = u.x+shift+0.144*u.y+0.067*u.y*u.y;
    float y = v.x+shift*1.14+0.107*v.y;
    float ray_u = exp2(-x*x*104.0)+0.43*exp2(-x*x*12.0);
    float ray_v = exp2(-y*y*54.0)+0.38*exp2(-y*y*7.0);
    float top = inside_ray(a,span)*(0.28+0.87*h)*ray_u;
    float lower = inside_ray(b,span)*(0.34+0.83*j)*ray_v;
    float narrow = 0.48+0.52*smoothstep(0.0,0.37,abs(d.z));
    vec3 mist = exp2(-sigma*0.53)*0.20;
    vec3 fibre = mix(vec3(0.98,0.84,0.48),vec3(1.0,0.82,0.58),lamp);
    vec3 band = top*exp2(-sigma*max(0.0,a)*0.47)+0.57*lower*exp2(-sigma*max(0.0,b)*0.54);
    return body*(1.0-0.13*lower)+narrow*(fibre*band*0.77+mist*(h*inside_ray(a,span)+j*inside_ray(b,span)));
}

vec3 phantom(vec3 p,vec3 d,vec4 h,float span,vec3 sigma,float cloud,vec3 body) {
    // A previous, iron-rich growth phase. The trace returns two distances,
    // so the light at its margin still travels through both generations.
    vec3 offset = vec3(-0.045,0.088,0.13);
    vec3 scale = vec3(0.69,0.61,0.57)*(0.91+0.18*cloud);
    vec3 q = (p-offset)/scale;
    float a = max(0.0,-limit(q,-d/scale,h));
    float b = min(span,limit(q,d/scale,h));
    float width = max(0.0,b-a);
    float facing = abs((q+a*d/scale).z);
    float glow = (0.44+0.71*cloud)*(0.66+0.56*facing);
    vec3 amber = mix(vec3(1.0,0.49,0.063),vec3(1.0,0.33,0.035),lamp);
    vec3 inner = exp2(-sigma*a*0.56)*amber*glow;
    float wall = smoothstep(0.0,0.049,width)*(1.0-smoothstep(0.012,0.19,width));
    return mix(body,inner*0.82+0.29*body,1.0-exp2(-width*7.4))+inner*0.27*wall;
}

vec3 dendrite(vec3 p,vec3 d,float span,vec3 sigma,float cloud,vec3 body) {
    float a = internal_plane(p,d,vec3(-0.22,0.17,1.0),0.24);
    float b = internal_plane(p,d,vec3(0.17,0.095,1.0),0.04);
    vec3 u = p+d*clamp(a,0.0,span);
    vec3 v = p+d*clamp(b,0.0,span);
    vec2 k = vec2(0.50,-0.56);
    float front = texture(silk,vec2(0.50,0.58)+k*u.xy).r*inside_ray(a,span);
    float back = texture(silk,vec2(0.50,0.58)+k*v.xy).g*inside_ray(b,span);
    float shine = 0.66+cloud*0.68+0.31*abs(d.x);
    vec3 metal = vec3(1.12,0.62,0.126)*shine;
    vec3 near = metal*exp2(-sigma*max(0.0,a)*0.50);
    vec3 far = metal*exp2(-sigma*max(0.0,b)*0.62);
    body = mix(body,far,clamp(back*1.71,0.0,0.96));
    return mix(body,near,clamp(front*1.95,0.0,1.0));
}

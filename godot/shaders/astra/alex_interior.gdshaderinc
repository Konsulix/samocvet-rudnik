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
    float ray_u = exp2(-x*x*173.0)+0.34*exp2(-x*x*22.0);
    float ray_v = exp2(-y*y*85.0)+0.27*exp2(-y*y*9.0);
    float top = inside_ray(a,span)*(0.47+0.59*h)*ray_u;
    float lower = inside_ray(b,span)*(0.43+0.58*j)*ray_v;
    float narrow = 0.48+0.52*smoothstep(0.0,0.37,abs(d.z));
    vec3 mist = exp2(-sigma*0.79)*0.035;
    vec3 fibre = mix(vec3(0.98,0.84,0.48),vec3(1.0,0.82,0.58),lamp);
    vec3 band = top*exp2(-sigma*max(0.0,a)*0.31)+0.49*lower*exp2(-sigma*max(0.0,b)*0.46);
    return body*(1.0-0.13*lower)+narrow*(fibre*band*0.77+mist*(h*inside_ray(a,span)+j*inside_ray(b,span)));
}

vec3 phantom(vec3 p,vec3 d,vec4 h,float span,vec3 sigma,float cloud,vec3 body) {
    // A previous, iron-rich growth phase. The trace returns two distances,
    // so the light at its margin still travels through both generations.
    vec3 offset = vec3(-0.045,0.088,0.13);
    vec3 scale = vec3(0.53+0.11*tone,0.64,0.62);
    vec3 q = (p-offset)/scale;
    vec4 shape = mix(h,vec4(1.34,1.42,1.48,1.96),0.57);
    float a = max(0.0,-limit(q,-d/scale,shape));
    float b = min(span,limit(q,d/scale,shape));
    float width = max(0.0,b-a);
    vec3 q0 = q+clamp(a,0.0,span)*d/scale;
    vec3 q1 = q+clamp(b,0.0,span)*d/scale;
    vec2 iron = texture(lattice,0.43*(q0.xy+vec2(0.26,0.65)*q1.z)).ba;
    vec3 back = abs(q1);
    float face = smoothstep(0.90,0.994,back.z)+0.34*smoothstep(0.91,0.99,back.y);
    float key = clamp(0.30+0.36*q1.y-0.23*q1.x+0.34*face,0.07,1.12);
    float glow = (0.25+0.41*cloud+0.69*iron.x+0.71*iron.y)*(0.28+0.87*key);
    vec3 amber = mix(vec3(1.0,0.40,0.032),vec3(1.0,0.324,0.039),lamp);
    amber *= mix(vec3(0.82,0.34,0.21),vec3(1.33,1.36,1.69),key);
    vec3 inner = exp2(-sigma*a*0.51)*amber*glow;
    // Chord length alone draws a hard outline when viewed parallel to a
    // side. Also fade by the distance to the nearest old face at mid-chord.
    vec3 mid = abs((q0+q1)*0.5);
    float edge = min(low3(1.0-mid),0.707*low3(shape.xyz-mid-mid.yzx));
    edge = min(edge,0.577*(shape.w-dot(mid,vec3(1.0))));
    float margin = 0.39+0.21*(cloud-0.5)+0.13*(iron.x-0.5);
    float density = smoothstep(0.0,margin,edge);
    float mask = 1.0-exp2(-width*density*(2.45+1.6*iron.x));
    vec3 light = inner*(0.69+0.63*iron.y)+body*exp2(-vec3(0.61,1.88,2.71)*width);
    return mix(body,light,mask);
}

vec3 dendrite(vec3 p,vec3 d,float span,vec3 sigma,float cloud,vec3 body) {
    float a = internal_plane(p,d,vec3(-0.22,0.17,1.0),0.24);
    float b = internal_plane(p,d,vec3(0.17,0.095,1.0),0.04);
    vec3 u = p+d*clamp(a,0.0,span);
    vec3 v = p+d*clamp(b,0.0,span);
    float bend = (tone-0.5)*0.68;
    mat2 turn = mat2(vec2(cos(bend),sin(bend)),vec2(-sin(bend),cos(bend)));
    vec2 k = vec2(tone<0.37 ? -0.51 : 0.51,-0.54);
    u.xy = turn*u.xy;
    v.xy = turn*v.xy;
    vec2 leaf = vec2(texture(silk,vec2(0.50,0.58)+k*u.xy,-0.48).r,
                     texture(silk,vec2(0.50,0.58)+k*v.xy,-0.48).g);
    vec2 branch = smoothstep(vec2(0.065),vec2(0.69),leaf);
    float front = branch.x*inside_ray(a,span);
    float back = branch.y*inside_ray(b,span);
    vec2 dust = texture(lattice,u.xy*0.83+0.27*u.z).ba;
    float foil = smoothstep(0.49,0.92,dust.x+0.47*dust.y-0.11*v.y);
    float shine = 0.28+cloud*0.79+0.33*abs(d.x)+0.68*foil;
    vec3 metal = mix(vec3(1.08,0.46,0.092),vec3(1.0,0.80,0.37),foil)*shine;
    vec3 near = metal*exp2(-sigma*max(0.0,a)*0.45);
    vec3 far = metal*exp2(-sigma*max(0.0,b)*0.56);
    body = mix(body,far,back*0.86);
    return mix(body,near,front);
}

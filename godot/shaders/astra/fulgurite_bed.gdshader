shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform sampler2D imprint : repeat_disable, filter_linear;

uniform vec3 fault;
uniform vec3 split;
uniform vec2 tilt;
uniform int lithology;
uniform float phase;

varying vec3 site;
varying vec3 plane;
varying flat mat3 to_view;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = VERTEX;
    plane = NORMAL;
}

vec3 face_map(vec2 p) {
    vec2 g = texture(relief,p).rg*vec2(2.0,-2.0)+vec2(-1,1);
    float grey = dot(texture(stone,p).rgb,vec3(0.26,0.64,0.1));
    return vec3(g,grey);
}

void fragment() {
    vec3 n = normalize(plane);
    vec3 w = n*n;
    w *= w;
    w /= max(0.001,w.x+w.y+w.z);
    vec3 p = site*0.68+phase;
    vec3 a = face_map(p.yz);
    vec3 b = face_map(p.xz);
    vec3 c = face_map(p.xy);
    vec3 grad = vec3(w.y*b.x+w.z*c.x, w.x*a.x+w.z*c.y, w.x*a.y+w.y*b.y);
    float grain = dot(w,vec3(a.z,b.z,c.z));
    vec2 uv = vec2(p.x-0.65*p.z,p.y+0.74*p.z);
    vec4 large = texture(fields,uv*0.61)-0.5;
    vec4 pores = texture(fields,uv*4.32)-0.5;
    float h = site.y-dot(site.xz,tilt);
    vec2 mark = texture(imprint,0.5+site.xz/3.2).rg;
    mark *= smoothstep(-0.26,-0.07,h);
    float rind = smoothstep(-0.146,-0.048,h+large.b*0.26+pores.r*0.14);
    float joint = dot(fault.xy,site.xz)+fault.z+0.45*h+0.091*large.a+0.035*pores.g;
    float seam = dot(split.xy,site.xz)+split.z+0.53*h+0.135*large.r+0.052*pores.g;
    float fissure = 1.0-smoothstep(0.002,0.016+0.4*fwidth(joint),abs(joint));
    float crack = 1.0-smoothstep(0.002,0.026+0.5*fwidth(seam),abs(seam));
    float strata = h+0.19+0.084*site.x+0.054*site.z+0.071*large.b+0.027*pores.g;
    float cleavage = 1.0-smoothstep(0.002,0.031,abs(strata));
    float ledge = 1.0-smoothstep(0.004,0.024,abs(strata+0.027));
    float mineral = smoothstep(0.37,0.95,grain*2.7+0.32*large.b+0.31*pores.r);
    float oxidation = smoothstep(0.09,0.32,large.r-0.35*large.b+pores.a*0.32);
    vec3 core = vec3(0.133,0.166,0.176);
    vec3 crust = vec3(0.062,0.078,0.089);
    vec3 rust = vec3(0.228,0.126,0.062);
    if (lithology==1) {
        core = vec3(0.274,0.153,0.077);
        crust = vec3(0.163,0.061,0.028);
        rust = vec3(0.39,0.18,0.066);
    } else if (lithology==2) {
        core = vec3(0.318,0.257,0.187);
        crust = vec3(0.181,0.152,0.107);
        rust = vec3(0.276,0.16,0.081);
    }
    vec3 color = mix(core,crust,rind*(0.78+large.r*0.46));
    color = mix(color,rust,oxidation*0.52);
    color = mix(color,vec3(0.37,0.327,0.266),mineral*0.24);
    float fresh = smoothstep(0.048,0.079,abs(joint))-smoothstep(0.08,0.13,abs(joint));
    color *= clamp(0.37+grain*2.47+pores.g*0.37+large.b*0.43,0.36,1.52)*(0.32+COLOR.r*0.61-COLOR.b*0.09);
    color *= 1.0-0.41*crack-0.46*fissure+0.24*fresh;
    color *= (1.0-0.38*cleavage+0.27*ledge)*(1.0-0.12*step(0.0,strata));
    color = mix(color,vec3(0.316,0.221,0.147),0.19*ledge*smoothstep(-0.24,0.19,large.a));
    float fired = clamp(mark.g+0.39*large.g+0.31*pores.g,0.0,1.0);
    color = mix(color,color*vec3(0.58,0.31,0.22),fired);
    ALBEDO = color*(0.62-0.41*mark.r);
    grad += 0.21*pores.rgb;
    NORMAL = normalize(to_view*(n+(grad-n*dot(n,grad))*(0.73+0.18*rind)));
    ROUGHNESS = 0.95;
    SPECULAR = 0.08;
}

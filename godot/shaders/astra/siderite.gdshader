shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform sampler2D steps : repeat_enable, filter_linear_mipmap;
uniform sampler2D silt : repeat_enable, filter_linear_mipmap;
uniform float phase;
uniform float richness = 1.0;
uniform float red = 0.0;

varying flat mat3 axes;
varying flat vec4 habit;
varying flat vec4 snips;
varying vec3 site;
varying vec3 cell;

vec3 rotate_axis(vec4 q,vec3 p) {
    return p+2.0*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    axes = mat3(normalize(m*rotate_axis(CUSTOM1,vec3(1,0,0))),
                normalize(m*rotate_axis(CUSTOM1,vec3(0,1,0))),
                normalize(m*rotate_axis(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    cell = CUSTOM0.xyz;
    habit = vec4(UV,UV2.x,CUSTOM0.w);
    snips = mod(floor(UV2.y/vec4(262144.,4096.,64.,1.)),64.)/128.;
}

#include "res://shaders/astra/siderite_ray.gdshaderinc"

float panel(float distance_v, float radius, float blur) {
    return 1.0-smoothstep(radius,radius+blur,abs(distance_v));
}

// Reflections of the same high key, narrow foil and cold rim as the card.
// Their widths open out on the satin patches. No view-independent sparkles.
vec3 studio(vec3 r, float rough) {
    float x = dot(r,vec3(.902,.376,-.207));
    float y = dot(r,vec3(-.386,.918,-.066));
    float spill = smoothstep(-.46,.32,r.z+.24*r.y);
    float lit = smoothstep(-.24,.23,y);
    float w = .014+.29*rough;
    float key = panel(y-.66,.127,2.1*w)*panel(x+.115,.49,.21)*spill;
    float gap = panel(y-.583,.008,.5*w);
    float edge = panel(x+.67,.047,w)*spill*lit;
    float bounce = panel(y+.58,.052,w)*smoothstep(-.32,.42,x)*spill;
    float rim = panel(x-.59,.067,w)*smoothstep(-.53,.24,y)*smoothstep(-.19,.47,r.z-.21*y);
    float bar = panel(x-.755,.011,w)*lit*spill;
    float back = panel(y-.31,.14,w)*smoothstep(.15,.83,-r.z);
    vec3 fill = vec3(.061,.056,.067)+vec3(.42,.54,.67)*smoothstep(.07,.96,r.y);
    vec3 box = vec3(1.0,.925,.824)*(key*(1.0-.71*gap)*3.76+edge*6.4+bounce*1.35);
    vec3 cool = vec3(.75,.875,1.0)*(rim*3.93+bar*1.16+back*2.35);
    return fill+(box+cool)*(1.0-.63*rough);
}

vec3 carbonate(vec3 v, vec3 n, float iron, float etch, float seed, float lod) {
    vec3 p = cell*.99991;
    vec3 ray = refract(-v,n,.5917);
    vec3 r = rates(ray);
    vec4 far = exit_point(p,r);
    vec3 first = at_length(p,r,far.w);
    vec3 mirror = reflect(ray,far.xyz);
    float tir = 1.0-smoothstep(.789,.825,dot(ray,far.xyz));
    vec3 last = first;
    vec3 outgoing = ray;
    vec3 back_face = far.xyz;
    float turn = 0.0;
    if (tir>.001) {
        vec3 dr = rates(mirror);
        vec4 back = exit_point(first*.99988,dr);
        last = at_length(first*.99988,dr,back.w);
        turn = back.w*tir;
        outgoing = normalize(mix(ray,mirror,tir));
        back_face = normalize(mix(far.xyz,back.xyz,tir));
    }
    vec3 mid = at_length(p,r,far.w*.53);
    vec3 dust = coating(mid,seed);
    vec3 underside = coating(last,seed+.19);
    vec3 threads = coating(at_length(p,r,far.w*.23),seed+.37);
    vec2 fault = silt_fault(p,r,far.w,seed,lod);
    float mist = .56*dust.r+.29*threads.r+.15*underside.g;
    float depth = far.w+.79*turn;
    float radix = 1.0/(.326+.65*max(habit.x,habit.y));
    float density = richness*radix*(.65+.65*mist+.47*etch*(dust.g-.24));
    float path = depth*density;
    vec3 k = mix(vec3(.84,1.82,3.98),vec3(3.88,5.84,8.94),pow(iron,1.27));
    k += vec3(-.27,.64,.41)*red;
    vec3 filter_v = exp(-k*path);
    float light = clamp(.43+.32*back_face.y-.18*back_face.x+.19*mirror.y+.17*mist,0.,1.);
    vec3 exit_ray = refract(outgoing,-back_face,1.69);
    float reflected = 1.0-smoothstep(.01,.12,dot(exit_ray,exit_ray));
    vec3 look = mix(exit_ray,reflect(outgoing,back_face),reflected);
    float sky = clamp(.53+.53*look.y-.23*look.x,0.,1.);
    vec3 behind = vec3(1.0,.855,.665)*(.115+1.12*sky*sky+.34*light);
    behind += studio(look,.31)*(.081+.13*tir);
    behind *= 1.0-.76*reflected;
    vec3 ore = mix(vec3(.94,.49,.126),vec3(.195,.064,.021),iron);
    ore *= vec3(1.,1.-.37*red,1.-.11*red);
    float inside = 1.0-exp(-3.1*path);
    float fleck = smoothstep(.47,.81,threads.g+.27*etch+.24*dust.g);
    vec3 fog = ore*(.033+.33*light*light)*(.49+.76*mist);
    fog += vec3(.32,.204,.107)*fleck*etch*(.13+.62*light);
    vec3 body = behind*filter_v+fog*inside;
    vec3 silt_color = vec3(.49,.206,.047)*exp(-fault.y*density*k);
    body = mix(body,silt_color*(.15+1.64*threads.r),.87*fault.x);
    return body;
}

void fragment() {
    vec3 v = normalize(VIEW);
    vec3 n = normalize(NORMAL);
    float seed = COLOR.b;
    float wear = COLOR.g;
    vec3 g = abs(n*axes);
    vec2 uv = cell.xy;
    if (g.z<.49) {
        uv = vec2(cell.x-cell.y,.57*cell.z);
    }
    vec2 field = .394*uv+vec2(seed*.73,phase+seed);
    vec3 rough = texture(steps,field).rgb;
    vec3 grit = texture(steps,field.yx*2.07+.19).rgb;
    float lod = clamp(log2(.44*1024.*max(length(dFdx(cell.xy)),length(dFdy(cell.xy)))),0.,4.7);
    float frost = smoothstep(.173,.49,.69*rough.b+.31*grit.b+.12*wear);
    float iron = COLOR.r;
    float etch = clamp(wear*(.45+.91*frost)+.13*rough.b,.04,1.);
    vec2 slope = (rough.rg-.5)+.39*(grit.gr-.5);
    vec3 perturb = axes*vec3(slope.x-slope.y,slope.x+slope.y,.34*slope.x);
    vec3 surface = normalize(n+perturb*(.035+.277*etch));
    float nv = clamp(dot(v,surface),0.,1.);
    vec3 body = carbonate(v,normalize(n+.17*(surface-n)),iron,etch,seed,lod);
    vec3 refl = reflect(-v,surface);
    vec3 lights = studio(refl,.055+.61*etch);
    float f = .063+.821*pow(1.0-nv,4.7);
    vec3 pearl = mix(vec3(1.),vec3(1.26,.893,.571),.25+.64*etch);
    float face = clamp(.41+.49*surface.y-.34*surface.x,0.,1.);
    vec3 color = body*(1.0-f)+lights*pearl*f;
    color += vec3(.14,.08,.037)*etch*frost*(.155+face*face);
    ALBEDO = max(color,vec3(0.));
}

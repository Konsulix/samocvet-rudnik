shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D silt : repeat_enable, filter_linear_mipmap;
uniform vec3 tint;
#include "res://shaders/astra/opal_swell.gdshaderinc"
uniform vec3 launch;
uniform vec3 landing;
varying vec3 site;
varying flat mat3 frame;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site=VERTEX;
    float cycle=surf_clock(TIME);
    if (UV.y>0.5) {
        float i=UV.y-1.0;
        float t=fract(cycle-0.113*i);
        // Flat horizontal velocity and constant downward acceleration.
        // Taper on emergence and reabsorption hides the periodic reset.
        float a=clamp(t/0.80,0.0,1.0);
        float envelope=smoothstep(0.0,0.084,a)*(1.0-smoothstep(0.87,1.0,a));
        vec3 start=lift_crest(launch,cycle);
        vec3 end=lift_crest(landing,cycle);
        end.x+=0.18+0.044*i;
        vec3 arc=mix(start,end,a);
        arc.y+=(2.43-0.33*i)*a*(1.0-a);
        arc.z+=(0.32-0.29*i)*a;
        vec3 offset=VERTEX-launch;
        float pitch=atan(end.y-start.y+(2.43-0.33*i)*(1.0-2.0*a),end.x-start.x)-0.64;
        mat2 spin=mat2(vec2(cos(pitch),sin(pitch)),vec2(-sin(pitch),cos(pitch)));
        offset.xy=spin*offset.xy;
        NORMAL.xy=spin*NORMAL.xy;
        VERTEX=arc+offset*(0.002+0.998*envelope);
    } else {
        vec3 anchor=vec3(UV2,VERTEX.z);
        vec3 wind=lift_crest(anchor,cycle)-anchor;
        float sky=smoothstep(0.68,0.95,COLOR.b);
        float wave=cycle*6.2831853+1.9*COLOR.g;
        VERTEX+=wind+sky*vec3(0.059*sin(wave),0.081*cos(wave),0.039*sin(wave));
    }
}

void fragment() {
    vec3 n=normalize(NORMAL);
    float face=clamp(dot(n,VIEW),0.0,1.0);
    float key=smoothstep(-0.45,0.93,dot(n,vec3(-0.49,0.72,0.47)));
    // A sphere gives the first chord of these near-round beads exactly.
    // The few stretched drops use the same local radius approximation.
    vec3 d=refract(-VIEW,n,1.0/1.45);
    float chord=2.0*max(0.0,-dot(d,n));
    float path=UV.x*chord;
    vec3 far_n=normalize(n+d*chord);
    vec3 out_ray=refract(d,-far_n,1.45);
    vec3 mid=site+transpose(frame)*d*path*0.52;
    vec4 dust=texture(silt,(mid.xy+0.57*mid.z)*0.82);
    float milk=smoothstep(0.19,0.8,dust.g+0.12*COLOR.g);
    float foam=clamp(0.44+0.46*milk-0.52*COLOR.b+0.15*(dust.b-0.5),0.03,1.0);
    // The bright break is below the suspended spray. It appears inverted
    // through the bead, with the darker studio above it.
    float horizon=out_ray.y+0.23*out_ray.x+0.34*(dust.r-0.5);
    float band=smoothstep(-0.13,0.07,-horizon);
    float surf=1.0-smoothstep(0.026,0.21,abs(horizon+0.37));
    vec3 water=tint*vec3(0.81,1.2,1.49);
    vec3 incoming=mix(vec3(0.009,0.018,0.029),water*(0.23+0.89*dust.b),band);
    incoming+=vec3(0.57,0.83,0.91)*surf*(0.12+0.64*milk);
    vec3 opal=mix(water,vec3(0.96,1.03,0.93),foam)*(0.12+0.81*key+0.33*dust.b);
    vec3 pass=exp2(-vec3(1.27,0.91,0.85)*path*(3.46+32.0*foam*foam));
    vec3 body=mix(opal,incoming,pass);
    vec3 r=reflect(-VIEW,n);
    float lamp=smoothstep(0.89,0.968,dot(r,vec3(-0.51,0.69,0.51)));
    float rim=smoothstep(0.76,0.89,r.x-0.27*r.z);
    float fresnel=0.052+0.89*pow(1.0-face,4.2);
    vec3 reflection=vec3(1.0,0.97,0.89)*(29.0*lamp+8.94*rim);
    reflection+=vec3(0.51,0.72,0.94)*(0.24+smoothstep(-0.25,0.45,r.y));
    ALBEDO=mix(body,reflection,fresnel)*COLOR.r;
}

shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform vec3 water;
uniform vec3 rim;

varying flat mat3 frame;
varying flat vec4 spin;
varying vec4 cell;
varying vec3 site;
varying float contact;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/calcite_hull.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    spin = CUSTOM1;
    cell = CUSTOM0;
    contact = proximity(site,-1);
}

// The young prisms are small and turbid. One refraction to the true
// far facet supplies their depth, with no second transparent layer.
vec4 traverse(vec3 p,vec3 d,mat3 m) {
    vec3 rate = d*m;
    vec3 span = (1.0-sign(rate)*(p*m))/max(abs(rate),vec3(0.00001));
    float t = least(span);
    vec3 n = span.x<=t ? m[0]*sign(rate.x) : (span.y<=t ? m[1]*sign(rate.y) : m[2]*sign(rate.z));
    return vec4(normalize(n),max(0.0,t));
}

void fragment() {
    vec3 p = cell.xyz;
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 v = normalize(transpose(frame)*VIEW);
    vec3 d = refract(-v,n,0.603);
    vec3 axis = vec3(cos(UV.x),1.0/cell.w,sin(UV.x));
    vec4 far = traverse(p*0.9998,d,triplet(axis));
    axis.z = -axis.z;
    vec4 pair = traverse(p*0.9998,d,triplet(axis));
    if (pair.w<far.w) far = pair;
    vec3 q = p+0.63*d*far.w;
    vec3 mineral = texture(veils,(q.xy+vec2(-0.49,0.61)*q.z)*0.27+COLOR.r).rgb;
    float thickness = (0.25+3.1*UV.y)*far.w*(0.62+0.73*mineral.r);
    vec3 color = mix(vec3(0.71,0.715,0.69),mix(rim,water,0.63),COLOR.b);
    vec3 filter_v = exp2(log2(color)*thickness);
    float key = clamp(0.51+0.29*(frame*far.xyz).y+0.37*(frame*reflect(d,far.xyz)).y
                    +0.21*(COLOR.r-0.5)+0.23*(mineral.g-0.5),0.02,1.0);
    float base = clamp(cell.y/cell.w+COLOR.g,0.0,1.0);
    float shade = (0.37+0.63*contact)*(0.38+0.62*smoothstep(0.0,0.79,base));
    vec3 body = filter_v*(0.058+0.34*key*key+0.08*mineral.r);
    body += mix(vec3(0.48,0.45,0.42),color,0.49)*(0.047+0.21*key+0.14*mineral.b);
    vec3 r = frame*reflect(-v,n);
    float grazing = pow(1.0-clamp(dot(n,v),0.0,1.0),5.0);
    vec3 bank = bank_light(normalize(r+studio_normal(site)*0.45));
    vec3 spec = bank*(0.022+0.078*grazing)*(0.43+0.62*COLOR.a);
    spec += vec3(0.21,0.23,0.28)*(0.81*grazing+0.19*max(0.0,r.y));
    ALBEDO = body*shade+spec*(0.25+0.75*shade);
}

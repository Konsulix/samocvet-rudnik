shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform sampler2D terraces : repeat_enable, filter_linear_mipmap;
uniform vec3 water;
uniform vec3 rim;

varying flat mat3 frame;
varying flat vec4 spin;
varying vec4 cell;
varying vec3 site;
varying float contact;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/calcite_hull.gdshaderinc"

#include "res://shaders/astra/common/rainbow.gdshaderinc"

#include "res://shaders/astra/common/sprout.gdshaderinc"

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
    if (grow_on>0.5 && grow_h < -999.0) discard;
    vec3 p = cell.xyz;
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 v = normalize(transpose(frame)*VIEW);
    vec3 tangent = normalize(cross(n,vec3(0,1,0)));
    vec2 uv = vec2(dot(p,tangent),dot(p,cross(n,tangent)));
    vec3 grain = texture(terraces,uv*0.128+COLOR.r).rgb;
    n = normalize(n+vec3(grain.xy-0.50196,0)*(0.069+COLOR.a*0.16));
    vec3 d = refract(-v,n,0.603);
    vec3 axis = vec3(cos(UV.x),1.0/cell.w,sin(UV.x));
    vec4 far = traverse(p*0.9998,d,triplet(axis));
    axis.z = -axis.z;
    vec4 pair = traverse(p*0.9998,d,triplet(axis));
    if (pair.w<far.w) far = pair;
    vec3 q = p+0.71*d*far.w;
    vec3 front = p+0.23*d*far.w;
    vec3 mineral = textureLod(veils,(q.xz+vec2(-0.31,0.41)*q.y)*0.186+COLOR.r,1.58).rgb;
    mineral = mix(mineral,textureLod(veils,(front.zy+vec2(0.78,-0.47)*front.x)*0.21-COLOR.g,2.13).rgb,0.52);
    float thickness = (0.27+6.4*UV.y)*far.w*(0.49+1.06*mineral.r);
    vec3 color = mix(vec3(0.75,0.72,0.67),mix(rim,water,0.59),0.38+0.62*COLOR.b);
    vec3 filter_v = exp2(log2(color)*thickness);
    float key = clamp(0.51+0.29*(frame*far.xyz).y+0.37*(frame*reflect(d,far.xyz)).y
                    +0.21*(COLOR.r-0.5)+0.23*(mineral.g-0.5),0.02,1.0);
    float base = clamp(cell.y/cell.w+COLOR.g,0.0,1.0);
    float shade = (0.24+0.76*contact)*(0.17+0.83*smoothstep(-0.09,0.82,base));
    float day = 0.48+0.52*smoothstep(0.17,0.78,COLOR.r+0.22*mineral.g);
    vec3 body = filter_v*(0.039+0.56*key*key*key+0.11*mineral.r);
    body += mix(vec3(0.56,0.51,0.42),color,0.69)*(0.031+0.22*key+0.24*mineral.b);
    body *= day*(0.73+0.53*mineral.g);
    body += mix(color,vec3(0.93),0.45)*smoothstep(0.71,0.99,base)*(0.058+0.125*mineral.r);
    body *= 1.0-0.21*smoothstep(0.41,0.73,lo(water));
    vec3 r = frame*reflect(-v,n);
    float grazing = pow(1.0-clamp(dot(n,v),0.0,1.0),5.0);
    vec3 bank = bank_light(normalize(r+studio_normal(site)*0.45));
    vec3 spec = bank*(0.046+0.064*grazing)*(0.39+0.68*COLOR.a);
    spec += vec3(0.31,0.34,0.38)*(0.59*grazing+0.32*grain.b*max(0.0,r.y));
    if (irid_area>=0.9999) spec += rainbow(vec2(0),uv,dot(n,v),mineral,COLOR.r,0.53);
    ALBEDO = body*shade+spec*(0.14+0.86*shade);
    if (grow_on>0.5) ALBEDO += sprout_light(site,grazing,VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
}

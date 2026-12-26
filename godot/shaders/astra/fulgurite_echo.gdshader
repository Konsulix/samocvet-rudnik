shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 tint;
uniform sampler2D fields : filter_linear_mipmap, repeat_enable;
varying vec3 site;
varying flat mat3 to_view;

void vertex() {
    site = VERTEX;
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

void fragment() {
    // Minute pits break up the reflection on a long metallic facet.
    // Reuse the same mipmapped texture as the glass.
    vec3 wear = texture(fields,2.4*(site.xy+site.z*vec2(0.47,-0.81))).rgb-0.5;
    vec3 n = normalize(NORMAL+to_view*wear*0.215);
    vec3 r = reflect(-VIEW,n);
    float key = smoothstep(0.73,0.96,dot(r,vec3(-0.62,0.71,0.34)));
    float rim = smoothstep(0.41,0.89,r.y-0.21*r.z);
    float bar = 1.0-smoothstep(0.046,0.16,abs(r.x-0.76));
    float low = smoothstep(0.26,0.87,-r.y+0.19*r.z);
    float band = smoothstep(0.035,0.18,abs(r.y-0.04));
    float side = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0);
    float specular = (0.31*low+1.15*rim+2.35*key+1.52*bar)*band;
    vec3 fill = vec3(0.96,0.67,0.41)*tint*(0.058+0.19*COLOR.g+0.14*(1.0-COLOR.b));
    vec3 light = tint*specular*(0.96+0.29*wear.g)+fill;
    ALBEDO = light*COLOR.r+vec3(1.0,0.91,0.75)*(0.38*side+0.26*key+0.14*bar);
}

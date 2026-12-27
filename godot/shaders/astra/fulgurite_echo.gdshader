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
    vec3 wear = texture(fields,3.8*(site.xy+site.z*vec2(0.47,-0.81))).rgb-0.5;
    vec3 n = normalize(NORMAL+to_view*wear*0.17);
    vec3 r = reflect(-VIEW,n);
    float key = smoothstep(0.61,0.96,dot(r,vec3(-0.62,0.71,0.34)));
    float rim = smoothstep(0.28,0.86,r.y-0.21*r.z);
    float bar = 1.0-smoothstep(0.032,0.18,abs(r.x-0.76));
    float low = smoothstep(0.23,0.84,-r.y+0.19*r.z);
    float fire = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0);
    float flash = (0.28*low+0.97*rim+1.6*key+1.29*bar)*smoothstep(0.02,0.19,abs(r.y-0.06));
    float pale = clamp(0.31*COLOR.r+0.46*(1.0-COLOR.b)+0.23*wear.g,0.0,1.0);
    vec3 alloy = mix(tint,vec3(1.0,0.91,0.73),pale*pale);
    vec3 patina = mix(vec3(0.23,0.09,0.027),tint,0.71)*tint;
    float base = 0.11+0.21*UV.x+0.14*COLOR.g+0.08*UV.y;
    vec3 facet = mix(patina,alloy,0.19+0.71*UV.x);
    ALBEDO = facet*base + alloy*(0.068+flash*(0.105+0.437*UV.x+0.081*wear.g))
            + vec3(1.0,0.9,0.71)*(0.16*fire+0.15*key+0.085*bar);
}

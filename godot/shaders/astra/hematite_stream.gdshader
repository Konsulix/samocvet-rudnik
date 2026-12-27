shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Small opaque iron flakes. Each has one rigid rotation and follows a
// complete path from the opening in the rock to the underside of the head.
uniform vec3 foot;
uniform vec3 tip;
uniform float turn;
uniform float sway;
uniform sampler2D tent : repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying float contact;

vec3 spin(vec3 p, vec3 axis, float c, float s) {
    return p*c+cross(axis,p)*s+axis*dot(axis,p)*(1.0-c);
}

void vertex() {
    float t = fract(CUSTOM0.w+TIME*CUSTOM1.z);
    float a = CUSTOM1.x+turn*t*6.37;
    float width = CUSTOM1.y*(0.73+0.27*cos(TAU*t));
    vec3 orbit = width*vec3(cos(a),0.0,sin(a));
    vec3 bend = vec3(turn*sway*sin(TAU*t),0.0,0.14*sin(PI*t));
    vec3 pivot = mix(foot,tip,t)+bend+orbit;
    float twist = CUSTOM1.w*t*6.17;
    vec3 axis = normalize(vec3(0.37,1.0,CUSTOM1.w));
    float size = smoothstep(0.0,0.14,t)*(1.0-smoothstep(0.89,1.0,t));
    contact = 0.33+0.67*size;
    VERTEX = pivot+spin(CUSTOM0.xyz,axis,cos(twist),sin(twist))*size;
    NORMAL = spin(NORMAL,axis,cos(twist),sin(twist));
    site = VERTEX;
}

void fragment() {
    mat3 mv = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    vec3 p = mv*site*inversesqrt(dot(mv[0],mv[0]));
    vec3 r = normalize(reflect(-VIEW,NORMAL)+0.33*p);
    vec2 uv = vec2(0.5+atan(r.x,r.z)*0.15915494,0.5-asin(clamp(r.y,-1.0,1.0))*0.31830989);
    uv.y = clamp(uv.y,0.042,0.958);
    vec3 light = textureLod(tent,uv,4.5-1.6*COLOR.b).rgb;
    float nv = clamp(dot(NORMAL,VIEW),0.0,1.0);
    vec3 metal = mix(vec3(0.198,0.219,0.245),vec3(0.099,0.024,0.016),COLOR.r);
    metal = mix(metal,vec3(0.78,0.83,0.89),pow(1.0-nv,5.0));
    vec3 glint = light*light*8.0*metal;
    vec3 red = COLOR.r*COLOR.r*vec3(0.166,0.012,0.004)*(0.61+0.46*nv);
    ALBEDO = metal*0.042;
    EMISSION = (glint/(1.0+glint*0.59)+red+0.005)*(0.48+0.54*COLOR.g)*contact;
    METALLIC = 1.0;
    ROUGHNESS = 0.37;
}

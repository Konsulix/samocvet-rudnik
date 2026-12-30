shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Small late-generation crystals. The dark heel remains in the host,
// while only a few angled terminations catch a hard studio highlight.
uniform float tarnish;
uniform bool film;

void fragment() {
    vec3 ray = reflect(-VIEW,NORMAL);
    float cap = UV.y;
    float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),4.0);
    float glint = smoothstep(0.77,0.98,dot(ray,normalize(vec3(-0.46,0.79,0.45))));
    float blue = smoothstep(0.57,0.97,ray.x-0.27*ray.z);
    vec3 steel = mix(vec3(0.054,0.062,0.093),vec3(0.19,0.213,0.257),COLOR.b*cap);
    vec3 lamp = vec3(0.86,0.77,0.66)*glint+vec3(0.27,0.39,0.53)*blue;
    if (film) steel *= mix(vec3(0.49,1.25,1.32),vec3(1.6,0.72,1.29),COLOR.g);
    float visible = cap*cap*(0.39+0.61*COLOR.r);
    ALBEDO = steel*mix(0.12,0.47,visible);
    ROUGHNESS = 0.16+0.19*COLOR.g;
    METALLIC = 0.95;
    EMISSION = visible*(lamp*0.87+steel*(0.087+0.12*tarnish+0.48*rim));
}

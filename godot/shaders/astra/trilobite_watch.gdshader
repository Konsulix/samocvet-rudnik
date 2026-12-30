shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float radius;
uniform float depth;
uniform vec3 wall : source_color;
uniform vec3 base : source_color;
uniform sampler2D fields : filter_linear_mipmap,repeat_enable;

varying vec3 axis;
varying vec3 place;

void vertex() {
    axis = normalize(mat3(MODELVIEW_MATRIX)*(2.0*COLOR.rgb-1.0));
    place = VERTEX;
}

void fragment() {
    // Coordinates in aperture radii. N comes from the spherical cap,
    // axis is the common direction of this one mineralised ommatidium.
    vec3 n = normalize(NORMAL);
    vec3 k = normalize(axis);
    vec3 p = radius*n - sqrt(radius*radius-1.0)*k;
    vec3 ray = refract(-VIEW,n,0.626);
    float z = dot(p,k);
    float slope = dot(ray,k);
    vec3 o = p-k*z;
    vec3 d = ray-k*slope;
    // First intersection with the bore or its iron-darkened backing.
    float a = max(0.00001,dot(d,d));
    float b = dot(o,d);
    float side = (sqrt(max(0.0,b*b+a*(1.01-dot(o,o))))-b)/a;
    float rear = (depth+z)/max(0.0001,-slope);
    float path = min(side,rear);
    float radial = length(o+path*d);
    float h = clamp((path*(-slope)-z)/depth,0.0,1.0);
    // Sample the lining at the refracted hit, in the stone's coordinates.
    // The alpha channel stores the physical aperture radius in tenths.
    mat3 to_view = mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX;
    vec3 local_ray = normalize(transpose(to_view)*ray);
    vec3 hit = place + local_ray*(path*0.1*COLOR.a);
    vec4 chip = texture(fields,hit.xy*2.15+hit.z*vec2(0.87,1.07));
    vec4 etched = texture(fields,place.zy*1.72+place.x*vec2(0.76,1.5));
    float grain = smoothstep(0.17,0.83,chip.r*0.62+chip.b*0.38);
    float rim = smoothstep(0.55,0.83,radial);
    float bed = smoothstep(0.52,0.98,h+0.09*(chip.g-0.5));
    vec3 lining = mix(wall,base,bed);
    float edge = 1.0-smoothstep(0.32,1.0,dot(o,o));
    float return_light = (0.31+1.12*grain)*(0.18+0.82*edge);
    float cloud = smoothstep(0.63,0.93,etched.r);
    vec3 scatter = lining*return_light*rim+vec3(0.003,0.005,0.007);
    vec3 absorb = mix(vec3(0.26,0.28,0.33),vec3(0.056,0.038,0.041),grain);
    vec3 transmission = exp(-2.0*max(0.16,path)*absorb);
    ALBEDO = mix(scatter*transmission,vec3(0.11,0.08,0.04),cloud*0.63);
    ROUGHNESS = 0.165+0.21*etched.b+0.25*cloud;
    METALLIC = 0.15;
    SPECULAR = 0.45;
}

uniform vec4 cavity; // enclosing half-widths and gas radius
uniform vec3 pocket_origin;
uniform vec3 water_optics; // relative index, strength, softness
uniform int slabs;
uniform vec4 wet_planes[6];
uniform vec3 bubble;

// Clip the actual ray from the entrance facet to the first rock or
// crystal exit. Coordinates are in the same growth frame as the host.
// Return entry depth, water path, reflected light and transmission loss.
vec4 fluid(vec3 pos, vec3 ray, float reach, float seed, float haze, inout vec3 onward) {
    vec3 p = pos-pocket_origin;
    float enter = 0.0;
    float leave = reach;
    vec3 front = vec3(0.0);
    for (int i=0; i<6; i++) {
        if (i>=slabs) break;
        vec4 plane = wet_planes[i];
        float v = dot(ray,plane.xyz);
        float side = v<0.0 ? -1.0 : 1.0;
        float center = -side*dot(p,plane.xyz);
        float speed = max(abs(v),0.000001);
        float t = (center-plane.w)/speed;
        if (t>enter) {
            enter = t;
            front = -side*plane.xyz;
        }
        leave = min(leave,(center+plane.w)/speed);
        if (leave<=enter) return vec4(0.0);
    }
    if (enter<=0.0) return vec4(0.0);
    vec3 lip = p+enter*ray;
    vec3 wet = refract(ray,front,water_optics.x);
    bool mirror = dot(wet,wet)<0.1;
    // At total reflection there is no ray in the liquid. The reflection
    // remains filtered by all the crystal between the wall and the eye.
    vec3 reflected = frame*reflect(ray,front);
    float blur = water_optics.z*enter+0.38*haze;
    float depth = leave-enter;
    vec3 rear = -front;
    if (!mirror) {
        depth = reach-enter;
        for (int i=0; i<6; i++) {
            if (i>=slabs) break;
            vec4 plane = wet_planes[i];
            float v = dot(wet,plane.xyz);
            vec3 normal = v<0.0 ? -plane.xyz : plane.xyz;
            float t = (plane.w-dot(lip,normal))/max(abs(v),0.000001);
            if (t<depth) {
                depth = t;
                rear = normal;
            }
        }
        vec3 exit_ray = refract(wet,-rear,1.0/water_optics.x);
        onward = normalize(mix(onward,exit_ray,0.64));
    }
    vec3 wall = lip/cavity.xyz;
    vec3 grain = textureLod(veils,(wall.xy+wall.z*vec2(-0.67,0.49))*0.31+seed,1.5+blur).rgb;
    float chord = depth/cavity.x;
    float cover = smoothstep(0.0,0.29+blur,chord)*water_optics.y;
    float bevel = exp2(-4.3*chord);
    float key = smoothstep(-0.78,0.75,reflected.y-0.45*reflected.x);
    float light = (0.023+0.095*key+0.093*bevel)*(0.42+grain.g);
    float loss = 0.28+0.23*(frame*rear).y;
    if (mirror) {
        light = 0.012+0.048*key;
        loss = 0.62;
        depth = 0.0;
    } else {
        // The spherical interface redistributes transmitted light. Broaden
        // both the critical angle and the silhouette behind cloudy glass.
        vec3 delta = lip-bubble;
        float t = -dot(delta,wet);
        vec3 v = (delta+t*wet)/cavity.w;
        float g = dot(v,v);
        float soft = 0.19+blur;
        if (t>0.0 && t<depth && g<1.0+soft) {
            float mask = 1.0-smoothstep(1.0-soft,1.0+soft,g);
            vec3 normal = normalize(v-wet*sqrt(max(0.0,1.0-g)));
            vec3 sky = frame*reflect(wet,normal);
            float critical_band = smoothstep(0.56-soft,0.56+soft,g);
            float glint = smoothstep(0.38-blur,0.98,dot(sky,vec3(-0.55,0.76,0.34)));
            float crescent = smoothstep(0.16,0.96,sky.x*0.49-sky.y*0.87);
            light += mask*(0.39*glint+critical_band*0.29*crescent+0.035);
            loss += mask*(0.39*critical_band-0.21);
            onward = normalize(onward+0.24*v*mask);
        }
    }
    return vec4(enter,depth*cover,light*cover,loss*cover);
}

// Replace only the immersed part of the absorbing chord. Reflections
// travel back through the front layer and inherit the stone's colour.
// The host adds its clouds, growth bands and surface highlights afterwards.
void transmit_water(vec4 drop, float length_in_stone, vec3 optical_depth, vec3 tint,
                    float haze, inout vec3 transmitted) {
    if (drop.x<=0.0) return;
    vec3 density = optical_depth/max(0.001,length_in_stone);
    float clear = exp2(-drop.x*(0.51+2.7*haze));
    vec3 filter_color = exp2(-density*drop.x)*mix(tint,vec3(1.0),0.38);
    transmitted *= mix(vec3(1.0),exp2(density*drop.y)*(1.0-drop.w),clear);
    transmitted += filter_color*drop.z*clear;
}

// The buried sun and moon occupy distinct positions. At zero yaw their
// apparent radii nearly agree. The crescent reverses when seen from behind.
uniform vec4 sun;
uniform vec4 moon;

float nearest_surface(vec3 p, vec3 ray, vec4 sphere) {
    vec3 arm = sphere.xyz-p;
    float t = dot(arm,ray);
    vec3 miss = arm-ray*t;
    return t-sqrt(max(0.0,sphere.w*sphere.w-dot(miss,miss)));
}

float prominence(vec3 p, vec3 ray, float reach, vec3 pole, vec3 axis, float radius, float blur) {
    float speed = dot(pole,ray);
    vec3 centre = sun.xyz+axis*sun.w*0.938;
    float t = dot(centre-p,pole)/(abs(speed)>0.01 ? speed : 0.01);
    if (t<0.0 || t>reach) return 0.0;
    vec3 q = (p+ray*t-centre)/sun.w;
    float line = abs(length(q)-radius);
    float strand = 1.0-smoothstep(0.008,0.036+blur,line);
    return (0.32*exp2(-17.0*line)+strand)*smoothstep(0.02,0.24,dot(q,axis));
}

vec3 transit(vec3 p, vec3 ray, float reach, float pixel, vec3 base, vec3 flash) {
    float t_light = nearest_surface(p,ray,sun);
    float t_dark = nearest_surface(p,ray,moon);
    vec3 toward = sun.xyz-p;
    vec3 towards_moon = moon.xyz-p;
    float t = dot(toward,ray);
    vec3 q = (t*ray-toward)/sun.w;
    float radius = length(q);
    float distance_moon = length(dot(towards_moon,ray)*ray-towards_moon)/moon.w;
    float blur = clamp(pixel/sun.w*0.74,0.003,0.112);
    float day = 1.0-smoothstep(1.0-blur,1.0+blur,radius);
    float night = 1.0-smoothstep(1.0-blur,1.0+blur,distance_moon);
    if (t_light<0.0 || t_light>reach) day=0.0;
    if (t_dark<0.0 || t_dark>reach) night=0.0;
    float front = t_dark<t_light ? night : night*(1.0-day);
    float cover = max(day,night);
    vec3 axis = q/max(0.0001,radius);
    float limit = smoothstep(-0.02,0.1,t)*smoothstep(-0.02,0.051,reach-t);
    // Turbulent volumes on the limb, sampled in the stone's frame. Low
    // frequency stretching favours large, torn fans over straight spikes.
    float lod = max(0.0,log2(max(1.0,pixel*426.0)));
    vec2 polar = axis.xy+axis.z*vec2(-0.93,0.45);
    vec4 flare = textureLod(silt,polar*0.41+salt.yx+0.014*radius,lod);
    vec4 ember = textureLod(silt,(q.xy+q.z*vec2(0.62,0.59))*0.37+salt.zx,lod);
    float fire = 0.32*flare.g+0.61*flare.r+0.46*ember.r+0.21*ember.b;
    float h = max(0.0,radius-1.0);
    float trail = exp2(-h*(6.2-3.68*fire));
    float chromosphere = exp2(-h*(33.0-15.0*fire));
    vec3 corona = vec3(1.91,0.49,0.059)*trail*fire*fire;
    corona += vec3(3.21,1.9,0.42)*chromosphere*(0.5+flare.b);
    corona += vec3(0.13,0.026,0.01)*exp2(-1.28*h);
    vec3 tangent = normalize(vec3(salt.x-0.65,0.39+salt.w*0.56,0.024));
    vec3 pole = normalize(vec3(salt.z-0.5,0.04,1.0));
    float stream = prominence(p,ray,reach,pole,tangent,0.22+salt.w*0.35,blur);
    stream += prominence(p,ray,reach,vec3(-0.26,0.12,0.93),-tangent,0.33,blur);
    corona += vec3(2.42,0.54,0.07)*stream;
    float extinction = exp2(-0.79*max(0.0,t));
    vec3 disk = mix(vec3(6.7,3.8,1.04),vec3(3.73,1.28,0.13),min(1.0,radius*radius));
    vec3 solar_n = normalize(p+t_light*ray-sun.xyz+0.00001);
    vec2 filling = solar_n.xy+solar_n.z*vec2(-0.76,0.22);
    vec4 spots = textureLod(silt,filling*0.35+salt.zw,lod+1.24);
    float granules = 0.53+0.43*spots.g+0.68*spots.b;
    float shadow = 1.0-smoothstep(0.11,0.39,spots.r+0.11*spots.g);
    disk*=granules*(1.0-0.64*shadow);
    vec3 light = mix(corona*limit,disk,day)*extinction;
    if (t_dark<t) light*=1.0-night;
    vec3 lunar_n = normalize(p+t_dark*ray-moon.xyz+0.00001);
    vec2 surface = lunar_n.xy+lunar_n.z*vec2(0.35,-0.48);
    vec4 ash = textureLod(silt,surface*0.28+salt.xz,lod+1.17);
    float mare = smoothstep(0.32,0.69,ash.r+0.18*ash.b-0.16*ash.g);
    float sky = smoothstep(-0.8,0.95,dot(lunar_n,vec3(-0.48,0.83,0.28)));
    vec3 moonlight = mix(vec3(0.004,0.005,0.012),vec3(0.032,0.028,0.041),mare);
    moonlight *= (0.32+0.93*ash.b)*(0.44+0.71*sky);
    float horizon = dot(lunar_n,normalize(sun.xyz-moon.xyz));
    float rim = smoothstep(-0.54,0.11,horizon+0.064*(ash.r-0.5));
    moonlight+=vec3(0.228,0.067,0.013)*rim*rim*(0.45+ash.b);
    // Warm light leaking into the first sliver of glass in front of the
    // lunar limb. The rim follows the buried sphere as it moves off-axis.
    float limb = smoothstep(0.947-blur,1.018,distance_moon);
    moonlight+=min(light+corona*extinction,vec3(3.2))*limb*limb*0.099;
    float clear = (1.0-smoothstep(0.92,2.4,radius))*limit;
    vec3 behind = base*(1.0-cover)+light+moonlight*front;
    return behind+flash*(1.0-0.987*max(cover,clear));
}

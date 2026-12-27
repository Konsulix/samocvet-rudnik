// A soft strip has edges, so a specular response can cross an entire
// growth face while the next face remains dark.
float panel(vec3 r, vec3 axis, vec3 along, vec2 size, float blur) {
    vec2 a = abs(vec2(dot(r,along),dot(r,cross(along,axis))));
    float edge = max(a.x-size.x,a.y-size.y);
    return smoothstep(-blur,blur,-edge)*smoothstep(0.25,0.56,dot(r,axis));
}

vec3 reflection(vec3 r, float rough) {
    float softness = 0.042+0.28*rough;
    float key = panel(r,vec3(-0.49,0.61,0.62),vec3(0.79,0,0.61),vec2(0.47,0.157),softness);
    float arch = panel(r,vec3(0.23,0.89,-0.39),vec3(0.86,0,0.51),vec2(0.65,0.16),softness);
    float rim = panel(r,vec3(0.93,0.17,0.33),vec3(-0.33,0,0.94),vec2(0.085,0.64),softness);
    float strip = panel(r,vec3(-0.82,0.15,-0.55),vec3(-0.56,0,0.83),vec2(0.14,0.66),softness);
    vec3 silk = vec3(0.73,0.77,0.87)*(0.004+0.022*smoothstep(-0.41,0.59,r.y));
    return silk+(1.0-rough*0.68)*(vec3(1.0,0.91,0.81)*(key*0.52+arch*0.9)
            +vec3(0.73,0.84,1.0)*rim*0.5+vec3(1.0,0.81,0.64)*strip*0.88);
}

vec3 backlight(vec3 r) {
    float window = smoothstep(0.54,0.986,dot(r,vec3(-0.32,0.61,-0.72)));
    float lamp = smoothstep(0.64,0.98,dot(r,vec3(0.81,0.19,-0.55)));
    float hall = 0.045+0.29*smoothstep(-0.47,0.58,r.y)+1.71*window+1.23*lamp;
    return hall*vec3(1.0,0.82,0.71);
}

// Even when a facet approaches total internal reflection, preserve
// the tangent limit of its outgoing ray and blend reflected energy.
vec3 exit_ray(vec3 d, vec3 n) {
    float v = dot(d,n);
    float vertical = sqrt(max(0.0,1.0-3.3489*(1.0-v*v)));
    return normalize(1.83*(d-v*n)+vertical*n);
}

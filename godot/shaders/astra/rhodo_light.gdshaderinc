// Soft banks of broken light. Their apparent size depends on the
// scattering of the outer skin. Coordinates are in the studio frame.
float rhodo_lobe(vec3 r, vec3 axis, vec3 tangent, vec2 extent, float blur) {
    vec2 l = vec2(dot(r,tangent),dot(r,cross(axis,tangent)))/(extent+blur);
    float h = 1.0+dot(l,l);
    return smoothstep(0.39,0.87,dot(r,axis))/(h*h);
}

vec3 rhodo_light(vec3 r, float rough) {
    float blur = 0.065*rough;
    float warm = rhodo_lobe(r,vec3(-0.74,0.47,0.48),vec3(0.544,0,0.839),vec2(0.093,0.252),blur);
    float cool = rhodo_lobe(r,vec3(0.93,0.27,0.25),vec3(0.26,0,-0.966),vec2(0.083,0.196),blur);
    float sky = rhodo_lobe(r,vec3(0.05,0.94,-0.34),vec3(0.995,0,0.09),vec2(0.374,0.136),blur);
    float fill = 0.09+0.68*smoothstep(-0.17,0.92,r.y)+0.4*smoothstep(0.53,0.97,-r.z);
    vec3 windows = vec3(1.0,0.91,0.81)*(4.78*warm)+vec3(0.75,0.87,1.0)*(4.86*cool+2.42*sky);
    return vec3(0.24,0.29,0.39)*fill + windows*(1.0-0.58*rough);
}

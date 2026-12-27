// White and amber banks with a finite angular size. Integrating across
// that width makes a bright flash travel over a bowed facet on rotation.
vec3 studio(vec3 r,float blur) {
    float a=panel(r,vec3(-0.74,0.47,0.48),vec3(0.544,0,0.839),vec2(0.085,0.40),blur);
    float b=panel(r,vec3(0.92,0.27,0.27),vec3(0.283,0,-0.959),vec2(0.053,0.56),blur);
    float c=panel(r,vec3(0.04,0.97,-0.25),vec3(0.987,0,0.16),vec2(0.65,0.082),blur);
    float d=panel(r,vec3(-0.87,0.08,-0.49),vec3(-0.49,0,0.87),vec2(0.042,0.55),blur*0.68);
    float e=panel(r,vec3(0.26,0.80,0.54),vec3(0.901,0,-0.434),vec2(0.36,0.018),blur*0.72);
    float sky=smoothstep(-0.23,0.66,r.y)+0.48*smoothstep(0.13,0.88,-r.z);
    return vec3(1.0,0.934,0.772)*(9.8*a+7.3*e+3.9*d+0.013)+vec3(0.68,0.86,1.0)*(7.87*b+5.9*c+0.195*sky);
}

// Preserve the hue in bright, grazing reflections. A narrow edge can
// sparkle, but a broad facet still shows the material under the bank.
vec3 shoulder(vec3 rgb,float knee,float headroom) {
    float peak=max(rgb.r,max(rgb.g,rgb.b));
    float excess=max(0.0,peak-knee);
    return rgb*(1.0-excess*excess/((headroom+excess)*max(peak,0.0001)));
}

vec3 landscape(vec3 r,vec3 at,float rough) {
    vec3 e=normalize(r+at*0.67);
    float sky=smoothstep(-0.12,0.63,e.y-0.27*e.x);
    float white=smoothstep(-0.63,-0.03,-e.z)*smoothstep(-0.42,0.36,e.y-0.61*e.x);
    float ground=1.0-smoothstep(0.03,0.46,abs(e.y+0.47-0.27*e.x));
    float warm=1.0-smoothstep(0.05,0.86,abs(e.x-0.41+0.54*e.y));
    float flag=smoothstep(-0.32,0.28,e.x+e.y*0.78);
    float horizon=1.0-smoothstep(0.014,0.23,abs(e.y+0.29*e.x+0.092));
    float light=(0.76*sky+0.56*white+0.55*ground*warm)*(0.06+0.94*flag)+0.006;
    vec3 incoming=vec3(light+0.56*horizon*white)+vec3(0.49,0.42,0.29)*warm*warm*white
           +studio(e,0.077+rough*0.14)*0.41;
    return shoulder(incoming,0.71,1.22);
}

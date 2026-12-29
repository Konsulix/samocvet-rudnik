// Ordered silica in patches of precious opal. The data holds orientations
// and spacing rather than spectral colours. Brightness comes from the
// patches of diffuse sky returned towards the viewer by the lattice.
uniform sampler2D packing : filter_linear_mipmap, repeat_enable;
uniform float opal_amount;
uniform float fire_nm;
uniform float opal; // cambial radius of the patch, or zero
uniform vec3 opal_origin; // nucleation site in the grain
varying vec3 along_plate;

vec3 wavelength(float nm) {
    vec3 width = vec3(61.0,48.0,53.0);
    vec3 t = (vec3(nm)-vec3(617.0,535.0,458.0))/width;
    vec3 band = exp(-1.04*t*t);
    float violet = 1.0-smoothstep(409.0,458.0,nm);
    return band+vec3(0.046+violet*0.52,0.045,0.13)*band.b;
}

vec3 iridescence(vec3 rock, vec2 p, float z, float age, vec3 view, vec3 n,
        float rough, float ink_line, float stain, float fine, float cloud, vec3 ray_in) {
    vec3 below = vec3(p,z)+ray_in*(0.019+0.101*opal_amount);
    vec2 g = below.xy+below.z*vec2(0.17,-0.38);
    vec4 mosaic = texture(packing,g*vec2(0.89,0.56)+drift+vec2(0.019*stain,0.018*fine));
    vec3 axis = normalize(along_plate-0.93*dot(along_plate,n)*n);
    vec3 tangent = cross(n,axis);
    vec2 tilt = (mosaic.rg-0.5)*1.05;
    vec3 plane = normalize(n+axis*tilt.x+tangent*tilt.y);
    // The local path into this opaque layer refracts before meeting
    // the packed spheres. First-order Bragg return, d in nanometres.
    vec3 ray = refract(-view,n,0.68966);
    float spacing = (fire_nm+49.0+153.0*(mosaic.b-0.5))/2.90;
    float incidence = abs(dot(plane,ray));
    float nm = 2.90*spacing*mix(0.92,incidence,0.71);
    // Second orientations catch grazing light after the first band
    // has passed below the visible range.
    float overtone = mix(nm+109.0,nm-119.0,step(547.0,fire_nm));
    vec3 color = wavelength(clamp(nm,391.0,681.0));
    color += wavelength(overtone)*(0.13+0.46*smoothstep(0.61,0.90,mosaic.g));
    vec3 source = reflect(ray,plane);
    float light = 0.33+0.54*smoothstep(-0.61,0.67,source.y);
    // The pore in which the first silica settled has the highest order.
    // The colour still comes from the orientation of individual domains.
    vec3 local = vec3(p,z)-opal_origin;
    float pore = 1.0-smoothstep(0.05,0.33,length(local*vec3(1.,1.,0.55))+0.17*fine);
    float radial = age+dot(ray_in.xy,p)*(0.036+0.067*opal_amount);
    float band = abs(radial-opal+(0.21*stain+0.087*fine)*(1.0-0.86*pore));
    float exposed = smoothstep(0.061,0.89,section.x);
    float edge = 0.061+0.41*opal_amount+0.079*cloud;
    float iris = 1.0-smoothstep(edge*0.52,edge,band);
    // The pore remains legible even where replacement has only started.
    // The percentage sets the width, number of ordered domains and depth.
    float veins = smoothstep(0.27,0.68,cloud+0.29*stain+0.11*fine+opal_amount*0.12);
    float fan = max(pore,iris*(0.63+0.37*veins));
    float order = smoothstep(0.11,0.81,mosaic.a+opal_amount*0.25);
    float exposure = (1.0-0.83*rough)*(1.0-ink_line);
    float zone = fan*exposure;
    float ordered_weight = mix(0.27+0.73*order,1.0,pore*0.64);
    vec3 milk = vec3(0.037,0.067,0.091)*(0.48+0.93*cloud+0.42*fine);
    vec3 potch = mix(rock,milk,zone*(0.64+0.23*opal_amount));
    float lamp = light*(0.32+0.73*ordered_weight)*(1.0+0.31*exposed);
    lamp *= (0.54+0.46*opal_amount)+0.29*pore;
    float fibre = clamp(0.83+0.26*fine+0.27*stain+0.29*dot(rock,vec3(0.29,0.61,0.10)),0.47,1.24);
    return potch+zone*ordered_weight*color*vec3(0.84,0.98,1.07)*lamp*fibre;
}

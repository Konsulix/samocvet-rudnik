// Growth coordinate on the refracted chord. Return the opacity of
// the milky zone separately from absorption in the two smoky layers.
float growth_zones(float level, float noise, float shift, vec3 smoke, vec3 tip, inout vec3 dye) {
    float z = level+0.032*(noise-0.5)+0.085*(shift-0.5);
    float band = smoothstep(0.42,0.455,z)*(1.0-smoothstep(0.51,0.59,z));
    float echo = smoothstep(0.59,0.607,z)*(1.0-smoothstep(0.623,0.66,z));
    dye += smoke*(band+0.58*echo)*(0.71+0.62*noise)+tip*smoothstep(0.72,0.82,z);
    return 1.0-smoothstep(0.32,0.42,z);
}

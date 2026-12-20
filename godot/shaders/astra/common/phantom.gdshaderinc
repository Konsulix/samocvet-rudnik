// Local deposit on one side of the growth shell, in prism radii.
vec4 phantom_layer(float height_below, float plane_gap,
                   float ridge_gap, vec3 grain, vec3 tint, float scale) {
    float cap = 1.0-smoothstep(0.015,0.095,plane_gap);
    float rim = 1.0-smoothstep(0.02,0.18,ridge_gap);
    float hem = 1.0-smoothstep(0.0,0.065,abs(plane_gap-0.11+0.036*grain.r));
    float dust = smoothstep(0.19,0.82,grain.r*0.68+grain.g*0.41+grain.b);
    float curtain = 1.0-smoothstep(0.72,1.88,height_below/scale+0.32*grain.g);
    float veil = (0.24+0.67*dust)*(cap+0.38*curtain)+0.62*hem;
    vec3 pearl = tint*(0.29+0.61*dust+cap*rim*0.65+0.57*hem+grain.b);
    return vec4(pearl,clamp(veil,0.0,0.94));
}

// Both sides stay in the image as the ray passes through horizontal.
// Return straight colour for the host's transmission / fog calculation.
vec4 phantom_pair(vec4 front, vec4 rear, float chord) {
    float behind = rear.a*(1.0-front.a)*0.78;
    float alpha = front.a+behind;
    vec3 rgb = (front.rgb*front.a+rear.rgb*behind)/max(alpha,0.0001);
    return vec4(rgb,alpha*smoothstep(0.0,0.10,chord));
}

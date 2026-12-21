// Shared, local to the cranium. Each mode of Iceland spar takes its own
// exit point and direction. The two samples separate on sharp ridges.
uniform sampler3D bone_field : filter_linear, repeat_disable;
uniform vec4 bone_origin = vec4(0.0);
uniform vec3 bone_colour;

vec4 exit_bone(vec3 at, vec3 ray, vec4 background) {
    vec3 p = (at-bone_origin.xyz)*bone_origin.w+0.5;
    vec3 step_v = ray*(0.042*bone_origin.w);
    for (int j=0; j<7; ++j) {
        if (any(greaterThan(abs(p-0.5),vec3(0.485)))) break;
        vec2 sample_v = textureLod(bone_field,p,0.0).rg;
        if (sample_v.r>0.34) {
            float weight = smoothstep(0.34,0.92,sample_v.r);
            return mix(background,vec4(bone_colour*(0.036+sample_v.g*1.14),0.94),weight);
        }
        p += step_v;
    }
    return background;
}

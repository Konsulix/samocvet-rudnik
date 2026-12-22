// The last daylight of the mountain is trapped just under the skin.
// In view space the horizon stays level when the player tilts the card.
// Each bank is sampled at its own distance along the *refracted* ray.
uniform bool blue_hour;
uniform vec3 horizon;

vec3 evening(vec3 entrance, vec3 ray, float reach, vec3 grain) {
    if (reach<0.003) return vec3(0);
    float clock = TIME*0.52+phase;
    float tide = 0.068*sin(clock)+0.029*sin(clock*1.83);
    vec3 surface = studio_normal(entrance-horizon);
    vec3 far_bank = surface+ray*min(0.119,reach*0.81);
    vec3 near_bank = surface+ray*min(0.031,reach*0.42);
    // Air beyond the divide changes from copper to silver in a turn.
    float x = far_bank.x+0.27*far_bank.z+0.048*sin(clock*0.71);
    float w = near_bank.x+0.21*near_bank.z;
    vec3 range1 = textureLod(veils,vec2(x*0.61,phase),1.6).rgb;
    vec3 range2 = textureLod(veils,vec2(w*0.94,phase+0.39),1.2).rgb;
    float h = far_bank.y-tide-0.069*sin(4.4*x+phase)-0.052*abs(sin(9.0*x+phase));
    h += 0.104*(range1.r-0.47)+0.067*(range1.g-0.46)+0.021*(grain.g-0.5);
    float lip = near_bank.y-tide+0.084-0.034*sin(w*9.7)-0.081*range2.g+0.12*(range2.r-0.42);
    float distance_to_ridge = h-0.013*sin(23.0*x+phase);
    float air = exp2(-9.8*abs(h-0.017));
    float seam = exp2(-67.0*abs(distance_to_ridge));
    float edge = exp2(-118.0*abs(lip));
    float open = smoothstep(-0.027,0.008,lip);
    float sun = 0.5+0.5*cos(clock+4.54*x);
    vec3 amber = mix(vec3(0.28,0.167,0.127),vec3(1.11,0.432,0.114),sun);
    vec3 haze = mix(vec3(0.041,0.213,0.46),vec3(0.076,0.053,0.22),smoothstep(0.002,0.14,h));
    vec3 sunset = mix(amber*0.46,haze,smoothstep(-0.019,0.058,h))*air;
    sunset = (sunset+seam*amber*(0.43+range1.r))*open;
    sunset += vec3(0.046,0.162,0.32)*edge*(0.64+range2.r);
    return sunset*smoothstep(0.004,0.043,reach)*(0.34+0.79*grain.g);
}

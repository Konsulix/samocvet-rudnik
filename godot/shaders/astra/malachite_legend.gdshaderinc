// The gaze and tide belong to the opaque surface. No interior, second
// transparent layer, or access to the rest of the screen is required.
uniform int tale;

float fine_line(float d, float half_width, float softness) {
    return 1.0-smoothstep(half_width,half_width+softness,abs(d));
}

void tell_story(vec3 eye, vec2 warp, float grain, float lamina, float ring,
        float growth, inout vec3 dye, inout vec3 gleam, inout float polish) {
    if (tale==0) return;
    if (tale==1) {
        if (habit!=2 && habit!=3) return;
        // The entire growth front follows the hand. Its centre slides
        // inside a larger fixed whorl and the displaced bands close again.
        vec2 shift = vec2(0.61*eye.x,0.51*eye.y);
        vec2 p = q.xy-shift-vec2(0.074*sin(phase),0.053*cos(phase));
        p += 0.164*warp+0.009*grain;
        p.x += 0.16*p.y;
        float d = length(p*vec2(0.96,1.08+0.19*sin(phase*4.68)))+0.02*sin(p.y*19.0+phase)*sin(p.x*11.0+phase);
        if (d>=0.65) return;
        float pulse = 0.98+0.108*sin(phase*4.18)+0.061*sin(TIME*1.16+phase);
        float age_v = d/pulse;
        vec4 vein = texture(ribbon,vec2(0.93*age_v+phase,0.26+0.51*d));
        float strands = 0.5+0.5*cos(46.0*p.x+29.0*p.y+9.1*warp.y);
        float fine = texture(ribbon,vec2(1.81*age_v+0.048*warp.y,0.61*d)).r;
        float faded = 1.0-smoothstep(0.32,0.62,d);
        vec3 inner = carbonate(0.039+0.55*vein.r+0.22*fine+0.087*grain);
        vec3 layers = carbonate(0.114+0.57*vein.r+0.19*vein.g+0.14*fine+0.07*grain);
        float zone = smoothstep(0.114,0.168,age_v);
        float mist = fine_line(age_v-0.174,0.008,0.058);
        float thread = fine_line(age_v-0.116,0.002,0.012);
        thread += fine_line(age_v-0.263,0.006,0.019);
        thread += fine_line(age_v-0.295,0.001,0.006);
        float light = clamp(0.55*mist+0.77*thread,0.0,1.0);
        vec3 ink = mix(inner,layers,zone);
        ink = mix(ink,vec3(0.139,0.555,0.235)*(0.39+0.49*vein.r+0.12*strands),light);
        float key = max(0.0,0.81-2.9*p.x+0.96*p.y);
        dye = mix(dye,ink,faded);
        gleam += vec3(0.083,0.144,0.065)*thread*(0.39+key);
        gleam += vec3(0.022,0.106,0.061)*mist*strands;
        polish = mix(polish,0.217+0.145*vein.r,faded);
        return;
    }
    // Adjacent bands advance in opposite directions. They exchange
    // colour at the stationary edge without sliding the rock texture.
    float slow = TIME*0.041;
    float layer = 0.51*ring+growth*0.19;
    float arc = 0.61*site.y+0.24*site.x+0.35*site.z+0.084*warp.y;
    float phase_a = 1.84*layer+0.77*arc+slow;
    float phase_b = 1.52*layer-0.72*arc-slow;
    float channel = 0.5+0.5*sin(18.5*layer+1.85*warp.x);
    vec4 dawn = texture(ribbon,vec2(phase_a,layer));
    vec4 dusk = texture(ribbon,vec2(phase_b,layer));
    float surface = mix(dawn.g,dusk.r,channel);
    float ridge = mix(cos(phase_a*12.56637),cos(phase_b*12.56637),channel);
    float lee = smoothstep(0.46,0.97,ridge+0.19*surface+0.23*grain);
    float white = smoothstep(0.59,0.98,surface+0.27*grain);
    float track = max(lee,white*0.27);
    vec3 tide = mix(vec3(0.014,0.206,0.142),vec3(0.296,0.726,0.448),surface);
    float hem = fine_line(ridge-0.46,0.017,0.097);
    dye = mix(dye*(1.0-0.48*hem),tide*(0.39+0.75*lamina),track*0.85);
    gleam += vec3(0.027,0.128,0.086)*lee*(0.31+0.69*white);
    polish = mix(polish,0.25,track);
}

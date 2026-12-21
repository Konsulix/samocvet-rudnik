// The four stories belong to the opaque surface. No interior, second
// transparent layer, or access to the rest of the screen is required.
uniform int tale;
uniform vec3 origin_mark;

float fine_line(float d, float half_width, float softness) {
    return 1.0-smoothstep(half_width,half_width+softness,abs(d));
}

void tell_story(vec3 eye, vec2 warp, float grain, float lamina, float ring,
        float growth, inout vec3 dye, inout vec3 gleam, inout float polish,
        inout float metal, inout float reflection) {
    if (tale==0) return;
    if (tale==1) {
        if (habit!=2 && habit!=3) return;
        // The entire growth front follows the hand. Its centre slides
        // inside a larger fixed whorl and the displaced bands close again.
        vec2 shift = vec2(0.61*eye.x,0.51*eye.y);
        vec2 p = q.xy-shift-vec2(0.074*sin(phase),0.053*cos(phase));
        p += 0.119*warp+0.006*grain;
        p.x += 0.16*p.y;
        float d = length(p*vec2(0.94,1.08));
        if (d>=0.65) return;
        float pulse = 0.94+0.062*sin(TIME*1.16+phase);
        float age_v = d/pulse;
        vec4 vein = texture(ribbon,vec2(0.93*age_v+phase,0.26+0.51*d));
        float strands = 0.5+0.5*cos(62.0*p.x+31.0*p.y+9.0*warp.y);
        float faded = 1.0-smoothstep(0.32,0.62,d);
        vec3 inner = carbonate(0.046+0.41*vein.r+0.14*vein.g+0.059*grain);
        vec3 petals = carbonate(0.24+0.57*vein.r+0.21*vein.g+0.08*grain);
        float zone = smoothstep(0.114,0.168,age_v);
        float mist = fine_line(age_v-0.18,0.021,0.094);
        float thread = fine_line(age_v-0.121,0.004,0.012);
        thread += fine_line(age_v-0.263,0.006,0.019);
        thread += fine_line(age_v-0.295,0.001,0.006);
        float light = clamp(0.80*mist+thread,0.0,1.0);
        vec3 ink = mix(inner,petals,zone);
        ink = mix(ink,vec3(0.182,0.641,0.295)*(0.47+0.45*vein.r+0.18*strands),light);
        float key = max(0.0,0.81-2.9*p.x+0.96*p.y);
        dye = mix(dye,ink,faded);
        gleam += vec3(0.127,0.195,0.065)*thread*(0.39+key);
        gleam += vec3(0.022,0.106,0.061)*mist*strands;
        polish = mix(polish,0.217+0.145*vein.r,faded);
        return;
    }
    if (tale==2) {
        // One invisible shuttle finds the same seam across disjoint
        // crystals. Its warm glint passes over the broken ends in order.
        vec3 p = site-origin_mark;
        float u = p.x-0.43*p.z;
        float rise = p.y-0.28*u+0.082*p.z;
        float d = rise-0.19*sin(u*3.48)+0.041*sin(9.3*u)-0.098*warp.x-0.018*grain;
        if (abs(d)>0.21) return;
        float shine = sin(u*4.68-TIME*1.51+phase);
        float front = pow(max(0.0,shine),6.0);
        float flash = pow(max(0.0,shine),21.0);
        float curl = 0.049+0.069*sin(4.76*u+phase)+0.076*warp.y;
        float feather = 0.46+0.66*lamina+0.21*grain;
        float width = 0.009+0.009*feather+0.004*front;
        float line = fine_line(d,width*0.68,0.009);
        float line2 = fine_line(d-curl,0.004*feather,0.007);
        float lace = fine_line(d+0.041+0.028*warp.x,0.001,0.007);
        float mask = clamp(line+0.98*line2+0.71*lace*feather,0.0,1.0);
        float margin = fine_line(d,0.021,0.019);
        vec3 bronze = vec3(0.792,0.348,0.086)*feather;
        vec3 bright = vec3(1.0,0.792,0.36);
        dye = mix(dye*(1.0-0.61*margin),mix(bronze,bright,0.55*front),mask);
        metal = mask*0.72;
        polish = mix(polish,0.22+0.14*grain,mask);
        reflection = mix(reflection,0.50,mask);
        gleam += vec3(0.84,0.39,0.095)*(0.065+0.38*front+0.52*flash)*mask;
        return;
    }
    // Adjacent bands advance in opposite directions. They exchange
    // colour at the stationary edge without sliding the rock texture.
    float slow = TIME*0.086;
    float layer = 0.51*ring+growth*0.19;
    float arc = 0.61*site.y+0.24*site.x+0.35*site.z+0.084*warp.y;
    float phase_a = 1.84*layer+0.77*arc+slow;
    float phase_b = 1.52*layer-0.72*arc-slow;
    float channel = 0.5+0.5*sin(18.5*layer+1.85*warp.x);
    vec4 dawn = texture(ribbon,vec2(phase_a,layer));
    vec4 dusk = texture(ribbon,vec2(phase_b,layer));
    float surface = mix(dawn.g,dusk.r,channel);
    float ridge = mix(cos(phase_a*12.56637),cos(phase_b*12.56637),channel);
    float lee = smoothstep(0.28,0.91,ridge+0.27*surface+0.23*grain);
    float white = smoothstep(0.59,0.98,surface+0.27*grain);
    float track = max(lee,white*0.41);
    vec3 tide = mix(vec3(0.044,0.282,0.223),vec3(0.456,0.833,0.582),surface);
    dye = mix(dye,tide*(0.52+0.59*lamina),track*0.91);
    gleam += vec3(0.066,0.19,0.143)*lee*(0.31+0.69*white);
    polish = mix(polish,0.25,track);
}

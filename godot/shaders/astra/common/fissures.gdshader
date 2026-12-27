shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform int count;
uniform vec4 sockets[8];
uniform float ages[8];
uniform float clock;
uniform float finale;
uniform vec3 hue;
varying vec3 rock;

void vertex() {
    rock = VERTEX;
}

void fragment() {
    float light = 0.0;
    for (int i=0; i<count; i++) {
        vec3 p = (rock-sockets[i].xyz)/max(0.001,sockets[i].w);
        float r = length(p);
        if (r<1.0) {
            // Bent fault planes through the actual rock, including steep faces.
            vec2 q = p.xz + p.y*vec2(0.32,0.65);
            float kink = abs(fract(3.1*r+0.1)-0.5)*0.15+abs(fract(8.7*r)-0.5)*0.046;
            float f = min(abs(q.x+q.y*0.47+kink-0.045),abs(q.y-q.x*0.38-kink));
            f = min(f,abs(q.x-0.68*q.y+0.32*kink));
            float hot = ages[i]<0.0 ? 0.54 : 0.24+1.12*exp2(-1.5*ages[i]);
            float run = smoothstep(r*0.6,r*0.6+0.22,clock);
            hot += 0.78*(1.0-smoothstep(0.0,0.6,abs(finale-0.6-r)));
            light += hot*run*(1.0-smoothstep(0.51,1.0,r))*
                (1.36*exp2(-68.0*f)+0.34*exp2(-14.0*f)+0.32*exp2(-5.0*r));
        }
    }
    // (27.12, owner) where the places stand close their light added up to a white patch on the rock: it levels off now
    light = 0.62*(1.0-exp(-0.85*light));
    ALBEDO = hue*light+vec3(0.10)*light*light;
    ALPHA = 1.0-smoothstep(2.4,4.4,finale);
}

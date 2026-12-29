// A scored patch follows the specimen, with independent plate iridescence.
// The card's dragon-fire legend uses the same four centres and flow speed.
uniform int fire_id;
uniform float flow_k = 0.0;
varying float preserved;

vec3 platelet(vec4 ore, vec4 cloud, float facing, float yaw, float turn, float clock) {
    vec3 a = vec3(0.255,0.008,0.014);
    vec3 b = vec3(0.62,0.164,0.013);
    float h = 0.075;
    if (fire_id==1) {
        a = vec3(0.009,0.175,0.114);
        b = vec3(0.198,0.453,0.029);
        h = 0.33;
    } else if (fire_id==2) {
        a = vec3(0.013,0.031,0.217);
        b = vec3(0.008,0.263,0.389);
        h = 0.60;
    } else if (fire_id==3) {
        a = vec3(0.037,0.009,0.177);
        b = vec3(0.308,0.053,0.346);
        h = 0.76;
    }
    float shift=0.57*ore.r+0.32*cloud.r+0.23*ore.a+0.64*(1.0-facing)+0.26*yaw;
    vec3 colour=mix(a,b,smoothstep(0.39,0.94,shift));
    float layer=0.22+0.66*ore.g+0.19*ore.a;
    float bright=smoothstep(-0.15,0.94,ore.g+0.79*yaw*(ore.r-0.42));
    if (flow_k>0.0) {
        float drift=h+clock*0.05+0.12*sin(clock*0.4+turn)+0.15*(ore.r-0.5);
        vec3 wheel=clamp(abs(fract(drift+vec3(0.0,0.66667,0.33333))*6.0-3.0)-1.0,0.0,1.0);
        colour=mix(colour,wheel*wheel,flow_k*0.81);
    }
    return colour*(0.32+0.36*bright)*layer;
}

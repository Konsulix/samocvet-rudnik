uniform float grow_on = 0.0;
uniform float grow_h = -1000.0;
uniform float grow_heat = 0.0;
uniform float grow_sweep = -1000.0;
uniform float grow_w = 0.0001;
uniform vec3 grow_col;

uniform vec2 bud_extent;
uniform vec3 bud_light;
uniform float bud_flash = -1.0;
// Older tips seen inside the body: 0 on an opaque metal.
uniform float bud_veil = 1.0;

vec3 sprout_light(vec3 point, float edge, vec3 eye) {
    if (grow_on<0.5) return vec3(0.0);
    float wave = 1.0-smoothstep(0.0,max(0.0001,grow_w),abs(point.y-grow_sweep));
    // Project the internal ray toward the axis. Two nested older tips
    // terminate short of the outer facets and move in parallax.
    vec3 dir = normalize(eye);
    float depth = max(0.0,dot(point.xz,dir.xz)/max(0.16,dot(dir.xz,dir.xz)));
    vec3 q = point-dir*depth*0.79;
    float r = length(q.xz)/bud_extent.x;
    float h = q.y/bud_extent.y+0.22*r;
    float ghost = (exp2(-48.0*abs(h-0.72))+0.72*exp2(-54.0*abs(h-0.51)))*
        (1.0-smoothstep(0.47,0.82,r));
    float line = point.y/bud_extent.y-(bud_flash-1.35)*1.13;
    float sweep = exp2(-13.0*abs(line))+0.45*exp2(-36.0*abs(line-0.09));
    // (27.12, owner) softer: at full strength the young crystals burnt out into white spots on every species
    return grow_col*(grow_heat*(0.10+edge*0.24)+wave*0.35)
        +bud_light*(0.025+ghost*0.24*bud_veil+0.06*edge)+(bud_light+0.12)*sweep*0.42;
}

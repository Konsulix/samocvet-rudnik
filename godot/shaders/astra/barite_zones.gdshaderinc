#include "res://shaders/astra/common/zoned.gdshaderinc"

// Signed distance beneath the roof and the two bevelled shoulders
// of the previous termination, measured in units of growth height.
uniform int layer_kind = 0;
uniform vec3 band;

float old_cap(vec3 point) {
    vec2 h = (cuts.xy-point.x*vec2(1,-1)*profile.x)/profile.y;
    return (min(radii.y,min(h.x,h.y))-point.y)/radii.y;
}

float zone_density(float age, float width, float first, float seed, float grain) {
    // Stretch the two common layers over the thickness of this tablet.
    float level = 0.415+(age-first)*0.178/width;
    if (level<0.24 || level>0.83) return 0.0;
    vec3 column = vec3(0);
    float base = growth_zones(level,grain,seed,vec3(1),vec3(0),column);
    return column.r*(1.0-0.34*base);
}

// Integrate on both the inward and reflected chords. A soft fringe
// is most important for rays almost parallel to the oxide layer.
float growth_band(vec3 p, vec3 d, float reach, float late, float width, float seed, float grain) {
    vec3 mid = p+d*(0.5*reach);
    vec3 delta = d*(reach*0.37);
    float a = old_cap(mid-delta);
    float b = old_cap(mid);
    float c = old_cap(mid+delta);
    if (min(a,min(b,c))>late+2.31*width) return 0.0;
    float amount = 0.31*zone_density(a,width,late,seed,grain)
                 + 0.38*zone_density(b,width,late,seed,grain)
                 + 0.31*zone_density(c,width,late,seed,grain);
    float fringe = 0.22*exp2(-abs((b-late)/width-0.57)*2.1);
    return reach*(amount*0.78+fringe);
}

float strata(vec3 p, vec3 d, float reach, vec3 back, vec3 reflected, float extra, float seed, vec4 cloud, vec4 veil) {
    if (layer_kind==0 || radii.y<0.165) return 0.0;
    float width = band.y+seed*band.z;
    width *= mix(0.64,1.0,smoothstep(0.16,0.70,radii.z/radii.x));
    float late = band.x+(seed-0.5)*0.084+(cloud.b-0.5)*0.066;
    float ripple = (veil.b-0.46)*(layer_kind==1 ? 0.039 : 0.11);
    float g = growth_band(p,d,reach,late+ripple,width,seed,cloud.b);
    if (extra>0.00001) {
        g += growth_band(back,reflected,extra,late+0.67*ripple,width,seed,veil.b);
    }
    return g*(layer_kind==1 ? 1.32 : 1.51);
}

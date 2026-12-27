// The last three planes of an earlier termination run parallel to
// today's table and shoulders. The difference of two clipped chord
// lengths is the amount of precipitate a ray crosses, in mesh units.
uniform int layer_kind = 0;

float older(vec3 margin_y, vec3 inverse, vec3 positive, float age, float reach) {
    vec3 travel = (margin_y-vec3(age))*inverse;
    float first = big3(mix(travel,vec3(-1.0),positive));
    float last = small3(mix(vec3(100.0),travel,positive));
    return max(0.0,min(reach,last)-max(0.0,first));
}

vec2 growth_band(vec3 p, vec3 d, float reach, float late, float width, float rough) {
    vec3 dist = vec3(radii.y,(cuts.xy-p.x*vec2(1,-1)*profile.x)/profile.y)-p.y;
    vec3 rate = vec3(d.y,d.y+vec2(1,-1)*d.x*profile.x/profile.y);
    vec3 positive = step(vec3(0.0),rate);
    vec3 inverse = safe3(rate);
    float h = radii.y;
    float start = h*(late+rough);
    float end = start+h*width;
    float a = older(dist,inverse,positive,start,reach);
    float b = older(dist,inverse,positive,end,reach);
    float c = older(dist,inverse,positive,end+0.052*h,reach);
    float e = older(dist,inverse,positive,end+0.097*h,reach);
    return max(vec2(a-b,c-e),vec2(0.0));
}

vec2 strata(vec3 p, vec3 d, float reach, vec3 back, vec3 reflected, float extra, float seed, vec4 cloud, vec4 veil) {
    if (layer_kind==0 || radii.y<0.165) return vec2(0.0);
    float late = layer_kind==1 ? 0.076+phase*0.10 : 0.49+phase*0.22;
    float width = layer_kind==1 ? 0.205+seed*0.157 : 0.113+seed*0.125;
    width *= mix(0.64,1.0,smoothstep(0.16,0.70,radii.z/radii.x));
    float shift_v = (seed-0.5)*0.084+(cloud.b-0.5)*0.063;
    float ripple = (veil.b-0.46)*(layer_kind==1 ? 0.028 : 0.128);
    vec2 g = growth_band(p,d,reach,late,width,shift_v+ripple);
    if (extra>0.00001) {
        g += growth_band(back,reflected,extra,late,width,shift_v+0.67*ripple);
    }
    return g;
}

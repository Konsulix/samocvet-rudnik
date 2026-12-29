// The shared zoning function is included before the host uniforms.
// The ochre is a pair of opposed triangular growth sectors in an earlier
// lamella. Compute a chord of each sector. An end-on view must also see
// their thickness, including when the view is parallel to the broad face.
vec3 sand_space(vec3 p) {
    vec4 lead = forms[0];
    return vec3(p.x+0.14*p.z,
                (p.y-lead.z*p.x)/(lead.x-abs(lead.z))*2.43,
                p.z/lead.y);
}

vec2 sector(vec3 p,vec3 d,float side,float limit) {
    p.y *= side;
    d.y *= side;
    vec3 a = vec3(p.x-0.65*p.y,-p.x-0.65*p.y,p.z);
    vec3 u = vec3(d.x-0.65*d.y,-d.x-0.65*d.y,d.z);
    vec3 reciprocal = mix(vec3(-1.0),vec3(1.0),step(vec3(0.0),u))/max(abs(u),vec3(0.00001));
    vec3 lower = (vec3(-1.52,-1.52,-0.46)-a)*reciprocal;
    vec3 upper = (vec3(0.154,0.154,0.39)-a)*reciprocal;
    vec3 x = min(lower,upper);
    vec3 y = max(lower,upper);
    float v = (d.y<0.0 ? -1.0 : 1.0)/max(abs(d.y),0.00001);
    vec2 ends = (vec2(-0.057,1.08)-p.y)*v;
    float first = max(max(x.x,x.y),max(x.z,min(ends.x,ends.y)));
    float last = min(min(y.x,y.y),min(y.z,max(ends.x,ends.y)));
    return clamp(vec2(first,last),vec2(0.0),vec2(limit));
}

vec4 ochre(vec3 p,vec3 d,float limit,float lod,float lit) {
    float seed = forms[0].w;
    vec3 start = sand_space(p)-vec3(0.11*(seed-0.5),1.215,0.0);
    vec3 dir = sand_space(d);
    vec2 top = sector(start,dir,1.0,limit);
    vec2 base = sector(start,dir,-1.0,limit);
    vec2 chord = top.y-top.x>base.y-base.x ? top : base;
    float dist = chord.y-chord.x;
    if (dist<=0.0) return vec4(0.0);
    vec3 q = start+dir*mix(chord.x,chord.y,0.43);
    vec2 uv = vec2(q.x+0.44*q.z,q.y-0.24*q.z);
    vec4 fleck = textureLod(tissue,uv*vec2(0.86,0.73)+seed,lod+0.69);
    vec4 bedded = textureLod(tissue,uv.yx*vec2(0.45,0.34)-seed,lod+0.35);
    vec4 trail = textureLod(tissue,uv*vec2(0.32,0.39)+seed*1.94,lod);
    float height = abs(q.y);
    float rim = min(0.917-height,height*0.63+0.044-abs(q.x+0.091*(trail.g-0.5)));
    float drift = 0.172*(bedded.g-0.54)+0.094*(fleck.b-0.5)+0.224*(trail.a-0.5);
    float edge = 1.0-smoothstep(-0.037,0.093,rim+drift);
    float line = bedded.r*0.46+0.43*fleck.a+0.31*trail.g-0.13;
    float red = smoothstep(0.29,0.86,line*0.48+0.48*fleck.g+0.08*q.y+0.17*trail.a);
    vec3 soil = mix(vec3(0.119,0.032,0.011),vec3(0.814,0.315,0.091),red);
    float salt = smoothstep(0.62,0.88,fleck.b*0.63+0.42*bedded.a);
    soil = mix(soil,vec3(1.0,0.76,0.37),min(1.0,salt+0.08*edge));
    float dust = 1.91+8.41*smoothstep(0.31,0.67,0.61*line+0.46*fleck.g);
    float density = 1.0-exp2(-dist*dust*(1.0-edge*(1.0-0.28*salt)));
    // The growth coordinate runs from the waist to either end. Common
    // Zoned bands continue through the thickness of both ochre sectors.
    vec3 deposit = vec3(0);
    float cloud = growth_zones(height,fleck.g,seed,vec3(0.37,0.78,1.74),vec3(0.09,0.18,0.29),deposit);
    soil = soil*exp2(-deposit)+vec3(0.068,0.039,0.018)*cloud;
    return vec4(soil*(0.39+0.75*lit+0.22*line),density);
}

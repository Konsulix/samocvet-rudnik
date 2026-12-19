uniform float anomaly = -1.0;

// Orientation is measured in specimen space, so clusters turn together.
// The body decides how much of this density to retain under its own zoning.
vec3 eclipse_density(vec3 eye, vec3 d, out float shift) {
    vec3 axis = normalize(vec3(0.89*flank,0.17,0.43));
    vec3 incident = rotate_by(spin,0.38*eye-0.62*d);
    shift = smoothstep(0.21,0.74,abs(dot(incident,axis)));
    float type = smoothstep(0.44,0.57,anomaly);
    vec3 cool = mix(vec3(3.97,1.57,1.27),vec3(2.28,4.22,1.08),anomaly);
    vec3 warm = mix(vec3(1.02,4.26,2.45),vec3(4.21,1.24,2.18),type);
    return mix(cool,warm,shift);
}

// A dark growth centre surrounded by an irregular luminous rind. Work
// entirely on the first refracted segment, clipped against rock and cuts.
vec3 eclipse(vec3 body,vec3 p,vec3 d,float reach,float scale,vec3 density,float shift,float seed) {
    vec3 x = p/scale-vec3(0.157*(seed-0.42),0.081*flank,0.019);
    float limit = reach/scale;
    float t = clamp(-dot(x,d),0.0,limit);
    vec3 near = x+d*t;
    vec2 span = inner_span(x,d,0.59,limit);
    vec3 facet = x+d*span.x;
    vec3 abs_q = abs(near);
    float r = mix(length(near),sum3(abs_q)-lo(abs_q),0.49);
    // The closest points lie in a plane normal to d. Weight the three
    // projections to keep the inclusions round even in very skew views.
    vec3 w = d*d;
    vec3 map = near*0.78+seed;
    vec4 stone_map = texture(growth,map.yz)*w.x+texture(growth,map.zx)*w.y
                   + texture(growth,map.xy)*w.z;
    vec2 layer = facet.yz+vec2(0.56,-0.83)*facet.x;
    vec4 dust = texture(growth,layer*1.41-seed);
    float rough = 0.53*stone_map.b+0.29*dust.b+0.11*dust.a+0.32*stone_map.a;
    float band = r-0.21-0.083*seed+0.22*(rough-0.47)+0.041*(stone_map.g-0.5);
    float shell = smoothstep(0.0,0.17,span.y-span.x);
    float center = (1.0-smoothstep(-0.053,0.014,band))*shell;
    float halo = exp2(-18.0*abs(band));
    float fire = exp2(-113.0*abs(band-0.007));
    float split = 1.0-smoothstep(0.0,0.032,abs(band-0.085-0.086*dust.b));
    float cloud = smoothstep(0.29,0.62,rough+0.24*(dust.g-0.51));
    vec3 extinction_filter = exp2(-density*(0.057+0.26*span.x));
    float temper = smoothstep(0.33,0.59,shift+0.19*(dust.b-0.5));
    vec3 flame = mix(vec3(1.0,0.21,0.052),vec3(0.095,0.41,0.42),temper);
    vec3 edge = mix(vec3(1.0,0.69,0.34),vec3(0.44,0.66,0.85),temper);
    vec3 dark = vec3(0.005,0.003,0.008)+body*(0.24+0.52*dust.a);
    body = mix(body,dark,center*0.96);
    vec3 aureole = flame*(halo*(0.094+0.25*cloud)+split*0.19*cloud);
    aureole += edge*fire*(0.12+0.51*rough+0.83*dust.a);
    aureole += edge*stone_map.a*exp2(-7.3*abs(band-0.061))*0.37;
    return body+aureole*shell*extinction_filter*(0.23+1.11*cloud);
}

// Dormant garnet pattern from round 6c. Bind garnet_dendrites.png and
// set branch_axis to a unit vector in the specimen plane. Uses growth,
// flank and sum3() from the crystal shader. No live material includes it.
uniform sampler2D branches : hint_default_black, repeat_disable, filter_linear_mipmap;
uniform vec2 branch_axis;
// Three healed fractures meet at a buried seed. The two sides of a
// facet refract different parts of its branches, at different depths.
vec3 dendrite(vec3 body,vec3 p,vec3 d,float reach,float scale,vec3 density,float shift,float seed) {
    vec3 x = p/scale-vec3(0.20*flank*(seed-0.44),0.099-0.11*seed,0.08);
    float limit = reach/scale;
    mat2 plane = mat2(branch_axis,vec2(-branch_axis.y,branch_axis.x));
    x.xy = plane*x.xy;
    d.xy = plane*d.xy;
    vec3 a = vec3(-0.92,0.81,0.19)*flank;
    vec3 b = vec3(0.19,-0.27,0.74);
    vec3 denom = d.z+a*d.x+b*d.y;
    vec3 t = -(x.z+x.x*a+x.y*b+vec3(-0.064,0.049,0.15))/(denom+mix(vec3(-0.0001),vec3(0.0001),step(vec3(0.0),denom)));
    vec3 cover = smoothstep(vec3(0.0),vec3(0.11),min(t,limit-t))*smoothstep(vec3(0.07),vec3(0.44),abs(denom));
    t = clamp(t,vec3(0.0),vec3(limit));
    vec3 u = 0.5+(x.x+d.x*t)*vec3(0.77,0.91,0.79)*flank;
    vec3 v = 0.5-(x.y+d.y*t)*vec3(0.72,0.81,0.92);
    vec2 uv0 = vec2(u.x,v.x);
    vec2 uv1 = vec2(u.y,v.y);
    vec2 uv2 = vec2(u.z,v.z);
    vec3 veins = vec3(texture(branches,uv0,-0.41).r,texture(branches,uv1,-0.41).g,texture(branches,uv2,-0.41).b);
    vec3 diffuse = vec3(texture(branches,uv0,2.38).r,texture(branches,uv1,2.38).g,texture(branches,uv2,2.38).b);
    // Each plane has its own distance from the polished face. A darker
    // precipitate on its margins surrounds the brighter inner filaments.
    vec3 falloff = cover*(0.39+0.67*smoothstep(vec3(0.21),vec3(1.40),abs(denom)));
    vec3 filaments = veins*falloff;
    vec3 plume = diffuse*falloff;
    vec3 silt = vec3(texture(growth,uv0*1.14+seed).b,texture(growth,uv1*1.12-seed).b,
                     texture(growth,uv2*1.43-seed).b);
    float temper = smoothstep(0.29,0.67,shift);
    vec3 shadow = mix(vec3(0.34,0.081,0.017),vec3(0.037,0.132,0.14),temper);
    vec3 edge = mix(vec3(1.0,0.56,0.073),vec3(0.21,0.51,0.53),temper);
    mat3 layers = mat3(exp2(-density*(0.05+0.53*t.x)),exp2(-density*(0.08+0.53*t.y)),exp2(-density*(0.06+0.61*t.z)));
    vec3 flame = layers*(filaments*veins*vec3(0.69,0.46,0.39)*(0.49+silt));
    vec3 steam = layers*(plume*vec3(0.51,0.32,0.39));
    vec3 tip = layers*(filaments*veins*veins*smoothstep(vec3(0.52),vec3(0.83),silt)*0.46);
    float spray = sum3(plume);
    float strand = sum3(filaments);
    vec3 fissure = shadow*(steam+0.15*spray)+edge*flame+tip;
    fissure += vec3(0.028,0.014,0.009)*spray;
    return body*exp2(-strand*1.79-spray*0.49)+fissure;
}

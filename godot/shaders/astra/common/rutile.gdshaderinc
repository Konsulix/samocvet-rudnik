// The common Rutile: thin threads at different depths of the glass, met by the refracted ray (the rock crystal's own,
// lifted out 22.12; Rutile.bind lays them and picks the metal). p, d: the ray inside a prism of radius about 1, its foot at
// y = 0; reach: the chord. Lay the result over the body:
//   vec4 r = rutile(p,d,reach,pixel,frame,0.5);  body = mix(body,r.rgb*sqrt(trans),r.a);
float rutile_sq(float x) { return x*x; }

uniform vec4 needles[28]; // origins and hair radii in prism units
uniform vec4 stems[28];   // chord vectors and optional break positions
uniform vec4 bends[28];   // deflection at the apex of a bow or kink
// The metal: a thread's shade, its lit side, the line along it and its flash (Rutile.METALS)
uniform vec3 rutile_shade = vec3(0.31,0.066,0.009);
uniform vec3 rutile_lit = vec3(1.12,0.43,0.047);
uniform vec3 rutile_line = vec3(1.0,0.64,0.15);
uniform vec3 rutile_flash = vec3(1.0,0.85,0.46);

// Project onto the plane perpendicular to the refracted ray. A chord
// bounds each fibre, so only nearby hairs need a curved intersection.
// turn: prism to view space; loss: how fast the glass swallows a thread with depth. Rgb is not weighted by alpha.
vec4 rutile(vec3 p, vec3 d, float reach, float pixel, mat3 turn, float loss) {
    vec4 col = vec4(0.0);
    float nearest = reach;
    for (int i=0;i<28;++i) {
        vec4 a = needles[i];
        vec4 b = stems[i];
        vec4 bow = bends[i];
        vec3 delta = p-a.xyz;
        vec3 span = b.xyz-d*dot(b.xyz,d);
        vec3 projected = delta-d*dot(delta,d);
        float inv = 1.0/max(0.00001,dot(span,span));
        float t = clamp(dot(projected,span)*inv,0.0,1.0);
        vec3 miss = projected-span*t;
        if (dot(miss,miss)>2.0*(dot(bow.xyz,bow.xyz)+rutile_sq(pixel+a.w))) continue;

        float k = max(0.24,bow.w);
        float shape = bow.w>0.0 ? min(t/k,(1.0-t)/(1.0-k)) : 4.0*t*(1.0-t);
        float slope = bow.w>0.0 ? (t<k ? 1.0/k : -1.0/(1.0-k)) : 4.0-8.0*t;
        vec3 bend = bow.xyz-d*dot(bow.xyz,d);
        vec3 tangent = span+slope*bend;
        t = clamp(t+dot(miss-shape*bend,tangent)/max(0.00001,dot(tangent,tangent)),0.0,1.0);
        shape = bow.w>0.0 ? min(t/k,(1.0-t)/(1.0-k)) : 4.0*t*(1.0-t);
        vec3 at = b.xyz*t+bow.xyz*shape-delta;
        float depth = dot(at,d);
        if (depth<=0.0 || depth>=reach) continue;
        float dist = length(at-depth*d);
        float radius = a.w*(1.0-0.77*smoothstep(0.47,1.0,t));
        if (dist>=radius+pixel) continue;

        float aa = 1.0-smoothstep(max(0.0,radius-pixel),radius+pixel,dist);
        float coverage = aa*min(1.0,1.72*radius/pixel);
        coverage *= smoothstep(0.018,0.052,abs(b.w-t))*smoothstep(0.0,0.058,min(depth,reach-depth));
        coverage *= exp2(-depth*loss);
        vec3 axis = normalize(turn*(b.xyz+slope*bow.xyz)+vec3(0.00001));
        float id = float(i);
        float sheen = 0.5+0.5*cos(6.7*t+id*3.4+1.9*sin(4.0*t+id));
        float flash = 1.0-abs(dot(axis,normalize(vec3(-0.74,0.32,0.71))));
        float thread = 1.0-smoothstep(0.0,0.75*radius+pixel,dist);
        vec3 metal = mix(rutile_shade,rutile_lit,sheen);
        metal += rutile_line*thread*(0.23+1.74*flash*sheen);
        metal += rutile_flash*rutile_sq(sheen*flash)*1.48;
        // Preserve the light of subpixel strands across a dense spray.
        if (depth<nearest) {
            col.rgb = mix(col.rgb,metal,coverage);
            if (coverage>0.05) nearest = depth;
        } else {
            col.rgb += metal*coverage*(1.0-col.a);
        }
        col.a += coverage*(1.0-col.a);
    }
    return vec4(col.rgb/max(0.0001,col.a),col.a);
}

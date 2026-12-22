// Keeper's loom. Pass a unit refracted direction, prism-to-view basis,
// distance to the exit face, pixel footprint and absorbance per radius.
uniform vec4 loom_knots[44];
uniform int loom_count;
uniform vec3 loom_metal;
uniform vec2 loom_flow;

vec4 loom(vec3 p, vec3 d, float reach, float pixel, mat3 turn, vec3 loss, float time) {
    vec4 result = vec4(0.0);
    float nearest = reach;
    for (int j=0; j<loom_count; ++j) {
        float travel = fract(loom_flow.x+float(j)*0.382+time*loom_flow.y);
        if (j%2==1) travel = 1.0-travel;
        int base = j*11;
        vec4 prev = loom_knots[base];
        vec4 a = loom_knots[base+1];
        vec4 b = loom_knots[base+2];
        for (int i=0; i<8; ++i) {
            vec4 next = loom_knots[base+i+3];
            vec4 start = a-vec4(p,0.0);
            vec4 chord = b-a;
            vec4 v = (b-prev)*0.5;
            vec4 w = (next-a)*0.5;
            prev = a;
            a = b;
            b = next;
            // The curve is contained in the hull of its Bezier controls.
            vec3 span = chord.xyz-d*dot(chord.xyz,d);
            float f = clamp(-dot(start.xyz,span)/max(0.000001,dot(span,span)),0.0,1.0);
            vec3 near = start.xyz+f*chord.xyz;
            vec3 gap = near-d*dot(near,d);
            vec4 l = v-chord;
            vec4 r = chord-w;
            float bound = max(start.w,start.w+chord.w)*1.88+pixel;
            if (dot(gap,gap)>2.0*bound*bound+max(dot(l,l),dot(r,r))) continue;

            // Refine the closest point on the projected Catmull-Rom curve.
            vec4 c = r-2.0*l;
            vec4 e = l-r;
            vec4 at = start+f*(v+f*(c+f*e));
            vec4 axis = v+f*(2.0*c+3.0*f*e);
            vec3 slope = axis.xyz-d*dot(d,axis.xyz);
            f = clamp(f-dot(at.xyz,slope)/max(0.000001,dot(slope,slope)),0.0,1.0);
            at = start+f*(v+f*(c+f*e));
            axis = v+f*(2.0*c+3.0*f*e);
            slope = axis.xyz-d*dot(d,axis.xyz);
            f -= dot(at.xyz,slope)/max(0.000001,dot(slope,slope));
            if (f<0.0 || f>1.0) continue;
            at = start+f*(v+f*(c+f*e));
            float center = dot(at.xyz,d);
            vec3 lateral = center*d-at.xyz;
            float dist = length(lateral);
            if (dist>at.w*1.88+pixel) continue;

            // A bead of metal runs along the wire. Its changing radius
            // tilts the normal on both shoulders of the moving highlight.
            float u = (float(i)+f)*0.125;
            float x = (u-travel)*23.0;
            float bead = exp(-x*x);
            float radius = max(0.0001,at.w*(1.0+0.88*bead));
            if (dist>=radius+pixel) continue;
            axis = v+f*(2.0*c+3.0*f*e);
            float len = max(0.0001,length(axis.xyz));
            vec3 tangent = axis.xyz/len;
            vec3 incident = d-tangent*dot(d,tangent);
            float half_path = sqrt(max(0.0,radius*radius-dist*dist)/max(0.001,dot(incident,incident)));
            float depth = center-half_path;
            if (depth<=0.0 || depth>=reach) continue;
            float dr = (axis.w*(1.0+0.88*bead)-5.06*at.w*x*bead)/len;
            vec3 n = lateral-half_path*incident-tangent*radius*dr;
            n *= inversesqrt(max(dot(n,n),1e-12));
            vec3 ray = turn*reflect(d,n);
            float blur = clamp(pixel/radius,0.04,1.0);
            float facing = clamp(-dot(n,d),0.0,1.0);
            float key = dot(ray,normalize(vec3(-0.72,0.49,0.64)));
            float fill = dot(ray,normalize(vec3(0.81,0.18,0.53)));
            float broad = smoothstep(0.18,0.98,key);
            float flash = smoothstep(0.87-0.31*blur,1.0,key);
            float strip = smoothstep(0.91-0.29*blur,1.0,fill);
            vec3 color = loom_metal*(0.045+0.19*facing+1.47*broad+0.42*max(0.0,ray.y));
            color += mix(loom_metal,vec3(1.0),0.43)*(3.1*flash+1.36*strip)*(1.0+1.4*bead)/(1.0+1.9*blur);
            color += vec3(0.31,0.48,0.62)*pow(1.0-facing,3.0);
            color *= exp2(-loss*depth);
            float aa = 1.0-smoothstep(radius-0.58*pixel,radius+0.58*pixel,dist);
            aa *= min(1.0,1.8*radius/pixel)*exp2(-0.54*depth*depth);
            if (depth<nearest) {
                result.rgb = mix(result.rgb,color,aa);
                if (aa>0.08) nearest = depth;
            } else {
                result.rgb += color*aa*(1.0-result.a);
            }
            result.a += aa*(1.0-result.a);
        }
    }
    return vec4(result.rgb/max(0.0001,result.a),result.a);
}

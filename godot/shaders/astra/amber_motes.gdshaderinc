uniform sampler2D sediment : filter_nearest, repeat_disable;
uniform vec4 tide;

vec4 particle_at(vec3 p, float layer) {
    vec2 v = p.xy/max(dot(abs(p),vec3(1)),0.0001);
    if (p.z<0.0) {
        v = (1.0-abs(v.yx))*mix(vec2(-1),vec2(1),step(vec2(0),v));
    }
    vec2 uv = clamp(0.5*v + 0.5, 0.0016,0.9984);
    return textureLod(sediment,vec2(uv.x,0.5*(uv.y+layer)),0.0);
}

// Cross the two shells in reverse depth order. Texture values are centres
// and sizes only. A lookup never suffices to colour a pixel.
vec3 suspend(vec3 p, vec3 ray, float limit, vec3 color) {
    vec3 o = p / radius;
    vec3 d = normalize(ray / radius);
    float h = dot(o,d);
    vec3 closest = o-h*d;
    vec3 stretch = vec3(1.0/tide.w,1,1);
    vec3 outer = (o-tide.xyz)*stretch;
    vec3 dir = normalize(d*stretch);
    vec3 shifted = outer - dot(outer,dir)*dir;
    float pixel = clamp(length(fwidth(closest*radius))*0.54,0.00096,0.019);
    for (int i=0; i<4; i++) {
        float layer = (i==1 || i==2) ? 1.0 : 0.0;
        float rad = mix(0.735, 0.486, layer);
        vec3 mid = mix(shifted,closest,layer);
        float dd = dot(mid,mid);
        if (dd>=rad*rad) { continue; }
        vec3 q = mid + mix(dir,d,layer)*((i<2 ? 1.0 : -1.0)*sqrt(rad*rad-dd));
        vec4 part = particle_at(q,layer);
        if (part.w == 0.0) { continue; }
        vec3 to = part.xyz - p;
        float depth = dot(to,ray);
        if (depth <= 0.0 || depth >= limit) { continue; }
        bool flake = part.w>0.125;
        float r = flake ? part.w-0.125 : abs(part.w);
        vec3 delta = depth*ray - to;
        if (dot(delta,delta) > (r+pixel)*(r+pixel)) { continue; }
        // A grazing ray can hit both sides of the same thin flow in a
        // single pocket. Taper the footprint at the fold and at the edge
        // of the region assigned to this centre in the angular table.
        vec3 probe = (mix(q/stretch+tide.xyz,q,layer))*radius;
        vec3 spread = (probe-part.xyz)/r;
        float coverage = 1.0-smoothstep(1.34,2.38,dot(spread,spread));
        coverage *= smoothstep(0.0,0.072,1.0-dd/(rad*rad));
        if (coverage<=0.0) { continue; }
        vec3 beer = exp(-dye * depth*0.66);
        float aa = clamp(pixel/r,0.045,1.38);
        float span = length(delta)/r;
        vec3 ink;
        float alpha;
        if (flake || part.w<0.0) {
            // Pressure discs have an irregular cleavage rim. Their
            // azimuth controls the copper flash as the camera moves.
            vec3 seed = fract(part.xyz*vec3(70.4,83.5,121.3))-0.5;
            vec3 axis = normalize(vec3(seed.xy, 0.33 + seed.z*0.35));
            float cosine = dot(ray,axis);
            if (abs(cosine)<0.12) { continue; }
            vec3 local = (delta - ray * (dot(delta,axis)/cosine))/r;
            float m = length(local);
            if (m>1.0+aa) { continue; }
            float glimmer = dot(frame*axis, normalize(vec3(-0.2,0.49,1.0)));
            vec2 grain = textureLod(fields,seed.xy+local.xy*0.095,1.0+aa*2.7).rg;
            m += (grain.x-0.5)*0.39 + 0.095*local.x*local.y;
            alpha = 1.0-smoothstep(0.97-aa*0.41,1.0+aa*0.74,m);
            if (flake) {
                float arc = shine(m-0.81,0.023,0.068+aa*0.53);
                float ripple = sin(m*37.0+grain.g*8.0+local.x*6.0);
                float melt = smoothstep(0.44,1.0,abs(glimmer) + 0.19*(grain.g-0.5));
                float glow = (0.29+grain.g+0.25*ripple) * (melt+0.24*arc);
                ink = vec3(0.101,0.012,0.002) + vec3(1.26,0.51,0.079) * glow*glow;
                ink += vec3(0.88,0.71,0.49)*pow(melt,7.0) * (arc*grain.g+0.36);
                alpha *= 0.36+0.27*arc+0.24*melt;
            } else {
                ink = vec3(0.058,0.017,0.004)*grain.r;
                alpha *= 0.91;
            }
        } else {
            // Negative relief of an air pocket. Near the rim a sliver of
            // the room returns by total internal reflection.
            float z = sqrt(max(1.0-span*span,0.0));
            vec3 n = frame*(delta/r-ray*z);
            float light = clamp(dot(n,normalize(vec3(-0.48,0.66,0.51))),0.0,1.0);
            float lower = clamp(dot(n,normalize(vec3(0.31,-0.83,0.58))),0.0,1.0);
            float white = pow(light,12.0)*2.5+lower*lower*0.77;
            float ring = shine(span-0.84,0.063,0.17+aa*0.16);
            ink = vec3(0.017,0.0045,0.001) + vec3(1.03,0.84,0.6)*(white+ring*(0.14+0.38*light));
            alpha = (1.0-smoothstep(1.0-aa*0.55,1.02+aa*0.63,span))*(0.64+0.27*ring);
        }
        float weight = smoothstep(0.12,0.86,r/pixel);
        color = mix(color,ink*beer,weight*alpha*coverage);
    }
    return color;
}

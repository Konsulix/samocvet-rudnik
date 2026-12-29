uniform sampler2D channels : repeat_disable, filter_linear_mipmap;
uniform vec4 faults[4];
uniform vec2 chart_origin;
uniform vec2 chart_size;

// Intersect four independent fracture planes, in front of the matrix
// and behind the face. The light contained in each is admitted by
// different families of silica plates as the stone is turned.
vec3 discharge(vec3 p, vec3 ray, float reach, float pixel, vec3 base, vec3 fire) {
    float lod = max(0.0,log2(max(1.0,366.0*pixel)));
    float core = 0.0;
    float fringe = 0.0;
    float cloud = 0.0;
    vec3 vein = vec3(0.0);
    float angle = dot(roll_axis,ray)+0.23*ray.y;
    float feature = smoothstep(0.21,0.82,salt.x);
    vec3 voltage = body==2 ? vec3(0.19,0.57,1.41) : mix(vec3(0.32,0.35,1.19),vec3(1.45,0.53,0.091),feature);
    for (int i=0;i<4;i++) {
        vec3 g = faults[i].xyz;
        vec3 normal = vec3(-g.xy,1.0);
        float speed = dot(normal,ray);
        if (abs(speed)<0.002) continue;
        float t = (g.z-dot(normal,p))/speed;
        if (t<=0.0 || t>=reach) continue;
        vec3 hit = p+t*ray;
        vec2 uv = (hit.xy-chart_origin)/chart_size+0.5;
        float gate = smoothstep(0.0,0.061,min(t,reach-t));
        float mip = lod-0.18*log2(abs(speed));
        vec4 silica = textureLod(silt,uv*2.7+salt.zx,lod);
        vec2 shift = 0.0027*(silica.rg-0.5);
        float wire = textureLod(channels,uv+shift,mip)[i];
        float seam = textureLod(channels,uv,4.2)[i];
        float halo = textureLod(channels,uv,6.3)[i];
        float phase = sin(6.6*angle+0.78*float(i)+1.85*hit.y-0.8*hit.x+4.0*salt.y);
        float alignment = exp2(-3.73*phase*phase);
        float surge = (i==0 ? 0.72 : 0.116)+1.34*alignment;
        float attenuation = gate*exp2(-1.53*t)*(0.21+1.59*silica.g);
        // Scattered light from the hinge of a fine fork can change
        // colour without the whole channel going white in unison.
        float hue = 0.24+0.48*silica.r+0.17*phase;
        vec3 facet = spectrum(hue)*smoothstep(0.38,0.81,silica.b+0.14*silica.r);
        vein += facet*wire*attenuation;
        core += attenuation*wire*surge;
        fringe += attenuation*seam*surge;
        cloud += attenuation*halo;
    }
    vec3 white = mix(voltage,vec3(1.0),0.42);
    vec3 middle = p+ray*min(reach*0.49,0.44);
    vec2 polar = (middle.xy+vec2(-0.49,0.73)*middle.z);
    vec4 mist = textureLod(silt,polar*0.536+salt.xz,lod);
    vec4 smoke = textureLod(silt,polar*0.164+salt.wy,lod-0.71);
    float cover = smoothstep(0.003,0.105,cloud*(0.63+0.83*mist.r+smoke.g));
    float arc = min(1.0,2.63*fringe+cover);
    vec3 sky = vec3(0.005,0.008,0.028)+voltage*vec3(0.051,0.061,0.088)*mist.g*mist.g;
    vec3 body_light = mix(base+fire*(pattern==2 ? 0.64 : 0.83),sky,arc*0.956);
    float veil = smoothstep(0.43,1.16,fire.r+fire.g+fire.b)*smoothstep(0.34,0.77,mist.g);
    vec3 light = 2.73*white*core+voltage*(fringe*1.85+1.72*cloud)*(0.14+0.87*mist.r+0.61*mist.b);
    light += vein*0.91;
    return body_light+fire*(0.26*veil*arc)+light*(1.0-0.69*veil);
}

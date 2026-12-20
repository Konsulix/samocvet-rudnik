// Three fracture planes meet at the nucleation site. Texture channels
// carry thickness only. All positions, including pixel size, in host radii.
uniform sampler2D dendrite_map : filter_linear_mipmap, repeat_disable;
uniform vec4 dendrite_tint;
uniform vec2 dendrite_tile;
uniform vec4 dendrite_form; // width, height fraction, yaw, drift

vec2 dendrite_seam(vec3 p, vec3 d, float reach, vec3 u, vec3 v, vec2 scale,
                   vec3 channel, float pixel) {
    vec3 n = cross(u,v);
    float den = dot(d,n);
    float t = -dot(p,n)/(den+(den<0.0 ? -0.00001 : 0.00001));
    float mask = smoothstep(0.0,0.09,min(t,reach-t))*smoothstep(0.03,0.24,abs(den));
    if (mask<=0.0) return vec2(0.0);
    vec3 q = p+t*d;
    vec2 uv = vec2(0.5,0.94)+vec2(dot(q,u),-dot(q,v))/scale;
    float rim = max(abs(uv.x-0.5),abs(uv.y-0.5));
    if (rim>=0.49) return vec2(0.0);
    float lod = clamp(log2(465.0*pixel/(min(scale.x,scale.y)*max(0.31,abs(den)))),0.0,4.4);
    vec2 at = (uv+dendrite_tile)*0.5;
    float ore = dot(textureLod(dendrite_map,at,lod).rgb,channel);
    float haze = dot(textureLod(dendrite_map,at,min(5.0,lod+1.85)).rgb,channel);
    return vec2(ore,haze)*mask*(1.0-smoothstep(0.455,0.49,rim));
}

// across is a fixed axis in the crystal, perpendicular to its growth axis Y.
vec4 dendrite(vec3 p, vec3 d, float reach, vec3 across, float height, float pixel) {
    vec3 up = vec3(0,1,0);
    vec3 front = cross(across,up);
    vec3 side = normalize(across+front*dendrite_form.z);
    vec3 v = normalize(up+side*dendrite_form.w+front*0.095);
    vec3 n = normalize(cross(side,v));
    vec3 u = cross(v,n);
    vec2 span = vec2(dendrite_form.x,min(3.65,height*dendrite_form.y));
    p -= up*(height*0.53)-v*(span.y*0.42);
    vec2 main_rib = dendrite_seam(p,d,reach,u,v,span,vec3(1,0,0),pixel);
    vec2 left = dendrite_seam(p,d,reach,normalize(u-0.61*n),v,span,vec3(0,1,0),pixel);
    vec2 right = dendrite_seam(p,d,reach,normalize(u+0.78*n),v,span,vec3(0,0,1),pixel);
    vec2 mass = max(main_rib,max(left,right));
    float solid = smoothstep(0.014,0.54,mass.x+mass.y*0.27);
    float dust = min(1.0,2.1*mass.y);
    float facet = abs(dot(n,d));
    float shine = smoothstep(0.77,1.07,facet+0.57*(mass.x-mass.y)-0.16);
    vec3 tint = dendrite_tint.rgb;
    vec3 ore = tint*(0.085+0.19*dust+0.76*shine);
    ore += sqrt(tint)*dendrite_tint.w*shine*shine*(0.39+2.0*max(0.0,mass.x-mass.y));
    // Pale healed margins separate opaque manganese from dark rear faces.
    vec3 fringe = mix(vec3(0.43,0.51,0.56),tint,0.32);
    if (dendrite_tint.w>0.98) {
        // Tarnished silver shows dark edges even in very milky hosts.
        // Narrow flashes move along the actual rib as the stone turns.
        float den = dot(d,n);
        vec3 q = p-d*clamp(dot(p,n)/(den+(den<0.0 ? -0.0001 : 0.0001)),0.0,reach);
        float facet_light = 0.5+0.5*sin(15.0*dot(q,v)+21.0*dot(q,u)+7.0*facet);
        float glint = smoothstep(0.55,0.94,mass.x-mass.y*0.52+0.33*facet_light);
        ore = tint*(0.016+0.14*shine+glint*glint*(0.8+1.6*facet));
        fringe = vec3(0.016,0.021,0.031);
    }
    return vec4(mix(fringe,ore,solid),max(solid,0.65*dust));
}

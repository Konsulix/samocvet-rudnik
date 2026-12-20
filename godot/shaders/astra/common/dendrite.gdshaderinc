// Linear mineral density. A second, smaller colony can grow from the
// same origin on an intersecting plane. Distances are in host radii.
uniform sampler2D dendrite_map : filter_linear_mipmap, repeat_disable;
uniform vec3 dendrite_channel;
uniform vec4 dendrite_tint;
uniform vec4 dendrite_tile; // atlas column, variant row, handedness, secondary scale
uniform vec4 dendrite_form; // width, height fraction, yaw, drift
uniform float dendrite_slope;

// Return filtered density, scattered fringe and optical depth at the seam.
vec3 dendrite_seam(vec3 p, vec3 d, float reach, vec3 u, vec3 v, vec2 scale,
                   float row, float pixel) {
    vec3 n = cross(u,v);
    float den = dot(d,n);
    if (abs(den)<0.04) return vec3(0.0);
    float t = -dot(p,n)/den;
    if (t<=0.0 || t>=reach) return vec3(0.0);
    vec3 q = p+t*d;
    vec2 uv = vec2(0.5,0.895)+vec2(dot(q,u)*dendrite_tile.z,-dot(q,v))/scale;
    float rim = max(abs(uv.x-0.5),abs(uv.y-0.5));
    if (rim>=0.48) return vec3(0.0);
    float mask = smoothstep(0.0,0.055,min(t,reach-t))*smoothstep(0.04,0.25,abs(den));
    // Combine the projected pixel footprint with light scattered on
    // the way back to the entry face. Zooming cannot undo this blur.
    float depth = smoothstep(0.44,1.76,t);
    float footprint = 310.0*pixel/(min(scale.x,scale.y)*max(0.38,abs(den)));
    float blur = 0.58+8.8*depth*depth;
    float lod = clamp(0.5*log2(footprint*footprint+blur*blur),0.0,4.0);
    vec2 at = (uv+vec2(dendrite_tile.x,row))*0.5;
    float dendrite_ore = dot(textureLod(dendrite_map,at,lod).rgb,dendrite_channel);
    float halo = dot(textureLod(dendrite_map,at,min(4.5,lod+1.6)).rgb,dendrite_channel);
    return vec3(vec2(dendrite_ore,halo)*mask*(1.0-smoothstep(0.43,0.48,rim)),depth);
}

// across is a fixed axis in the crystal, perpendicular to its growth axis Y.
vec4 dendrite(vec3 p, vec3 d, float reach, vec3 across, float height, float pixel) {
    vec3 up = vec3(0,1,0);
    vec3 front = cross(across,up);
    vec3 side = normalize(across+front*dendrite_form.z);
    vec3 v = normalize(up+side*dendrite_form.w+front*dendrite_slope);
    vec3 n = normalize(cross(side,v));
    vec3 u = cross(v,n);
    vec2 span = vec2(dendrite_form.x,min(3.65,height*dendrite_form.y));
    p -= up*(height*0.53)-v*(span.y*0.39);
    vec3 mass = dendrite_seam(p,d,reach,u,v,span,dendrite_tile.y,pixel);
    if (dendrite_tile.w>0.0) {
        vec3 wing = normalize(u-0.84*n*dendrite_tile.z);
        vec3 other = dendrite_seam(p,d,reach,wing,v,span*dendrite_tile.w,1.0-dendrite_tile.y,pixel);
        if (other.x>mass.x) {
            mass=other;
            n=cross(wing,v);
        }
    }
    float solid = smoothstep(0.016,0.55,mass.x+mass.y*0.17);
    float dust = min(1.0,2.4*mass.y);
    float facet = abs(dot(n,d));
    float shine = smoothstep(0.72,1.1,facet+0.63*(mass.x-mass.y)-0.12);
    vec3 tint = dendrite_tint.rgb;
    vec3 dendrite_ore = tint*(0.047+0.16*dust+0.81*shine);
    dendrite_ore += sqrt(tint)*dendrite_tint.w*shine*shine*(0.26+1.64*max(0.0,mass.x-mass.y));
    vec3 fringe = mix(vec3(0.32,0.29,0.24),tint,0.32);
    if (dendrite_tint.w>0.98) {
        float glint = smoothstep(0.22,0.73,mass.x-mass.y*0.46+0.13*shine);
        dendrite_ore = tint*(0.012+0.12*shine+glint*glint*(0.74+1.44*facet));
        fringe = vec3(0.016,0.021,0.031);
    }
    return vec4(mix(fringe,dendrite_ore,solid),max(solid,0.55*dust)*(1.0-0.39*mass.z));
}

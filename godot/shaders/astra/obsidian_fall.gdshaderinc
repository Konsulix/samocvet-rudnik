// The nozzle, detaching bead and disturbance on the solid pool share a
// single clock. Each period closes at the engine's TIME rollover.
uniform int falls;
uniform vec4 vents[2];
uniform vec4 rhythm[2];

float cycle(int i) {
    return fract(TIME*rhythm[i].w+rhythm[i].z);
}

// Axial distances are positive down from the attachment. At pinch-off
// the two sections share both position and tangent, then separate.
// Shape = throat length, bead centre, vertical and horizontal radii.
// Joint = throat radius, attachment, pear taper, root radius.
void pitch_shape(int i,out vec4 shape,out vec4 joint) {
    float phase=cycle(i);
    float gap=vents[i].w;
    float size=rhythm[i].x;
    float draw=rhythm[i].y*gap;
    float fill=sqrt(smoothstep(0.0,0.61,phase));
    float snap=smoothstep(0.61,0.742,phase);
    float pinch=smoothstep(0.27,0.61,phase)*(1.0-snap);
    float neck=draw*(0.72+0.28*(fill-snap));
    float t=max(0.0,(phase-0.61)/0.355);
    float contact=smoothstep(0.937,1.0,phase);
    float stretch=(1.03+0.42*pinch+0.058*sin(24.0*t)*snap)*(1.0-0.62*contact);
    float radius=size*(0.03+0.97*fill)*(1.0-0.98*contact);
    float vertical=radius*stretch;
    float wide=radius*inversesqrt(stretch);
    float center=neck+vertical;
    if (phase>0.61) center=mix(draw+1.45*size,gap,0.10*t+0.90*t*t);
    float attached=smoothstep(0.0,0.075,phase)*(1.0-snap);
    float bridge=radius*(0.73-0.38*fill)*smoothstep(0.0,0.075,phase)*(1.0-smoothstep(0.43,0.61,phase));
    shape=vec4(neck,center,vertical,wide);
    joint=vec4(bridge,attached,0.17*(1.0-snap)+0.26*pinch,2.13*size);
}

// Radial displacement and its analytic slope. Only the concave upper
// surface carries the disturbance. Fade at the stiff broken rim.
vec2 rings(float radius,float age) {
    float lag=radius-0.89*age;
    float k=43.0*lag;
    float envelope=0.017*exp(-19.0*lag*lag-0.86*age)*
            smoothstep(0.0,0.069,age)*(1.0-smoothstep(0.78,1.0,age));
    float crest=sin(k);
    float hollow=0.054*exp(-78.0*radius*radius-9.0*age)*sin(31.0*age);
    return vec2(envelope*crest-hollow,
            envelope*(43.0*cos(k)-38.0*lag*crest)+156.0*radius*hollow);
}

vec3 disturb(vec2 xz) {
    vec3 surface=vec3(0.0);
    for (int i=0;i<2;i++) {
        if (i>=falls) break;
        vec2 delta=xz-vents[i].xz;
        float r=length(delta);
        vec2 wave=rings(r,fract(cycle(i)+0.063));
        surface+=vec3(wave.x,wave.y*delta/max(r,0.012))*min(1.0,9.0*rhythm[i].x);
    }
    return surface;
}

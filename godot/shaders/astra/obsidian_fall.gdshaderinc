// The nozzle, detaching bead and disturbance on the solid pool share a
// single clock. Each period closes at the engine's TIME rollover.
uniform int falls;
uniform vec4 vents[2];
uniform vec4 rhythm[2];

float cycle(int i) {
    return fract(TIME*rhythm[i].w+rhythm[i].z);
}

// A bulge swells in the throat, pinches off, falls in slow motion,
// rounds out under surface tension and is swallowed by the second flake.
void pitch_shape(int i,bool bead,out vec3 middle,out vec3 axes,out float pull) {
    float phase=cycle(i);
    vec4 vent=vents[i];
    float drop=vent.w;
    float size=rhythm[i].x;
    float draw=rhythm[i].y*drop;
    float growth=smoothstep(0.0,0.61,phase);
    float snap=smoothstep(0.61,0.76,phase);
    float pinch=smoothstep(0.33,0.61,phase)*(1.0-snap);
    middle=vent.xyz;
    if (bead) {
        float t=max(0.0,(phase-0.61)/0.355);
        float stretch=1.09+0.58*pinch+0.043*sin(23.0*t)*snap;
        float contact=smoothstep(0.93,1.0,phase);
        stretch*=1.0-0.53*contact;
        float radius=size*(0.092+0.908*sqrt(growth))*(1.0-0.98*contact);
        float wide=inversesqrt(stretch);
        axes=radius*vec3(wide,stretch,wide);
        float anchor=draw*(0.58+0.42*growth)+0.49*size*growth;
        middle.y-=mix(anchor,drop,0.17*t+0.83*t*t);
        pull=0.16*(1.0-snap)+0.28*pinch;
    } else {
        float reach=draw*(0.58+0.42*(growth-snap));
        axes=vec3(2.07*size,reach*0.5,1.76*size);
        middle.y-=0.5*reach;
        pull=0.74*pinch;
    }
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

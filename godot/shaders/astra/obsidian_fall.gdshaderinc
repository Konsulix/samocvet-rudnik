// The nozzle, detaching bead and disturbance on the solid pool share a
// single clock. Each period closes at the engine's TIME rollover.
uniform int falls;
uniform vec4 vents[2];
uniform vec4 rhythm[2];

float cycle(int i) {
    return fract(TIME*rhythm[i].w+rhythm[i].z);
}

// Solve the gravity curve for first contact, allowing for the radius
// of the relaxed drop. Short and long falls strike at different phases.
float since_impact(int i) {
    float r=rhythm[i].x;
    float flight=vents[i].w*(1.0-rhythm[i].y)-1.45*r;
    float fraction=1.0-r/max(flight,r);
    float hit=0.61+0.355*(sqrt(0.01+3.6*fraction)-0.1)/1.8;
    return fract(cycle(i)+1.0-hit);
}

vec3 metal_tint(float richness) {
    float silver=smoothstep(0.04,0.87,sin(cores[2].w*0.766));
    vec3 copper=mix(vec3(0.197,0.062,0.012),vec3(1.02,0.621,0.232),richness);
    vec3 lead=mix(vec3(0.049,0.076,0.118),vec3(0.57,0.717,0.846),richness);
    return mix(copper,lead,silver);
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
    float neck=draw*(0.81+0.19*(fill-snap));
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
    joint=vec4(bridge,attached,0.17*(1.0-snap)+0.26*pinch,1.52*size);
}

// Radial displacement and its analytic slope. Only the concave upper
// surface carries the disturbance. Fade at the stiff broken rim.
vec2 rings(float radius,float age) {
    float lag=radius-0.89*age;
    float k=39.0*lag;
    float envelope=0.014*exp(-14.0*lag*lag-0.83*age)*
            smoothstep(0.0,0.069,age)*(1.0-smoothstep(0.78,1.0,age));
    float crest=sin(k);
    float hollow=0.054*exp(-78.0*radius*radius-9.0*age)*sin(31.0*age);
    return vec2(envelope*crest-hollow,
            envelope*(39.0*cos(k)-28.0*lag*crest)+156.0*radius*hollow);
}

vec3 disturb(vec2 xz) {
    vec3 surface=vec3(0.0);
    for (int i=0;i<2;i++) {
        if (i>=falls) break;
        vec2 delta=xz-vents[i].xz;
        float r=length(delta);
        vec2 wave=rings(r,since_impact(i));
        surface+=vec3(wave.x,wave.y*delta/max(r,0.012))*min(1.0,9.0*rhythm[i].x);
    }
    return surface;
}

#ifdef OBSIDIAN_FALL
// Draw a lamina of bronze sheen into the throat. Its plies bow down to
// the measured outlet and open out under the impact on the lower flake.
vec3 pour(int id,vec3 p,vec3 d,float len,vec3 tau) {
    float t=min(0.4*len,1.16/tau.y);
    vec3 at=p+d*t;
    vec2 shift=cores[2].w*vec2(0.16,0.275);
    vec4 flaw=texture(melt,at.xy*0.59+at.z*vec2(0.17,0.33)+shift);
    vec3 color=vec3(0.0);
    for (int i=0;i<2;i++) {
        if (i>=falls) break;
        vec3 q=at-vents[i].xyz;
        float r=length(q.xz);
        float age=cycle(i);
        float weight=min(1.0,7.6*rhythm[i].x);
        float band;
        float u;
        float depth;
        float reach;
        if (id==2) {
            float arc=length(q.xz*vec2(1.0,0.43));
            depth=q.y+0.146-0.34*(1.0-exp(-4.37*arc))-0.11*q.z;
            depth+=0.164*(flaw.r-0.5)+0.024*(flaw.g-0.5);
            float width=0.072+0.15*arc;
            band=exp(-depth*depth/(width*width));
            u=arc*0.28+0.19*q.z;
            reach=exp(-1.75*r)*(0.91+0.31*cos(6.283*age-1.6*r));
        } else {
            float wave=since_impact(i);
            float lag=r-0.89*wave;
            depth=r+0.49*(q.y+vents[i].w)+0.053*(flaw.g-0.5);
            band=0.26+0.18*flaw.r;
            float shock=smoothstep(0.0,0.078,wave)*(1.0-smoothstep(0.65,1.0,wave));
            band+=0.47*shock*cos(39.0*lag+0.38);
            reach=0.57*exp(-3.52*r)+exp(-18.0*lag*lag)*shock;
            u=0.32*q.x+0.27*q.z;
        }
        vec4 seam=texture(melt,vec2(u,depth*2.35)+shift);
        float glow=0.48+0.16*cos(64.0*depth+5.0*flaw.r+2.7*seam.r);
        float silk=smoothstep(0.26,0.83,0.43*seam.g+0.39*seam.r+0.18*seam.b+0.34*(glow-0.5));
        vec3 bronze=metal_tint(silk);
        float sheen=0.57+0.43*sin(5.3*depth+1.6*d.x+flaw.r*2.2);
        color+=bronze*max(0.0,band)*reach*weight*sheen*silk*(0.68+glow);
    }
    return color*exp(-t*tau*0.62)*(1.0-exp(-len*tau.y*0.77));
}
#endif

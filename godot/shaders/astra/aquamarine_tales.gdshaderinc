// Copper Mountain. All three deposits are confined to the first ray
// segment, including when a fracture or the rock brings its end forward.
vec3 wire_point(float t, float strand, float h, vec3 u, vec3 n, float time) {
    float turn = t*(7.54+2.2*phase)+strand*2.59+4.0*phase;
    turn += 0.19*sin(t*9.0+time*0.68);
    float radius = 0.34+0.094*sin(t*12.7+strand*2.4+phase);
    float x = radius*cos(turn)+0.13*sin(5.3*t-0.8);
    float z = 0.91*radius*sin(turn)+0.06*cos(12.1*t);
    return u*x+n*z+vec3(0,h*(0.133+0.764*t),0);
}

// A liquid copper filament folds back alongside itself. The thicker
// menisci travel in opposite directions, through the crossings in depth.
vec4 copper_current(vec3 p, vec3 d, float reach, float h, vec3 u, float pixel, vec3 absorption, float time) {
    vec3 n = cross(u,vec3(0,1,0));
    vec4 result = vec4(0.0);
    float nearest = reach;
    for (int j=0; j<2; ++j) {
        float strand = float(j);
        vec3 prior = wire_point(-0.1,strand,h,u,n,time);
        vec3 start = wire_point(0.0,strand,h,u,n,time);
        vec3 finish = wire_point(0.1,strand,h,u,n,time);
        float flow = fract(time*0.137+phase+0.37*strand);
        if (j==1) flow=1.0-flow;
        for (int i=0; i<10; ++i) {
            // Project the cubic spline onto the plane perpendicular to
            // the optical ray. Start with its chord, then make a single
            // tangent correction in the neighbourhood of the filament.
            vec3 next = wire_point(float(i+2)*0.1,strand,h,u,n,time);
            vec3 chord = finish-start;
            vec3 begin = start-p;
            vec3 ta = 0.5*(finish-prior);
            vec3 tb = 0.5*(next-start);
            prior=start;
            start=finish;
            finish=next;
            vec3 perp = chord-d*dot(chord,d);
            float f = clamp(-dot(begin,perp)/max(0.00001,dot(perp,perp)),0.0,1.0);
            vec3 near = begin+chord*f;
            if (length(near-d*dot(d,near))>0.34) continue;
            vec3 b = 3.0*chord-2.0*ta-tb;
            vec3 c = ta+tb-2.0*chord;
            vec3 local = begin+f*(ta+f*(b+f*c));
            vec3 axis = ta+f*(2.0*b+3.0*f*c);
            axis -= d*dot(d,axis);
            f -= dot(local,axis)/max(0.00001,dot(axis,axis));
            // Only the interval containing the closest point contributes.
            // Capping every interval would add a false collar at each join.
            if (f<0.0 || f>1.0) continue;
            local = begin+f*(ta+f*(b+f*c));
            float t = dot(local,d);
            if (t<=0.002 || t>=nearest+0.035 || t>reach) continue;
            float height = (float(i)+f)*0.1;
            float head = 1.0-smoothstep(0.0,0.038,abs(height-flow));
            float bob = 1.0-smoothstep(0.0,0.021,abs(height-flow+0.069));
            float ribbon = 0.53+0.47*sin(height*27.3+2.36*strand+phase*6.28);
            float width = (0.019+0.039*ribbon+0.075*head+0.033*bob)*(1.0-0.28*strand);
            width *= smoothstep(0.0,0.097,min(height,1.0-height));
            vec3 delta = d*t-local;
            float dist = length(delta);
            if (dist>width+pixel) continue;
            float mask = 1.0-smoothstep(max(0.0,width-pixel*0.53),width+pixel*0.56,dist);
            mask *= min(1.0,2.1*width/pixel);
            vec3 surface = normalize(delta-d*sqrt(max(0.000001,width*width-dist*dist)));
            vec3 reflection = frame*reflect(d,surface);
            float polish = 0.5+0.5*reflection.y;
            float band = smoothstep(0.23,0.85,reflection.y-0.44*reflection.x+0.26*ribbon);
            // The thread may be only a pixel wide. Integrate a broader
            // strip reflection there so it does not sparkle on every turn.
            float blur = clamp(0.091+0.38*pixel/max(0.001,width),0.11,0.59);
            float flash = panel(reflection,vec3(-0.74,0.47,0.48),vec3(0.544,0,0.839),vec2(0.093,0.39),blur);
            float rim = panel(reflection,vec3(0.93,0.27,0.25),vec3(0.26,0,-0.966),vec2(0.087,0.57),blur);
            vec3 copper = mix(vec3(0.21,0.038,0.012),vec3(2.56,0.67,0.176),band);
            copper += vec3(1.0,0.71,0.41)*(0.26*polish+head*(0.21+0.79*polish));
            copper += vec3(1.0,0.82,0.66)*(2.38*flash+1.79*rim)/(1.0+2.7*blur);
            copper *= exp2(-absorption*t*vec3(0.33,0.53,0.65));
            if (mask>0.15) nearest=min(nearest,t);
            result = mix(result,vec4(copper,1.0),mask);
        }
    }
    return vec4(result.rgb/max(result.a,0.0001),result.a);
}

// Three separate crests suspended across the gem. Gravity fixes the
// horizon while a hand rotates the host, the fractures and the ray.
vec4 inland_tide(vec3 p, vec3 d, float reach, float h, vec3 u, float lod, vec3 absorption, float time) {
    vec3 up = gravity;
    vec3 n = normalize(cross(u,up)+vec3(0.0001,0,0));
    u = normalize(cross(up,n));
    vec3 q = p-vec3(0,0.538*h,0);
    float den = dot(d,n);
    if (abs(den)<0.042) return vec4(0.0);
    vec4 all = vec4(0.0);
    for (int i=0; i<3; ++i) {
        float f = float(i)-1.0;
        float z = -0.37*f*sign(den);
        float t = (z-dot(q,n))/den;
        if (t<=0.0 || t>=reach) continue;
        vec3 hit = q+t*d;
        vec2 st = vec2(dot(hit,u),dot(hit,up));
        float a = st.x*3.2+phase*6.28+0.91*f+time*0.81;
        float swell = 0.174*sin(a)+0.083*sin(2.31*a+time*0.21)-min(0.431,0.078*h)*f;
        vec3 noise = textureLod(veils,st*vec2(0.71,1.33)+vec2(time*0.033+f,phase),lod).rgb;
        float y = st.y-swell+(noise.r-0.5)*0.14;
        float lip = 1.0-smoothstep(0.003,0.053,abs(y));
        float trough = 1.0-smoothstep(0.021,0.097,abs(y+0.067));
        float heel = smoothstep(-0.61,-0.067,y);
        float droplets = smoothstep(0.58,0.78,noise.g+0.19*noise.b);
        float foam = droplets*(1.0-smoothstep(0.013,0.22,abs(y)));
        float lean = 0.5+0.5*sin(a+1.57);
        float beam = sin(a*3.1+y*5.2+noise.g*1.6)+0.43*sin(st.x*14.0-time*0.75);
        float glimmer = 1.0-smoothstep(0.047,0.43,abs(beam));
        vec3 water = mix(vec3(0.009,0.093,0.212),vec3(0.037,0.85,0.68),lean*heel);
        water += vec3(0.067,0.34,0.31)*glimmer*heel;
        water *= 1.0-0.67*trough;
        water += ICE*(0.76+0.82*noise.r)*(lip*(0.48+0.71*lean)+1.25*foam);
        float mask = max(0.84*heel*(1.0-smoothstep(-0.013,0.037,y)),max(lip,foam));
        mask *= smoothstep(0.0,0.093,min(t,reach-t))*smoothstep(0.06,0.28,abs(den));
        water *= exp2(-absorption*t*0.38);
        all = mix(all,vec4(water,1.0),mask);
    }
    return vec4(all.rgb/max(all.a,0.0001),all.a);
}

// Uneven lamellae of malachite and copper, suspended on two creased
// sheets. A wave of specular alignment climbs from one scale to the next.
vec4 mantle(vec3 p, vec3 d, vec3 view, float reach, float h, vec3 u, float lod, vec3 absorption, float time) {
    vec3 n = cross(u,vec3(0,1,0));
    vec3 q = p-vec3(0,h*0.56,0);
    vec4 result = vec4(0.0);
    for (int i=0; i<2; ++i) {
        float side = float(i)*2.0-1.0;
        vec3 facet = normalize(n+side*0.47*u+vec3(0,0.081,0));
        float den = dot(d,facet);
        if (abs(den)<0.06) continue;
        float t = (0.24-dot(q,facet))/den;
        if (t<=0.0 || t>=reach) continue;
        vec3 hit = q+d*t;
        float x = dot(hit,u);
        if (x*side<0.0) continue;
        float y = hit.y;
        vec3 dust = textureLod(veils,vec2(x,y)*1.25+phase,lod).rgb;
        float breadth = 0.516+0.134*cos(3.2*y+phase)+0.169*y+0.26*(dust.r-0.5);
        float margin = abs(x+0.12*sin(y*2.81+phase))-breadth;
        float mask = 1.0-smoothstep(-0.11,0.02,margin);
        mask *= 1.0-smoothstep(0.21,0.341,abs(y/h)+0.093*abs(x)+0.044*(dust.g-0.5));
        if (mask<0.005) continue;
        vec2 plate = vec2(x*(2.22+0.73*phase),(y+0.19*x*x-0.15*abs(x)+0.044*sin(7.5*x+phase*6.28))*3.48);
        plate += (dust.rg-0.5)*0.22;
        float row = floor(plate.y);
        float a = fract(plate.x+0.5*row)-0.5;
        float arc = sqrt(max(0.0,0.32-a*a));
        float b = fract(plate.y+arc);
        float lip = 1.0-smoothstep(0.025,0.134,min(b,1.0-b));
        float band = 0.5+0.5*cos(18.5*b+0.61*row+3.45*dust.r+phase);
        float sweep = 0.5+0.5*cos(3.43*y-1.18*time+4.1*dot(view,u)+1.3*a);
        float turn = 0.52+0.48*side*dot(view,u);
        vec3 green = mix(vec3(0.009,0.061,0.044),vec3(0.047,0.48,0.23),band*(0.47+0.48*dust.g));
        vec3 gild = mix(vec3(0.037,0.39,0.18),vec3(1.84,0.95,0.26),smoothstep(0.29,0.93,sweep+0.36*(dust.r-0.5)));
        vec3 material = mix(green*(0.41+0.76*turn),gild,lip);
        material += vec3(0.41,0.93,0.66)*pow(sweep,7.0)*(0.18+0.19*band+0.37*lip);
        mask *= smoothstep(0.0,0.084,min(t,reach-t));
        result = vec4(material*exp2(-absorption*t*0.29),0.94*mask);
    }
    return result;
}

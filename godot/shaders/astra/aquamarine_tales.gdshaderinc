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

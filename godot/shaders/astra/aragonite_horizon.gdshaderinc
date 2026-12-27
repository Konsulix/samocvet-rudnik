// A little horizon in the first triple. The sun is a finite ball in
// crystal space. Its image in the rippled lamina exists only for rays
// that meet that lamina before leaving the crystal.
uniform bool horizon;

float sun_path(vec3 p, vec3 ray, float reach, vec3 centre, float radius) {
    vec3 q = centre-p;
    float t = dot(q,ray);
    float d2 = dot(q,q)-t*t;
    float s = sqrt(max(0.0,radius*radius-d2));
    return max(0.0,min(reach,t+s)-max(0.0,t-s));
}

vec3 sunrise(vec3 body, vec3 p, vec3 ray, float reach, float h, float lod,
        float seconds, vec3 zenith, vec3 forward, vec3 grains) {
    float time = seconds*0.77+phase*6.283;
    vec3 across = normalize(cross(zenith,forward));
    vec3 ahead = cross(across,zenith);
    vec3 origin = vec3(0,h*0.61,0);
    float level = 0.298+0.294*sin(time);
    float drift = 0.335*sin(0.73*time+phase);
    vec3 centre = origin+zenith*level+across*drift-ahead*0.129;
    vec3 local = p-origin;
    vec3 end_p = local+ray*reach;
    float speed = dot(zenith,ray);
    float first = dot(local,zenith);
    float depth = clamp(dot(centre-p,ray),0.0,reach);
    vec3 near_v = p+depth*ray-centre;
    float distance_v = length(near_v);
    float height = first+speed*depth;
    float vertical = height/(h*0.36);
    float cloudiness = 0.57+0.31*grains.g+0.13*grains.r;
    float veil = (1.0-smoothstep(0.37,1.0,abs(vertical)))*
            smoothstep(0.064,0.68,reach)*cloudiness;

    vec3 mid = mix(local,end_p,0.52);
    vec2 weather = vec2(dot(across,mid)*0.41+0.29*dot(mid,ahead),height*1.35);
    vec3 rain = textureLod(cloud,weather+vec2(phase+seconds*0.041,phase),lod).rgb;
    float band = abs(height-0.084*(rain.r-0.5));
    float haze = exp2(-4.89*band)*(0.55+0.97*rain.g);
    vec3 orange = vec3(1.0,0.221,0.046);
    vec3 gold = vec3(1.0,0.555,0.169);
    vec3 twilight = mix(vec3(0.034,0.019,0.102),vec3(0.026,0.092,0.206),
                        smoothstep(-0.49,0.74,vertical));
    float day = smoothstep(0.02,0.56,level);
    vec3 sky = twilight*(0.32+0.77*rain.r+day*0.54)+mix(orange,gold,day*0.46)*0.51*haze;
    sky += (gold+orange)*0.17*exp2(-2.77*distance_v)*cloudiness;
    vec3 result = mix(body,sky,veil*0.93);

    float water = -first/((speed<0.0 ? -1.0 : 1.0)*max(0.0001,abs(speed)));
    bool lake = water>0.0 && water<reach;
    vec3 surface = local+ray*water;
    float radius = 0.224;
    if (lake) {
        vec2 uv = vec2(dot(surface,across),dot(surface,ahead));
        vec3 ripple = textureLod(cloud,uv*vec2(0.49,1.23)+vec2(phase,0.156*seconds),lod).rgb;
        vec3 n = normalize(zenith+across*(ripple.r-0.5)*0.31+ahead*(ripple.g-0.5)*0.61);
        vec3 bounce = reflect(ray,n);
        float sun = sun_path(surface+origin,bounce,1.57,centre,radius);
        float width = abs(uv.x-drift+0.27*(ripple.b-0.5));
        float glitter = exp2(-9.01*width)*(0.34+1.62*ripple.g);
        float shore = 1.0-smoothstep(0.54,0.91,length(uv));
        float foil = smoothstep(0.0,0.13,sun)*0.84;
        vec3 wet = twilight*(0.74+ripple.b)+orange*0.096+gold*(glitter*0.67+foil*1.12);
        result = mix(result,wet,shore*exp2(-0.21*water));
    }
    float till = lake && first>0.0 ? water : reach;
    float arc = sun_path(p,ray,till,centre,radius);
    float thin = smoothstep(0.0,0.19,arc);
    vec3 sun = mix(orange,vec3(1.56,1.08,0.54),smoothstep(-0.20,0.17,height-level));
    float shaft = exp2(-5.71*max(0.0,distance_v-radius))*smoothstep(0.0,0.52,reach);
    result += gold*0.29*shaft*(0.66+0.54*rain.r);
    vec3 trans = exp2(-(vec3(0.077,0.28,0.41)+0.21*dye)*depth);
    result = mix(result,sun*1.56*trans,thin*(0.81+0.16*rain.b));
    // Two separate banks in front of the sun. Clip them to the host
    // and the nearer lake surface. A side view separates their profiles.
    float slope = dot(ahead,ray);
    if (abs(slope)>0.08) {
        for (int i=0;i<2;i++) {
            float t = (0.12+0.27*float(i)-dot(local,ahead))/slope;
            if (t<=0.0 || t>=till) continue;
            vec3 q = local+t*ray;
            float x = dot(q,across);
            float y = dot(q,zenith);
            vec2 field = textureLod(cloud,vec2(phase+x*0.32,0.31+float(i)*0.44),lod+0.25).rg;
            float hill = 0.18*abs(x+0.14-0.41*float(i))+0.12*field.r+0.064*field.g;
            float ridge = hill*(i==0 ? 1.22 : 0.54);
            float edge = smoothstep(0.0,0.024,y)*(1.0-smoothstep(ridge-0.014,ridge+0.012,y));
            float clip = smoothstep(0.0,0.18,min(t,till-t))*(1.0-smoothstep(0.56,0.83,abs(x)));
            vec3 land = mix(twilight,orange,0.24*(1.0-day)+0.09)*trans*(i==0 ? 1.09 : 0.46);
            result = mix(result,land,0.91*edge*clip);
        }
    }
    return result;
}

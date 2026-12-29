// Ordered silica seen at different rocking angles. No clock. The same
// orientation brings back the same play of colour.
uniform float cut_hand = 1.0;
uniform float ribbon_frequency = 1.0;
uniform vec3 roll_axis = vec3(1,0,0);

vec3 spectrum(float w) {
    // Violet tail, a blue/green window, narrow gold and a deep red wing.
    float blue = (1.0-smoothstep(0.239,0.382,w))*smoothstep(-0.14,0.12,w);
    float green = smoothstep(0.094,0.35,w)*(1.0-smoothstep(0.56,0.8,w));
    float red = smoothstep(0.43,0.62,w)*(1.0-0.62*smoothstep(0.86,1.15,w));
    red += 0.23*(1.0-smoothstep(-0.095,0.115,w));
    vec3 power = vec3(red*1.44,green,blue*1.17);
    return power+power.gbr*vec3(0.014,0.053,0.027)+power.brg*vec3(0.036,0.029,0.065);
}

// Discrete domains have different preferred angles. Within a group,
// local pitch and shear only change a little. Large areas rock in unison
// and break into smaller and smaller flashes along their margins.
vec3 domain(vec2 uv, float rock, float tilt, float cloud, float roll, float lod) {
    vec4 m = textureLod(mosaic,uv,lod);
    float shear = m.b-0.5;
    float angle = 0.97*(m.g-0.5)+rock+shear*tilt;
    if (pattern==1) angle+=0.064*roll;
    float resonance = exp2(-17.0*angle*angle);
    float fringe = exp2(-76.0*angle*angle);
    float strength = smoothstep(0.23,0.85,m.a);
    float pitch = 0.195+0.39*salt.w+0.41*(m.r-0.5)+0.32*cloud;
    if (pattern==1) pitch=0.082+0.73*m.r+0.15*cloud;
    pitch += 0.11*roll-0.14*abs(angle);
    float accent = smoothstep(0.64,0.79,m.b);
    pitch = mix(pitch,0.94-pitch+0.10*m.r,accent);
    if (body==2) {
        // The brown-gold stones favour copper-red and cool, green-blue
        // counterflashes. Fewer yellow plates disappear into the body.
        pitch=mix(0.105+0.5*pitch,0.493+0.44*pitch,smoothstep(0.39,0.59,pitch));
    }
    if (body==1) pitch=mix(0.036+pitch*0.79,pitch,accent);
    if (breaker && body!=2) pitch=mix(0.113+0.31*pitch,pitch,0.17+0.82*accent);
    float gate = mix(0.065,1.25,strength);
    vec3 wave = spectrum(pitch);
    return wave*gate*(0.009+0.71*resonance+0.97*fringe*strength);
}

vec3 overlap(vec3 a, vec3 b) {
    float sa = max(a.r,max(a.g,a.b));
    float sb = max(b.r,max(b.g,b.b));
    return mix(a+0.18*b,b+0.18*a,smoothstep(-0.11,0.11,sb-sa));
}

vec2 intercept(vec3 p) {
    // Different growth fronts intersect the sight line below the polish.
    vec2 uv = p.xy*vec2(cut_hand,1.0)+p.z*cut_hand*vec2(0.24,-0.43);
    return mat2(vec2(1.0,slope),vec2(-slope,1.0))*uv*inversesqrt(1.0+slope*slope);
}

vec3 diffraction(vec3 p, vec3 d, vec3 v, float path, float pixel, vec4 mist) {
    // Water opal shows a second, deeper front instead of compressing
    // all colour domains into the first 0.69 model units.
    vec3 travel = d*min(path,body==3 ? 1.27 : 0.69);
    vec2 sheet = intercept(p+travel*0.25);
    vec2 deep = intercept(p+travel*(body==3 ? 0.84 : 0.58));
    vec2 flecks = intercept(p+travel*0.092);
    float shear = mist.g-0.5;
    float cloud = mist.r-0.5;
    float shift = dot(roll_axis,0.43*d-0.94*v)+0.16*v.y;
    float tilt = (v.y-d.y)*0.45+0.18;
    float roll = 1.25*shift+0.54*shear+0.82*sheet.x-0.41*sheet.y;
    float rock = 0.66*sin(roll*2.37+salt.z*2.4-1.23);
    float scale = grain*0.192;
    float lod = log2(max(1.0,pixel*1024.0*scale));
    if (pattern==1) {
        scale *= 0.85;
        lod -= 0.28;
        rock *= 0.68;
    } else if (pattern==2) {
        sheet.y = sheet.y*2.71+0.25*shear+0.28*sheet.x*sheet.x;
        deep.y = deep.y*2.5+0.13*shear+0.18*deep.x*deep.x;
        sheet.x *= 0.35;
        deep.x *= 0.47;
        rock = 0.49*rock+0.47*sin(5.7*ribbon_frequency*sheet.y+3.1*shift);
    }
    vec3 primary = domain(sheet*scale+salt.xy,rock,tilt,cloud,roll,lod-0.46);
    vec3 under = domain(deep.yx*scale*1.87+salt.zw,-rock*0.91+0.21,tilt,-0.27-cloud,-roll,lod+0.59);
    vec3 dust = domain(flecks*scale*4.9+salt.yw,rock-0.13,1.3*tilt,shear,roll,lod+1.79);
    if (breaker && pattern==0) {
        // A second front in the trough curves with the returning water.
        under+=domain(deep*vec2(0.32,0.59)-salt.wx,0.43*rock+0.23*tilt,tilt,cloud,roll,lod+0.78);
    }
    float f = smoothstep(0.12,0.82,mist.b+0.21*cloud);
    vec3 fire = primary*(0.32+0.82*f);
    fire = overlap(fire,under*vec3(0.64,0.82,1.0)*(0.35-0.23*f));
    fire = overlap(fire,dust*(0.021+0.61*smoothstep(0.48,0.87,mist.b)));
    if (body==3) {
        // Leave genuine windows to the back wall between the strongest
        // domains. The surviving plates retain saturated spectral peaks.
        float clear = smoothstep(0.27,0.73,mist.r+0.18*mist.g);
        fire*=0.12+0.76*clear;
    }
    return fire;
}

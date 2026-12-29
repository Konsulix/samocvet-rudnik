shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/astra/celestine_tablet.gdshaderinc"

uniform float phase;

// The brass-coloured compressions and their pearly return paths only
// leave a trace where they cross a band of soft material. Evaluating
// both ends of a chord lets us see under the lip of each pressure front.
void echo_skin(inout vec4 film, inout float mass, vec3 a, vec3 b, vec3 d, mat3 basis,
        vec3 axis, vec3 focus, float radius, float at, float dist, float lod, float age, float width, bool returning) {
    if (at<=0.0 || at>=dist) return;
    vec3 q = a+at*b;
    vec3 pole = (q-focus)/radius;
    float reach = dot(pole,axis);
    float extent = max(max(abs(q.x),abs(q.y+0.37*q.x)/2.21),abs(q.z)/1.48);
    float cut = pole.z+dot(pole.xy,returning ? vec2(0.44,0.21) : vec2(-0.39,0.31));
    if (reach<0.03 || extent>0.94 || abs(cut)>0.88) return;
    float tangent = dot(pole.xy,axis.yx*vec2(1,-1));
    vec4 salt = textureLod(cloud,vec2(tangent*0.57+phase,cut*0.24+age),lod+0.71);
    float band = abs(cut+0.23*(salt.r-0.5)-0.071*age);
    float rim = 1.0-smoothstep(0.23,0.39,band+0.22*(salt.a-0.5));
    float size = smoothstep(0.18,0.67,reach+0.41*(salt.a-0.39));
    size *= (1.0-smoothstep(0.66,0.94,extent))*smoothstep(0.0,0.071,min(at,dist-at));
    if (size<0.001) return;
    vec4 pits = textureLod(terraces,vec2(tangent*0.76,band*0.94)-0.67*age,lod+0.81);
    vec3 n = normalize(transpose(basis)*pole+0.23*(pits.rgb-0.5));
    vec3 glint = frame*reflect(d,n);
    float grazing = abs(dot(n,d));
    float lit = smoothstep(-0.81,0.72,glint.y-0.27*glint.x);
    float tooth = smoothstep(0.19,0.65,salt.r+0.32*salt.b);
    float crest = 1.0-smoothstep(0.046,0.31,grazing);
    float ridge = 1.0-smoothstep(0.0,0.055,abs(band-0.27+0.13*(pits.b-0.5)));
    float zone = rim*(0.41+0.65*tooth)+0.31*ridge;
    float opacity = (0.13+0.91*zone)*(zone*0.76+0.22*salt.b+0.23*ridge+0.27*crest);
    opacity *= width*size/(0.31+grazing);
    float thickness = 1.68+0.78*age+0.25*pits.b+0.21*salt.r-0.93*grazing;
    vec3 pearl = 0.51+0.49*cos(vec3(5.1,6.02,6.92)*thickness);
    vec3 honey = mix(vec3(0.11,0.032,0.007),vec3(2.78,1.01,0.19),lit*lit);
    if (returning) honey = mix(vec3(0.032,0.096,0.21),vec3(0.81,1.26,1.48),lit);
    vec3 colour = honey*(0.16+0.54*salt.r+crest*0.51)+pearl*(0.058+0.24*lit);
    float west = smoothstep(0.77,0.97,dot(glint,vec3(-0.74,0.47,0.48)));
    float east = smoothstep(0.82,0.98,dot(glint,vec3(0.93,0.27,0.25)));
    colour += vec3(1.0,0.91,0.78)*((west+east)*(1.57+salt.b+ridge)+0.28*ridge);
    colour += (returning ? PEARL : vec3(1.0,0.57,0.19))*crest*(0.24+0.73*tooth);
    vec3 pulse = returning ? vec3(0.14,0.92,1.72) : vec3(1.86,0.59,0.063);
    colour = (colour*0.57+pulse*(0.47+tooth*0.61+1.36*ridge))*exp2(-colour_loss*at*0.47);
    float weight = opacity*exp2(-3.3*at);
    film += vec4(colour,1.0)*weight;
    mass += opacity;
}

vec3 inclusion(vec3 p, vec3 d, float dist, float px, float lod, float id, vec3 core) {
    if (id>0.5) return core;
    float hand = phase<0.5 ? -1.0 : 1.0;
    // Compress the pulse along the roof and shear it to the easy cut.
    mat3 basis = mat3(vec3(hand,-0.37*hand,0),vec3(0,2.21/cell.w,0),vec3(0,0,1.48/habit.y));
    vec3 a = basis*p;
    vec3 b = basis*d;
    float speed = dot(b,b);
    // A single packet leaves the foot, strikes the roof and travels back
    // through the same crystal. The smaller fronts lag the leading one.
    vec3 axis = normalize(vec3(0.13+0.12*phase,1.0,0.07-0.16*crystal_grain.r));
    float cycle = fract(clock_at(TIME)/6.0+phase*0.52);
    core *= exp2(-vec3(0.77,0.51,0.23)*dist);
    vec4 film = vec4(0.0);
    float mass = 0.0;
    for (int j=0;j<3;j++) {
        float age = fract(cycle-0.051*float(j));
        bool returning = age>0.5;
        float progress = 1.0-abs(2.0*age-1.0);
        float y = mix(-1.37,1.67,progress);
        vec3 pole = returning ? -axis : axis;
        float radius = 1.22+progress*0.59;
        vec3 focus = y*axis-radius*pole;
        float centre = dot(focus-a,b)/speed;
        vec3 closest = a+centre*b-focus;
        float gap = radius-length(closest);
        float aa = clamp(0.39*px,0.0014,0.042);
        if (gap<=-aa) continue;
        float span = sqrt(max(0.0,gap*(2.0*radius-gap))/speed);
        float strength = j==0 ? 2.71 : (j==1 ? 1.07 : 0.45);
        float width = smoothstep(-aa,aa,gap)*strength*smoothstep(0.0,0.11,progress);
        echo_skin(film,mass,a,b,d,basis,pole,focus,radius,centre-span,dist,lod,progress,width,returning);
        echo_skin(film,mass,a,b,d,basis,pole,focus,radius,centre+span,dist,lod,progress,width,returning);
    }
    return mix(core,film.rgb/max(film.a,0.0001),1.0-exp2(-mass));
}

#include "res://shaders/astra/celestine_light.gdshaderinc"

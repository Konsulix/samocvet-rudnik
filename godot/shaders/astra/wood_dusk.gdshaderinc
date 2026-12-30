// Hidden horizon. The transverse agate, silica strata and manganese dendrites
// all run into the log along the fibres. Both end faces expose them.
uniform vec4 dusk; // sun centre, radius, height of the cut
uniform sampler2D oxide : hint_default_black, filter_linear_mipmap, repeat_disable;

vec3 landscape(vec3 wood, vec2 p, float z, float age, vec2 curl,
        vec4 cloud, vec4 grit, float timber, vec3 ray, float rough) {
    vec2 q = p-0.53*pith+vec2(0.054,-0.032)*(z-dusk.w);
    q.y *= 1.09;
    q += curl*0.043+0.007*(grit.rg-0.5);
    float fog = cloud.g-0.55;
    float sand = grit.g-0.55;
    float mist = cloud.r-0.46;
    float gritstone = 0.31*timber+0.38*sand+0.32*fog;
    // The displaced pith accretes a round pale agate with an iron rim.
    // Four different deposition depths as seen through silica. The sun
    // is the deepest inclusion. A ridge can pass across it, then parallax
    // separates both generations of dendrites from the mountains.
    vec2 direction = ray.xy/max(0.67,abs(ray.z));
    vec2 sun_site = q+direction*0.289;
    vec2 crest = q+direction*0.177;
    vec2 forest = q+direction*0.094;
    vec2 bank = q+direction*0.039;
    vec2 offset = sun_site-dusk.xy;
    float distance_sun = length(offset)+0.017*fog;
    float sun = 1.0-smoothstep(dusk.z-0.005,dusk.z+0.006,distance_sun);
    float shell = sin(distance_sun*119.0+0.51*sand);
    float horizon = smoothstep(-0.03,0.69,sun_site.y+0.12*mist+0.07*fog);
    vec3 top = mix(vec3(0.31,0.052,0.039),heart,0.65);
    vec3 sky = mix(vec3(0.96,0.43,0.071),top,horizon);
    sky *= 1.0+0.42*gritstone+0.12*shell;
    float halo = 1.0-smoothstep(0.102,0.43,distance_sun);
    sky = mix(sky,vec3(1.0,0.48,0.095),halo*0.38);
    vec3 day = mix(vec3(0.98,0.49,0.105),ivory,0.46+0.43*shell)*(0.94+0.43*gritstone);
    float iris = smoothstep(dusk.z-0.026,dusk.z,distance_sun);
    day = mix(day,vec3(0.58,0.19,0.036),0.52*iris);
    sky = mix(sky,day,sun);

    // Independent deposition fronts. The fine branches are concentrations
    // of dark oxide that follow each seam as it rises towards the edges.
    vec4 range_a = texture(mineral,vec2(crest.x*0.78+drift.x,drift.y));
    vec4 range_b = texture(mineral,vec2(forest.x*0.50-drift.y,drift.x+0.21));
    float high = 0.038+0.16*abs(crest.x)+0.38*(range_a.r-0.46)+0.018*sand;
    float saddle = -0.073+0.145*abs(forest.x)+0.19*(range_b.r-0.47);
    float low = -0.183+0.084*abs(bank.x)+0.097*(range_a.g-0.52)+0.057*mist;
    vec2 back = vec2(forest.x/1.82+0.5,(forest.y-saddle)*1.47);
    vec2 fore = vec2(bank.x/1.82+0.5,(bank.y-low)*1.47);
    float far_plumes = texture(oxide,back).g;
    float plumes = texture(oxide,fore).r;
    float iron = 1.0-smoothstep(-0.014,0.006,crest.y-high);
    float pass = 1.0-smoothstep(-0.007,0.009,forest.y-saddle);
    float shore = 1.0-smoothstep(-0.009,0.008,bank.y-low);
    vec3 mountain = mix(vec3(0.185,0.044,0.056),vec3(0.59,0.16,0.049),halo);
    mountain *= 1.0+0.78*gritstone;
    sky = mix(sky,mountain,iron);
    vec3 haze = mix(vec3(0.054,0.018,0.047),vec3(0.28,0.059,0.044),0.38+fog+0.39*halo);
    sky = mix(sky,haze,max(pass,smoothstep(0.07,0.61,far_plumes)));
    vec3 manganese = mix(vec3(0.007,0.006,0.017),ink,0.48+0.46*mist);
    sky = mix(sky,manganese,max(shore,smoothstep(0.03,0.47,plumes)));

    // Iron-rich parallel laminae in the lower half run under the sun.
    vec2 bed = vec2(0.31*forest.x,2.53*forest.y)+drift;
    vec4 ripple = texture(mineral,bed);
    float line = bank.y+0.010*sand+0.019*mist;
    float lake = 1.0-smoothstep(-0.246,-0.219,line+0.045*abs(q.x));
    float glint = 1.0-smoothstep(0.018,0.27,abs(forest.x-dusk.x)+0.29*(ripple.r-0.46));
    float ebb = 0.49+0.21*sin(line*121.0)+0.89*(ripple.g-0.55)+0.24*gritstone;
    vec3 water = mix(ink,chalcedony,0.56*sat(ebb))*vec3(0.77,0.93,1.0);
    water = mix(water,vec3(0.98,0.39,0.069),sat((ebb-0.03)*glint*1.31));
    water *= 1.0-smoothstep(0.34,0.72,-q.y)*0.71;
    vec3 cut = mix(sky,water,lake);
    float edge = mix(length(p),age,0.58)+0.044*fog+0.014*sand;
    float seen = 1.0-smoothstep(0.64,0.72,edge);
    cut *= 1.0+0.41*timber+0.23*(grit.a-0.48)+0.26*fog;
    cut = mix(cut,wood,0.069+0.33*cloud.b+0.19*grit.b);
    float lens = 0.85+0.13*abs(ray.z);
    float stratum = texture(rind,vec2(age*growth.z+growth.x-0.031*direction.x,growth.y)).a;
    float sediment = smoothstep(0.71,0.984,stratum+0.29*fog+0.24*mist);
    cut = mix(cut*vec3(lens,lens,1.0),wood,0.32*sediment+0.24*rough);
    return mix(wood,cut,seen*(1.0-0.26*rough));
}

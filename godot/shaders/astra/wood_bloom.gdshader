// Concentric splits in a flowering trunk. Silica follows the edge of the
// broken layer, iron and the radial fibres continue underneath the band.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform sampler2D rind : filter_linear_mipmap, repeat_enable;
uniform vec3 ink : source_color;
uniform vec3 heart : source_color;
uniform vec3 jasper : source_color;
uniform vec3 honey : source_color;
uniform vec3 chalcedony : source_color;
uniform vec3 ivory : source_color;
uniform vec3 husk : source_color;
uniform vec3 weathered : source_color;
uniform vec2 drift;
uniform vec4 growth;

uniform vec3 heart_at;
uniform vec3 stem;
uniform float clock_offset;
// A pinned time is only used by the turntable for a reproducible triptych.
uniform float bloom_time = -1.0;
varying float folded;

void vertex() {
    float t = UV.x;
    float tier = UV2.x;
    float phase = bloom_time>=0.0 ? bloom_time : TIME+clock_offset;
    float cycle = 0.5+0.5*cos(0.39269908*phase);
    float closure = smoothstep(0.02+0.12*tier,0.83+0.15*tier,cycle);
    // Each mineral lamina hinges at its buried heel. The youngest split
    // starts closing first. Leave the root, grain and inner citrines fixed.
    vec3 local = VERTEX-heart_at;
    float h = dot(local,stem);
    vec3 across = local-h*stem;
    float radius = max(0.001,length(across));
    vec3 radial = across/radius;
    float reach = smoothstep(0.19,0.98,t)*closure;
    float f = 1.0-reach*(0.78-0.085*tier);
    float lift = reach*(0.27+0.21*tier)*(1.0-0.67*UV.y*UV.y);
    VERTEX = heart_at+across*f+stem*(h+lift);
    float bend = (0.36+0.89*tier)*closure*smoothstep(0.19,0.81,t);
    float a = dot(NORMAL,radial);
    float b = dot(NORMAL,stem);
    NORMAL = normalize(NORMAL+radial*(a*(cos(bend)-1.0)-b*sin(bend))
            +stem*(b*(cos(bend)-1.0)+a*sin(bend)));
    folded = closure*(1.0-tier)*smoothstep(0.0,0.8,t);
}

float sat(float v) {
    return clamp(v,0.0,1.0);
}

void fragment() {
    float t = UV.x;
    float s = UV.y;
    float tier = UV2.x;
    float offset = UV2.y;
    float face = COLOR.a*2.0-1.0;
    float rough = COLOR.g;
    float shade = COLOR.r*(1.0-0.37*folded);
    vec2 p = vec2(0.73*s+offset,0.84*t+0.062*face)+drift;
    vec4 mist = texture(mineral,p*0.68);
    vec4 fleck = texture(mineral,p.yx*2.17);
    vec4 fibre = texture(rind,vec2(p.x*0.73,0.083*t)+drift);
    float cloud = mist.g-0.54;
    float grit = fleck.g-0.54;
    float ray = fibre.b-0.51;
    float grain = t+0.101*(mist.r-0.46)+0.085*cloud+0.023*grit+0.021*ray;
    grain += 0.097*s*s*(1.0-t)+0.08*offset;
    float year = 0.247*grain+growth.x+0.114*tier+0.25*offset;
    float ring = texture(rind,vec2(year,growth.y)).a-0.51;
    float fibre2 = texture(rind,vec2(2.46*year,growth.y+0.125)).a-0.51;
    float wave = 0.31*sin(grain*16.1+offset*7.9)+0.26*ring+0.58*cloud+0.31*ray;
    vec3 core = mix(heart,jasper,sat(0.29+0.67*t+wave));
    core = mix(core,honey,smoothstep(0.48,1.24,grain+wave+0.19*grit));
    vec3 silica = mix(ink,chalcedony,sat(0.48+0.36*wave+0.29*t+0.45*ring));
    silica = mix(silica,ivory,0.41*smoothstep(0.27,0.73,wave+0.59*ray+0.39*grit));
    float edge = grain-(0.64+0.27*offset-0.22*tier)+0.047*sin(5.18*s+offset*6.28);
    float shell = abs(edge)-(0.002+0.11*tier+0.15*cloud+0.072*offset);
    vec3 body = mix(core,silica,1.0-smoothstep(-0.027,0.008,shell));
    float iron = 1.0-smoothstep(0.0,0.04,abs(shell-0.019));
    float lace = 1.0-smoothstep(0.003,0.027,abs(shell+0.009));
    body = mix(body,ink,iron*0.79);
    body = mix(body,ivory,lace*(0.39+0.33*cloud));
    float scar = fleck.b*0.36+mist.b*0.39;
    float lip = smoothstep(0.93,1.032,grain-0.071*offset);
    body = mix(body,mix(honey,ivory,sat(0.53+0.97*cloud)),lip);
    body = mix(body,ivory,scar*0.71);
    float texture_gain = 0.94+1.47*ring+0.52*fibre2+0.79*ray+0.36*cloud+0.62*(fleck.a-0.47);
    body *= max(0.097,texture_gain);
    float peel = smoothstep(0.12,0.91,COLOR.b+0.26*cloud+0.27*ray);
    vec3 bark = mix(husk,weathered,smoothstep(0.09,0.72,fibre.g+0.18*grit+0.26*ray));
    bark *= 0.72+0.64*fibre.r+0.71*ray+0.29*grit;
    bark = mix(bark,body,0.16+0.26*mist.g);
    body = mix(body,bark,peel);
    float raw = max(rough,peel);
    vec3 facet = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    facet *= sign(dot(facet,VIEW));
    vec3 n = normalize(mix(NORMAL,facet,0.23+raw*0.47));
    vec3 perturb = vec3(fleck.r-0.47,grit,fleck.a-0.48);
    NORMAL = normalize(n+(0.063+0.32*raw)*perturb);
    ALBEDO = body*shade*(0.73-0.131*raw);
    ROUGHNESS = clamp(0.213+0.51*raw+0.11*scar+0.135*grit,0.16,0.91);
    SPECULAR = (0.25-0.13*raw)*shade;
    vec3 r = reflect(-VIEW,NORMAL);
    float f = 0.042+0.76*pow(1.0-sat(dot(VIEW,NORMAL)),5.0);
    float softbox = 1.0-smoothstep(0.11,0.23+0.27*raw,abs(0.8*r.x+0.6*r.y+0.39));
    softbox *= smoothstep(-0.12,0.38,r.y)*smoothstep(-0.4,0.39,r.z);
    EMISSION = vec3(1.67,1.59,1.41)*f*shade*softbox*(1.0-raw);
}

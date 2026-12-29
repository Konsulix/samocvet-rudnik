// A year's wood pulled away from its neighbours. UV crosses the grain
// then follows it. The stone is cut through the bands on both faces.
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

float sat(float v) {
    return clamp(v,0.0,1.0);
}

void fragment() {
    float x = UV.x;
    float y = UV.y;
    float band = UV2.x;
    float z = UV2.y;
    vec2 p = vec2(x*0.136+band*0.63+z*0.036,y)+drift;
    vec4 mist = texture(mineral,p*0.67);
    vec4 fleck = texture(mineral,p*2.7+drift.yx);
    vec4 fibre = texture(rind,vec2(p.x*1.35,0.081*y)+drift);
    float cloud = mist.g-0.54;
    float grit = fleck.g-0.54;
    float grain = fibre.b-0.51;
    float rough = COLOR.g;
    float shade = COLOR.r;
    float depth = x+0.39*(mist.r-0.46)+0.26*cloud+0.12*grit+0.14*grain;
    float year = 0.051*depth+growth.x+0.119*band;
    float ring = texture(rind,vec2(year,growth.y)).a-0.51;
    float zone = 0.5+0.37*sin(depth*5.7+growth.x*6.28+band*4.1)+0.25*ring+0.58*cloud;
    vec3 core = mix(heart,jasper,sat(zone+0.37*ring));
    core = mix(core,honey,smoothstep(0.39,0.87,zone+0.37*grain+0.28*grit));
    vec3 silica = mix(ink,chalcedony,sat(0.65+0.47*zone+0.51*ring));
    silica = mix(silica,ivory,0.47*smoothstep(0.59,0.92,zone+0.53*grain+0.35*grit));
    float shell = abs(depth+0.21*sin(y*3.1+growth.x*6.28))-0.46+0.27*cloud;
    shell += 0.14*sin(0.41*y+7.82*band+drift.x*6.28);
    float cool = smoothstep(-0.049,0.081,shell);
    float swap = smoothstep(0.24,0.38,band)*(1.0-smoothstep(0.74,0.86,band));
    vec3 body = mix(core,silica,mix(cool,1.0-cool,swap));
    float iron = 1.0-smoothstep(0.021,0.13,abs(shell+0.082));
    float lace = 1.0-smoothstep(0.017,0.101,abs(shell-0.032));
    body = mix(body,ink,iron*0.83);
    body = mix(body,ivory,lace*(0.44+0.24*ring+0.57*cloud));
    float scar = fleck.b*0.34+mist.b*0.39;
    body = mix(body,ivory,scar*0.69);
    body *= max(0.09,0.86+1.37*ring+0.81*grain+0.68*cloud+0.68*(fleck.a-0.47));
    vec4 cortex = texture(rind,vec2(z*0.128+drift.x,y*0.21+drift.y));
    float ridge = cortex.g+0.14*cloud+0.22*grit+0.19*ring;
    vec3 bark = mix(husk,weathered,smoothstep(0.18,0.79,ridge));
    bark *= 0.63+0.59*cortex.r+0.67*(cortex.b-0.51)+0.29*grit;
    bark = mix(bark,ink,0.66*(1.0-smoothstep(0.055,0.33,ridge)));
    float peel = smoothstep(0.19,0.85,COLOR.b+grain*0.39+0.66*cloud);
    body = mix(body,bark,peel);
    float raw = max(rough,peel);
    vec3 facet = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    facet *= sign(dot(facet,VIEW));
    vec3 n = normalize(mix(NORMAL,facet,0.07+raw*0.47));
    vec3 perturb = vec3(fleck.r-0.47,grit,fleck.a-0.48);
    NORMAL = normalize(n+(0.063+0.32*raw)*perturb);
    ALBEDO = body*shade*(0.69-0.19*raw);
    ROUGHNESS = clamp(0.211+0.49*raw+0.13*scar+0.15*grit,0.16,0.91);
    SPECULAR = (0.25-0.13*raw)*shade;
    vec3 r = reflect(-VIEW,NORMAL);
    float f = 0.042+0.76*pow(1.0-sat(dot(VIEW,NORMAL)),5.0);
    float softbox = 1.0-smoothstep(0.11,0.23+0.27*raw,abs(0.8*r.x+0.6*r.y+0.39));
    softbox *= smoothstep(-0.12,0.38,r.y)*smoothstep(-0.4,0.39,r.z);
    EMISSION = vec3(1.67,1.59,1.41)*f*shade*softbox*(1.0-raw);
}

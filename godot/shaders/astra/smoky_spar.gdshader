shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D feldspar : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform vec2 slope;
uniform bool blue;
uniform float phase;
varying vec4 cell;
varying vec3 site;
varying flat vec3 across;
varying flat vec3 growth;

void vertex() {
    cell = CUSTOM0;
    site = VERTEX;
    vec3 rot = CUSTOM1.xyz;
    vec3 x = vec3(1,0,0);
    vec3 y = vec3(0,1,0);
    mat3 m = mat3(MODELVIEW_MATRIX);
    across = normalize(m*(x+2.0*cross(rot,cross(rot,x)+CUSTOM1.w*x)));
    growth = normalize(m*(y+2.0*cross(rot,cross(rot,y)+CUSTOM1.w*y)));
}

void fragment() {
    vec2 uv = vec2(cell.x+0.63*cell.z,cell.y+0.21*cell.z);
    float seed = COLOR.r;
    float t = clamp(cell.y/cell.w,0.0,1.0);
    float top = COLOR.b;
    uv = mix(uv,vec2(cell.x-0.15*cell.z,1.47*cell.z),top);
    vec4 dust = texture(fields,uv*vec2(0.39,0.145)+seed);
    vec3 chips = texture(feldspar,uv*vec2(0.24,0.13)+vec2(seed,phase)).rgb;
    float sheet = texture(fields,uv.yx*vec2(0.079,0.25)+0.33*seed).b;
    vec4 twins = texture(fields,vec2(uv.x*0.68-uv.y*0.073,uv.y*0.16)+vec2(seed,phase));
    float ridge = smoothstep(0.58,0.83,sheet);
    float lamella = smoothstep(0.51,0.77,twins.r+0.31*(sheet-0.5)+0.26*twins.g);
    vec3 grain = across*((sheet-0.5)*0.27+0.11*(twins.r-0.48))
                +growth*(dust.b-0.5)*0.18;
    NORMAL = normalize(NORMAL+grain-NORMAL*dot(grain,NORMAL));
    float light = clamp(0.04+0.47*dust.r+0.61*chips.g+0.27*COLOR.g,0.23,1.25);
    vec3 salt = vec3(0.478,0.401,0.32);
    vec3 clay = vec3(0.114,0.088,0.063);
    vec3 body = mix(clay,salt,smoothstep(0.08,0.91,t+0.18*top));
    float weather = 0.0;
    float perthite = 0.0;
    if (blue) {
        // Cut the same pale, tapered lamellae across walls and terraces.
        // Their long axes run slightly oblique to the prism, even at a chip.
        vec2 p = vec2(cell.x+0.47*cell.z-(0.07+0.14*seed)*cell.y,cell.y-0.58*cell.z);
        vec4 mass = texture(fields,p*vec2(0.33,0.119)+vec2(phase,seed));
        float u = p.x+0.115*(mass.r-0.5)+0.032*(mass.g-0.23);
        vec4 ribbon = texture(fields,vec2(p.y*0.118,u*1.14)+vec2(seed,phase));
        float lace = smoothstep(0.59,0.82,ribbon.r+0.36*(mass.r-0.47)+0.081*(chips.g-0.4));
        float thread = smoothstep(0.55,0.73,ribbon.b+0.23*ribbon.g);
        perthite = clamp(lace+0.43*thread,0.0,1.0)*(0.26+0.74*smoothstep(0.22,0.68,dust.r));
        float chip = (1.0-smoothstep(0.02,0.16,abs(top-0.72)))
                *smoothstep(0.17,0.81,dust.r+0.38*(seed-0.5)+0.26*mass.g);
        float crust = mass.g+0.54*chips.r+0.35*chip+0.34*(1.0-t);
        weather = smoothstep(0.47,0.94,crust);
        float green = smoothstep(0.19,0.84,0.52*mass.r+0.43*COLOR.g+0.29*(twins.r-0.46));
        vec3 aqua = mix(vec3(0.031,0.128,0.146),vec3(0.061,0.229,0.162),green);
        body = mix(aqua,vec3(0.239,0.353,0.318),0.48*smoothstep(0.41,0.79,mass.r)+0.15*chip);
        body = mix(body,vec3(0.554,0.573,0.521),perthite*0.49);
        body = mix(body,mix(clay,salt,0.34+0.53*t),0.67*weather);
        light *= 0.73+0.34*twins.r+0.31*chips.g+0.18*mass.g;
        vec3 relief = across*(ribbon.b-0.5)*0.33+growth*(mass.g-0.22)*(0.16+0.31*weather);
        NORMAL = normalize(NORMAL+relief-NORMAL*dot(relief,NORMAL));
    } else {
        body = mix(body,vec3(0.243,0.318,0.362),(1.0-COLOR.g)*0.87);
        body *= 0.58+0.27*sheet+0.153*ridge+0.22*lamella;
    }
    float lift = site.y-dot(site.xz,slope)-0.038*sin(4.1*site.x+phase+1.6*site.z)
                    -0.026*sin(7.7*site.z-2.1*site.x+phase*2.7);
    float foot = smoothstep(-0.024,0.128,lift);
    float ao = (0.15+0.85*foot)*(0.25+0.46*t+0.23*COLOR.g);
    float grazing = 1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
    ALBEDO = body*ao*light;
    EMISSION = body*ao*(0.035+0.061*top+0.072*dust.g+0.081*grazing*grazing);
    ROUGHNESS = 0.56-0.086*top+0.14*dust.r-0.12*lamella;
    SPECULAR = 0.128+0.061*top+0.038*lamella;
    if (blue) {
        ROUGHNESS = clamp(0.69+0.19*weather-0.18*top+0.12*(dust.r-0.5)-0.07*perthite,0.43,0.94);
        SPECULAR = (0.078+0.077*top+0.023*perthite)*(1.0-0.48*weather);
        EMISSION = body*ao*0.018;
    }
}

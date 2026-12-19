shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D feldspar : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform vec2 slope;
uniform bool blue;
uniform float phase;
varying vec4 cell;
varying vec3 site;

void vertex() {
    cell = CUSTOM0;
    site = VERTEX;
}

void fragment() {
    vec2 uv = vec2(cell.x+0.63*cell.z,cell.y+0.21*cell.z);
    float seed = COLOR.r;
    float t = clamp(cell.y/cell.w,0.0,1.0);
    float top = COLOR.b;
    vec4 dust = texture(fields,uv*vec2(0.39,0.145)+seed);
    vec3 chips = texture(feldspar,uv*vec2(0.24,0.13)+vec2(seed,phase)).rgb;
    float sheet = texture(fields,uv.yx*vec2(0.079,0.25)+0.33*seed).b;
    float ridge = smoothstep(0.58,0.83,sheet);
    float light = clamp(0.04+0.47*dust.r+0.61*chips.g+0.27*COLOR.g,0.23,1.25);
    vec3 salt = vec3(0.478,0.401,0.32);
    vec3 clay = vec3(0.114,0.088,0.063);
    vec3 body = mix(clay,salt,smoothstep(0.08,0.91,t+0.18*top));
    if (blue) {
        vec3 aqua = mix(vec3(0.015,0.088,0.105),vec3(0.024,0.233,0.185),COLOR.g);
        float white = smoothstep(0.56,0.75,dust.r+0.164*chips.g+0.25*(sheet-0.42));
        body = mix(aqua,vec3(0.231,0.393,0.301),0.095*t+0.41*white+0.153*top);
        body = mix(body,vec3(0.369,0.365,0.331),0.39*ridge+0.201*dust.g);
    } else {
        body = mix(body,vec3(0.243,0.318,0.362),(1.0-COLOR.g)*0.87);
        body *= 0.66+0.26*sheet+0.17*ridge;
    }
    float lift = site.y-dot(site.xz,slope)-0.038*sin(4.1*site.x+phase+1.6*site.z)
                    -0.026*sin(7.7*site.z-2.1*site.x+phase*2.7);
    float foot = smoothstep(-0.024,0.128,lift);
    float ao = (0.15+0.85*foot)*(0.25+0.46*t+0.23*COLOR.g);
    float grazing = 1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
    ALBEDO = body*ao*light;
    EMISSION = body*ao*(0.035+0.061*top+0.072*dust.g+0.081*grazing*grazing);
    ROUGHNESS = 0.55-0.11*top+0.13*dust.r;
    SPECULAR = 0.135+0.085*top;
}

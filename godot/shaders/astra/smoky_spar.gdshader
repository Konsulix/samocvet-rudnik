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
    float light = clamp(0.24+0.52*dust.r+0.55*chips.g+0.26*COLOR.g,0.32,1.3);
    vec3 salt = vec3(0.854,0.815,0.713);
    vec3 clay = vec3(0.295,0.217,0.163);
    vec3 body = mix(clay,salt,smoothstep(0.08,0.91,t+0.18*top));
    if (blue) {
        vec3 aqua = mix(vec3(0.029,0.181,0.215),vec3(0.033,0.415,0.361),COLOR.g);
        float white = smoothstep(0.61,0.81,dust.r+0.124*chips.g+0.16*(sheet-0.42));
        body = mix(aqua,vec3(0.39,0.683,0.63),0.14*t+0.51*white+0.219*top);
        body = mix(body,vec3(0.626,0.668,0.647),0.32*ridge+0.12*dust.g);
    } else {
        body = mix(body,vec3(0.522,0.601,0.694),(1.0-COLOR.g)*0.82);
        body *= 0.88+0.18*sheet+0.13*ridge;
    }
    float foot = smoothstep(-0.02,0.139,site.y-dot(site.xz,slope));
    float ao = (0.18+0.82*foot)*(0.35+0.48*t+0.17*COLOR.g);
    float grazing = 1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
    ALBEDO = body*ao*light;
    EMISSION = body*ao*(0.059+0.083*top+0.11*dust.g+0.14*grazing*grazing);
    ROUGHNESS = 0.49-0.18*top+0.14*dust.r;
    SPECULAR = 0.21+0.14*top;
}

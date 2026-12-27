shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Small material witnesses at the edge of a fern. The insect wings are
// opaque, paper-thin compressions, with remnants of the cross-veins.
uniform sampler2D film : filter_linear_mipmap, repeat_enable;
uniform vec2 shift;
uniform vec3 ground : source_color;
uniform bool pale_rock;
uniform bool cool;
uniform vec2 bed_slope;

varying vec3 local;
varying vec3 bx;
varying vec3 by;

void vertex() {
    local = VERTEX;
    bx = normalize(MODELVIEW_MATRIX[0].xyz);
    by = normalize(MODELVIEW_MATRIX[1].xyz);
}

float vein(float x, float width) {
    float delta = min(0.5,max(0.007,fwidth(x)*0.46));
    float d = abs(fract(x+0.5)-0.5);
    return (1.0-smoothstep(width-delta,width+delta,d))*min(1.0,width/delta);
}

void fragment() {
    vec3 n = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    n *= dot(n,VIEW)>0.0 ? 1.0 : -1.0;
    vec4 leaf = texture(film,local.xy*1.17+shift);
    vec3 bump = bx*(leaf.r-0.5) + by*(leaf.g-0.5);
    float h = local.z - dot(local.xy, bed_slope);
    float grain = leaf.a-0.5;
    float u = abs(UV.x);
    float t = UV.y;
    if (UV2.x > 4.5) {
        float facet = step(5.5,UV2.x);
        float mark = vein(6.6*UV.x+0.27*leaf.b+COLOR.g,0.12);
        float edge = smoothstep(0.89,1.0,max(u,abs(UV.y)));
        float tarnish = clamp(0.7*leaf.b + COLOR.g*0.25 + 0.21*(1.0-COLOR.r),0.0,1.0);
        float ao = clamp(0.49+h*8.4,0.32,1.0);
        vec3 ore = mix(vec3(0.78,0.46,0.17),vec3(0.20,0.106,0.042),tarnish);
        ore *= (0.42+0.58*COLOR.g+0.19*COLOR.b+0.41*grain+0.22*facet-0.28*mark-0.20*edge);
        NORMAL = normalize(n - 0.12*bump);
        ALBEDO = ore * ao;
        METALLIC = 0.79;
        ROUGHNESS = clamp(0.235+0.23*tarnish-0.15*grain,0.21,0.53);
        SPECULAR = 0.41;
        AO = ao;
    } else {
        vec3 film_color = cool ? vec3(0.42,0.55,0.49) : vec3(0.69,0.365,0.119);
        vec3 edge_color = cool ? vec3(0.69,0.82,0.79) : vec3(0.90,0.71,0.36);
        if (pale_rock) {
            film_color = vec3(0.130,0.055,0.031);
            edge_color = vec3(0.068,0.030,0.013);
        }
        float rib = vein((UV.x + 0.43*t + 0.116*leaf.b)*2.56,0.079);
        float crossbar = vein(14.5*t + UV.x*0.93 + 0.18*leaf.a,0.098);
        float costa = 1.0-smoothstep(0.066,0.21,abs(UV.x-0.31+0.19*t));
        float frame = smoothstep(0.67,0.96,u);
        float cell = max(max(costa,frame),max(rib*0.67,crossbar*0.62));
        vec3 membrane = mix(ground,film_color,0.30+0.25*COLOR.r+grain*0.36);
        vec3 wings = mix(membrane,edge_color,cell);
        float stigma = smoothstep(0.73,0.80,t)*(1.0-smoothstep(0.89,0.94,t))*smoothstep(0.34,0.69,UV.x);
        wings *= (1.0-0.77*stigma);
        float joint = vein(9.0*t,0.122);
        vec3 body = mix(film_color,edge_color,(1.0-u)*0.70);
        body *= 0.95-0.47*joint*(1.0-step(2.5,UV2.x))-0.46*frame;
        if (UV2.x > 3.5) {
            body *= vec3(0.11,0.16,0.19);
        }
        float spine = step(1.5,UV2.x);
        NORMAL = normalize(n-bump*0.28);
        ALBEDO = mix(wings,body,spine) * (0.88+0.65*grain);
        METALLIC = pale_rock ? 0.23 : 0.51;
        ROUGHNESS = 0.48 - 0.10*spine - 0.17*grain;
        SPECULAR = 0.34;
        AO = 1.0-0.27*frame;
    }
}

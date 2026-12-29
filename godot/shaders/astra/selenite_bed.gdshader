shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D terrain : repeat_disable, filter_linear;
uniform vec3 core;
uniform vec3 crust;
uniform vec4 bed;
uniform vec4 sulfur;
uniform vec4 fault;
uniform float throw_size;
uniform float shift;
uniform vec4 joints[12];
uniform vec2 widths[12];
uniform int number;
varying vec3 site;
varying vec3 plane;
varying flat mat3 frame;

void vertex() {
    site = VERTEX;
    plane = NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

// The same sedimentary bedding continues around the ends of the rock.
// Weathered crust surrounds a paler parting exposed along the fault.
void fragment() {
    vec3 n = normalize(plane);
    vec3 weights = n*n;
    weights *= weights;
    weights /= dot(weights,vec3(1.0));
    vec3 u = (site+vec3(shift,shift*0.41,-shift*0.3))*vec3(0.61,0.93,0.72);
    vec3 scan = texture(stone,u.zy,-0.39).rgb*weights.x
              + texture(stone,u.xz,-0.39).rgb*weights.y
              + texture(stone,u.xy,-0.39).rgb*weights.z;
    vec2 x = texture(relief,u.zy,-0.54).rg*2.0-1.0;
    vec2 y = texture(relief,u.xz,-0.54).rg*2.0-1.0;
    vec2 z = texture(relief,u.xy,-0.54).rg*2.0-1.0;
    vec3 bump = vec3(0,-x.y,x.x)*weights.x+vec3(y.x,0,-y.y)*weights.y+vec3(z.x,-z.y,0)*weights.z;
    vec3 face = normalize(frame*(n+bump*1.07));
    float joint = 1.0;
    for (int i=0;i<12;i++) {
        if (i>=number) break;
        vec4 cut = joints[i];
        vec2 d = site.xz-cut.xy;
        vec2 q = abs(vec2(dot(d,cut.zw),dot(d,vec2(cut.w,-cut.z))))-widths[i];
        joint = min(joint,max(q.x,q.y));
    }
    float alt = site.y-bed.z*site.x+bed.w*site.z;
    float cover = smoothstep(-0.25,0.008,alt)*(1.0-smoothstep(-0.008,0.155,joint));
    float rim = length(site.xz/bed.xy);
    float occlusion = smoothstep(0.60,1.12,rim+alt*1.14);
    vec2 uv = site.xz/vec2(3.2,2.4)+0.5;
    vec4 hills = vec4(texture(terrain,uv-vec2(0.021,0)).r,texture(terrain,uv+vec2(0.021,0)).r,
                      texture(terrain,uv-vec2(0,0.028)).r,texture(terrain,uv+vec2(0,0.028)).r);
    float shade = dot(vec4(0.28,0.23,0.29,0.20),smoothstep(vec4(0.01),vec4(0.14),hills-site.y));
    float ao = (1.0-0.72*cover)*(0.65+0.35*occlusion)*(1.0-0.72*shade*max(n.y,0.0));
    if (sulfur.w>0.0) ao *= mix(0.30,1.0,smoothstep(0.48,2.01,length(site-sulfur.xyz)/sulfur.w));
    float luma = dot(scan,vec3(0.34,0.46,0.20));
    float marbling = texture(stone,u.xy*0.36+u.z*0.26).g;
    float joint_line = dot(fault.xyz,site)-fault.w+0.061*(luma-0.42);
    float stratum = alt+0.091*(marbling-0.48)+0.033*(luma-0.46)
            -throw_size*(smoothstep(-0.035,0.035,joint_line)-0.5);
    float layer = abs(fract(3.9*stratum+shift+0.084*marbling)-0.5);
    float band = 1.0-smoothstep(0.009,0.071,layer);
    float fresh = 1.0-smoothstep(0.011,0.092,abs(joint_line));
    float weather = smoothstep(0.37,0.91,COLOR.r+0.78*(marbling-0.40)+0.13*band-0.31*fresh);
    vec3 body = mix(core,crust,weather);
    body *= max(0.18,(luma-0.46)*5.09+0.94)*(0.65+0.67*COLOR.g);
    body *= mix(vec3(1.0),scan*2.19,0.27);
    float thread = texture(stone,u.xy*2.63-u.z*0.94,-0.57).g;
    body *= max(0.41,thread*3.47-0.48);
    float vein = band*smoothstep(0.34,0.58,marbling)*(0.31+0.63*thread);
    body = mix(body,mix(core,vec3(0.46,0.35,0.245),0.58),0.59*vein);
    body *= 1.0-0.56*(1.0-smoothstep(0.001,0.021,abs(joint_line)));
    float key = max(0.0,dot(face,vec3(-0.54,0.71,0.452)));
    float fill = max(0.0,dot(face,vec3(0.806,0.36,0.47)));
    float back = max(0.0,dot(face,vec3(0.328,0.56,-0.75)));
    vec3 light = vec3(0.24,0.282,0.36)+key*vec3(1.19,1.05,0.908)
               + vec3(0.64,0.78,1.0)*(0.63*fill+0.74*back);
    float shine = max(0.0,dot(face,normalize(VIEW+vec3(-0.54,0.71,0.452))));
    ALBEDO = ao*(light*body+0.012*pow(shine,13.0)*(1.0-weather));
}

shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D calcite : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cliff : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D bed_map : filter_linear, repeat_disable;
uniform vec2 cover;
uniform vec3 layer;
uniform vec3 shift;
uniform vec2 dip;
uniform vec3 bed_size;
uniform int rock;
uniform vec4 centers[16];
uniform vec4 turns[16];
uniform vec4 extents[16];
uniform vec4 bends[16];

varying vec3 site;
varying vec3 pole;
varying flat mat3 to_view;
varying float contact;
varying float shelter;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = VERTEX;
    pole = NORMAL;
    contact = 1.0;
    shelter = 1.0;
    vec3 incoming = transpose(to_view)*vec3(-0.451,0.706,0.545);
    for (int i=0; i<16; i++) {
        vec4 c = centers[i];
        if (c.w == 0.0) break;
        vec4 q = turns[i];
        vec3 delta = site-c.xyz;
        vec3 pos = delta+2.0*cross(q.xyz,cross(q.xyz,delta)+q.w*delta);
        pos.xy += vec2(pos.z*bends[i].z,dot(pos.xz,bends[i].xy));
        vec3 gap = max(abs(pos)-extents[i].xyz,vec3(0));
        float near = smoothstep(0.0,0.041+0.69*c.w,length(gap));
        contact = min(contact,near);
        // The large crystals also shelter the matrix from the broad
        // key. Soften the shadow as the overhang rises off the rock.
        float rise = clamp(-dot(incoming,delta),0.0,1.15);
        vec3 light = incoming+2.0*cross(q.xyz,cross(q.xyz,incoming)+q.w*incoming);
        vec3 dist = max(abs(pos+rise*light)-extents[i].xyz*0.9,vec3(0));
        float opening = smoothstep(0.0,0.14+0.38*rise,length(dist));
        shelter = min(shelter,mix(0.56+0.13*rise,1.0,opening));
    }
}

void fragment() {
    vec3 n = normalize(pole);
    vec3 blend = n*n;
    blend *= blend;
    blend /= max(0.0001,dot(blend,vec3(1)));
    vec3 p = 0.55*site+shift;
    vec2 slip = vec2(p.x+0.57*p.z, p.y-0.64*p.z-0.33*p.x);
    vec3 white = blend.x*texture(calcite,p.zy).rgb+
            blend.y*texture(calcite,p.xz).rgb+blend.z*texture(calcite,p.xy).rgb;
    vec3 soil = texture(cliff,slip*1.11).rgb;
    vec3 grain = texture(cliff,slip*4.3+shift.xy).rgb;
    vec3 bump = texture(relief,slip*2.7).rgb*2.0-1.0;
    vec3 offset = vec3(bump.x-0.33*bump.y,bump.y,0.57*bump.x-0.64*bump.y);
    vec3 rough = normalize(n+0.58*(offset-n*dot(offset,n)));
    float a = dot(white,vec3(0.3,0.53,0.17));
    float b = dot(soil,vec3(0.3,0.53,0.17));
    float c = dot(grain,vec3(0.3,0.53,0.17));
    float ochre = smoothstep(0.051,0.254,soil.r-soil.b);
    float h = (site.y-dot(site.xz,dip))/bed_size.y;
    float fold = dot(layer,site)+shift.z+0.052*sin(7.0*p.x+4.0*p.z)+0.085*(COLOR.b-0.5);
    float plane = fold+0.074*a+0.064*c+0.135*b;
    float v = plane*41.0;
    float strata = 0.5+0.5*sin(v+0.51*sin(1.63*v+shift.x)+1.62*grain.r);
    float center = plane-shift.z+0.103+0.386*shift.y;
    float broken = smoothstep(0.19,0.76,0.68*COLOR.b+shift.x*0.4+0.24*a);
    // A pinched vein, locally widened by fresh exposure. The rusty
    // old wall interrupts it on the most weathered ledges.
    float fill = smoothstep(0.16,0.69,0.6*COLOR.r+0.43*shift.z+0.26*grain.r);
    float width = (0.018+0.027*shift.x)*(0.62+0.50*fill+0.34*strata);
    float vein = (1.0-smoothstep(0.002,width,abs(center)))*broken*(0.29+0.71*fill);
    float gap = (1.0-smoothstep(0.001,0.016,abs(center+0.91*width)))*broken;
    float fresh = smoothstep(0.22,0.87,0.82*COLOR.r+0.41*a-0.39*b+0.29*COLOR.b);
    vec3 crust = vec3(0.176,0.121,0.075);
    vec3 core = vec3(0.398,0.371,0.336);
    vec3 streak = vec3(0.61,0.59,0.52);
    if (rock==1) {
        crust = vec3(0.048,0.048,0.051);
        core = vec3(0.062,0.085,0.12);
        streak = vec3(0.42,0.426,0.43);
    } else if (rock==2) {
        crust = vec3(0.071,0.092,0.082);
        core = vec3(0.143,0.241,0.197);
        streak = vec3(0.58,0.65,0.55);
    }
    vec3 color = mix(crust,core,fresh);
    color = mix(color,vec3(0.28,0.103,0.032),0.26*ochre*(1.0-fresh));
    color = mix(color,streak,vein*(0.29+0.53*strata));
    color *= (0.31+1.72*a)*(0.49+3.18*b)*(0.65+2.04*c)*(0.87+0.19*strata)*(1.0-0.72*gap);
    color *= clamp(0.89+0.38*bump.z-0.52*bump.x+0.42*bump.y,0.25,1.52);
    float shade = (0.18+0.82*contact)*COLOR.g*(0.43+0.57*smoothstep(-1.1,-0.19,h))*shelter;
    vec4 seat = textureLod(bed_map,0.5+site.xz/cover,0.0);
    float top = smoothstep(-0.103,-0.02,site.y-seat.x);
    shade *= mix(1.0,seat.b,top);
    EMISSION = vec3(0.057,0.004,0.0007)*(seat.a*top+0.39*(1.0-contact)+0.48*(1.0-shelter));
    NORMAL = to_view*rough;
    ALBEDO = color*shade;
    SPECULAR = (0.08+0.15*fresh)*shade;
    ROUGHNESS = 0.96-0.17*fresh;
}

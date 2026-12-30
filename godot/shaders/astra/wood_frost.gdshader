// Winter sap. A ray enters the polished silica from either end. The
// three ice fronts are fixed in the log, on differently inclined planes.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D ice : filter_linear_mipmap, repeat_disable;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform mat3 grain;
uniform float thickness;
uniform vec3 resin : source_color;
uniform vec2 origin;
varying flat mat3 frame;

void vertex() {
    vec3 u = normalize(MODELVIEW_NORMAL_MATRIX*grain[0]);
    vec3 v = normalize(MODELVIEW_NORMAL_MATRIX*grain[1]);
    frame = mat3(u,v,cross(u,v));
}

vec3 hit(vec3 p, vec3 ray, float level, vec2 slope) {
    vec3 plane = vec3(-slope,1.0);
    float denom = dot(plane,ray);
    float reach = (thickness*level-dot(p,plane))*sign(denom)/max(0.08,abs(denom));
    return vec3(0.5+(p.xy+ray.xy*reach)/1.82,reach);
}

float sat(float v) {
    return clamp(v,0.0,1.0);
}

// A faceted spine divides each dendrite into a silver and a blue face.
// The reflection belongs to the buried ridge, independent of the outer polish.
vec3 frost_light(float h, vec2 coord, vec3 through, vec3 clear, float fuzz) {
    vec2 g = vec2(dFdx(h),dFdy(h))*inversesqrt(max(0.000001,
            dot(dFdx(coord),dFdx(coord))+dot(dFdy(coord),dFdy(coord))));
    vec3 n = normalize(vec3(-0.027*g,1.0));
    vec3 lamp = normalize(vec3(-0.48,0.67,0.59));
    float face = max(0.0,dot(n,lamp));
    float flash = pow(max(0.0,dot(n,normalize(lamp-through))),15.0);
    vec3 vein = mix(vec3(0.36,0.77,1.0),vec3(0.96,0.97,1.0),sat(face*0.92+0.27*fuzz));
    return clear*vein*(0.15+0.29*face+0.76*flash+0.15*h+0.34*fuzz);
}

void fragment() {
    vec3 p = vec3(UV,UV2.x);
    vec3 n = normalize(NORMAL);
    vec3 through = refract(-VIEW,n,0.65);
    vec3 ray = transpose(frame)*through;
    vec3 fore = hit(p,ray,0.77,vec2(0.042,0.072));
    vec3 mid = hit(p,ray,0.51,vec2(-0.089,0.044));
    vec3 low = hit(p,ray,0.22,vec2(0.06,-0.081));
    vec4 top_ice = texture(ice,fore.xy);
    float h = texture(ice,mid.xy).r;
    float base = texture(ice,low.xy,0.64).g;
    vec4 sand = texture(mineral,p.xy*1.73+origin);
    vec4 cloud = texture(mineral,low.xy*1.24+origin);
    vec4 mist = texture(mineral,mid.xy*2.7-origin);
    float flake = sand.a-0.47;
    float haze = cloud.g-0.54;
    float silt = mist.g-0.54;
    float radius = UV2.y;
    float shell = radius+0.05*haze+0.012*flake;
    float rim = smoothstep(0.68,1.0,shell);
    vec3 copper = mix(resin,vec3(0.91,0.40,0.06),0.49);
    vec3 sky = vec3(0.16,0.65,0.74);
    vec3 ink = vec3(0.003,0.008,0.031);
    vec2 back = (low.xy-0.5)*1.82-origin*0.54;
    float winter = length(back)+0.051*haze+0.009*silt;
    float sap = 0.5+0.41*sin(winter*52.0+1.38*haze+origin.x*64.0)+0.51*silt;
    float thaw = dot(back,normalize(origin))+0.16*haze+0.13*sap;
    float amber = smoothstep(-0.18,0.33,thaw+0.16*(resin.r-resin.b));
    vec3 bed = mix(vec3(0.001,0.057,0.086),vec3(0.125,0.018,0.008),amber);
    vec3 well = mix(ink,bed,sat(0.26+0.43*sap+0.83*haze+0.28*radius));
    float year = sin(winter*164.0+1.72*silt+0.91*haze);
    well += mix(vec3(0.012,0.081,0.097),copper*0.16,amber)*sat(year+0.14)*sat(sap*1.1);
    vec3 return_light = mix(vec3(0.12,0.31,0.86),sky,cloud.r);
    well += return_light*(0.006+0.13*rim+0.073*cloud.b)*sat(0.54+0.77*haze+0.35*silt);
    float band = sin(96.0*shell+3.0*haze+1.9*silt);
    well = mix(well,copper*sat(0.54+0.27*band+0.51*haze),smoothstep(0.85,0.99,shell));
    float silver = (1.0-smoothstep(0.003,0.022,abs(shell-0.894)));
    well += vec3(0.39,0.26,0.13)*silver;
    // Reflected light from the basal seam crosses the ice before it
    // returns. Project the middle crystal's shadow in the incident light.
    vec3 sunlight = transpose(frame)*refract(-normalize(vec3(-0.49,0.65,0.70)),n,0.65);
    vec3 floor_p = p+ray*low.z;
    vec3 shade = hit(floor_p,-sunlight,0.51,vec2(-0.089,0.044));
    float shadow = textureLod(ice,shade.xy,3.54).r;
    well *= 1.0-0.54*smoothstep(0.007,0.39,shadow)*smoothstep(0.0,0.09,shade.z);
    vec3 absorb = vec3(1.71,0.72,0.39);
    float under = smoothstep(0.0,0.039,low.z)*smoothstep(0.013,0.69,base);
    vec3 deep = mix(sky,vec3(0.65,0.71,1.0),sat(0.47+0.58*silt+0.34*base));
    deep *= exp(-absorb*max(0.0,low.z))*(0.069+0.23*base+0.12*haze);
    deep = mix(well,deep,sat(0.52+0.46*mist.r+0.52*silt));
    vec3 light = frost_light(h,UV,through,exp(-absorb*max(0.0,mid.z)),silt);
    float crystal = smoothstep(0.0,0.043,mid.z)*smoothstep(0.013,0.32,h);
    vec3 fresh = frost_light(top_ice.b,UV,through,exp(-absorb*max(0.0,fore.z)),haze);
    float first = smoothstep(0.0,0.06,fore.z)*smoothstep(0.015,0.53,top_ice.b)*0.63;
    vec3 body;
    if (ray.z<0.0) {
        body = mix(mix(mix(well,deep,under),light,crystal),fresh,first);
    } else {
        body = mix(mix(mix(well,fresh,first),light,crystal),deep,under);
    }
    float air = top_ice.a*smoothstep(0.0,0.056,fore.z);
    float glint = sat(dFdx(air)-dFdy(air));
    body = body*(1.0-0.46*air)+vec3(0.51,0.71,0.81)*(0.13*air+0.45*glint);
    body *= max(0.22,1.0+0.18*flake+0.14*haze+0.23*silt-0.19*sand.b);
    float occlusion = 1.0-0.81*smoothstep(0.79,1.0,radius);
    ALBEDO = body*occlusion*0.68;
    NORMAL = normalize(n+0.031*(sand.rga-vec3(0.46,0.54,0.47)));
    ROUGHNESS = 0.175+0.095*flake+0.077*sand.b+0.11*rim;
    SPECULAR = 0.22*occlusion;
    vec3 r = reflect(-VIEW,NORMAL);
    float fresnel = 0.041+0.84*pow(1.0-sat(dot(VIEW,NORMAL)),5.0);
    float panel = 1.0-smoothstep(0.06,0.21,abs(0.82*r.x+0.58*r.y+0.36));
    panel *= smoothstep(-0.17,0.37,r.y)*smoothstep(-0.39,0.54,r.z);
    EMISSION = vec3(1.64,1.58,1.46)*occlusion*fresnel*panel;
}

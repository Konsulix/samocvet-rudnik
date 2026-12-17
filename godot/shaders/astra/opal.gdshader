shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform float phase;
uniform vec4 nucleus;
varying vec3 skin;
varying vec3 lens;
varying vec3 eye_local;

void vertex() {
    skin = NORMAL;
    // The scattering layer is less tapered than the polished surface. Its
    // normal approaches the radius vector towards a cabochon's steep edges.
    if (nucleus.w > 0.0) {
        skin = normalize(mix(NORMAL,normalize(VERTEX - nucleus.xyz),nucleus.w));
    }
    lens = normalize(mat3(MODELVIEW_MATRIX) * skin);
    vec3 eye = -(MODELVIEW_MATRIX * vec4(VERTEX,1.0)).xyz;
    eye_local = transpose(mat3(MODELVIEW_MATRIX)) * eye;
}

mat2 rotate2(float a) {
    return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

float sq(float a) { return a*a; }

vec3 stars(vec2 p, float seed) {
    vec2 uv = p*16.0;
    vec2 id = floor(uv);
    vec3 random = fract(vec3(id.xyx)*vec3(0.1031,0.11369,0.13787)+seed);
    random += dot(random,random.yzx+19.19);
    random = fract((random.xxy+random.yzz)*random.zyx);
    vec2 offset = fract(uv)-0.25-0.5*random.xy;
    float fire = exp2(-dot(offset,offset)*137.0)*smoothstep(0.62,0.92,random.z);
    return mix(vec3(0.72,0.92,1.0),vec3(1.5,0.72,0.29),random.x) * fire;
}

void fragment() {
    vec3 p = normalize(skin);
    vec3 look = normalize(eye_local);
    vec3 ray = refract(-look,p,0.685);
    float length_in_stone = -2.0 * dot(p,ray);
    vec3 rear = p+ray*length_in_stone;
    vec3 mid = p+ray*(0.44*length_in_stone);
    vec3 n = normalize(NORMAL);
    vec3 reflected = reflect(-VIEW,n);
    float fresnel = 1.0-clamp(dot(VIEW,n),0.0,1.0);
    float seed = COLOR.b+phase;
    float palette = round(COLOR.r*4.0);
    float effect = round(COLOR.g*4.0);
    float drift = 0.09*sin(TIME*0.47+seed*6.3);
    // The projected core stays round at grazing angles. Two material planes
    // exchange dominance as the local eye crosses the side of the sphere.
    vec3 inner = normalize(lens);
    vec3 screen_mid = inner + refract(-VIEW,inner,0.685) * (0.44 * length_in_stone);
    vec2 q = screen_mid.xy + vec2(mid.z*0.18,mid.x*0.083);
    float side = smoothstep(0.38,0.88,abs(look.x));
    vec2 front = vec2(p.x-0.53*p.z, p.y+0.3*p.z);
    vec2 far = vec2(rear.x-0.27*rear.z, rear.y + 0.71*rear.z);
    vec2 flow = rotate2(seed*5.6+drift+look.x*0.67)*q;
    float size = length(q);
    if (effect == 1.0) {
        flow = rotate2(7.5*size + TIME*0.086 + look.x*0.7)*q;
    }
    vec3 a = texture(veils, flow*0.43+seed).rgb;
    vec3 b = texture(veils, far*0.34-seed).rgb;
    vec3 c = texture(veils, front*0.39+seed).rgb;
    b = mix(b,texture(veils,rear.zy*0.34-seed).rgb,side);
    c = mix(c,texture(veils,p.zy*0.39+seed).rgb,side);
    vec3 foil = texture(veils,flow*0.96 + 0.12*b.r + seed).rgb;
    float river = abs(flow.y + 0.23*sin(flow.x*4.1 + seed*8.0) + (a.r - 0.5)*0.52);
    if (effect == 1.0) {
        river = abs(flow.y + 0.118*(a.r-0.5));
    }
    float streak = 1.0-smoothstep(0.017,0.22,river);
    float opal = smoothstep(0.25,0.75,0.48*a.r + 0.4*b.r + 0.13*c.r + 0.23*streak);
    float flash = fract(0.61*c.g + 0.66*b.g + 0.24*look.x + 0.19*n.y + drift);
    float shard = smoothstep(0.72,0.925,flash) * smoothstep(0.32,0.61,c.r);
    vec3 ink = vec3(0.002,0.015,0.062);
    vec3 body = vec3(0.004,0.038,0.47);
    vec3 ice = vec3(0.004,0.81,0.56);
    vec3 flame = vec3(0.78,1.28,0.078);
    if (palette == 0.0) {
        float azure = smoothstep(0.34,0.98,COLOR.a);
        float jade = 1.0 - smoothstep(0.02,0.46,COLOR.a);
        ink = mix(ink,vec3(0.023,0.003,0.081),azure);
        body = mix(body,vec3(0.039,0.018,0.73),azure);
        body = mix(body,vec3(0.003,0.20,0.18),jade);
        ice = mix(ice,vec3(0.053,0.28,1.11),azure);
        ice = mix(ice,vec3(0.033,0.91,0.22),jade);
        flame = mix(flame,vec3(1.09,0.174,0.55),azure);
        flame = mix(flame,vec3(1.3,0.79,0.082),jade);
    } else if (palette == 1.0) {
        ink = vec3(0.042,0.002,0.021);
        body = vec3(0.61,0.009,0.033);
        ice = vec3(1.42,0.31,0.005);
        flame = vec3(1.64,1.08,0.12);
    } else if (palette == 2.0) {
        ink = vec3(0.024,0.001,0.084);
        body = vec3(0.32,0.006,0.55);
        ice = vec3(1.21,0.056,0.349);
        flame = vec3(1.42,0.477,0.107);
    } else if (palette == 3.0) {
        ink = vec3(0.023,0.049,0.14);
        body = vec3(0.052,0.205,0.59);
        ice = vec3(0.54,0.78,1.04);
        flame = vec3(0.38,1.24,0.45);
    }
    float deep = 0.07 + 0.74 * opal + 0.59 * (foil.g-0.5);
    vec3 gem = ink + body * deep * deep;
    gem = mix(gem,ice,clamp((opal*opal*0.408+0.19*streak) * (a.g+0.52),0.0,1.0));
    gem += ice * (a.b*0.42+b.b*0.55+0.056)*deep;
    gem *= 0.32 + 0.29 * (1.0-sq(fresnel)) - 0.18*n.y;
    gem += mix(ice,flame,smoothstep(0.31,0.60,foil.r)) * shard * (0.22+0.61*foil.g);
    vec3 chips = texture(veils,q*0.66 + 0.083*far + 0.073*seed).rgb;
    float iridescence = smoothstep(0.62,0.78,chips.g + 0.19*(c.r-0.5));
    float warmth = smoothstep(0.1,0.78,fract(0.65*a.g+0.62*b.g+drift+0.39*look.x));
    vec3 mosaic = mix(vec3(0.003,0.85,0.46),vec3(1.46,0.297,0.019),warmth);
    gem += mosaic * iridescence * (0.11+0.88*smoothstep(0.39,0.56,foil.r)) * (0.21+0.82*c.g);
    gem += stars(mix(far,rear.zy,side) + 0.24*flow,seed) * (0.78+streak);
    if (effect == 1.0) {
        gem += vec3(1.17,0.86,0.45) * exp2(-182.0*size*size) + 0.144*ice*streak;
    }
    if (effect == 2.0) {
        vec2 st = rotate2(0.2+phase*0.8)*q;
        vec2 tri = vec2(abs(st.y),abs(st.x));
        float distance_line = min(tri.y,abs(tri.x*0.866-tri.y*0.5));
        float line = exp2(-distance_line*114.0) * (1.0 - smoothstep(0.035,0.75,size));
        gem += vec3(1.1,0.91,0.63)*(line*1.42+exp2(-240.0*size*size)*1.29);
    }
    // A wide caustic at the lower edge and three distinct studio reflections.
    float crescent = sq(max(0.0,1.0-abs(fresnel-0.45)*4.1)) * smoothstep(-0.27,0.89,-n.y+n.x*0.34);
    gem += (ice*0.32+flame*0.11) * crescent;
    float cold = smoothstep(0.81,0.99,reflected.y) * 0.11;
    float key = dot(n,normalize(vec3(-0.384,0.567,0.729)));
    float pane = smoothstep(0.993,0.998,key);
    // Narrow reflection of a second light, with a soft halo.
    vec2 arc = vec2(n.x - 0.29 + 0.49*(n.y-0.44), n.y-0.44) * vec2(1.0,0.36);
    float glint = (1.0-smoothstep(0.013,0.031,length(arc))) * smoothstep(0.4,0.73,n.z);
    float strip = smoothstep(0.78,0.93,reflected.x) * (1.0-smoothstep(0.89,0.99,reflected.x));
    float rim = pow(fresnel,3.8);
    gem += vec3(0.65,0.86,1.0)*(cold+rim*0.55+strip*0.115);
    gem += vec3(1.04,1.03,1.08)*(pane*1.14+glint*0.74+0.25*pow(max(0.0,key),68.0));
    ALBEDO = gem;
}

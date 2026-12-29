#include "res://shaders/astra/common/rainbow.gdshaderinc"
#define dye zoned_dye
#include "res://shaders/astra/common/zoned.gdshaderinc"
#undef dye
uniform int resin_hue;
uniform bool zoned;
uniform float damage;

#include "res://shaders/astra/amber_motes.gdshaderinc"

float floor_at(vec3 p) {
    vec3 v = to_bed*p;
    vec4 floor_data = textureLod(relief,0.5+v.xz/vec2(4.0,3.0),0.0);
    return max(v.y-floor_data.r,floor_data.g-v.y);
}

void fragment() {
    vec3 eye = normalize(transpose(frame) * VIEW);
    vec3 p = surface;
    vec3 u = p / radius;
    vec3 n = normalize(facet);
    vec3 blend = pow(abs(n*radius),vec3(4.0));
    blend /= max(0.0001,dot(blend,vec3(1)));
    vec4 scuff = grain_at(u*0.362,blend,offset);
    vec4 web = grain_at(u*0.794,blend,offset.yx);
    // Fine handling marks concentrate at the shoulder. The broad polished
    // window has been rubbed smooth by comparison.
    float abrasion = smoothstep(0.132,0.401,-scuff.a)*wear;
    abrasion *= 1.0-0.64*smoothstep(0.53,0.91,abs(n.z));
    float face = dot(heel.xyz, u)/max(1.0,length(u)*0.961) - heel.w + scuff.r*0.65+web.g*0.36+scuff.b*0.22+web.a*0.14;
    float rind = smoothstep(-0.051,0.059,face);
    float frost = smoothstep(0.042,0.39, scuff.g + web.r*0.77 + 0.187*face);
    vec3 etch = (scuff.gbr*0.058 + web.gba*0.03) * (0.19 + frost*1.72 + rind*8.2) * wear;
    etch += vec3(-0.021,0.013,0.019)*abrasion;
    // Keep micro-normal perturbations off the silhouette. At a glancing
    // angle they otherwise flip the reflected window over a single pixel.
    float flank = smoothstep(0.012,0.22,dot(n,eye));
    n = normalize(n+etch*flank);
    abrasion = clamp(abrasion+damage*smoothstep(-0.15,0.19,-web.a)*0.63,0.0,1.0);
    float view_cos = clamp(dot(n,eye),0.001,1.0);
    vec3 d = refract(-eye,n,1.0/IOR);
#ifdef AMBER_WATER
    float gain, wet_depth, gas_light;
    vec4 wet = fluid(p,-d,offset.x,vec3(1.0,0.63,0.19),d,gain,wet_depth,gas_light);
#endif
    vec3 back;
    float path = chord(p,d,back);
    vec3 end = p+d*path;
    vec3 far_side = end/radius;
    float a = max(dot(d,back),0.0);
    float ref = 1.0 - smoothstep(0.738,0.817,a);
    vec3 escape = refract(d,-back,IOR);
    vec3 source = room(frame*escape, frame*end);
    vec3 returned = reflect(d,back);
    vec3 last;
    float extra = chord(end,returned,last);
    float cosine = clamp(dot(returned,last),0.0,1.0);
    vec3 out_ray = refract(returned,-last,IOR);
    vec3 second = room(frame*out_ray,frame*(end+returned*extra)) *
            (0.16+1.22*smoothstep(0.69,0.85,cosine));
    float reflectance = mix(0.05,1.0,ref);
    vec4 middle = drift((p+d*path*0.47)/radius);
    vec4 lower = drift(mix(u,far_side,0.83));
    vec4 upper = drift(mix(u,far_side,0.18));
    vec4 currents = (lower + upper + middle*1.5) / 3.5;
    float depth = path * (0.63 + currents.r*1.12);
    vec3 loss = dye;
    float seam = 0.0;
    if (zoned) {
        // An older resin front, then a smaller echo against the young flow.
        // Follow the refracted chord, with the offset kept in stone space.
        float level = 0.52+0.52*middle.w;
        seam = growth_zones(level,currents.b,offset.x,vec3(1.61,1.84,1.41),vec3(0.46,0.36,0.29),loss);
    }
    vec3 beer = exp(-loss*depth);
    vec3 inside = mix(source, second * exp(-dye*extra*0.86),reflectance);
    float back_rind = smoothstep(heel.w-0.12,heel.w+0.11,dot(far_side,heel.xyz)+lower.x*0.33-0.12);
    inside *= 1.0-back_rind*0.79;
    float contact = 1.0;
    if (embedded) {
        float side = floor_at(end);
        float shade = floor_at(end+escape*0.24);
        float buried = 1.0-smoothstep(-0.12,0.085,min(side,shade));
        inside *= mix(1.0,0.113,buried);
        contact = 0.14+0.86*smoothstep(-0.046,0.192,floor_at(p));
    }
    // Forward scattering in suspension. A clear path keeps room detail.
    float flash = pow(1.0-abs(0.79-a),14.0);
    float redisperse = max(0.0,dot(frame * returned, normalize(vec3(0.32,0.68,-0.71))));
    vec3 sap = exp(-dye*(0.39*depth+0.16));
    float pool = 0.017 + 0.046*currents.r + 0.174*flash + 0.11*redisperse*ref;
    vec3 color = inside * beer + sap*pool*vec3(1.0,0.72,0.21);
    // Warm caustic at the lower shoulder. Suspended matter redirects
    // this light along a shorter path than the full transmitted chord.
    vec3 lit = frame * mix(u,far_side,0.38);
    float beam = 1.0 - smoothstep(0.0,1.04,length((lit.xy+vec2(-0.12,0.39))*vec2(0.78,1.17)));
    float ruby = smoothstep(0.73,1.32,dye.r*radius.z);
    vec3 gold = vec3(1.19,0.53,0.116) * exp(-dye*path*0.096);
    color *= (0.49 + 0.73*beam);
    color += gold * (0.078+0.19*ruby+0.25*currents.r*currents.r) * (beam*beam+0.17*flash);
    // Narrow, warped changes in viscosity are most legible in clear sap.
    // They sit at several depths and split at chips as the stone turns.
    float veil = 0.73*shine(middle.w-0.116,0.016,0.058)+0.57*shine(lower.w+0.37,0.018,0.082);
    float thread = shine(upper.w+0.11,0.002,0.031);
    float flow = (guest==0 ? 0.79 : 0.196) * (0.38+upper.r);
    color *= 1.0-flow*0.47*smoothstep(0.22,0.79,middle.w + 0.226*lower.r);
    color += gold*flow*(0.197*veil+0.146*thread)*smoothstep(0.16,0.69,upper.b);
    float side_light = 1.0-smoothstep(0.02,0.875,length((lit.xy+vec2(-0.24,0.33))*vec2(1.24,1.34)));
    color += vec3(1.06,0.71,0.192)*exp(-dye*0.145*depth)*0.281*side_light*side_light;
    float foam = clamp(milk*(lower.y*0.32 + middle.y*0.52 + upper.y*0.83),0.0,0.926);
    vec3 cream = vec3(0.58,0.427,0.176) * exp(-dye*depth*max(0.044,0.24-0.18*upper.y));
    float bone = (0.32+currents.z*0.57+0.32*beam+0.54*currents.x);
    bone *= 0.77+0.36*upper.r+0.16*scuff.r+0.12*side_light;
    color = mix(color,cream*bone,foam);
    if (zoned) {
        float line = shine(middle.w+0.216,0.003,0.025)+0.57*shine(upper.w+0.169,0.006,0.029);
        color = mix(color,vec3(0.88,0.61,0.26)*sap,0.36*seam);
        color += gold*(0.17+0.49*currents.b)*line;
    }
    if (resin_hue==4) {
        color = color*vec3(0.76,0.76,0.89)+vec3(0.015,0.058,0.013)*beam;
    } else if (resin_hue==5) {
        // A densely dispersed, opaque emulsion. No back-wall signal.
        vec3 wn = frame*n;
        float diffuse = max(0.0,dot(wn,normalize(vec3(-0.46,0.74,0.53))));
        float scatter = 0.51+0.24*upper.r+0.19*currents.z+0.13*scuff.r+0.09*web.b;
        vec3 ivory = mix(vec3(0.73,0.54,0.33),vec3(1.0,0.96,0.88),clamp(scatter+0.24*upper.y,0.0,1.0));
        color = ivory*(0.17+0.41*diffuse+0.14*scatter+0.12*beam);
    } else if (resin_hue==6) {
        // Dense black centre. Only the thin lip transmits russet light.
        float limb = smoothstep(0.66,1.0,length(u.xy));
        float thickness = min(depth,0.06+0.83*view_cos*view_cos);
        vec3 window = exp(-dye*thickness)*vec3(0.86,0.37,0.14);
        color = vec3(0.002,0.0016,0.0027)*(0.87+currents.r)+window*limb*(0.43+0.68*beam+0.38*flash);
    } else if (resin_hue==7) {
        // The Simeto absorption curve, plus longer-wavelength scattering
        // in the body. The thinner parting stays a cooler garnet than Cherry.
        color = color*vec3(0.68,0.24,0.87)+vec3(0.056,0.0025,0.019)*(0.36+1.66*beam+0.47*currents.r);
    }
    float visible = path;
#ifdef AMBER_CLEAR
    if (iris) {
        vec3 pp = p/radius;
        vec3 dd = d/radius;
        float reach = path*length(dd);
        float lod = clamp(log2(max(1.0,430.0*length(fwidth(pp)))),0.0,4.0);
        vec4 silk = iris_veil(veils,etchings,2.0,vec3(0.8,0.6,0.38),1.37,pp+vec3(0,1,0),
            normalize(dd),reach,vec3(1,0,0),offset.x,true,lod);
        color = mix(color,silk.rgb*exp(-dye*depth*0.15),0.74*silk.a);
    }
    if (living) {
        // Two moving sheets in separate currents. A turn changes their
        // parallax even at a frozen time, while the resin skin stays still.
        float t = tide_phase>=0.0 ? tide_phase : TIME;
        float q = mix(u.x,far_side.x,0.35);
        float wave = 0.22*sin(3.41*q+1.41*t+offset.x*6.28)+0.125*sin(5.3*q-1.17*t);
        float primary = middle.w+wave+0.13*cos(t*0.79)+0.11;
        float echo = lower.w+0.19*sin(q*5.4-0.91*t)+0.14*sin(0.63*t)-0.25;
        float fringe = 0.58*shine(primary-0.047,0.002,0.012)+0.43*shine(primary+0.058,0.003,0.021);
        float crest = 0.79*shine(primary,0.004,0.045)+0.38*shine(echo,0.004,0.027)+fringe;
        float veil_light = 0.29*shine(primary,0.028,0.23)+0.13*shine(echo,0.036,0.22);
        color += vec3(1.41,0.65,0.072)*exp(-dye*depth*0.077)*(crest+veil_light)*(0.57+currents.b);
    }
#else
#ifdef AMBER_WATER
    if (wet.a>0.0 && wet_depth<path) {
        vec3 transmission = exp(-dye*wet_depth*0.48);
        color = mix(color,color*gain*0.75+transmission*(wet.rgb+vec3(gas_light)),wet.a);
        visible = wet_depth;
    }
#else
    if (guest>0) {
        color = with_fossil(p,d,path,color,clamp(milk*upper.y,0.0,1.0),visible);
    }
#endif
#endif
    if ((!on_bone || tide.w>0.0) && resin_hue!=5 && resin_hue!=6) color = suspend(p,d,visible,color);
    vec3 key = frame*n;
    float sun = max(0.0,dot(key,normalize(vec3(-0.5,0.76,0.45))));
    float rind_value = clamp(0.44+web.b*0.83+scuff.g*0.91+web.a*1.52+scuff.r*0.58,0.0,1.0);
    float crazing = shine(web.r+0.35*scuff.g,0.006,0.023);
    vec3 old = mix(vec3(0.023,0.009,0.003),vec3(0.378,0.168,0.061),rind_value*rind_value);
    old *= (0.31+sun*0.91)*(1.0-0.64*crazing);
    color *= 1.0-0.43*smoothstep(-0.181,0.01,face);
    color = mix(color,old+color*0.096,rind);
    color += vec3(0.138,0.094,0.051)*abrasion*(0.09+0.58*sun+0.31*frost);
    if (resin_hue==8) {
        // Simeto's blue fluorescence catches the sunlit, sloping shore.
        float lit_side = smoothstep(0.14,0.96,dot(key,vec3(-0.64,0.72,0.23)));
        float shore = smoothstep(0.31,0.87,length(u.xy));
        float skylight = smoothstep(-0.26,0.79,key.y-0.31*key.x+0.24*scuff.b);
        float intensity = max(lit_side*(0.79+0.47*scuff.b+0.27*web.r),0.85*skylight*shore);
        float froth = smoothstep(-0.13,0.22,scuff.b-0.064+0.18*(web.y+0.5));
        vec3 blue = mix(vec3(0.018,0.123,0.64),vec3(0.083,0.412,0.95),froth);
        color += blue*(0.83*intensity*intensity)*(1.0-rind);
    }
    if (irid_area>0.0) {
        vec3 pole = normalize(vec3(-0.62,0.32,0.74));
        vec2 fan = vec2(0.5-0.5*dot(pole,normalize(u)),irid_area*0.68);
        color += rainbow(fan,u.xy*2.9+u.z,view_cos,scuff.rgb+0.5,offset.y,resin_hue==5 ? 0.92 : 0.47)*(1.0-rind);
    }
    vec3 reflected = frame*reflect(-eye,n);
    float fresnel = 0.045 + 0.83 * pow(1.0-view_cos, 5.0);
    float blur = 0.014 + wear*(0.021 + frost*0.095 + rind*0.24);
    vec3 highlight = studio(reflected,blur) * (1.0-0.96*rind) * (1.0-0.64*frost);
    // Retain a continuous warm sliver under the grazing reflection.
    fresnel *= 0.89+0.11*flank;
    ALBEDO = max(vec3(0.0), mix(color,highlight,fresnel))*contact;
}

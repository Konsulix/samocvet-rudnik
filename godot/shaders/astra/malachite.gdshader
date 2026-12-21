shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

// UV and UV2.x are solid coordinates, UV2.y selects the growth habit.
// COLOR carries the age offset, polish, exposed fracture and local seed.
uniform sampler2D ribbon : repeat_enable, filter_linear_mipmap;
uniform sampler2D rind : repeat_enable, filter_linear_mipmap;
uniform sampler3D surrounds : filter_linear, repeat_disable;
uniform vec3 volume_origin;
uniform float volume_scale;
uniform vec4 bulbs[9];
uniform int eyes;
uniform int palette;
uniform float phase;
uniform float scale_b;
uniform float patina;
uniform float injury;
uniform float warmth;

varying vec3 site;
varying vec3 axis;
varying vec3 q;
varying flat int habit;
varying flat mat3 frame;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = VERTEX;
    axis = NORMAL;
    q = vec3(UV,UV2.x);
    habit = int(round(UV2.y));
}

// Successive fronts round off the saddle between two growing kidneys.
// Tiny centres only influence their immediate neighbourhood.
float age(vec2 p) {
    float a = 8.0;
    for (int i=0; i<9; i++) {
        if (i>=eyes) break;
        vec4 b = bulbs[i];
        vec2 d = p-b.xy;
        float v = length(vec2(d.x+b.w*d.y,d.y*(1.0-b.w*0.52)))-b.z;
        float k = 0.091+0.12*max(0.0,v);
        float h = max(0.0,1.0-abs(a-v)/k);
        a = min(a,v)-0.25*k*h*h;
    }
    return a;
}

vec3 carbonate(float x) {
    vec3 lo = vec3(0.0007,0.0064,0.0038);
    vec3 green = vec3(0.0048,0.149,0.056);
    vec3 pale = vec3(0.197,0.591,0.288);
    if (palette==1) {
        lo = vec3(0.003,0.042,0.021);
        green = vec3(0.032,0.283,0.116);
        pale = vec3(0.544,0.784,0.543);
    } else if (palette==2) {
        lo = vec3(0.001,0.007,0.008);
        green = vec3(0.003,0.12,0.091);
        pale = vec3(0.055,0.462,0.265);
    }
    vec3 body = mix(lo,green,smoothstep(0.0,0.61,x));
    body = mix(body,pale,smoothstep(0.57,1.0,x));
    body.r += warmth*body.g*0.044;
    body.b *= 1.0-0.18*warmth;
    return body;
}

#include "res://shaders/astra/malachite_legend.gdshaderinc"

// A hairline from a broken rim; a second branch dies out in the
// interior. Its path runs in the solid, so both faces share the split.
vec2 fissure(vec2 warp, vec2 grit) {
    if (injury<0.01) return vec2(0.0);
    vec2 p = (habit==2 || habit==3) ? q.xy : site.xy-vec2(0.0,0.58);
    float tilt = 0.94*sin(3.1*phase+0.51);
    float crosscut = p.x+tilt*p.y-0.31*cos(4.0*phase);
    crosscut += 0.035*abs(2.0*sin(9.6*p.y+phase))-0.09*abs(p.y);
    float d = crosscut+0.16*warp.r+0.043*grit.y;
    float branch = d+0.66*(p.y-0.41)+0.026*grit.x;
    float reach = 0.85-1.56*injury;
    float strength = smoothstep(reach-0.15,reach+0.12,p.y);
    float fork = smoothstep(reach+0.13,reach+0.47,p.y)*(1.0-smoothstep(0.37,0.48,p.y));
    float size = 0.002+injury*0.012;
    float chip = abs(d);
    float gap = strength*(1.0-smoothstep(size*0.16,size+0.009,chip));
    gap = max(gap, fork*(1.0-smoothstep(0.0,size+0.005,abs(branch))));
    float edge = (1.0-smoothstep(0.0,0.018+size,abs(d+size*1.3)))*strength;
    return vec2(gap,edge);
}

void fragment() {
    vec3 n = normalize(axis);
    vec3 view = transpose(frame)*VIEW;
    vec3 reflect_dir = reflect(-view,n);
    float buff = COLOR.g;
    float chip = COLOR.b;
    vec2 k = vec2(q.x+0.63*q.z,q.y-0.49*q.z);
    vec4 stone = texture(rind,k*0.38+vec2(COLOR.a,phase));
    vec4 fine = texture(rind,k*1.29+phase);
    vec2 warp = stone.rg-0.5;
    float tooth = stone.b-0.57;
    float frost = fine.b-0.57;
    float peel = 0.0;
    float flow;
    float raw = 1.0-buff;
    float weathered = 0.0;
    float bend = 0.0;
    float weight = 1.0;
    vec2 silk = k;
    float ring = 0.0;

    if (habit==2) {
        vec2 xy = q.xy + warp*0.138 + vec2(0.074,-0.05)*(q.z-0.606);
        xy += 0.018*(fine.rg-0.5);
        // Parallel layers on a river cut, concentric layers around a
        // variable number of cores on the other cuts.
        if (eyes==0) {
            flow = xy.y+0.24*xy.x+0.16*sin(xy.x*4.3+phase)+0.085*sin(6.7*xy.x+xy.y*2.35);
            flow += 0.25*length(xy+vec2(0.32,0.18));
        } else {
            flow = age(xy);
        }
        flow += 0.007*tooth+0.004*frost;
        float edge = smoothstep(0.76,1.01,length(q.xy)+0.08*warp.x);
        // A polished slice keeps its old, coarse skin on the back.
        // Through a chip there is still a glimpse of the original bands.
        weathered = raw*(1.0-smoothstep(-0.41,0.54,q.z))*(1.0-0.84*chip);
        weight = 1.0-0.65*weathered;
        peel = mix(0.13,0.49,edge)*raw+0.28*weathered;
        ring = flow*scale_b+phase;
        silk = vec2(1.13*xy.x+0.77*xy.y,flow);
    } else if (habit==3) {
        vec3 p = q+vec3(warp.x,warp.y,0.0)*0.164;
        float lat = p.y+0.124*sin(p.x*4.3+phase+0.79*p.z)+0.18*p.x*p.z;
        float arc = length(vec2(p.x+0.19,p.y+0.17))-0.54;
        flow = min(arc,lat+0.39)+0.14*p.z+0.009*tooth;
        ring = flow*scale_b*0.81+phase;
        silk = vec2(q.x+0.65*q.z,flow);
    } else if (habit==5) {
        float curl = length(q.xz);
        flow = 0.56*q.y+0.43*curl+0.085*warp.y+0.068*q.x+0.039*q.z+0.012*tooth;
        ring = flow*0.71+phase;
        weight = mix(0.59,1.0,buff);
        silk = vec2(q.x+q.z+0.34*curl,q.y);
        peel = raw*0.06;
    } else if (habit==4) {
        // Malachite replacing a tabular azurite. The old cleavage controls
        // the attachment of new fibres. A break cuts across both structures.
        vec2 face = vec2(q.x+0.43*q.z,q.y-0.13*q.x);
        float fan = length(vec2(face.x*0.36,0.55*face.y+0.42));
        flow = 0.67*fan+0.24*face.y+0.146*warp.y+0.012*tooth;
        ring = flow*0.56+COLOR.r*0.49+phase;
        weight = 0.51+0.27*buff;
        bend = -0.07;
        silk = vec2(0.29*face.x+0.017*face.y+0.023*warp.y,face.y*0.35);
        peel = 0.19*raw;
    } else if (habit==1 || habit==6) {
        float twist = q.y*6.8+COLOR.a*4.1;
        float edge = 0.18*q.x+0.29*q.z;
        float layer = q.y+0.034*sin(twist+q.x*1.8-1.3*q.z)+0.032*edge;
        float tube = length(q.xz)+0.21*q.y;
        flow = 0.78*layer+0.34*tube+0.083*warp.x+0.014*tooth;
        if (habit==6) flow = 0.47*layer+0.74*tube+0.093*warp.x+0.011*frost;
        ring = flow*0.41+COLOR.r*1.31+phase;
        weight = mix(0.52,0.97,buff);
        bend = 0.08;
        silk = vec2(q.x*0.67+q.z*0.47+0.031*warp.y,q.y*1.92);
        peel = raw*0.16;
    } else {
        float rise = q.y+0.18*q.x-0.30*q.z;
        float distance_v = length(vec3(q.x+0.31,q.y+0.58,q.z-0.69));
        flow = 0.49*rise+0.47*distance_v+0.18*warp.x+0.063*warp.y;
        flow += 0.017*tooth+0.008*frost;
        ring = flow*0.19+COLOR.r*1.17+phase;
        weight = 0.53+0.29*buff;
        bend = 0.16;
        silk = vec2(q.x+0.38*q.z+q.y*0.24+0.12*warp.y,q.y-q.z*0.32);
        peel = 0.13*raw;
    }

    vec4 broad = texture(ribbon,vec2(ring,0.31*flow+0.18*COLOR.r));
    vec4 thin = texture(ribbon,vec2(2.77*ring+0.032*warp.y,0.47*flow));
    vec4 fibre = texture(ribbon,silk*vec2(1.16,0.49)+COLOR.a);
    float lamina = 0.67*broad.r+0.25*broad.g+0.18*thin.r-0.022;
    float body = mix(0.24+0.36*COLOR.r+0.39*warp.y,lamina,weight);
    float thread = (fibre.b-0.5)+0.48*(fibre.a-0.5);
    float nap = 0.55+0.45*sin(5.2*silk.x+2.6*warp.x+3.1*reflect_dir.x);
    float satin = pow(clamp(1.0-abs(dot(normalize(vec3(0.26,0.96,0.13)),reflect_dir)),0.0,1.0),5.0);
    float silk_flash = satin*(0.39+0.61*nap);
    body += raw*(0.31*tooth+0.15*frost+0.24*thread+0.13*silk_flash);
    body += buff*(0.083*tooth+0.053*frost+0.052*thread);
    body += chip*(0.25+0.34*thread);
    body += weathered*(0.29*warp.x+0.18*thread+0.16*tooth-0.018);
    if (habit==4) body += 0.27*thread+0.051*q.y-0.063;
    if (habit==5) {
        float lip = 1.0-smoothstep(0.018,0.092,abs(q.y-1.0));
        float stria = 0.5+0.5*sin(q.y*262.0+3.1*warp.y);
        body = mix(body,0.71+0.23*stria+0.12*thread,lip*0.82);
    }
    vec3 albedo = carbonate(body);
    float worn = smoothstep(0.32,0.81,0.34*stone.r+0.49*fine.g+0.38*tooth);
    float stain = min(1.0,peel*patina*(0.13+worn*1.53));
    vec3 skin = mix(vec3(0.016,0.027,0.011),vec3(0.091,0.112,0.048),stone.b);
    albedo = mix(albedo,skin,stain);
    float crack = stone.a*smoothstep(0.29,0.67,fine.r+0.27*tooth);
    vec2 split = fissure(warp,fine.rg-0.5);
    float broken = max(split.x,injury*min(1.0,2.77*crack+1.23*fine.a));
    albedo = mix(albedo,carbonate(0.81+0.13*thread),split.y*0.78);
    albedo *= (1.0-0.91*broken)*(1.0-0.36*raw*crack);
    float grain = 0.94+0.64*frost+0.39*tooth+0.22*thread;
    albedo *= mix(1.0,grain,raw);
    float ao = 1.0;
    if (volume_scale>0.0) {
        vec3 probe = (site-volume_origin)*volume_scale+0.5;
        vec2 close = texture(surrounds,probe+n*0.119*volume_scale).rg;
        vec2 far_probe = texture(surrounds,probe+(n*0.185+vec3(0,0.056,0))*volume_scale).rg;
        ao = 1.0-0.795*clamp(0.72*close.r+0.91*close.g+0.53*far_probe.r+0.65*far_probe.g,0.0,1.0);
    }
    vec3 bump = frame*vec3(thread+0.55*frost,tooth-0.61*frost,0.55*tooth+frost);
    bump -= dot(bump,NORMAL)*NORMAL;
    float relief = mix(0.36+bend,0.044,buff)+0.45*chip+0.16*broken;
    NORMAL = normalize(NORMAL+bump*relief);
    float edge_sheen = pow(1.0-max(0.0,dot(NORMAL,VIEW)),3.0)*raw;
    vec3 sheen = edge_sheen*vec3(0.008,0.059,0.033)+albedo*silk_flash*(0.26+raw*0.55);
    float rough = clamp(0.59-0.376*buff+0.075*tooth+0.094*frost+0.19*stain+0.22*broken,0.18,0.94);
    float specular = 0.24+0.15*buff;
    if (habit==2) {
        rough = max(rough,0.29+0.07*tooth+0.06*thread)+0.089*weathered;
        specular = 0.24-0.092*buff;
    }
    float metal = 0.0;
    tell_story(view,warp,frost+0.43*thread,lamina,ring,flow,albedo,sheen,rough,metal,specular,NORMAL);
    ALBEDO = albedo*ao;
    EMISSION = sheen*ao;
    ROUGHNESS = min(rough,1.0);
    METALLIC = metal;
    SPECULAR = specular*ao;
}

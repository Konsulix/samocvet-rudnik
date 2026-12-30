// Coordinates are attached to the fossil. The animal is a signed distance
// volume, never a camera-facing image. Only the thin wing membranes are
// parametric patches, tilted and cambered independently.
#include "res://shaders/astra/amber_volume.gdshaderinc"
uniform sampler2D veins : filter_linear_mipmap, repeat_disable;
uniform vec4 wing_span[4];
uniform vec3 wing_side[4];

vec3 carapace(vec3 p, vec3 d, vec3 n, vec3 mat, float depth) {
    vec3 light = normalize(vec3(-0.49,0.72,0.48));
    vec3 edge = normalize(vec3(0.43,0.32,-0.87));
    vec3 normal = frame * attitude * n;
    vec3 dir = frame * attitude * d;
    vec3 r = reflect(dir,normal);
    float value = max(0.0,dot(normal,light));
    float spec = pow(max(0.0,dot(r,light)),22.0);
    float rim = pow(1.0-clamp(-dot(d,n),0.0,1.0),2.2);
    float spot = max(0.0,dot(normal,edge));
    float grit = textureLod(fields, p.xy*1.3+p.z*0.41, 1.0).a;
    vec3 stain = mix(vec3(0.055,0.085,0.081),vec3(0.43,0.213,0.042),mat.b);
    vec3 body = stain * (0.18+0.89*value + spot*0.24) * (mat.r*mat.r+0.055) * (0.65+0.69*grit);
    body += vec3(0.91,0.77,0.62) * mat.g * (0.73*spec + 0.093*rim + 0.32*pow(spot,5.0));
    if (guest==1) {
        body += mix(vec3(0.031,0.112,0.178),vec3(0.271,0.179,0.061),tint)*mat.g*mat.g*(value+0.52*rim);
    } else if (guest==2) {
        vec3 green = mix(vec3(0.019,0.032,0.007),vec3(0.42,0.25,0.032),mat.b*mat.b);
        body = green*(mat.r+0.15)*(0.35+value+0.47*grit);
        body += vec3(0.166,0.14,0.021)*(rim*0.23+spot*0.84+spec*0.27);
    } else if (guest==3) {
        vec3 pattern = textureLod(fields,p.xy*0.71+p.z*0.41,1.0).rgb;
        float bar = sin(48.0*p.y + 16.0*p.x*p.x + 3.6*pattern.r + pattern.g);
        float patches = smoothstep(0.12,0.85,bar) * smoothstep(0.43,0.76,pattern.g);
        float spots = smoothstep(0.68,0.83,pattern.b + 0.16*bar);
        vec3 bronze = vec3(0.37,0.193,0.068)*(0.55*patches+0.69*spots+0.074);
        body += bronze * (0.35+value+0.27*rim)*(1.0-smoothstep(0.39,0.55,p.y));
        body += vec3(0.069,0.057,0.023)*pow(value,4.0)*(0.41+grit);
    } else if (guest==4) {
        vec3 bark = mix(vec3(0.036,0.052,0.019), vec3(0.32,0.157,0.048),mat.b);
        body = bark*(0.14+value*0.89)*(mat.r+0.089)*(0.41+grit);
        body += vec3(0.31,0.17,0.033)*(spot*0.57+rim*0.102+spec*0.43);
    } else if (guest==5) {
        vec3 marks = textureLod(fields, p.xy*0.8+p.z*0.27, 1.0).rgb;
        float mottle = smoothstep(0.41,0.92,marks.g*marks.r+marks.b*0.23);
        vec3 hide = mix(vec3(0.019,0.041,0.061),vec3(0.56,0.49,0.37),mat.r*mat.b);
        float bounce = 0.39*max(0.0,dot(normal, normalize(vec3(0.21,-0.87,0.54))));
        body = hide*(0.24+0.91*value+bounce)*(0.77+0.52*grit) + vec3(0.053,0.049,0.042)*mottle;
        body += vec3(0.67,0.57,0.41)*(0.11*spec+0.077*rim+0.152*spot);
    }
    return body * exp(-dye*depth*0.68) + vec3(0.009,0.002,0.0008)*depth;
}

vec3 insect_wings(vec3 o, vec3 d, float until, float pixel, vec3 color) {
    for (int i=0; i<4; i++) {
        vec3 base = vec3((i%2 == 0 ? -0.06 : 0.06),i<2 ? 0.26 : 0.166,0.05);
        vec3 a = wing_span[i].xyz;
        vec3 b = wing_side[i];
        vec3 n = cross(a,b);
        float len = wing_span[i].w;
        vec3 p = o-base;
        float z = dot(p,n);
        float dz = dot(d,n);
        if (abs(dz)<0.012) { continue; }
        float t = -z / dz;
        float x = dot(p+t*d,a)/len;
        float camber = (i%2 == 0 ? -0.18 : 0.14);
        float k = camber*(1.0-2.0*x);
        // Newton step to the gently cupped membrane.
        t += camber*x*(1.0-x) / (dz - clamp(k*dot(a,d)/len,-0.8*abs(dz),0.8*abs(dz)));
        if (t <= 0.0 || t >= until) { continue; }
        vec3 q = p+t*d;
        vec2 st = vec2(dot(q,a)/len,dot(q,b)+0.25);
        if (st.x<=0.0 || st.x>=1.0 || st.y<=0.0 || st.y>=0.5) { continue; }
        st.y += i<2 ? 0.0 : 0.5;
        float lod = clamp(log2(820.0*pixel / sqrt(abs(dz))), 0.0, 5.0);
        vec4 m = textureLod(veins,st,lod);
        vec3 wn = normalize(n-k*a);
        float glint = pow(abs(dot(frame * attitude * wn,normalize(vec3(-0.31,0.37,0.91)))),21.0);
        float bar = smoothstep(0.69,0.84,st.x) * (1.0-smoothstep(0.818,0.966,st.x));
        float ink = clamp(1.47*m.g + (0.62+0.184*tint)*m.b + 0.25*tint*bar*m.r,0.0,m.r);
        vec3 light = vec3(0.014,0.005,0.001) + vec3(0.211,0.116,0.051)*glint*(m.r-m.g);
        light *= exp(-dye*t*size*0.81);
        color = mix(color,light,ink);
        color += vec3(0.05,0.048,0.049)*glint*m.a*(m.r-m.g);
    }
    return color;
}

vec3 with_fossil(vec3 p, vec3 ray, float path, vec3 color, float mist, out float visible) {
    vec3 origin = transpose(attitude)*(p-anchor)/size;
    vec3 d = transpose(attitude)*ray;
    float end = path/size;
    vec3 at = origin - d*dot(origin,d);
    float pixel = clamp(length(fwidth(at))*0.61,0.0006,0.035);
    vec3 o = origin-pivot;
    vec3 inv = mix(vec3(-1),vec3(1),step(vec3(0),d)) / max(abs(d),vec3(0.00001));
    vec3 shift = guest==5 ? vec3(0.0,flex) : vec3(flex.x,0.0,flex.y);
    vec3 box = extent+abs(shift);
    vec3 t0 = (-box-o)*inv;
    vec3 t1 = (box-o)*inv;
    vec3 a = min(t0,t1);
    vec3 b = max(t0,t1);
    float start = max(0.0,max(a.x,max(a.y,a.z)));
    float finish = min(end,min(b.x,min(b.y,b.z)));
    vec3 dx = 0.5 / extent;
    float closest = 1.0;
    float picked = end;
    float t = start;
    if (finish>start) {
        for (int i=0; i<17; i++) {
            vec3 q = o+d*t;
            float along = guest==5 ? q.x : q.y;
            q += shift * (along*along-0.18);
            float dist = field(0.5 + q*dx);
            if (dist<closest) {
                closest = dist;
                picked = t;
            }
            if (dist < 0.0004) { break; }
            t += max(guest>=4 ? 0.014 : 0.006,dist*0.96);
            if (t>finish) { break; }
        }
    }
    float coverage = 1.0-smoothstep(0.0005, 0.8*pixel+0.0014, closest);
    vec3 under = color*(1.0 - 0.124*(1.0-smoothstep(0.002,0.086,closest)));
    if (coverage>0.0) {
        vec3 q = o+d*picked;
        float along = guest==5 ? q.x : q.y;
        q += shift * (along*along-0.18);
        vec3 tex = 0.5 + q*dx;
        vec3 n = gradient(tex,dx);
        float change = 2.0*along*dot(shift,n);
        n = normalize(n+(guest==5 ? vec3(change,0.0,0.0) : vec3(0.0,change,0.0)));
        vec3 mat = textureLod(amber_fossil,tex,0.0).gba;
        vec3 solid = carapace(q+pivot,d,n,mat,picked*size);
        under = mix(under,solid,coverage);
        end = picked;
    }
    if (guest==1) {
        under = insect_wings(origin,d,end,pixel,under);
    }
    visible = end*size;
    return mix(under,color,0.015+0.013*min(end*size,1.0)+0.29*mist);
}

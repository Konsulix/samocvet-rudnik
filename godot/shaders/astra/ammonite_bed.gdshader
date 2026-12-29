shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D tide : filter_linear_mipmap, repeat_enable;
uniform sampler2D outcrop : filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D footprint : filter_linear, repeat_disable;
uniform mat3 turn;
uniform vec2 offset;
uniform float field;
uniform bool ochre;

varying vec3 site;
varying vec3 plane;
varying flat mat3 frame;

void vertex() {
    site=transpose(turn)*VERTEX;
    plane=transpose(turn)*NORMAL;
    mat3 m=mat3(MODELVIEW_MATRIX)*turn;
    frame=mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

void fragment() {
    vec3 n=normalize(plane);
    vec3 q=site*0.52+offset.xyx;
    vec3 w=n*n;
    w*=w;
    w/=dot(w,vec3(1.0));
    vec3 rock=texture(outcrop,q.zy).rgb*w.x+texture(outcrop,q.xz).rgb*w.y+texture(outcrop,q.xy).rgb*w.z;
    vec2 x=texture(relief,q.zy).rg-0.5;
    vec2 y=texture(relief,q.xz).rg-0.5;
    vec2 z=texture(relief,q.xy).rg-0.5;
    vec3 bump=vec3(0.0,x.y,x.x)*w.x+vec3(y.x,0.0,y.y)*w.y+vec3(z,0.0)*w.z;
    vec2 p=q.xy+q.z*vec2(0.83,0.69);
    vec4 seam=texture(tide,p*0.69);
    vec4 grain=texture(tide,p*2.88+offset);
    float exposed=smoothstep(0.45,0.85,COLOR.r+0.38*(seam.b-0.5));
    float shale=site.z+0.13*site.y+0.058*site.x+0.13*seam.r+0.039*grain.b;
    float layer=0.5+0.5*cos(68.0*shale);
    float deposit=0.69+0.28*layer+0.31*seam.g;
    float tone=0.24*seam.b+0.12*grain.b+0.28*seam.r+1.83*(rock.g-0.36)+0.126;
    vec3 lo=vec3(0.017,0.02,0.026);
    vec3 hi=vec3(0.112,0.127,0.126);
    vec3 rind=vec3(0.156,0.095,0.051);
    if (ochre) {
        lo=vec3(0.061,0.037,0.024);
        hi=vec3(0.344,0.252,0.157);
        rind=vec3(0.227,0.119,0.049);
    }
    vec3 body=mix(lo,hi,smoothstep(0.11,0.89,tone));
    float rust=smoothstep(0.54,0.87,0.65*seam.r+0.57*grain.r-0.16*exposed);
    body=mix(body,rind,rust*0.51);
    body+=hi*max(0.0,rock.r-0.56)*0.89;
    body*=mix(0.76,deposit,exposed)*(0.57+0.8*grain.g);
    float joint=shale+0.32;
    float parting=1.0-smoothstep(0.005,0.021,abs(joint));
    body*=1.0-0.68*parting;
    body*=1.0-0.44*grain.a-0.23*seam.a;
    body+=hi*0.52*smoothstep(0.77,0.96,grain.a)*smoothstep(0.34,0.72,seam.b);
    float shadow=texture(footprint,site.xy/field+0.5).r;
    float contact=1.0-smoothstep(0.046,1.0,shadow)*0.921*smoothstep(-0.19,-0.01,site.z);
    vec3 grit=vec3(grain.gb,seam.g)-0.5;
    NORMAL=normalize(NORMAL+frame*(bump*1.89+0.33*grit));
    ALBEDO=body*contact*COLOR.g*COLOR.b;
    SPECULAR=0.15*contact;
    ROUGHNESS=0.87+0.09*seam.g;
}

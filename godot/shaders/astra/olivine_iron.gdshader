shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D grit_map : repeat_enable, filter_linear_mipmap;
uniform mat3 iron_inv;
uniform float phase;
varying vec3 site;
varying flat mat3 frame;

void vertex() {
    mat3 m=mat3(MODELVIEW_MATRIX)*transpose(iron_inv);
    frame=mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site=iron_inv*VERTEX;
}

// Intersecting lamellae in the alloy. Suppress the finer etched lines
// when their pitch becomes smaller than a pixel of the game card.
float etch(float x, float spacing, float k) {
    float q=x*spacing;
    float width=clamp(fwidth(q),0.008,0.5);
    float stripe=abs(fract(q+0.094*sin(x*17.4))-0.5);
    return (1.0-smoothstep(k-width,k+width,stripe))*(1.0-smoothstep(0.25,0.50,width));
}

void fragment() {
    float key=COLOR.r;
    vec3 n=normalize(NORMAL);
    vec3 slots=transpose(frame)*n;
    vec3 w=slots*slots; w=w*w; w/=dot(w,vec3(1));
    vec3 p=site+vec3(phase);
    vec3 crust=texture(grit_map,p.xy*0.68).rgb*w.z+texture(grit_map,p.zy*0.86).rgb*w.x+
            texture(grit_map,p.xz*0.86).rgb*w.y;
    vec3 detail=texture(grit_map,p.xy*1.14+vec2(0.38,0.21)).rgb;
    float a=dot(p.xy,vec2(0.39,0.921));
    float b=dot(p.xy,vec2(-0.88,0.475));
    float c=dot(p.xy,vec2(-0.65,-0.76));
    float lines=etch(a,9.0,0.082)+0.41*etch(b,22.0,0.074)+0.51*etch(c,16.0,0.107);
    float alloy=0.46*etch(b,5.1,0.22)+0.43*etch(a,6.7,0.18)+0.16*etch(c,8.3,0.31);
    vec3 bend=vec3(crust.g-0.47,detail.r-0.54,crust.b-0.45);
    vec3 normal=normalize(n+frame*(bend*0.12+vec3(0.011*alloy,-0.028*alloy,0.0)));
    vec3 r=normalize(reflect(-VIEW,normal)+frame*site*0.58);
    float bank=1.0-smoothstep(0.042,0.23,abs(r.x+0.32*r.y+0.45));
    float sky=smoothstep(-0.56,0.28,r.y-r.x*0.27);
    float silk=1.0-smoothstep(0.025,0.17,abs(r.y-0.37*r.x-0.26));
    float light=0.037+0.155*sky+0.37*bank+0.18*silk;
    float mark=0.48+0.47*alloy+0.31*lines+0.43*(detail.g-0.42)+0.19*(crust.g-0.51);
    vec3 metal=vec3(0.92,0.95,1.0)*light*mark;
    float strip=1.0-smoothstep(0.011,0.072,abs(r.x+0.32*r.y+0.36));
    metal+=vec3(0.72,0.87,1.0)*strip*(0.13+0.15*lines);
    float rust=smoothstep(0.54,0.89,crust.r+crust.r-crust.b+phase*0.07);
    metal=mix(metal,metal*vec3(0.63,0.39,0.17),rust*0.63);
    float key_light=max(0.0,dot(n,vec3(-0.63,0.68,0.37)));
    vec3 scale=mix(vec3(0.068,0.065,0.065),vec3(0.175,0.083,0.037),rust);
    scale*=max(0.09,crust.g*2.39+detail.r*0.63-0.51)*(0.39+key_light)*(0.47+key);
    vec3 burn=mix(scale,vec3(0.21,0.18,0.14)*light,0.32);
    metal=mix(metal,burn+metal*0.28,COLOR.b);
    ALBEDO=mix(metal,scale+0.11*metal,COLOR.g);
}

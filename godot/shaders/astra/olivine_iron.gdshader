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

// Short, tapering nickel-iron blades. Each row terminates against the
// next grain. A finer rim on one side flashes as the cut is turned.
vec2 blade(vec2 xy, float mottling) {
    float row=floor(xy.y);
    float h=fract(row*0.75487766+0.423);
    float u=fract(xy.x+h);
    float q=fract(xy.y)-0.50;
    float a=abs(q+0.19*(h-0.5)+0.12*(u-0.5));
    float width=(0.08+0.28*h)*smoothstep(0.0,0.23,u)*(1.0-smoothstep(0.39,0.89,u));
    float filter_width=clamp(fwidth(xy.y),0.017,0.5);
    float edge=a-width;
    float ink=1.0-smoothstep(-filter_width,filter_width,edge);
    float border=1.0-smoothstep(0.0,0.043+filter_width,abs(edge));
    float mask=smoothstep(0.018,0.10,width)*smoothstep(0.18,0.67,mottling);
    return vec2(ink*(h-0.37),border*0.065/(0.065+filter_width))*mask;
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
    vec2 q=p.xy+0.36*p.z*vec2(0.69,0.37);
    vec2 skew=mat2(vec2(0.83,0.56),vec2(-0.56,0.83))*q;
    vec2 main=blade(vec2(skew.x*2.7,skew.y*17.6),crust.g);
    vec2 other=blade(vec2(skew.y-skew.x*0.49,skew.x+skew.y*0.49)*vec2(3.1,25.9),detail.g);
    vec2 alloy=mix(main,other,smoothstep(0.33,0.53,crust.r+0.52*(detail.b-0.42)));
    vec3 bend=vec3(crust.g-0.47,detail.r-0.54,crust.b-0.45);
    vec3 normal=normalize(n+frame*(bend*0.146+vec3(0.13*alloy.x,-0.085*alloy.x,0.0)));
    vec3 r=normalize(reflect(-VIEW,normal)+frame*site*0.59);
    float bank=1.0-smoothstep(0.035,0.24,abs(r.x+0.32*r.y+0.45));
    float sky=smoothstep(-0.57,0.33,r.y-r.x*0.27);
    float silk=1.0-smoothstep(0.018,0.18,abs(r.y-0.37*r.x-0.26));
    float light=0.026+0.132*sky+0.29*bank+0.15*silk;
    float mark=0.71+0.54*alloy.x+0.65*alloy.y+0.63*(detail.g-0.42)+0.25*(crust.g-0.51);
    vec3 metal=mix(vec3(0.70,0.77,0.87),vec3(1.0,0.84,0.61),smoothstep(0.28,0.66,crust.r))*light*mark;
    float strip=1.0-smoothstep(0.011,0.064,abs(r.x+0.32*r.y+0.36));
    metal+=vec3(0.83,0.91,1.0)*strip*(0.11+0.48*alloy.y);
    float rust=smoothstep(0.51,0.81,crust.r+crust.r-crust.b+phase*0.06);
    metal=mix(metal,metal*vec3(0.61,0.33,0.14),rust*0.79);
    float key_light=max(0.0,dot(n,vec3(-0.63,0.68,0.37)));
    vec3 scale=mix(vec3(0.068,0.065,0.065),vec3(0.175,0.083,0.037),rust);
    scale*=max(0.09,crust.g*2.39+detail.r*0.63-0.51)*(0.39+key_light)*(0.47+key);
    vec3 burn=mix(scale,vec3(0.21,0.18,0.14)*light,0.32);
    metal=mix(metal,burn+metal*0.28,COLOR.b);
    ALBEDO=mix(metal,scale+0.11*metal,COLOR.g);
}

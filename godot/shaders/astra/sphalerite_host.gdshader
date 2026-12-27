shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

#include "res://shaders/astra/sphalerite_hull.gdshaderinc"
#include "res://shaders/astra/sphalerite_bed.gdshaderinc"

varying vec3 site;
varying flat vec3 wall;
void vertex() {
    site=VERTEX;
    wall=NORMAL;
}

void fragment() {
    vec3 p=site;
    vec3 w=pow(abs(wall),vec3(3.));
    w/=dot(w,vec3(1.));
    vec3 fine=texture(stone,p.yz*.83+phase).rgb*w.x
            +texture(stone,p.xz*.83+phase).rgb*w.y
            +texture(stone,p.xy*.83+phase).rgb*w.z;
    vec3 cracks=texture(marble,slips(p)).rgb;
    vec3 grain=texture(stone,vec2(p.x-.61*p.z,p.y+.34*p.z)*1.71+phase).rgb;
    vec3 combined=mix(fine,grain,.39);
    float bump=dot(combined,vec3(.29,.54,.17))+.58*cracks.g;
    vec3 n=normalize(NORMAL);
    vec3 a=cross(dFdy(VERTEX),n);
    vec3 b=cross(n,dFdx(VERTEX));
    float det=dot(a,dFdx(VERTEX));
    vec3 gradient=(a*dFdx(bump)+b*dFdy(bump))*sign(det);
    vec3 relief=gradient*(.016/max(abs(det),1.e-9));
    NORMAL=normalize(n-relief*min(.42/max(.01,length(relief)),1.));
    vec3 body=broken(p,combined,cracks,COLOR.r,COLOR.g);
    vec2 floor_v=floor_data(p.xz);
    float dust=1.-.81*floor_v.y*smoothstep(-.21,-.019,p.y-floor_v.x);
    float occlusion=contacts(p,-1);
    float shadow=mix(.135,1.,occlusion)*dust;
    float under=.59+.41*smoothstep(-.59,.02,p.y);
    float cut=.83+.27*COLOR.b+.86*(grain.r-.21);
    ALBEDO=body*shadow*under*cut;
    ROUGHNESS=.89+.079*COLOR.r;
    SPECULAR=.085*shadow;
    AO=.39+.61*shadow;
}

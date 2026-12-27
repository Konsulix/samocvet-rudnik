shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

#include "res://shaders/astra/sphalerite_hull.gdshaderinc"
#include "res://shaders/astra/sphalerite_bed.gdshaderinc"

varying vec3 site;
void vertex() {
    site=VERTEX;
}

void fragment() {
    // Use the undisturbed cleavage plane for projection, so fine detail
    // stays coherent over chipped triangles, even across a steep edge.
    vec3 p=site;
    vec3 w=vec3(UV.x,max(.0,1.-UV.x-UV.y),UV.y);
    vec3 fine=texture(stone,p.yz*.87+phase).rgb*w.x
            +texture(stone,p.xz*.87+phase).rgb*w.y
            +texture(stone,p.xy*.87+phase).rgb*w.z;
    vec3 cracks=texture(marble,p.zy*.61+phase).rgb*w.x
            +texture(marble,p.xz*.61+phase).rgb*w.y
            +texture(marble,p.xy*.61+phase).rgb*w.z;
    vec2 slip=vec2(p.x-.61*p.z,p.y+.54*p.z+.26*p.x);
    vec3 grain=texture(stone,slip*2.37+phase).rgb;
    vec3 chipping=texture(marble,vec2(p.x+.49*p.z,p.y-.65*p.z)*1.94+phase).rgb;
    vec3 combined=mix(fine,grain,.41);
    vec3 joints=mix(cracks,chipping,.276);
    float bump=dot(combined,vec3(.27,.57,.16))+.46*joints.g+.21*chipping.b;
    vec3 n=normalize(NORMAL);
    vec3 a=cross(dFdy(VERTEX),n);
    vec3 b=cross(n,dFdx(VERTEX));
    float det=dot(a,dFdx(VERTEX));
    vec3 gradient=(a*dFdx(bump)+b*dFdy(bump))*sign(det);
    vec3 relief=gradient*(.009/max(abs(det),1.e-9));
    NORMAL=normalize(n-relief*min(.52/max(.01,length(relief)),1.));
    vec3 body=broken(p,combined,joints,COLOR.r,COLOR.g);
    vec2 floor_v=floor_data(p.xz);
    float dust=1.-.83*floor_v.y*smoothstep(-.21,-.019,p.y-floor_v.x);
    float shade=contacts(p+vec3(-.017,.043,.018),-1);
    float shadow=mix(.123,1.,shade)*dust;
    float under=.56+.39*smoothstep(-.68,.04,p.y);
    float cut=.79+.26*COLOR.b+.86*(grain.r-.21)+.53*(chipping.g-.116);
    float rind=smoothstep(.087,.27,grain.r-.13*cracks.r);
    ALBEDO=body*shadow*under*max(.34,cut)*(.77+.36*rind);
    ROUGHNESS=.89+.079*COLOR.r;
    SPECULAR=.072*shadow;
    AO=.39+.61*shadow;
}

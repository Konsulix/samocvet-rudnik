shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/astra/obsidian_contact.gdshaderinc"
#include "res://shaders/astra/obsidian_light.gdshaderinc"
#include "res://shaders/astra/obsidian_fall.gdshaderinc"

varying vec3 local;
varying flat vec3 origin;
varying flat vec3 extent;
varying flat float pull;
varying flat mat3 frame;
varying float occlusion;

// Squared horizontal section in a unit box. This same function is
// used for displacement, normal construction and the rear interface.
float section(float y,float pinch,bool bead) {
    if (bead) {
        float v=1.0-pinch*y;
        return (1.0-y*y)*v*v;
    }
    float q=0.5+0.5*y;
    float u=1.0-q;
    float q4=q*q*q*q;
    float u4=u*u*u*u;
    float q8=q4*q4;
    float radius=0.154*(1.0-pinch*u*u)+0.846*q*q*q;
    return radius*radius*(1.0-q8*q8)*(1.0-u4*u4*u4);
}

vec3 gradient(vec3 p,float pinch,bool bead) {
    float slope=(section(p.y-0.0007,pinch,bead)-section(p.y+0.0007,pinch,bead))*357.14285;
    return vec3(p.x,slope,p.z);
}

void vertex() {
    int cell=int(UV.x+0.5);
    bool bead=(cell%2)==1;
    vec3 center;
    vec3 axes;
    float taper;
    pitch_shape(cell/2,bead,center,axes,taper);
    origin=center;
    extent=axes;
    pull=taper;
    float y=UV.y;
    vec2 radial=UV2*sqrt(max(0.0,section(y,taper,bead)));
    local=vec3(radial.x,y,radial.y);
    VERTEX=center+axes*local;
    NORMAL=normalize(gradient(local,taper,bead)/axes);
    mat3 m=mat3(MODELVIEW_MATRIX);
    frame=mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    float gap;
    occlusion=close_to_bed(VERTEX,-1,gap)*close_to_glass(VERTEX,-1);
}

// Intersect the actual revolved profile, starting inside the mesh.
// A finite cylinder and two caps bound the positive root.
float leaving(vec3 p,vec3 d,float pinch,bool bead) {
    float a=max(0.000001,dot(d.xz,d.xz));
    float b=dot(p.xz,d.xz);
    float h=b*b+a*(1.26-dot(p.xz,p.xz));
    float t=(sqrt(max(0.0,h))-b)/a;
    if (abs(d.y)>0.00001) t=min(t,(sign(d.y)-p.y)/d.y);
    float lo=0.0;
    float hi=min(t,3.0/length(d));
    for (int j=0;j<9;j++) {
        float mid=0.5*(lo+hi);
        vec3 q=p+d*mid;
        if (dot(q.xz,q.xz)>section(q.y,pinch,bead)) hi=mid;
        else lo=mid;
    }
    return 0.5*(lo+hi);
}

void fragment() {
    bool bead=(int(UV.x+0.5)%2)==1;
    vec3 n=normalize(NORMAL);
    vec3 mirror=reflect(-VIEW,n);
    float incidence=clamp(dot(n,VIEW),0.0,1.0);
    float fresnel=0.041+0.89*pow(1.0-incidence,5.0);
    vec3 inward=refract(-VIEW,n,1.0/1.49);
    vec3 d=(inward*frame)/extent;
    float path=leaving(local,d,pull,bead);
    vec3 far_point=local+path*d;
    vec3 wall=normalize(frame*(gradient(far_point,pull,bead)/extent));
    vec3 out_ray=refract(inward,-wall,1.49);
    float bounce=1.0-step(0.5,dot(out_ray,out_ray));
    vec3 travel=mix(out_ray,reflect(inward,wall),bounce);
    vec3 start=origin+far_point*extent;
    vec3 through=(vec3(0.14,0.12,0.106)+studio(travel,0.072)*0.63)*(1.0-0.68*bounce);
    through=beyond(through,start,travel*frame,12);
    vec3 density=vec3(8.63,16.9,27.2);
    vec3 body=through*exp(-density*path*(1.0+0.35*bounce));
    vec3 spec=studio(mirror,0.027)*fresnel;
    spec=spec/(1.0+0.89*spec);
    ALBEDO=(spec+(1.0-fresnel)*body)*(0.18+0.82*occlusion);
}

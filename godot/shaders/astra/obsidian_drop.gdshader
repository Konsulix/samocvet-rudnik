shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/astra/obsidian_contact.gdshaderinc"
#include "res://shaders/astra/obsidian_light.gdshaderinc"
#include "res://shaders/astra/obsidian_fall.gdshaderinc"
uniform sampler2D melt : filter_linear_mipmap,repeat_enable;

varying vec3 local;
varying flat vec3 origin;
varying flat vec4 shape;
varying flat vec4 joint;
varying flat mat3 frame;
varying float occlusion;

// The two lathed meshes meet on the narrowest section. Match the squared
// radii and their derivatives there. In the attached state a ray can
// enter through the throat and leave through the swollen end or vice versa.
float section(float axial,vec4 dims,vec4 neck) {
    if (axial<=dims.x) {
        float u=clamp(axial/dims.x,0.0,1.0);
        float q=1.0-u;
        float q4=q*q*q*q;
        float u4=u*u*u*u;
        float q8=q4*q4;
        float r=mix(neck.x,neck.w,q*q*(0.62+0.38*q));
        float residual=0.019*neck.w*neck.w*(1.0-neck.y)*(1.0-u4*u4*u4);
        return (r*r+residual)*(1.0-q8*q8);
    }
    float y=clamp((dims.y-axial)/dims.z,-1.0,1.0);
    float q=0.5+0.5*y;
    float q3=q*q*q;
    float wide=dims.w*(1.0-neck.z*y);
    float bulb=wide*wide*(1.0-y*y)*(1.0-q3*neck.y);
    return bulb+neck.x*neck.x*smoothstep(0.52,1.0,q);
}

vec3 gradient(vec3 p,vec4 dims,vec4 neck) {
    float a=section(-p.y-0.00036,dims,neck);
    float b=section(-p.y+0.00036,dims,neck);
    vec3 n=vec3(p.x,(b-a)*694.44444,p.z);
    if (dot(n,n)<0.00000000001) n=vec3(0,1,0);
    return normalize(n);
}

void vertex() {
    int cell=int(UV.x+0.5);
    int slot=cell/2;
    vec4 dims;
    vec4 neck;
    pitch_shape(slot,dims,neck);
    origin=vents[slot].xyz;
    shape=dims;
    joint=neck;
    float y=(cell%2)==1 ? dims.y-dims.z*UV.y : dims.x*(0.5-0.5*UV.y);
    if ((cell%2)==1 && UV.y==1.0 && neck.x>0.0) y=dims.x;
    vec2 radial=UV2*sqrt(max(0.0,section(y,dims,neck)));
    local=vec3(radial.x,-y,radial.y);
    VERTEX=origin+local;
    NORMAL=gradient(local,dims,neck);
    mat3 m=mat3(MODELVIEW_MATRIX);
    frame=mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    float gap;
    occlusion=close_to_bed(VERTEX,-1,gap)*close_to_glass(VERTEX,-1);
}

// Intersect the actual revolved profile. A finite cylinder and two caps
// bound the positive root. Check the narrowest point first so a grazing
// ray cannot jump the waist and re-enter the other half of the profile.
float leaving(vec3 p,vec3 d,bool bead) {
    float a=max(0.000001,dot(d.xz,d.xz));
    float b=dot(p.xz,d.xz);
    float h=b*b+a*(joint.w*joint.w-dot(p.xz,p.xz));
    float hi=(sqrt(max(0.0,h))-b)/a;
    if (abs(d.y)>0.00001) {
        float top=0.0;
        float bottom=shape.y+shape.z;
        if (joint.x<=0.0) {
            if (bead) top=shape.y-shape.z;
            else bottom=shape.x;
        }
        hi=min(hi,((d.y>0.0 ? -top : -bottom)-p.y)/d.y);
        float waist=(-shape.x-p.y)/d.y;
        vec2 cross_section=p.xz+waist*d.xz;
        if (waist>0.0 && dot(cross_section,cross_section)>joint.x*joint.x) hi=min(hi,waist);
    }
    float lo=0.0;
    for (int j=0;j<10;j++) {
        float mid=0.5*(lo+hi);
        vec3 q=p+d*mid;
        if (dot(q.xz,q.xz)>section(-q.y,shape,joint)) hi=mid;
        else lo=mid;
    }
    return max(0.0,0.5*(lo+hi));
}

void fragment() {
    int slot=int(UV.x+0.5)/2;
    bool bead=(int(UV.x+0.5)%2)==1;
    vec3 n=normalize(NORMAL);
    vec3 mirror=reflect(-VIEW,n);
    float incidence=clamp(dot(n,VIEW),0.0,1.0);
    float fresnel=0.041+0.89*pow(1.0-incidence,5.0);
    vec3 inward=refract(-VIEW,n,1.0/1.49);
    vec3 d=inward*frame;
    float path=leaving(local,d,bead);
    vec3 far_point=local+path*d;
    vec3 wall=normalize(frame*gradient(far_point,shape,joint));
    vec3 out_ray=refract(inward,-wall,1.49);
    float bounce=1.0-step(0.5,dot(out_ray,out_ray));
    vec3 travel=mix(out_ray,reflect(inward,wall),bounce);
    vec3 through=(vec3(0.062,0.054,0.049)+studio(travel,0.12)*0.23)*(1.0-0.68*bounce);
    through=beyond(through,origin+far_point,travel*frame,12);
    vec3 density=vec3(12.8,22.9,36.7);
    vec3 body=through*exp(-density*path*(1.0+0.35*bounce));
    // The compressed strata bend into threads within the liquid lip.
    vec3 point=(local+d*min(0.46*path,0.06))/rhythm[slot].x;
    float carried=(shape.y-shape.z-shape.x)/rhythm[slot].x;
    if (bead) point.y+=carried;
    float u=0.87*point.x+0.32*point.z+0.17*sin(2.6*point.y+cores[2].w);
    vec2 uv=vec2(0.42*u,0.097*point.y+cycle(slot));
    vec4 stria=texture(melt,uv+cores[2].w*0.153);
    vec3 deep=(local+0.68*path*d)/rhythm[slot].x;
    if (bead) deep.y+=carried;
    float a=deep.x-0.58*deep.z+0.13*sin(3.4*deep.y+cores[2].w);
    vec4 lamina=texture(melt,vec2(0.48*a,0.045*deep.y+cycle(slot))-cores[2].w*0.051);
    float sheen=smoothstep(0.4,0.83,0.53*stria.r+0.35*stria.g+0.12*stria.b);
    float thread=smoothstep(0.42,0.84,0.41*lamina.r+0.38*lamina.g+0.21*lamina.b);
    vec3 silk=metal_tint(0.43)*sheen*exp(-min(path,0.23)*10.0);
    silk+=metal_tint(0.89)*thread*exp(-density*path*0.52)*(0.41+0.4*stria.g);
    body+=silk*(1.0-exp(-path*38.0));
    vec3 spec=studio(mirror,0.027)*fresnel;
    spec=spec/(1.0+0.89*spec);
    ALBEDO=(spec+(1.0-fresnel)*body)*(0.18+0.82*occlusion);
}

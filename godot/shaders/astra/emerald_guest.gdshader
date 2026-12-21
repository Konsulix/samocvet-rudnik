shader_type spatial;
render_mode unshaded, cull_back;

uniform int mineral; // calcite, pyrite, phlogopite
uniform mat3 rhomb_inverse;
uniform sampler2D garden : repeat_enable, filter_linear_mipmap;
varying vec3 point;
varying flat vec4 spin;
varying flat mat3 frame;
varying float emergence;

#include "res://shaders/astra/common/optics.gdshaderinc"

void vertex() {
    mat3 m=mat3(MODELVIEW_MATRIX);
    spin=CUSTOM1;
    frame=mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
               normalize(m*rotate_by(spin,vec3(0,1,0))),
               normalize(m*rotate_by(spin,vec3(0,0,1))));
    point=CUSTOM0.xyz;
    emergence=clamp((VERTEX.y-CUSTOM0.w)/max(0.001,UV.y),0.0,1.0);
}

void fragment() {
    vec3 n=normalize(transpose(frame)*NORMAL);
    vec3 eye=normalize(transpose(frame)*VIEW);
    vec3 u=normalize(cross(abs(n.y)>0.92 ? vec3(0,0,1) : vec3(0,1,0),n));
    // The ribbons on two adjacent cube faces meet at right angles.
    if (mineral==1 && abs(n.z)>0.88) u=cross(n,u);
    vec3 v=cross(n,u);
    vec2 face=vec2(dot(point,u),dot(point,v));
    vec4 patch=texture(garden,face*0.52+COLOR.gb);
    float salt=COLOR.g;
    float y=clamp(dot(NORMAL,vec3(-0.49,0.68,0.52)),0.0,1.0);
    float edge=pow(1.0-clamp(dot(eye,n),0.0,1.0),4.0);
    float px=abs(fwidth(face.x));
    float groove=sin(face.x*96.0+patch.b*1.6)*(1.0-smoothstep(0.014,0.039,px));
    groove+=0.48*sin(face.x*197.0)*(1.0-smoothstep(0.006,0.019,px));
    n=normalize(n+0.125*((patch.r-0.5)*u+(patch.g-0.5)*v)+0.027*u*groove);
    vec3 mirror=normalize(frame*(reflect(-eye,n)+point*0.098));
    vec3 white=bank_light(mirror);
    float light=0.25+0.75*smoothstep(-0.02,0.67,emergence);
    if (mineral==0) {
        // A milky but translucent rhomb. The dark cleavage bands
        // change their spacing when seen through the adjacent face.
        vec3 ray=refract(-eye,n,0.602);
        vec3 p=rhomb_inverse*point;
        vec3 d=rhomb_inverse*ray;
        float path=max(0.0,lo(ends(p,d,1.0)));
        vec3 q=p+d*path;
        vec4 cloud=texture(garden,(q.xy+vec2(0.37,-0.5)*q.z)*0.43+salt);
        float layers=smoothstep(-0.28,1.0,sin(q.z*38.0+2.7*cloud.g));
        float scatter=smoothstep(0.09,0.82,0.53*patch.b+0.71*cloud.b+cloud.a*0.77);
        vec3 chalk=mix(vec3(0.584,0.698,0.79),vec3(0.98,0.846,0.61),COLOR.r);
        vec3 through=mix(vec3(0.039,0.095,0.073),chalk,scatter*0.7+0.12*layers);
        vec3 color=mix(through,chalk*(0.27+0.66*y+0.23*patch.b),1.0-exp2(-1.36*path));
        ALBEDO=(color+white*0.086+0.18*edge+cloud.a*0.083)*light;
    } else {
        float aperture=pow(0.5+0.5*mirror.y,2.0);
        float band=smoothstep(0.28,0.57,mirror.x-0.7*mirror.y+0.24*salt);
        float brightness=0.044+0.36*aperture+0.26*y*y+0.31*band;
        vec3 tint;
        if (mineral==1) {
            // Dull brass in the pits, yellow-white on a fresh corner.
            // A dark interruption between two banks travels over the
            // facets as the card turns. Keep the fine relief in that band.
            float patina=smoothstep(0.34,0.89,patch.b+0.56*patch.a+0.23*groove);
            tint=mix(vec3(0.42,0.206,0.056),vec3(1.0,0.774,0.332),0.43+0.39*salt);
            float horizon=mirror.y+0.53*mirror.x-0.18*mirror.z+0.14*groove;
            float dark=smoothstep(0.048,0.155,abs(horizon-0.078));
            float lip=1.0-smoothstep(0.039,0.148,abs(horizon+0.139));
            brightness*=0.63+0.23*groove+0.44*patch.b;
            brightness*=0.24+0.82*dark;
            brightness+=COLOR.a*(0.23+0.27*patch.b)+0.67*lip;
            white*=0.88+0.12*groove;
            tint*=vec3(1.0,0.96,0.94)*(1.0-0.46*patina);
            tint=mix(tint,vec3(1.0,0.87,0.57),0.42*COLOR.a+0.23*lip);
        } else {
            // Alternating transparent brown and silver-black leaves.
            tint=mix(vec3(0.288,0.326,0.359),vec3(0.634,0.389,0.181),COLOR.r);
            float blade=0.16+0.76*abs(n.y)+0.37*COLOR.b;
            brightness*=blade*(0.36+0.84*salt)*(0.43+0.87*patch.b);
            float grain=smoothstep(0.29,0.74,patch.b+0.37*patch.a);
            brightness*=0.69+0.56*grain;
            brightness+=patch.a*0.29+0.126*COLOR.a+0.14*step(0.54,salt);
        }
        vec3 metal=tint*(brightness+min(white,vec3(1.7))*0.39+0.24*edge);
        metal+=vec3(0.048,0.159,0.094)*smoothstep(0.28,0.71,-mirror.x)*(1.0-patch.b);
        ALBEDO=metal*light;
    }
}

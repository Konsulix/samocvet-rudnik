shader_type spatial;
render_mode unshaded, cull_back;

#define AMBER_BELL
#include "res://shaders/astra/amber_optics.gdshaderinc"
#include "res://shaders/astra/amber_volume.gdshaderinc"
#include "res://shaders/astra/amber_trace.gdshaderinc"

// Light returned from an air/resin interface. Above the critical angle
// the outer edge reflects the amber around the void instead of the room.
vec3 air(vec3 normal, vec3 ray, float mu, float rough) {
    vec3 bounced = reflect(ray,normal);
    float tir = 1.0-smoothstep(0.69,0.82,mu);
    float arc = shine(mu-0.735,0.018,0.066+rough*0.26);
    float sky = max(0.0,dot(normal,normalize(vec3(-0.49,0.65,0.58))));
    float floor_light = max(0.0,dot(normal,normalize(vec3(0.35,-0.87,0.35))));
    float pool = max(0.0,dot(bounced,normalize(vec3(-0.17,-0.81,-0.55))));
    vec3 amber = vec3(0.045,0.009,0.003)+vec3(1.0,0.53,0.11)*(0.94*pool*pool+0.12*sky);
    vec3 room_light = vec3(0.154,0.042,0.013)+vec3(0.46,0.27,0.079)*floor_light;
    vec3 body = mix(room_light,amber,tir);
    body += studio(bounced,rough)*(0.115+0.48*tir);
    body += vec3(1.1,0.93,0.72)*(pow(sky,25.0)*2.1+0.51*pow(floor_light,6.0)+0.23*arc);
    return body;
}

vec4 bell(vec3 point, vec3 scale, vec3 d, float t, float pixel, float side) {
    vec3 u = (point-vec3(0.0,0.36,0.0))/scale;
    float a = atan(u.z,u.x+0.00001);
    float lod = clamp(log2(790.0*pixel),0.0,5.0);
    vec3 cloud = textureLod(fields,point.xz*0.63+point.y*0.37+offset,lod).gba-0.5;
    float edge = point.y-0.289-0.032*cos(a*16.0)-0.019*sin(5.0*a+0.8);
    float cut = smoothstep(-pixel*0.9-0.004,pixel*0.9+0.004,edge);
    float wall = smoothstep(0.09,0.92,length(u.xz));
    float az = a+0.043*sin(6.7*u.y+3.0*a)+0.067*cloud.x;
    float pleat = sin(16.0*az);
    float vein = pow(0.5+0.5*cos(16.0*az),14.0)*wall;
    float frill = shine(edge-0.03,0.018,0.055+pixel);
    vec3 tangent = vec3(-sin(a),0,cos(a));
    vec3 n = normalize(u/scale+tangent*pleat*wall*(0.154+0.44*frill)+cloud*0.13);
    vec3 normal = frame*attitude*n*side;
    vec3 ray = frame*attitude*d;
    float mu = clamp(-dot(ray,normal),0.0,1.0);
    float tir = 1.0-smoothstep(0.72,0.85,mu);
    float lip = 1.0-smoothstep(0.034,0.23,mu);
    vec3 film = air(normal,ray,mu,0.052);
    vec3 honey = mix(vec3(0.42,0.084,0.01),vec3(0.95,0.78,0.49),tint);
    film *= 0.87+0.11*tint;
    film += honey*(0.28+0.77*cloud.x)*(1.0-tir);
    film += vec3(1.0,0.67,0.29)*(0.38*frill+0.68*vein+0.48*lip);
    float opacity = (0.32+0.42*tir+0.29*vein+0.36*frill+0.22*lip+0.23*cloud.y);
    float weight = side>0.0 ? 1.0 : 0.53;
    return vec4(film*exp(-dye*t*size*0.55),cut*weight*clamp(opacity,0.0,0.967));
}

vec4 drift_glass(vec3 q, vec3 d, vec3 n, vec3 mat, float depth) {
    vec3 normal = frame*attitude*n;
    vec3 ray = frame*attitude*d;
    float mu = clamp(-dot(ray,normal),0.0,1.0);
    float key = max(0.0,dot(normal,normalize(vec3(-0.39,0.71,0.57))));
    float back = max(0.0,dot(normal,normalize(vec3(0.43,0.33,-0.85))));
    float grit = textureLod(fields,q.xy+0.34*q.z+offset,1.0).g;
    float pocket = smoothstep(0.58,0.89,mat.b);
    vec3 body = mix(vec3(0.068,0.009,0.003),vec3(0.94,0.54,0.17),mat.r*mat.r);
    body *= 0.26+key+0.37*back+0.48*grit;
    body += vec3(1.0,0.75,0.32)*mat.r*(0.31*back+0.36*pow(1.0-mu,2.0));
    vec3 returned = air(normal,ray,mu,0.11);
    float throat = (1.0-smoothstep(0.09,0.37,length(q.xz)))*smoothstep(-0.2,0.25,q.y);
    body = mix(body+0.32*returned*mat.g,returned,pocket);
    body *= 1.0-0.47*throat*(1.0-pocket);
    return vec4(body*exp(-dye*depth*0.54),0.93-0.17*pocket);
}

vec3 with_fossil(vec3 p, vec3 ray, float path, vec3 color, float mist, out float visible) {
    vec3 o = transpose(attitude)*(p-anchor)/size;
    vec3 d = transpose(attitude)*ray;
    vec3 dx = 0.5/extent;
    float pixel = footprint(o,d);
    float limit = path/size;
    float t;
    float dist = intercept(o,d,bounds(o,d,limit),dx,t);
    float coverage = 1.0-smoothstep(0.0,0.0016+0.79*pixel,dist);
    vec4 arms = vec4(0);
    visible = path;
    if (coverage>0.0) {
        vec3 q = warped(o+d*t);
        vec3 uvw = 0.5+q*dx;
        vec3 n = to_normal(gradient(uvw,dx),q);
        vec3 mat = textureLod(amber_fossil,uvw,0.0).gba;
        arms = drift_glass(q,d,n,mat,t*size);
        arms.a *= coverage;
        visible = t*size;
    }

    // The thin layer is an open, scalloped ellipsoid. Order both crossings
    // around the nearest solid hit, including views from below or behind.
    vec3 scale = vec3(0.65,0.503+0.137*tint,0.466);
    vec3 a = (o-vec3(0.0,0.36,0.0))/scale;
    vec3 b = d/scale;
    float l2 = dot(b,b);
    float center = -dot(a,b)/l2;
    vec3 mid = a+b*center;
    float h2 = 1.0-dot(mid,mid);
    float h = sqrt(max(0.0,h2)/l2);
    float far_t = center+h;
    float near_t = center-h;
    vec4 front = vec4(0);
    vec4 rear = vec4(0);
    float aa = 2.6*pixel;
    if (h2>-aa) {
        float edge = smoothstep(-aa,aa,h2);
        if (far_t>0.0 && far_t<limit) {
            rear = bell(o+far_t*d,scale,d,far_t,pixel,-1.0);
            rear.a *= edge;
        }
        if (near_t>0.0 && near_t<limit) {
            front = bell(o+near_t*d,scale,d,near_t,pixel,1.0);
            front.a *= edge;
            if (front.a>0.68) { visible = min(visible,near_t*size); }
        }
    }
    vec3 under = color*(1.0-0.124*(1.0-smoothstep(0.0,0.062,dist)));
    if (t>far_t) { under = mix(under,arms.rgb,arms.a); }
    under = mix(under,rear.rgb,rear.a);
    if (t<=far_t && t>=near_t) { under = mix(under,arms.rgb,arms.a); }
    under = mix(under,front.rgb,front.a);
    if (t<near_t) { under = mix(under,arms.rgb,arms.a); }
    return mix(under,color,0.016+0.018*min(visible,1.0)+0.23*mist);
}

#include "res://shaders/astra/amber_resin.gdshaderinc"

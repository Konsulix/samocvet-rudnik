#include "res://shaders/astra/skull_vane.gdshaderinc"

// +Z towards the snout, even on vertical trophy scans. profile contains
// the centre line (intercept, slope), forward limit and gum line.
uniform mat3 to_coat;
varying mat3 coat_to_view;
uniform vec4 profile;
uniform vec4 socket;
uniform float covert_scale;
uniform bool shield;
uniform bool vertical;
uniform mat3 close_jaw = mat3(1.0);
uniform vec3 hinge;

float feather_id(vec2 cell) {
    vec3 p = fract(vec3(cell.xyx)*vec3(0.1031,0.11369,0.13787));
    p += dot(p,p.yzx+19.19);
    return fract((p.x+p.y)*p.z);
}

// Interlock two staggered rows. A fragment under the tip of a forward
// feather belongs to that feather, otherwise to the next row. No holes.
vec3 shingles(vec3 n, vec3 eye, vec2 grid, float large, float field, vec3 across) {
    float row = floor(grid.y);
    float y = fract(grid.y);
    float column = grid.x+row*0.5;
    float x = 2.0*fract(column)-1.0;
    float phase = feather_id(vec2(floor(column),row));
    float edge = 0.18+0.46*sqrt(max(0.0,1.0-x*x))+0.12*(phase-0.5);
    float gap = y-edge;
    if (gap>0.0) {
        column += 0.5;
        x = 2.0*fract(column)-1.0;
        phase = feather_id(vec2(floor(column),row+1.0));
        y -= 1.0;
    }
    float t = clamp(0.664+y*0.51-0.026*phase,0.0,1.0);
    float border = min(abs(gap),1.0-abs(x));
    float occlusion = 0.43+0.57*smoothstep(0.0,0.14,border);
    float white = smoothstep(0.36,0.49,field+0.19*(phase-0.5));
    vec3 normal = normalize(n+across*(x*0.47+0.14*(phase-0.5)));
    return occlusion*vane(normal,eye,x,t,phase,large,white);
}

vec4 cover(vec3 q, vec3 n, vec3 eye, float sky, float bed, bool jaw) {
    if (jaw) q = hinge+close_jaw*(q-hinge);
    // Both brow horns are part of the cranium in this scan.
    if (shield && q.z>-0.15 && q.y>0.045+0.042*sin(23.0*q.x)-0.07*q.z) return vec4(0.0);
    float scale = covert_scale;
    float height = q.y-profile.x-profile.y*q.z;
    vec3 rel = vec3(abs(q.x),q.yz)-socket.xyz;
    float radius = length(rel)/socket.w;
    float around = length(rel.yz)/socket.w;
    float socket_depth = smoothstep(-1.38,-0.09,rel.x/socket.w);
    float clear = length(vec3(rel.yz,0.69*max(0.0,rel.x)))/socket.w;
    float orbit_mask = smoothstep(0.48,0.84,clear+0.40*socket_depth);
    float ring = (1.0-smoothstep(1.40,1.70,radius))*socket_depth;
    // Keep feathers off the recessed wall and darken the orbital bowl.
    if (!shield && clear<1.12 && rel.x>-1.46*socket.w && bed<0.23 && q.z<profile.z+0.04) {
        float depth = 1.0-smoothstep(0.47,1.12,clear+0.34*rel.x/socket.w);
        depth *= (1.0-smoothstep(-0.69,0.19,rel.x/socket.w));
        if (depth>0.20) return vec4(vec3(0.026,0.018,0.031)*(0.18+sky*sky),0.55+0.45*depth);
    }
    float down = smoothstep(0.0,0.45*scale,q.z-socket.z-(vertical ? 0.18 : 0.085)*scale);
    float azimuth = atan(q.x,height+0.00001);
    float a = azimuth/6.2831853;
    float z = q.z/scale;
    float front = profile.z + scale*(0.041*cos(7.0*azimuth)+0.018*cos(21.0*azimuth+z));
    float coat = 1.0-smoothstep(front-0.018,front+0.008,q.z);
    if (jaw) {
        // Stay below the premolars on the articulated wolf mandible.
        float gum = mix(0.14,-0.23,smoothstep(-0.15,-0.04,q.z));
        coat *= 1.0-smoothstep(gum-0.022,gum,q.y);
    } else {
        coat *= smoothstep(profile.w-0.024,profile.w+0.005,height);
    }
    coat *= smoothstep(0.09,0.35,sky)*min(1.0,orbit_mask);
    coat *= 1.0-smoothstep(0.046,0.18,bed);
    if (coat<0.002) return vec4(0.0);
    // Straight rows across the bridge, swept towards the nape at the sides.
    // Increase the number of columns and rows near the face.
    float columns = mix(13.0,20.0,down);
    float y = -z*7.9-2.6*max(0.0,(q.z-socket.z)/scale-0.14)
              +0.48*cos(azimuth*2.0)+0.13*sin(azimuth*6.0+z*2.0);
    float field = cos(7.5*z+1.26+0.76*cos(2.0*azimuth));
    vec2 grid = vec2(a*columns+0.19*sin(z*6.0+azimuth*3.0),y);
    // A broad flat frill and a narrow jaw are poorly approximated by a
    // cylinder. Lay the rows across the shield and along the jaw instead.
    if (shield) {
        float breadth = mix(q.x,sign(q.x)*(0.39-0.68*q.y),smoothstep(0.22,0.42,abs(q.x)));
        float cheek = smoothstep(-0.32,0.08,q.z);
        grid.x = 10.3*mix(abs(breadth),0.49-q.y,cheek)+0.14*sin(z*6.0);
        grid.y = -9.4*z+1.6*height+0.16*sin(q.x*13.0);
        down = max(down,cheek);
    }
    if (jaw) {
        grid = vec2(q.y*15.3+0.34*sin(q.z*9.0),-q.z*13.6+q.y*2.7);
        down = 1.0;
    }
    float large = 1.0-down;
    if (ring>0.09 && !jaw) {
        float angle = atan(rel.y,rel.z+0.00001);
        grid = vec2(angle*2.86479,around*2.32);
        large = 0.0;
        field = 0.55+0.28*sin(angle);
    }
    vec3 tangent = transpose(to_coat)*vec3(cos(azimuth),-sin(azimuth),0.0);
    vec3 col = shingles(n,eye,grid,large,field,coat_to_view*tangent);
    return vec4(col*(0.19+0.93*sky*sky)*(1.0-0.82*bed),coat);
}

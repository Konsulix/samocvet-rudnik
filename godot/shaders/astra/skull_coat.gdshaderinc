#include "res://shaders/astra/skull_vane.gdshaderinc"

// +Z towards the snout, even on vertical trophy scans. profile contains
// the centre line (intercept, slope), forward limit and gum line.
uniform mat3 to_coat;
uniform vec2 lower_gum;
uniform vec4 profile;
uniform vec4 socket;
uniform float covert_scale;
uniform bool shield;
uniform bool canines;
uniform bool vertical;
uniform mat3 close_jaw = mat3(1.0);
uniform vec3 hinge;

// Independent displacement, length and cant per vane. Sample just the
// two nearest shafts in each staggered row. Forward tips hide rear roots.
vec3 feather_id(vec2 cell) {
    vec3 p = fract(vec3(cell.xyx)*vec3(0.1031,0.11369,0.13787));
    p += dot(p,p.yzx+19.19);
    return fract((p.xxy+p.yzz)*p.zyx);
}

vec3 shingles(vec3 n, vec3 eye, vec2 grid, float large, float field, vec3 across) {
    vec3 feather = vec3(0.0);
    float depth = -20.0;
    float shadow = 1.0;
    float rim = 0.0;
    for (int j=-1; j<=1; j++) {
        float row = floor(grid.y)+float(j);
        float lane = grid.x+row*0.47;
        float y = grid.y-row;
        for (int i=0; i<2; i++) {
            float col = floor(lane)+float(i);
            vec3 id = feather_id(vec2(col,row)+vec2(4.0,13.0));
            float t = 0.48+(y+0.38*(id.x-0.5))/(1.84+0.68*id.y);
            float dx = lane-col+0.32*(id.y-0.5)+0.56*(id.z-0.5)*(t-0.32);
            float x = dx/(0.58+0.22*id.x);
            float tip = max(0.0,t-0.53)*2.13;
            float width = 1.0-tip*tip*(0.66+0.34*tip);
            float margin = min(width-abs(x),4.0*t);
            // An uncovered sliver still sees the soft, dark undercoat.
            float rank = -float(j)+0.48*id.z-0.23*abs(x)+min(0.0,margin)*12.0;
            if (rank>depth) {
                depth = rank;
                feather = vec3(x/max(0.18,width),t,id.z);
                rim = margin;
            }
            if (margin<0.0 && j<1) shadow = min(shadow,-margin);
        }
    }
    float x = clamp(feather.x,-1.0,1.0);
    float t = clamp(feather.y,0.0,1.0);
    float phase = feather.z;
    float occlusion = (0.50+0.50*smoothstep(-0.09,0.19,rim))*(0.74+0.26*smoothstep(0.0,0.24,shadow));
    float white = bird==0 ? smoothstep(0.32,0.58,field+0.24*(phase-0.5)) : 0.0;
    vec3 normal = normalize(n+across*(x*0.39+0.31*(phase-0.5)));
    occlusion *= 1.0-0.41*separation(x,t,phase);
    return occlusion*vane(normal,eye,x,t,phase,large,white);
}

vec4 cover(vec3 q, vec3 n, vec3 eye, float sky, float bed, bool jaw, mat3 to_view) {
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
    if (shield) {
        // The scan has a shallow hollow below the horn. Follow its depth
        // and tint the inner row of down, keeping the outer rim uneven.
        float recess = clear+0.58*rel.x/socket.w+0.083*sin(58.0*q.z+24.0*q.y);
        float bowl = 1.0-smoothstep(0.38,1.08,recess);
        if (q.z<profile.z && bed<0.23) {
            sky *= 1.0-0.88*bowl;
            orbit_mask = 1.0;
            if (bowl>0.89) return vec4(vec3(0.019,0.012,0.026)*(0.35+sky),1.0);
        }
    }
    float down = smoothstep(0.0,0.54*scale,q.z-socket.z-(vertical ? 0.085 : 0.01)*scale);
    float azimuth = atan(q.x,height+0.00001);
    float a = azimuth/6.2831853;
    float z = q.z/scale;
    float front = profile.z + scale*(0.046*cos(6.0*azimuth+z)+0.026*cos(17.0*azimuth+z)+0.012*sin(39.0*azimuth));
    float coat = 1.0-smoothstep(front-0.018,front+0.008,q.z);
    if (jaw) {
        // Stay below the premolars on the articulated wolf mandible.
        float gum = mix(0.20,-0.189,smoothstep(-0.135,0.013,q.z))-0.023*q.z;
        coat *= 1.0-smoothstep(gum-0.022,gum,q.y);
    } else {
        float upper = smoothstep(profile.w-0.024,profile.w+0.005,height);
        if (canines) {
            float line = mix(-0.02,0.046,smoothstep(0.27,0.47,q.z));
            upper *= smoothstep(line-0.017,line,q.y);
        }
        if (lower_gum.x<0.0) {
            float gum = lower_gum.x+lower_gum.y*q.z;
            float lower = 1.0-smoothstep(gum-0.023,gum,q.y);
            // Merge at the hinge, leave a gap between the tooth rows.
            float hinge_mask = 1.0-smoothstep(-0.16,0.04,q.z+0.027*sin(38.0*q.y));
            upper = max(upper,max(lower,hinge_mask));
            jaw = q.y<gum+0.06*(1.0-smoothstep(-0.18,0.0,q.z)) && !shield;
        }
        coat *= upper;
    }
    coat *= smoothstep(0.045,0.225,sky)*min(1.0,orbit_mask);
    coat *= 1.0-smoothstep(0.19,0.51,bed);
    if (coat<0.002) return vec4(0.0);
    // Keep the shafts sweeping towards the nape while changing pitch
    // along the bridge. Do not shear the sides by changing column count.
    float bridge = max(0.0,(q.z-socket.z)/scale-0.05);
    float y = -z*4.54-4.1*bridge*down+0.46*cos(azimuth*2.0)
            +0.17*sin(azimuth*5.0+z*2.0)+0.093*sin(11.0*azimuth-4.0*z);
    float field = cos(7.5*z+1.26+0.76*cos(2.0*azimuth));
    vec2 grid = vec2(a*14.0+0.26*sin(z*5.0+azimuth*3.0),y);
    // A broad flat frill and a narrow jaw are poorly approximated by a
    // cylinder. Lay the rows across the shield and along the jaw instead.
    if (shield) {
        float breadth = mix(q.x,sign(q.x)*(0.39-0.68*q.y),smoothstep(0.22,0.42,abs(q.x)));
        float cheek = smoothstep(-0.32,0.08,q.z);
        grid.x = 9.0*mix(abs(breadth),0.49-q.y,cheek)+0.14*sin(z*6.0);
        grid.y = -5.0*z+1.6*height+0.16*sin(q.x*13.0);
        down = max(down,cheek);
    }
    if (jaw) {
        grid = vec2(q.y*15.3+0.48*sin(q.z*8.0+q.y*5.0),-q.z*7.6+q.y*3.8);
        down = 1.0;
    }
    float large = 1.0-down;
    if (ring>0.09 && !jaw) {
        float angle = atan(rel.y,rel.z+0.00001);
        grid = vec2(angle*2.54648,around*2.43+0.17*sin(5.0*angle));
        large = 0.0;
        field = 0.55+0.28*sin(angle);
    }
    vec3 tangent = transpose(to_coat)*vec3(cos(azimuth),-sin(azimuth),0.0);
    vec3 col = shingles(n,eye,grid,large,field,to_view*tangent);
    return vec4(col*(0.19+0.93*sky*sky)*(1.0-0.82*bed),coat);
}

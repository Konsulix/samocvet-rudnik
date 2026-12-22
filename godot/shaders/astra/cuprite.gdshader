shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Opaque z-buffered faces. A little red survives under thin facets.
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform vec3 up = vec3(0.,1.,0.);
uniform vec3 host;
uniform float phase;
uniform float cycle;
uniform int variety;
uniform int mantle = -1;
uniform vec4 rind_plane;
uniform bool halls;
uniform bool tide;
uniform vec4 suspension; // gap vector and number of floating grains
uniform bool zoned;
uniform bool guest;

#include "res://shaders/astra/cuprite_contact.gdshaderinc"
#include "res://shaders/astra/common/limonite.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"

varying vec3 site;
varying vec3 cell;
varying flat float bound;
varying flat vec4 spin;
varying flat vec3 facet;

void vertex() {
    spin = CUSTOM1;
    facet = to_axes(spin,NORMAL);
    if (casket && UV.x<0.5) {
        // One turn in 20 s. Rotate the optical frame along with the mesh.
        float a = TIME*(PI/20.)+cycle*PI;
        vec4 q = vec4(0.,sin(a),0.,cos(a));
        vec4 inverse_q = vec4(-q.xyz,q.w);
        VERTEX = cores[0].xyz+to_axes(inverse_q,VERTEX-cores[0].xyz);
        NORMAL = to_axes(inverse_q,NORMAL);
        spin = vec4(q.w*spin.xyz+spin.w*q.xyz+cross(q.xyz,spin.xyz),
                    q.w*spin.w-dot(q.xyz,spin.xyz));
    }
    if (suspension.w>0.) {
        float beat = 1.38*TIME+cycle*TAU;
        if (UV.x<0.5) {
            VERTEX += suspension.xyz*(0.092*sin(beat));
        } else if (UV.x>=100. && UV.x<100.+suspension.w) {
            float drift = beat*(1.09+0.21*UV.y)+UV.y*TAU;
            VERTEX += suspension.xyz*(0.038*sin(beat)+0.085*sin(drift));
            VERTEX += cross(suspension.xyz,vec3(0,0,1))*0.048*cos(drift);
        }
    }
    site = VERTEX;
    cell = CUSTOM0.xyz;
    bound = CUSTOM0.w;
}

float strip(float x, float center, float width, float feather) {
    return 1.0-smoothstep(width-feather,width+feather,abs(x-center));
}

// Broad pearl-grey reflections and the thin, cold return of a stripbox.
// Finite distance to the lights lets an entire face sweep from dark to
// pale at slightly different times at its two ends.
vec3 light_box(vec3 r, float spread) {
    float a = 0.924*r.y - 0.354*r.x + 0.085*r.z;
    float b = 0.912*r.x + 0.386*r.y - 0.27*r.z;
    float side = smoothstep(-0.15,0.42,r.z-0.37*b);
    float overhead = smoothstep(0.01,0.83,a);
    float silk = strip(a,0.62,0.183,0.096+spread)*smoothstep(-0.36,0.44,r.z+0.23*r.x);
    float flag = strip(a+0.19*b,0.76,0.064,0.021+spread);
    float box = strip(b,-0.65,0.118,0.043+spread)*side*smoothstep(-0.43,0.61,a);
    float bar = strip(b+0.24*a,0.57,0.042,0.016+spread)*smoothstep(-0.49,0.19,r.z+0.13*a);
    float kick = strip(a+0.42*r.z,0.16,0.061,0.035+spread)*smoothstep(0.09,0.91,-r.z);
    float under = strip(a-0.39*r.z,-0.44,0.06,0.06+spread)*smoothstep(-0.45,0.43,r.x);
    vec3 studio = vec3(0.019,0.022,0.033) + vec3(0.37,0.43,0.53)*overhead;
    studio += vec3(0.97,0.94,0.91)*(silk*1.35+box*2.7+under*0.49);
    studio *= 1.0-0.79*flag;
    studio += vec3(0.81,0.91,1.08)*(bar*2.8+kick*1.37);
    return studio;
}

// Eight octahedral and six cubic planes, in four opposite pairs and
// three slabs. Slopes preserve the dimensions of each stretched body.
vec4 diagonals(vec3 v) {
    float total = dot(v,vec3(1.));
    return vec4(total,total-2.0*v);
}

float chord(vec3 p, vec3 d, int id) {
    vec3 sides = (vec3(1.0)-sign(d)*p)/max(abs(d),vec3(0.00001));
    vec4 slopes = diagonals(d);
    vec4 ends = (vec4(bound)-sign(slopes)*diagonals(p))/max(abs(slopes),vec4(0.00001));
    float face = min(min(ends.x,ends.y),min(ends.z,ends.w));
    float path = min(face,min(sides.x,min(sides.y,sides.z)));
    if (id<4) {
        for (int k=0; k<4; k++) {
            vec4 cut = fractures[4*id+k];
            if (cut.w>8.0) break;
            float v = dot(cut.xyz,d);
            if (v>0.00001) path = min(path,(cut.w-dot(cut.xyz,p))/v);
        }
    }
    return max(0.0,path);
}

// Only the refracted and backlit chords are evaluated. There is no
// screen texture, depth copy, transparent shell or ray march.
vec3 transmitted(vec3 eye, vec3 n, int id, float grain) {
    vec3 scale = dimensions[id].xyz;
    vec3 inside = refract(-eye,n,0.394);
    float distance_in = chord(cell,inside/scale,id);
    float across = chord(cell,-eye/scale,id);
    float width = min(scale.x,min(scale.y,scale.z));
    float radius = min(width*1.55,cores[id].w*0.827);
    float depth = min(distance_in,across*1.12)/max(radius,0.001);
    if (depth>0.64) return vec3(0.0);
    // At a knife edge there is almost no oxide to scatter light back.
    // Lose the return there as well as in the dense centre of the stone.
    float through = smoothstep(0.035,0.21,depth)*exp2(-depth*(5.2+grain*2.7));
    through *= (1.0-smoothstep(0.39,0.64,depth))*smoothstep(0.22,0.79,grain);
    return vec3(0.27,0.001,0.003)*through;
}

// A broad subsurface wave travels continuously across crystal boundaries.
// Refraction offsets the luminous crest slightly behind each etched face.
vec3 living_tide(vec3 ray, float grain, float height, float density) {
    float depth = 0.09+0.14*density;
    vec3 inside = site+ray*depth;
    float level = height*0.36+0.054*inside.x+0.061*inside.z+0.10*dot(ray,up)*depth;
    level += 0.028*grain+0.022*sin(5.3*inside.x+3.1*inside.z+cycle*TAU);
    float t = fract(cycle+TIME*0.235-level+0.33)-0.5;
    float flood = 1.-smoothstep(0.015,0.19,abs(t-0.045));
    float crest = 1.-smoothstep(0.0,0.046,abs(t));
    float echo = 1.-smoothstep(0.0,0.043,abs(t-0.154));
    vec3 coal = vec3(0.32,0.008,0.008)*flood;
    vec3 molten = vec3(0.81,0.122,0.014)*(crest+0.27*echo);
    return (coal+molten*(0.28+0.95*grain))*(0.38+0.83*density);
}

// A hall that exists only in reflection. The reflected ray meets a
// cylindrical arcade with a second, more distant row of fluted piers.
vec3 gallery(vec3 v, vec3 offset, float stain) {
    float azimuth = atan(v.x,v.z)*(18.0/TAU)+cycle;
    float floor_v = 1.68*v.y+0.13;
    vec2 uv = vec2(azimuth,floor_v);
    float base = floor(uv.y);
    float side = abs(fract(uv.x+0.19*base)-0.5);
    float y = fract(uv.y);
    float radius = length(vec2(side,1.05*max(y-0.47,0.0)));
    float piers = smoothstep(0.327,0.377,radius);
    float lit = strip(side,0.409,0.016,0.018)*(1.-smoothstep(0.39,0.99,y));
    float lip = strip(radius,0.347,0.013,0.013);
    float step_v = strip(y,0.07,0.029,0.023);
    float marble = 0.41+0.31*sin(83.0*radius+stain*11.)+0.43*stain;
    float far_x = abs(fract(azimuth*(30.0/18.0)+0.55+offset.x*0.44)-0.5);
    float inner = strip(length(vec2(far_x,1.26*max(y-0.23,0.0))),0.293,0.041,0.051);
    vec3 back = vec3(0.006,0.016,0.018)+inner*vec3(0.051,0.19,0.142);
    vec3 green = vec3(0.057,0.43,0.25)*marble + vec3(0.59,0.83,0.69)*lit;
    vec3 copper = vec3(0.95,0.43,0.109)*(lip+step_v*0.41);
    float shade = smoothstep(0.06,0.91,0.34+0.64*stain+0.34*sin(azimuth*2.7));
    return (mix(back,green,piers)+copper)*shade;
}

void fragment() {
    int id = int(UV.x+0.5);
    bool main = id<10;
    float f = COLOR.r;
    float wear = COLOR.g;
    float bevel = step(0.8,COLOR.b);
    float scar = smoothstep(0.22,0.32,COLOR.b)*(1.-bevel);
    float edge = 1.-smoothstep(0.,0.24,COLOR.a);
    mat3 m = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    mat3 rot = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    vec3 normal_local = normalize(facet);
    vec3 axis = normalize(cross(normal_local,abs(normal_local.y)>0.88 ? vec3(0,0,1) : vec3(0,1,0)));
    vec3 ortho = cross(normal_local,axis);
    vec2 uv = vec2(dot(cell,axis),dot(cell,ortho));
    vec2 st = uv*(main ? 0.649 : 0.34)+vec2(UV.y,0.671*f);
    vec4 etch = texture(relief,st);
    vec4 layer = texture(relief,st*0.47+vec2(f,UV.y));
    vec3 fleck = texture(veils,uv*vec2(0.69,0.41)+vec2(f,UV.y)).rgb;
    float cloud = clamp(0.47*etch.b+0.63*layer.b+0.46*fleck.g-0.32,0.,1.);
    float pits = clamp(1.-smoothstep(0.18,0.59,etch.a)+0.83*fleck.b,0.,1.);
    float weather = smoothstep(0.24,0.91,0.73*cloud+0.52*wear+0.34*pits-0.2);
    // Narrow, incomplete growth ledges. The crystallographic axes are
    // shared by adjoining faces, even as the reflection sweeps over them.
    float step_v = 0.0;
    if (main && COLOR.b<0.21 && wear>0.14) {
        vec3 sides = abs(cell);
        float corner = min(sides.x,min(sides.y,sides.z));
        float second = dot(sides,vec3(1.0))-largest(sides)-corner;
        float setback = COLOR.b<0.07 ? min(corner,1.0-largest(sides))
            : min(1.0-second,bound-dot(sides,vec3(1.0)));
        float ridge = setback+0.014*(cloud-0.53)+0.011*(fleck.g-0.5);
        float growth = fract(8.7*ridge+0.058*layer.b+0.4*UV.y);
        step_v = strip(growth,0.31,0.051,0.053)+0.47*strip(growth,0.54,0.038,0.048);
        step_v *= smoothstep(0.46,0.98,wear*0.49+cloud*0.89+0.18*f)
            *(1.-smoothstep(0.12,0.39,fwidth(ridge)*8.7));
    }
    vec2 warp = (etch.rg-0.5)*(0.033+0.073*wear+0.078*weather+0.31*scar);
    warp += (layer.rg-0.5)*(0.033+0.059*wear);
    warp += uv*(0.036+0.074*wear+0.023*edge)*(0.37+f);
    warp += (fleck.rg-0.5)*(0.035+0.067*wear+0.117*scar);
    warp += normalize(uv+vec2(0.0007))*step_v*0.092;
    warp += (etch.rg-0.5)*(0.081+0.15*pits)*(1.-bevel);
    vec3 u = rot*to_axes(vec4(-spin.xyz,spin.w),axis);
    vec3 v = rot*to_axes(vec4(-spin.xyz,spin.w),ortho);
    vec3 n = normalize(NORMAL+(u*warp.x+v*warp.y)*(1.-0.5*bevel));
    vec3 refl = reflect(-VIEW,n);
    vec3 offset = rot*site;
    float height = dot(site,up);
    float angle = clamp(dot(n,VIEW),0.0,1.0);
    float fresnel = pow(1.0-angle,4.);
    float blur = 0.012+wear*0.028+0.063*weather+0.035*scar;
    vec3 sky = light_box(normalize(refl+0.45*offset),blur);
    float ground = smoothstep(0.11,0.92,-dot(rot*up,refl)-0.31*height);
    if (!guest) sky = mix(sky,host*(0.43+cloud*0.43),ground*0.77);

    vec3 body = vec3(0.052,0.0026,0.0064);
    float silver = 0.115;
    if (variety==1) {
        body = vec3(0.036,0.005,0.011);
        silver = 0.184;
    } else if (variety==2) {
        body = vec3(0.091,0.006,0.004);
        silver = 0.092;
    }
    float light = clamp(0.65+0.34*n.y-0.27*n.x+0.24*f,0.24,1.41);
    float relief_v = clamp(0.97+0.83*(etch.a-0.72)+0.41*(layer.a-0.69)-0.55*pits+0.7*(fleck.r-0.5)*wear,0.22,1.48);
    body *= light*(0.35+cloud*0.94+0.19*f+0.34*scar)*(1.0-0.52*step_v);
    vec3 steel = vec3(0.93,0.967,1.025)*silver;
    steel = mix(steel,vec3(0.64),fresnel);
    steel *= (1.0-0.44*weather+0.23*bevel-0.39*scar);
    vec3 reflection = sky*steel*(0.71+0.24*f+0.17*layer.a+0.83*step_v);
    // Keep broad reflections grey, with the brightest return confined
    // to the narrow bevels and the glancing parts of a face.
    reflection /= 1.0+1.94*max(0.0,largest(reflection)-0.141)*(1.0-bevel)*(1.0-fresnel);
    float contact = guest ? 1.0 : mix(0.27,1.,smoothstep(-0.051,0.102,height));
    vec3 fire = vec3(0.0);
    float coat = 0.;
    vec3 paint = vec3(0.);
    vec3 eye = to_axes(spin,transpose(rot)*VIEW);
    if (!main) {
        // The inverse axis lengths of a tiny {111} crystal are encoded
        // by its local normal. A single chord avoids any neighbour loop.
        if (id>=100) {
            float distance_in = chord(cell,-eye*abs(normal_local),id);
            fire = vec3(0.23,0.002,0.005)*smoothstep(0.04,0.4,distance_in)
                *exp2(-distance_in*3.97)*(0.27+0.77*UV.y);
        }
        float patina = smoothstep(0.29,0.89,cloud+0.25*wear-0.47*height);
        reflection *= (0.53+0.72*UV.y)*(1.-0.51*patina);
        body = mix(body*(0.55+0.74*UV.y),host*0.29,0.71*patina);
    } else {
        contact *= mix(0.108,1.,separation(site,id));
        fire = transmitted(eye,normal_local,id,cloud);
        if (halls && id<2 && angle>0.31) {
            vec3 ray = normalize(mix(reflect(-VIEW,NORMAL),refl,0.21)+offset*0.41);
            // Rays towards the ceiling or the floor miss the arcade.
            if (abs(ray.y)<0.932) {
                vec3 hall = gallery(ray,offset,cloud);
                float polish = smoothstep(0.31,0.68,angle)*(1.0-0.79*weather)*(1.-0.89*scar);
                polish *= 1.-smoothstep(0.68,0.932,abs(ray.y));
                reflection = mix(reflection,hall*(0.39+0.31*light),polish*0.84);
                body *= 1.0-0.72*polish;
            }
        }
        if (zoned) {
            vec3 dye = vec3(0.);
            float level = 0.5+0.476*cell.y+0.038*cell.x;
            float zone = growth_zones(level,cloud,cycle,vec3(-0.79,0.33,0.41),vec3(-0.33,0.12,0.17),dye);
            float lamina = strip(level+0.032*(cloud-0.5)+0.085*(cycle-0.5),0.415,0.011,0.009);
            body = mix(body,vec3(0.031,0.024,0.037)*light,zone*0.98)*exp(-dye);
            reflection *= 0.83+0.92*zone+0.37*lamina;
            reflection += vec3(0.061,0.053,0.072)*lamina*light;
        }
        if (id==mantle || (mantle>=0 && id==2)) {
            float layer_v = 0.51*site.y+0.33*site.z+0.19*site.x+0.093*layer.b+0.019*cloud;
            float wave = 0.51+0.27*sin(69.0*layer_v)+0.16*sin(171.*layer_v);
            float light_band = 0.22+0.56*wave+0.34*etch.g;
            coat = smoothstep(0.22,0.42,cloud+0.08*f-0.19*pits-0.108*edge)*(1.-scar);
            paint = mix(vec3(0.005,0.02,0.012),vec3(0.009,0.171,0.081),cloud*light_band);
            paint += vec3(0.025,0.048,0.024)*smoothstep(0.73,0.87,wave)*cloud;
            if (id==mantle) {
                // A fresh break saws the green shell open. The thin
                // paler layers follow that actual cutting plane.
                float margin = rind_plane.w-dot(rind_plane.xyz,cell)+0.048*(cloud-0.5);
                float band = strip(margin,0.068,0.014,0.011)+0.41*strip(margin,0.118,0.008,0.009);
                paint += vec3(0.041,0.093,0.071)*band;
                coat *= smoothstep(0.003,0.046,margin);
            }
        }
    }
    if (tide) {
        vec3 ray = transpose(rot)*refract(-VIEW,n,0.394);
        fire += living_tide(ray,cloud,height,layer.b)*(main ? 1.0 : 0.39);
    }
    if (irid_area>0.0 && (UV2.y>0.0 || irid_area>=0.9999)) {
        reflection += rainbow(UV2,uv,angle,etch.rgb,cycle,0.48);
    }
    if (limonite) {
        vec4 rust = oxide(site,max(0.,height),0.48,scar,edge);
        paint = mix(paint,rust.rgb,rust.a);
        coat = max(coat,rust.a);
    }
    vec3 radiance = (body+reflection+fire)*contact*relief_v;
    NORMAL = n;
    ALBEDO = mix(0.21*body,paint,coat)*contact*relief_v;
    METALLIC = 0.61*(1.-coat);
    ROUGHNESS = mix(clamp(0.287+blur+0.13*pits+0.093*scar-0.042*bevel,0.212,0.63),0.79,coat);
    SPECULAR = 0.205;
    EMISSION = radiance*(1.-coat)+paint*coat*contact*0.11;
}

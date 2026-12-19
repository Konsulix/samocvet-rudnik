shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D bed_profile : repeat_disable, filter_linear;
uniform vec4 shelf;
uniform vec4 cores[10];
uniform vec4 spins[10];
uniform vec4 habit[10];
uniform vec3 bounce;
uniform float phase;
uniform vec4 carbonate; // warm end member, value, oxidation, fracture fill
uniform vec4 fissure;
uniform vec4 bedding;
uniform float softness;
varying vec3 site;
varying vec3 plane;
varying flat mat3 to_view;
varying float contact;

void vertex() {
    site = VERTEX;
    plane = NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    contact = 1.0;
    for (int i = 0; i < 10; ++i) {
        vec4 c = cores[i];
        if (c.w <= 0.0) break;
        // Match the footprint of a tilted cube or octahedron. Distance
        // from the centre alone leaves bright leaks around its corners.
        vec3 v = VERTEX - c.xyz;
        if (dot(v,v) > 4.0*c.w*c.w) continue;
        vec4 q = spins[i];
        vec3 h = abs(v+2.0*cross(q.xyz,cross(q.xyz,v)+q.w*v));
        float side = max(max(h.x,h.z),h.y) - c.w;
        float tip = (h.x+h.y+h.z-c.w*habit[i].x)*0.57735;
        contact = min(contact,smoothstep(-0.024,0.048+0.41*c.w,max(side,tip)));
    }
}

// Use the same scan, scale and projections for colour and relief. Rotate
// each local height gradient into rock space before blending across edges.
vec3 face(vec2 uv) {
    vec2 g = texture(relief,uv).rg * vec2(2.0,-2.0) + vec2(-1.0,1.0);
    return vec3(g,texture(stone,uv).g);
}

void fragment() {
    vec3 n = normalize(plane);
    vec3 p = site * 0.68 + phase;
    // Interpolate the common projection weights across the welded
    // surface independently of the sharper facet lighting normals.
    vec3 w = COLOR.rgb*COLOR.rgb;
    w *= w;
    w /= max(0.0001,dot(w, vec3(1.0)));
    vec3 a = face(p.yz);
    vec3 b = face(p.xz);
    vec3 c = face(p.xy);
    vec3 grad = vec3(w.y*b.x+w.z*c.x, w.x*a.x+w.z*c.y, w.x*a.y+w.y*b.y);
    float grain = dot(w,vec3(a.z,b.z,c.z));
    // A close lens can resolve individual grains below the main scan's
    // scale. On the game card this level is already subpixel.
    float footprint = max(0.0001,length(fwidth(p)));
    float focus = 1.0-smoothstep(0.0015,0.0065,footprint);
    if (focus > 0.001) {
        vec3 fine = p*4.29+0.36;
        float lod = max(0.0,log2(footprint*2290.0));
        vec3 speckle = vec3(textureLod(stone,fine.yz,lod).g,
                            textureLod(stone,fine.xz,lod).g,
                            textureLod(stone,fine.xy,lod).g);
        grain *= 1.0+focus*clamp((dot(w,speckle)-0.145)*3.2,-0.38,0.38);
    }
    float bed = -site.y + dot(site.xz, vec2(shelf.z, -shelf.w));
    vec2 uv = vec2(p.x + p.z * 0.53, p.y - p.z * 0.83);
    vec3 rock = texture(veils, uv * 0.72).rgb - 0.50;
    vec3 grit = texture(veils, uv * 4.27).rgb - 0.50;
    // Fine grain in a second direction, below the scale of the scan's
    // main cracks. The neutral mip keeps it quiet at card distance.
    vec2 fine_uv = vec2(p.x-0.68*p.z,p.z+0.81*p.y);
    vec3 dust = texture(veils,fine_uv*12.7).rgb;
    float parting = dot(site,bedding.xyz) + bedding.w + rock.g*0.040 + grit.g*0.009;
    float exposed = clamp(softness+0.72*rock.r+0.30*grit.r,0.0,1.0);
    float ledge = smoothstep(-0.02,0.028,parting)*(0.34+0.66*exposed);
    float pore = (1.0-smoothstep(0.002,0.027,abs(parting)))*exposed;
    float depth = bed + 0.14*rock.r + 0.045*grit.r;
    float rind = 1.0-smoothstep(-0.025,0.093,depth);
    float cracks = 1.0-smoothstep(0.053,0.124,grain);
    float joint = dot(site,fissure.xyz) + fissure.w + rock.r*0.035 + grit.g*0.006;
    float fracture = abs(joint);
    float halo = 1.0-smoothstep(0.0,0.092,fracture);
    float width = 0.015*max(0.0,carbonate.w+0.64*rock.g-0.23);
    // Narrow the visible trace when the vein grazes a broad flat break.
    width *= 1.0-0.49*smoothstep(0.72,0.98,abs(dot(n,fissure.xyz)));
    float aa = max(0.0014,0.60*fwidth(joint));
    float calcite = (1.0-smoothstep(width-aa,width+aa,fracture))*min(1.0,width/aa);
    float weather = smoothstep(0.28,0.81,0.39*carbonate.z + 0.68*rock.g +
                               0.32*grit.g + 0.34*cracks + 0.31*halo + 0.20*pore + 0.08*rind);
    vec3 host = mix(vec3(0.041,0.045,0.049),vec3(0.091,0.070,0.052),carbonate.x);
    host *= (0.57+0.84*carbonate.y)*(1.0+rock.r*0.53);
    host *= mix(vec3(1.0),vec3(0.76,0.81,0.88),ledge);
    host = mix(host,vec3(0.16,0.146,0.126), (0.21+0.34*rock.g)*rind);
    host = mix(host,vec3(0.123,0.058,0.025),weather*0.73);
    host = mix(host,vec3(0.252,0.223,0.173),calcite*(0.63+0.19*grit.r));
    float light = clamp(0.085+6.7*grain+0.52*grit.g,0.19,1.90);
    light *= (0.77+0.45*dust.g)*(1.0-0.43*pore-0.19*halo);
    light *= 1.0-0.42*smoothstep(0.18,0.71,dust.b)*(0.4+0.60*cracks);
    float shadow = texture(bed_profile,0.5+site.xz/(2.4*shelf.xy)).g;
    float shade = (0.19+0.81*contact)*(0.93+0.12*COLOR.a);
    shade *= 1.0-0.66*shadow*(1.0-smoothstep(0.085,0.19,bed));
    ALBEDO = host*light*shade;
    grad += 0.23*vec3(dust.r-0.5,dust.g-0.5,dust.g-dust.r);
    NORMAL = normalize(to_view*(n + (grad-dot(grad,n)*n)*(1.09-0.28*calcite)));
    ROUGHNESS = clamp(0.84+0.17*grit.r-0.32*calcite-0.09*rind,0.41,0.97);
    SPECULAR = 0.17;
    EMISSION = (1.0-contact)*bounce*0.022*rind*light;
}

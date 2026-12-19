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
uniform bool pale;
uniform bool limonite;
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
    // Iron follows the two physical breaks and their weathered margins.
    // The local scan supplies small offshoots, never a painted basal band.
    float fissure_width = (0.030+0.054*carbonate.w)*(1.0+0.70*rock.g+0.41*grit.r);
    float aa = max(0.0014,0.57*fwidth(joint));
    float seam = 1.0-smoothstep(0.003,fissure_width+aa,fracture);
    float strand = 1.0-smoothstep(0.001,0.013+aa,fracture);
    float lip = (1.0-smoothstep(0.001,0.052,abs(parting)))*exposed;
    float supply = smoothstep(-0.15,0.44,0.30*carbonate.z+0.89*rock.g+0.66*grit.r);
    float seep = smoothstep(-0.18,0.29,rock.r-0.65*grit.g+0.08*carbonate.y);
    float crossing = seam*(0.12+0.95*supply)*(0.57+0.61*carbonate.w);
    float bed_iron = lip*(0.07+0.94*seep)*(0.10+0.90*smoothstep(0.15,0.55,carbonate.z));
    // The alpha of the welded rock carries local convexity. Darken
    // recesses in the actual mesh and let iron collect in their lips.
    float hollow = 1.0-smoothstep(0.12,0.52,COLOR.a);
    float chipped = smoothstep(0.55,0.95,COLOR.a);
    float iron = max(crossing,bed_iron)*(1.0+0.43*hollow-0.15*chipped);
    iron = clamp(iron+cracks*supply*(0.14+0.55*halo+0.35*lip),0.0,1.0);
    vec3 graphite = mix(vec3(0.016,0.019,0.026),vec3(0.029,0.028,0.031),carbonate.x);
    vec3 host = graphite*(0.81+0.54*carbonate.y)*(1.0+rock.r*0.49);
    host *= mix(vec3(1.0),vec3(0.76,0.80,0.90),ledge);
    vec3 crust = mix(vec3(0.059,0.065,0.071),vec3(0.104,0.098,0.088),carbonate.x);
    host = mix(host,crust,rind*(0.44+0.49*rock.g+0.14*grit.g));
    vec3 rust = mix(vec3(0.102,0.036,0.014),vec3(0.208,0.077,0.021),0.58+0.75*grit.g);
    float glint = smoothstep(0.49,0.88,dust.g+grit.r*0.42+rock.g*0.34);
    rust *= 1.0+glint*seam*0.65;
    host = mix(host,rust,iron);
    host *= 1.0-0.54*strand*(0.65+0.7*grit.r);
    if (pale) {
        vec3 chalk = mix(vec3(0.28,0.33,0.40),vec3(0.46,0.45,0.42),carbonate.x);
        host = chalk*(0.84+0.36*carbonate.y+0.17*rock.r);
        host *= 1.0-0.15*ledge-0.24*cracks-0.29*strand;
        host *= mix(vec3(1.0),vec3(0.65,0.72,0.81),rind);
        host = mix(host,vec3(0.255,0.17,0.096),iron*0.49);
    }
    float light = clamp(0.085+6.7*grain+0.52*grit.g,0.19,1.90);
    if (pale) light = 0.32+0.68*light;
    light *= (0.77+0.45*dust.g)*(1.0-0.30*pore-0.14*halo);
    light *= 1.0-0.42*smoothstep(0.18,0.71,dust.b)*(0.4+0.60*cracks);
    float shadow = texture(bed_profile,0.5+site.xz/(2.4*shelf.xy)).g;
    float shade = (0.19+0.81*contact)*(0.98-0.42*hollow+0.37*chipped);
    shade *= 1.0-(pale ? 0.81 : 0.66)*shadow*(1.0-smoothstep(0.085,0.19,bed));
    if (limonite) {
        float rise = 1.0-smoothstep(0.06,0.29,bed);
        float contact_rust = rise*((1.0-contact)*0.82+shadow*0.63+0.49*cracks);
        float depth_rust = 0.72*rock.r+0.36*grit.g+0.21*hollow+0.21*lip;
        float film = smoothstep(0.32,0.94,contact_rust+depth_rust+0.36*iron);
        vec3 ochre = mix(vec3(0.095,0.022,0.005),vec3(0.35,0.128,0.038),0.51+0.84*grit.g);
        host = mix(host,ochre*(0.89+0.37*rock.g),film);
        shade = mix(shade,max(0.33,shade),film);
    }
    ALBEDO = host*light*shade;
    grad += 0.23*vec3(dust.r-0.5,dust.g-0.5,dust.g-dust.r);
    NORMAL = normalize(to_view*(n + (grad-dot(grad,n)*n)*(0.95-0.18*iron)));
    ROUGHNESS = clamp(0.87+0.16*grit.r+0.07*iron-0.038*rind,0.72,0.98);
    SPECULAR = 0.115;
    EMISSION = (1.0-contact)*bounce*0.022*rind*light;
}

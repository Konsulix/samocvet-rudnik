shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform vec4 shelf;
uniform vec4 cores[10];
uniform vec3 bounce;
uniform float phase;
uniform vec4 carbonate; // warm end member, value, oxidation, fracture fill
uniform vec4 fissure;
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
        float d = length(c.xyz - VERTEX) / c.w;
        contact = min(contact, smoothstep(0.88, 1.67, d));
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
    vec3 w = n*n;
    w *= w;
    w /= dot(w, vec3(1.0));
    vec3 a = face(p.yz);
    vec3 b = face(p.xz);
    vec3 c = face(p.xy);
    vec3 grad = vec3(w.y*b.x+w.z*c.x, w.x*a.x+w.z*c.y, w.x*a.y+w.y*b.y);
    float grain = dot(w,vec3(a.z,b.z,c.z));
    float bed = -site.y + dot(site.xz, vec2(shelf.z, -shelf.w));
    vec2 uv = vec2(p.x + p.z * 0.53, p.y - p.z * 0.83);
    vec3 rock = texture(veils, uv * 0.72).rgb - 0.50;
    vec3 grit = texture(veils, uv * 4.27).rgb - 0.50;
    float depth = bed + 0.14*rock.r + 0.045*grit.r;
    float rind = 1.0-smoothstep(-0.025,0.093,depth);
    float cracks = 1.0-smoothstep(0.053,0.124,grain);
    float joint = dot(site,fissure.xyz) + fissure.w + rock.r*0.093 + grit.g*0.014;
    float fracture = abs(joint);
    float halo = 1.0-smoothstep(0.0,0.092,fracture);
    float width = 0.018*max(0.0,carbonate.w+0.77*rock.g-0.23);
    float aa = max(0.0014,0.60*fwidth(joint));
    float calcite = (1.0-smoothstep(width-aa,width+aa,fracture))*min(1.0,width/aa);
    float weather = smoothstep(0.22,0.72, 0.36*carbonate.z + 0.73*rock.g +
                               0.39*grit.g + 0.29*cracks + 0.28*halo + 0.09*rind);
    vec3 host = mix(vec3(0.058,0.060,0.062),vec3(0.105,0.077,0.054),carbonate.x);
    host *= (0.76+0.63*carbonate.y)*(1.0+rock.r*0.57);
    host = mix(host,vec3(0.22,0.184,0.145), (0.36+0.43*rock.g)*rind);
    host = mix(host,vec3(0.151,0.068,0.025),weather*0.79);
    host = mix(host,vec3(0.35,0.31,0.25),calcite*0.76);
    float light = clamp(0.10+6.6*grain+0.59*grit.g,0.19,1.90);
    float shade = (0.34+0.66*contact)*(0.84+0.31*COLOR.r);
    ALBEDO = host*light*shade;
    NORMAL = normalize(to_view*(n + (grad-dot(grad,n)*n)*(0.92-0.28*calcite)));
    ROUGHNESS = clamp(0.84+0.17*grit.r-0.32*calcite-0.09*rind,0.41,0.97);
    SPECULAR = 0.17;
    EMISSION = (1.0-contact)*bounce*0.022*rind*light;
}

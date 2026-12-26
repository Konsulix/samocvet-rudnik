shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;
uniform sampler2D silt : repeat_enable, filter_linear_mipmap;
uniform bool metal;
varying vec3 cell;
varying flat float radius;

void vertex() {
    cell = CUSTOM0.xyz;
    radius = CUSTOM0.w;
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 r = reflect(-normalize(VIEW),n);
    vec2 uv = vec2(cell.x-.58*cell.z,cell.y)*.48+COLOR.b;
    vec3 cloud = texture(silt,uv).rgb;
    float slope = dot(n,vec3(-.44,.52,.76));
    float face = clamp(.43+.61*slope,0.,1.);
    float base = smoothstep(.015,.719,cell.y);
    float shade = (.186+.814*base)*(.58+.42*smoothstep(.03,.286,radius));
    float ragged = abs(sin(310.*cell.y+9.*cloud.r+3.1*UV.y));
    float ribs = 1.-smoothstep(.0,.32,ragged);
    if (metal) {
        float tooth = abs(cell.x)*.69+cell.y+.009*cloud.r;
        float split = .5+.5*cos(tooth*186.+.98*cloud.g);
        float sky = clamp(.52+.49*r.y-.37*r.x,0.,1.);
        float key = smoothstep(.61,.74,r.y-.32*r.x)*smoothstep(-.26,.42,r.z);
        float bar = 1.-smoothstep(.037,.129,abs(.74*r.x+.32*r.y-.48));
        vec3 brass = mix(vec3(.412,.257,.081),vec3(.763,.571,.251),COLOR.r);
        vec3 light = brass*(.029+.158*sky*sky+.44*key)+vec3(.426,.398,.296)*bar;
        float etched = .64+.251*split+.071*ribs;
        ALBEDO = brass*shade*etched;
        EMISSION = light*shade*etched;
        ROUGHNESS = .214+.15*cloud.r+.083*split;
        METALLIC = .772;
        SPECULAR = .39;
    } else {
        vec3 milk = mix(vec3(.141,.174,.198),vec3(.392,.423,.454),COLOR.r);
        milk = mix(vec3(.178,.117,.069),milk,smoothstep(.096,.675,cell.y+cloud.r*.22));
        milk *= .51+.47*cloud.r+.137*cloud.g-.26*cloud.b+.069*ribs;
        ALBEDO = milk*shade;
        EMISSION = milk*shade*(.067+.098*face);
        ROUGHNESS = clamp(.317+.156*cloud.r+.137*COLOR.g+.075*ribs-.13*UV.x,.213,.618);
        METALLIC = .0;
        SPECULAR = .35;
    }
    AO = .42+.58*shade;
}

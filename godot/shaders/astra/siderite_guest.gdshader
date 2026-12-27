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
    vec3 flecks = texture(silt,uv*2.88+cell.xz*.468).rgb;
    float slope = dot(n,vec3(-.44,.52,.76));
    float face = clamp(.43+.61*slope,0.,1.);
    float base = smoothstep(.015,.719,cell.y);
    float shade = (.186+.814*base)*(.58+.42*smoothstep(.03,.286,radius));
    float position = 222.*cell.y+9.*cloud.r+3.1*UV.y;
    float ragged = abs(sin(position));
    float ribs = (1.-smoothstep(.0,.32,ragged))*(1.-smoothstep(.7,3.2,fwidth(position)));
    if (metal) {
        float tooth = abs(cell.x)*.69+cell.y+.023*cloud.r;
        float crest = tooth*142.+2.13*cloud.g+1.056*flecks.g;
        float detail = 1.-smoothstep(1.34,4.27,fwidth(crest));
        float split = .5+.5*cos(crest)*detail;
        float patina = smoothstep(.542,.79,cloud.r+.29*flecks.g+.13*cloud.b);
        float sky = clamp(.52+.49*r.y-.37*r.x,0.,1.);
        float key = smoothstep(.61,.74,r.y-.32*r.x)*smoothstep(-.26,.42,r.z);
        float bar = 1.-smoothstep(.037,.129,abs(.74*r.x+.32*r.y-.48));
        vec3 brass = mix(vec3(.412,.257,.081),vec3(.763,.571,.251),COLOR.r);
        brass = mix(brass,vec3(.334,.181,.074),patina*.61);
        vec3 light = brass*(.029+.158*sky*sky+.44*key)+vec3(.426,.398,.296)*bar;
        float etched = (.66+.195*split+.082*ribs)*(.62+.41*flecks.r+.226*cloud.g);
        NORMAL = normalize(n+.048*vec3(flecks.g-.34,cloud.g-.32,cloud.r-.5));
        ALBEDO = brass*shade*etched;
        EMISSION = light*shade*etched*(1.-.41*patina);
        ROUGHNESS = .203+.126*cloud.r+.071*split+.138*patina;
        METALLIC = .772;
        SPECULAR = .39;
    } else {
        vec3 milk = mix(vec3(.126,.171,.194),vec3(.411,.425,.447),COLOR.r);
        float bloom = smoothstep(.19,.62,cell.y+cloud.r*.39+.12*flecks.r);
        milk = mix(vec3(.187,.097,.038)*(.47+flecks.r),milk,bloom);
        float wisps = smoothstep(.28,.792,cloud.r+.397*flecks.g+.119*flecks.r);
        milk *= .453+.537*wisps+.107*flecks.r-.26*cloud.b-.21*flecks.b+.068*ribs;
        float chip = smoothstep(.59,.89,cell.y+.33*flecks.g-.17*cloud.r);
        milk *= 1.-.277*chip*(1.-wisps);
        NORMAL = normalize(n+.087*vec3(flecks.g-.24,cloud.g-.29,cloud.r-.5));
        ALBEDO = milk*shade;
        EMISSION = milk*shade*(.067+.098*face);
        ROUGHNESS = clamp(.317+.156*cloud.r+.137*COLOR.g+.075*ribs-.13*UV.x,.213,.618);
        METALLIC = .0;
        SPECULAR = .35;
    }
    AO = .42+.58*shade;
}

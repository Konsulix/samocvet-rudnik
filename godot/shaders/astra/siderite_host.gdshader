shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D ore : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D chips : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D host : repeat_disable, filter_linear_mipmap;
uniform vec3 fresh;
uniform vec3 crust;
uniform vec3 layers;
uniform float bed_span;
uniform float seam;
uniform mat3 to_bed;

varying vec3 site;
varying vec3 slope;
varying flat mat3 frame;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]))*transpose(to_bed);
    site = to_bed*VERTEX;
    slope = to_bed*NORMAL;
}

vec3 planar(sampler2D tex, vec3 xyz, vec3 w) {
    return texture(tex,xyz.yz).rgb*w.x+texture(tex,xyz.xz).rgb*w.y+texture(tex,xyz.xy).rgb*w.z;
}

void fragment() {
    vec3 n = normalize(slope);
    vec3 w = n*n;
    w *= w;
    w /= dot(w,vec3(1));
    float bed = dot(site,layers);
    vec3 space = vec3(site.x+site.z*.16,bed*1.17,site.z-site.x*.18);
    vec3 grain = planar(ore,space*1.08+seam,w);
    vec3 slabs = planar(chips,space*.77+vec3(.39,seam,.26),w);
    vec3 detail = planar(noise_map,space*1.23-seam,w)-.5;
    vec2 weave = vec2(space.x+.67*site.y,space.z-.59*site.y)+grain.r*.036;
    vec3 sand = texture(ore,weave*3.1).rgb;
    vec2 flecks = texture(noise_map,2.4*weave).rg-.5;
    float grit = .51*detail.x+.41*detail.y+.46*flecks.x;
    float light = dot(grain,vec3(.45,.41,.14));
    float seam_y = bed+seam+light*.063+slabs.g*.12+grit*.031;
    float line = abs(sin(seam_y*15.0));
    float crack = 1.0-smoothstep(.012,.29,line);
    float ore_v = smoothstep(.47,.81,slabs.r+.49*light+.39*grit);
    float coat = smoothstep(.06,.91,COLOR.r+.28+.46*grit-.91*slabs.g-.51*light+.19*crack);
    float salt = (1.0-coat)*smoothstep(.41,.69,sand.g+.22*grit+.29*light);
    vec3 pigment = mix(fresh,crust,coat);
    pigment = mix(pigment,vec3(.14,.059,.022),ore_v*(.24+.51*crack));
    pigment *= max(.12,1.89*light+.72*slabs.g+.44*sand.r-.17+.59*grit);
    pigment *= (.68+.47*COLOR.g)*(1.-.51*crack);
    pigment += vec3(.045,.037,.03)*salt;
    pigment *= .805+.23*smoothstep(.16,.59,slabs.g+.28*sand.r);
    // The mudstone is stained by carbonate and iron on the broken rim.
    float halo = smoothstep(.016,.93,(1.-COLOR.a)*(1.36-.61*grain.r+.52*grit));
    pigment = mix(pigment,pigment*vec3(.75,.49,.28)+vec3(.028,.011,.003),halo);

    vec2 mask = .5+site.xz/bed_span;
    vec4 foot = textureLod(host,mask,.17);
    float level = (foot.r/max(foot.a,.025)-.53)/.63;
    float cover = foot.g*.47+.34*textureLod(host,mask,1.38).g+.19*textureLod(host,mask,2.7).g;
    float shade = (1.0-.922*cover*smoothstep(-.23,-.025,site.y-level));
    shade *= .67+.33*smoothstep(-.54,.02,site.y);
    vec2 noise = 1.18*detail.xy+.52*flecks;
    NORMAL = normalize(NORMAL+frame*vec3(noise.x,noise.y,noise.x*.84-noise.y*.53));
    ALBEDO = pigment*shade;
    ROUGHNESS = clamp(.76+.18*coat+.09*crack-.075*salt,.66,.97);
    SPECULAR = .155;
    AO = clamp(shade*(.53+.47*smoothstep(.06,.32,light)),.084,1.);
    if (COLOR.b<.41) {
        float worn = smoothstep(.271,.662,.56*grain.r+.51*slabs.g+.26*grit+.18*line);
        vec3 patina = mix(vec3(.071,.032,.016),crust,.19+.56*slabs.g);
        patina = mix(patina,mix(fresh,vec3(.176,.112,.054),.32),.58*worn);
        ALBEDO = patina*(.238+light*1.58+.76*sand.r+grit)*(.65+.4*ore_v)*(1.-.33*crack);
        ROUGHNESS = .91;
    }
    if (COLOR.b>.66) {
        float ore_fill = smoothstep(.83,.96,COLOR.b);
        float cleft = clamp(1.09*light+.74*slabs.g+.42*sand.r+.36*grit,.0,1.);
        vec3 oxide = vec3(.131,.061,.023)*(.11+cleft);
        vec3 vein = mix(vec3(.093,.029,.009),vec3(.711,.339,.084),cleft*cleft);
        vein *= .34+.68*smoothstep(.047,.495,light+.16*grit+.29*sand.g);
        ALBEDO = mix(oxide,vein,ore_fill)*shade;
        ROUGHNESS = .61-.264*ore_fill;
        SPECULAR = .194+.13*ore_fill;
        EMISSION = vein*ore_fill*(.046+.17*cleft)*shade;
    }
}

uniform bool limonite;

// Bed-relative elevation, contact lighting and local relief from the rock.
void stain_rock(float bed, float contact, float shadow, float cracks, vec3 rock,
                float grit, float hollow, float lip, float iron, inout vec3 host, inout float shade) {
    float rise = 1.0-smoothstep(0.06,0.29,bed);
    float contact_rust = rise*((1.0-contact)*0.82+shadow*0.63+0.49*cracks);
    float depth_rust = 0.72*rock.r+0.36*grit+0.21*hollow+0.21*lip;
    float film = smoothstep(0.32,0.94,contact_rust+depth_rust+0.36*iron);
    vec3 ochre = mix(vec3(0.095,0.022,0.005),vec3(0.35,0.128,0.038),0.51+0.84*grit);
    host = mix(host,ochre*(0.89+0.37*rock.g),film);
    shade = mix(shade,max(0.33,shade),film);
}

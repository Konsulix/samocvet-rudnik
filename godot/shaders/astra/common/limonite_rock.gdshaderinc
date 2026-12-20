uniform bool limonite;
uniform vec3 oxide_tint;
uniform float oxide_density;
uniform float oxide_height;

// Bed-relative elevation, contact lighting and local relief from the rock.
void stain_rock(float bed, float contact, float shadow, float cracks, vec3 rock,
                float grit, float hollow, float lip, float iron, inout vec3 host, inout float shade) {
    float rise = 1.0-smoothstep(0.06,0.29*oxide_height,bed);
    float contact_rust = rise*((1.0-contact)*0.82+shadow*0.63+0.49*cracks);
    float depth_rust = 0.72*rock.r+0.36*grit+0.21*hollow+0.21*lip;
    // Keep individual folded sheets visible through iron-rich patches.
    float pool = contact_rust+depth_rust+0.36*iron;
    float film = oxide_density*smoothstep(0.32,0.94,pool*oxide_density);
    film *= mix(1.0,clamp(0.49+hollow*0.52+grit*0.46+iron,0.19,1.0),1.0-oxide_density);
    vec3 ochre = mix(vec3(0.095,0.022,0.005),vec3(0.35,0.128,0.038),0.51+0.84*grit);
    host = mix(host,oxide_tint*ochre*(0.89+0.37*rock.g),film);
    shade = mix(shade,max(0.33,shade),film);
}

// The glass and the exposed matrix use one folded surface and one palette.
uniform mat3 bed_frame;
uniform vec2 strata;
uniform int matrix_kind;
uniform sampler2D grit_map : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D slip_map : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 centres[16];   // specimen centre and radius
uniform vec4 turns[16];     // specimen -> crystal
uniform vec4 habit[16];     // half-length, taper, shoulder heights

vec2 vein_map(vec3 p) {
    return vec2(p.x+0.69*p.z,p.y-0.64*p.z-0.15*p.x)*vec2(0.47,0.84)+strata.x;
}

float fold(vec3 p) {
    return p.y+strata.y*p.x-0.09*p.z+0.058*sin(3.21*p.x+2.7*p.z+strata.x);
}

vec3 broken_stone(vec3 p, vec3 grain, vec3 vein, float fresh, float cut) {
    float a=dot(grain,vec3(0.32,0.51,0.17));
    float b=dot(vein,vec3(0.41,0.42,0.17));
    float f=fold(p)+0.093*(a-0.18)+0.052*(b-0.35);
    float v=f*(35.0+9.0*sin(strata.x))+0.83*b+strata.x;
    float sheets=sin(v)+0.46*sin(2.45*v+3.1*vein.r)+0.29*cos(4.23*v-1.6*grain.g);
    float bright=smoothstep(-0.74,1.42,sheets+2.1*(b-0.26));
    float iron=smoothstep(0.056,0.22,vein.r-vein.b+grain.r*0.058);
    float sugar=smoothstep(0.23,0.76,0.39*a+b);
    float core=f+0.22+0.068*sin(3.7*p.z+1.2*p.x+strata.x)+0.049*sin(strata.x+7.0*p.x);
    float split=1.0-smoothstep(0.002,0.025,abs(core+0.087+0.047*a));
    float seam=1.0-smoothstep(0.005,0.032+0.059*sugar,abs(core));
    vec3 husk=vec3(0.072,0.057,0.049);
    vec3 dull=vec3(0.021,0.024,0.031);
    vec3 mica=vec3(0.151,0.174,0.216);
    if (matrix_kind==1) {
        dull=vec3(0.067,0.038,0.027);
        mica=vec3(0.38,0.242,0.122);
        husk=vec3(0.13,0.069,0.051);
    }
    vec3 mineral=mix(dull,mica,0.53*bright+0.39*sugar);
    if (matrix_kind==2) {
        // Pale broken calcite in dark shale, with separated carbon lenses.
        float shale=smoothstep(-0.58,0.49,sheets*0.69+2.3*(b-0.25)+0.32*sin(9.8*f));
        mineral=mix(vec3(0.036,0.031,0.032),vec3(0.54,0.48,0.393),0.042+0.958*shale);
        mineral=mix(mineral,vec3(0.68,0.70,0.71),sugar*0.44);
        husk=vec3(0.32,0.267,0.20);
    }
    vec3 body=mix(husk,mineral,clamp(fresh*0.49+b*0.72+0.41,0.0,1.0));
    body=mix(body,vec3(0.29,0.097,0.026),iron*(1.0-0.71*fresh)*0.63);
    body=mix(body,vec3(0.49,0.44,0.341),seam*(0.30+0.53*sugar));
    float contrast=(0.33+2.31*a)*(0.35+1.89*b);
    return body*contrast*(0.89+0.32*(cut-0.5))*(1.0-0.67*split)*(matrix_kind==2 ? 0.68 : 0.89);
}

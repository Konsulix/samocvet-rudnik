shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D rind : repeat_enable, filter_linear_mipmap;
uniform sampler2D ribbon : repeat_enable, filter_linear_mipmap;
uniform sampler3D surrounds : filter_linear, repeat_disable;
uniform vec3 volume_origin;
uniform float volume_scale;
uniform bool azure;
varying vec3 site;
varying vec3 axis;
varying vec3 local;
varying flat mat3 frame;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = VERTEX;
    axis = NORMAL;
    local = vec3(UV,UV2.x);
}

void fragment() {
    vec3 n = normalize(axis);
    vec3 probe = (site-volume_origin+0.091*n)*volume_scale+0.5;
    vec2 area = texture(surrounds,probe).rg;
    float shade = 1.0-min(0.82,0.65*area.r+0.59*area.g);
    vec2 k = vec2(local.x+0.65*local.z,local.y-0.18*local.z);
    vec4 raw = texture(rind,k*0.52+COLOR.a);
    vec4 etch = texture(rind,k*1.41+COLOR.r);
    vec3 bump = frame*vec3(raw.b-0.54,etch.b-0.58,raw.g-0.5);
    bump -= dot(bump,NORMAL)*NORMAL;
    float frost = 0.63*(raw.b-0.56)+0.44*(etch.b-0.56);
    if (azure) {
        float t = local.x*0.11+local.z*0.046+local.y*0.007;
        vec4 ridges = texture(ribbon,vec2(t+0.0016*raw.r,local.y*0.31)+COLOR.a);
        float stria = 0.61*ridges.b+0.31*ridges.a+0.28*ridges.g;
        float age = 0.58+0.24*local.y+0.58*(COLOR.r-0.5)+0.53*frost;
        float reflectance = pow(1.0-max(0.0,dot(NORMAL,VIEW)),2.0);
        float zone = smoothstep(0.16,0.96,age+0.43*(stria-0.5));
        vec3 blue = mix(vec3(0.0018,0.003,0.033),vec3(0.008,0.071,0.49),zone*zone);
        vec3 chalk = mix(vec3(0.012,0.045,0.138),vec3(0.091,0.304,0.648),raw.b);
        float soft = smoothstep(0.42,0.76,0.39*etch.b+0.32*raw.g+0.31*COLOR.b+0.061*local.y);
        vec3 albedo = mix(blue,chalk,soft*0.74);
        albedo *= (0.65+0.57*stria+0.31*frost)*(1.0-0.42*raw.a);
        NORMAL = normalize(NORMAL+bump*(0.058+0.24*COLOR.b)+frame[0]*(stria-0.5)*0.103);
        ALBEDO = albedo*shade;
        EMISSION = shade*(blue*(0.105+reflectance*0.38)+vec3(0.002,0.012,0.054)*reflectance);
        ROUGHNESS = clamp(0.31-0.13*COLOR.g+0.23*COLOR.b+0.14*frost+0.17*soft,0.16,0.78);
        SPECULAR = 0.41*shade;
    } else {
        vec4 host = texture(rind,site.xy*1.49+site.z*0.79);
        float verdigris = 0.25*COLOR.r+0.48*raw.g+0.33*etch.r+0.38*frost+0.051*local.y;
        vec3 glaze = mix(vec3(0.004,0.139,0.151),vec3(0.024,0.56,0.675),smoothstep(0.23,0.71,verdigris));
        glaze = mix(glaze,vec3(0.298,0.702,0.73),smoothstep(0.66,0.88,verdigris+0.12*host.g));
        float skin = smoothstep(0.61,0.87,host.r+0.21*(1.0-raw.b)+0.13*host.a);
        vec3 flint = mix(vec3(0.019,0.047,0.035),vec3(0.089,0.061,0.029),host.b);
        glaze = mix(glaze,flint,min(0.98,skin+0.71*raw.a+0.064*(1.0-etch.b)));
        NORMAL = normalize(NORMAL+bump*0.32);
        ALBEDO = glaze*(0.86+0.33*frost)*shade;
        ROUGHNESS = 0.476+0.21*skin+0.24*frost;
        SPECULAR = 0.29*shade;
    }
}

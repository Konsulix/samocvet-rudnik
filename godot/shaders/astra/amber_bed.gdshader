shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D sediment_scan : filter_linear_mipmap,repeat_enable;
uniform sampler2D fields : filter_linear_mipmap,repeat_enable;
uniform sampler2D boundary : filter_linear,repeat_disable;
uniform mat3 to_amber;
uniform mat3 pose;
uniform vec3 radius;
uniform vec2 offset;
uniform float marl;
uniform float scale;
varying vec3 local;
varying vec3 stone;
varying vec3 face;
varying mat3 frame;

void vertex() {
    local = transpose(pose)*VERTEX;
    stone = (to_amber*VERTEX) / radius;
    face = transpose(pose)*NORMAL;
    mat3 mv = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(mv[0]),normalize(mv[1]),normalize(mv[2]))*pose;
}

float distance_to_amber(vec3 p) {
    vec2 v = p.xy/max(dot(abs(p),vec3(1)),0.0001);
    if (p.z<0.0) {
        v = (1.0-abs(v.yx))*mix(vec2(-1),vec2(1),step(vec2(0),v));
    }
    return length(p)-textureLod(boundary,0.5+(80.0/161.0)*v,0.0).w;
}

void fragment() {
    vec3 n = normalize(face);
    vec3 du = dFdx(local);
    vec3 dv = dFdy(local);
    vec3 flat_n = normalize(cross(du,dv));
    n = normalize(mix(n,flat_n*sign(dot(flat_n,n)),0.64));
    vec3 xyz = local*scale;
    vec3 blend = pow(abs(face),vec3(5.5));
    blend /= max(0.001,dot(blend,vec3(1.0)));
    vec3 rock = texture(sediment_scan,xyz.zy+offset).rgb*blend.x
          + texture(sediment_scan,xyz.zx+offset.yx).rgb*blend.y
          + texture(sediment_scan,xyz.xy+offset).rgb*blend.z;
    vec4 grit = texture(fields,vec2(xyz.x-0.64*xyz.z,xyz.y+0.38*xyz.z)*1.14+offset);
    float relief = dot(rock,vec3(0.26,0.58,0.16));
    // Eroded bedding and fissures continue across the cut planes.
    float level = local.y + 0.051*local.x + 0.027*grit.r + 0.007*grit.g;
    vec4 strata = texture(fields, vec2(local.x*0.126+local.z*0.092,level*1.52)+offset);
    vec4 seam = texture(fields,vec2(local.x*0.084-local.z*0.17,level*0.691)+offset.yx);
    float cleft = 1.0-smoothstep(0.024,0.113,abs(strata.r-0.487)+strata.b*0.046);
    cleft *= (1.0-0.83*abs(n.y))*smoothstep(0.27,0.73,strata.g);
    float lamina = smoothstep(0.55,0.79,seam.r+strata.g*0.16)*(1.0-0.64*abs(n.y));
    float edge = 0.82*relief + 0.127*grit.b + 0.057*strata.b -0.094*cleft -0.075*lamina;
    vec3 slope = (du*dFdx(edge)/max(1e-8,dot(du,du)) + dv*dFdy(edge)/max(1e-8,dot(dv,dv)));
    n = normalize(n-clamp(0.019*slope,vec3(-0.58),vec3(0.58)));
    vec3 normal = frame*n;
    float key = max(0.0,dot(normal,normalize(vec3(-0.56,0.798,0.48))));
    float fill = max(0.0,dot(normal,normalize(vec3(0.9,0.13,0.45))));
    float bounce = max(0.0,dot(normal,normalize(vec3(0.21,0.64,-0.83))));
    float split = clamp(COLOR.r*0.54+grit.r*0.56+strata.g*0.36-0.216,0.0,1.0);
    float weather = smoothstep(0.398,0.755,split);
    float value = clamp((relief-0.39)*3.13 + 0.51*grit.g+0.41*strata.r+COLOR.b*0.38-0.178,0.0,1.0);
    vec3 fresh = mix(vec3(0.062,0.098,0.127),vec3(0.195,0.219,0.18),marl);
    vec3 oxide = mix(vec3(0.131,0.118,0.09),vec3(0.264,0.18,0.098),marl);
    vec3 color = mix(fresh,oxide,weather) * (0.32+1.3*value);
    color *= (0.69+0.54*grit.a)*(1.0-0.59*cleft)*(1.0-0.34*lamina);
    float dist = distance_to_amber(stone);
    float occlusion = 0.23+0.77*COLOR.g;
    float foot = smoothstep(-0.006,0.257,dist);
    vec3 light = vec3(0.16,0.184,0.214) + vec3(0.93,0.865,0.78)*key
        + vec3(0.27,0.314,0.395)*fill + vec3(0.48,0.39,0.38)*bounce;
    color *= light * occlusion * (0.18+0.82*foot);
    color += vec3(0.054,0.016,0.002)*(1.0-foot)*smoothstep(0.0,0.116,dist)*occlusion;
    ALBEDO = color;
}

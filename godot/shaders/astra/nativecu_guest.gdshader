shader_type spatial;
render_mode cull_back, unshaded;

uniform vec4 boundaries[224];
uniform int kind;
uniform sampler2D etch : filter_linear_mipmap,repeat_enable;
uniform sampler2D rock : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler3D surrounds : filter_linear,repeat_disable;
uniform vec3 volume_origin;
uniform float volume_scale;
uniform float phase;
varying vec3 site;
varying vec4 local;
varying flat vec4 spin;
varying flat mat3 into_view;

vec3 rotate_by(vec4 q,vec3 v) {
    return v+2.0*cross(q.xyz,cross(q.xyz,v)+q.w*v);
}

void vertex() {
    site=VERTEX;
    local=CUSTOM0;
    spin=CUSTOM1;
    mat3 m=mat3(MODELVIEW_MATRIX);
    into_view=m*(1./length(m[0]));
}

float reflectance(vec3 r) {
    float panel = 1.-smoothstep(0.048,0.118,abs(r.x+0.38*r.z-0.18));
    float sweep = 1.-smoothstep(0.06,0.17,abs(r.y-0.31*r.x-0.17));
    float lamp = smoothstep(0.89,0.972,dot(r,normalize(vec3(-0.49,0.71,0.45))));
    return 0.073+0.35*max(r.y,0.)+3.1*panel+1.6*sweep+3.86*lamp;
}

void fragment() {
    vec2 uv=vec2(site.x-0.73*site.z,site.y+0.62*site.z)+phase;
    vec4 grit=texture(etch,uv*4.18);
    vec3 n=normalize(NORMAL+0.092*(grit.rgb-0.5));
    float f=pow(1.-clamp(dot(VIEW,n),0.,1.),5.);
    float edge=smoothstep(0.82,0.96,COLOR.b);
    vec3 r=reflect(-VIEW,n);
    float spec=reflectance(r)*(0.65+0.38*grit.b);
    float eta=kind==0 ? 0.388 : (kind==1 ? 0.62 : 0.65);
    vec3 into=transpose(into_view)*refract(-VIEW,n,eta);
    vec3 ray=rotate_by(vec4(-spin.xyz,spin.w),into);
    float path=4.;
    vec3 far_n=vec3(0.,-1.,0.);
    int base=int(round(UV.x))*16;
    int count=int(round(UV.y));
    for (int i=0;i<16;++i) {
        if (i>=count) break;
        vec4 cut=boundaries[base+i];
        float rate=dot(cut.xyz,ray);
        if (rate<0.0001) continue;
        float t=(cut.w-dot(cut.xyz,local.xyz))/rate;
        if (t>0.001 && t<path) {
            path=t;
            far_n=cut.xyz;
        }
    }
    vec3 exit_p=site+into*path*local.w;
    vec3 axis=rotate_by(spin,far_n);
    vec3 outside=refract(into,-axis,1./eta);
    bool bounce=dot(outside,outside)<0.001;
    if (bounce) outside=reflect(into,axis);
    vec3 q=exit_p+0.108*outside;
    vec2 cover=texture(surrounds,(q-volume_origin)*volume_scale+0.5).rg;
    vec2 backing=texture(surrounds,(q+0.17*outside-volume_origin)*volume_scale+0.5).rg;
    cover=max(cover,0.84*backing);
    vec3 wall=texture(rock,vec2(q.x-0.56*q.z,q.y-0.74*q.z)*0.82+phase).rgb;
    float light=0.11+0.89*max(0.,dot(n,normalize(vec3(0.57,0.87,0.38))));
    vec3 horizon=mix(vec3(0.021,0.024,0.048),vec3(0.63,0.74,0.91),smoothstep(-0.16,0.88,outside.y));
    vec3 ground=mix(horizon,wall*0.68,cover.g);
    ground=mix(ground,vec3(0.94,0.304,0.185)*(0.26+wall.r*1.6),cover.r);
    float reflection=0.041+0.38*f+0.043*edge;
    float gate=smoothstep(-0.69,0.31,local.y);
    float fleck=smoothstep(0.46,0.97,grit.a+0.64*grit.b);
    vec3 color;
    if (kind==0) {
        // Cuprite transmits the longest wavelengths across thin edges.
        float glow=exp(-path*1.86)*(0.46+0.61*ground.r+0.49*fleck);
        vec3 ruby=mix(vec3(0.093,0.002,0.006),vec3(0.417,0.014,0.016),COLOR.g);
        color=0.68*ruby*light+vec3(0.98,0.012,0.004)*glow;
        color+=spec*vec3(0.146,0.116,0.136)*(0.41+0.34*edge+f);
        color*=0.69+0.41*grit.b;
    } else {
        vec3 tint=kind==1 ? vec3(1.,0.803,0.545) : vec3(0.636,0.84,1.0);
        vec3 body=exp(-path*(vec3(1.)-tint)*1.17);
        float milk=clamp(0.057+COLOR.r*0.39+0.31*(1.-gate)+0.34*fleck,0.,0.87);
        float rear=reflectance(into_view*outside);
        if (bounce) ground=mix(ground,vec3(rear*0.43+0.026),0.49);
        float cleave=local.y*13.+local.x*2.7+0.31*grit.b;
        float line=1.-smoothstep(0.01,0.15,abs(fract(cleave)-0.58));
        vec3 scatter=tint*(0.28+0.72*light)*(0.74+0.53*grit.b+0.21*line);
        color=mix(ground*body,scatter,milk)*(0.61+0.63*light);
        color+=tint*(0.071+0.103*gate)*smoothstep(-0.49,0.89,local.y);
        color+=vec3(0.84,0.89,1.)*reflection*spec;
        color+=edge*vec3(0.027,0.039,0.047);
    }
    float contact=texture(surrounds,(site+vec3(0.,0.093,0.)-volume_origin)*volume_scale+0.5).g;
    ALBEDO=color*(0.29+0.71*gate)*(1.-0.28*grit.a)*(1.-0.34*contact);
}

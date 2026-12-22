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
    float spec=reflectance(r);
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
    float light=0.36+0.57*max(n.y,0.)+0.21*n.z;
    vec3 horizon=mix(vec3(0.057,0.072,0.089),vec3(0.71,0.84,1.08),smoothstep(-0.38,0.69,outside.y));
    vec3 ground=mix(horizon,wall*0.68,cover.g);
    ground=mix(ground,vec3(0.94,0.304,0.185)*(0.26+wall.r*1.6),cover.r);
    float reflection=0.046+0.65*f+0.088*edge;
    float gate=smoothstep(-0.89,-0.13,local.y);
    float fleck=smoothstep(0.46,0.97,grit.a+0.64*grit.b);
    vec3 color;
    if (kind==0) {
        // Cuprite transmits the longest wavelengths across thin edges.
        float glow=exp(-path*1.86)*(0.46+0.61*ground.r+0.49*fleck);
        vec3 ruby=mix(vec3(0.069,0.002,0.006),vec3(0.351,0.013,0.019),COLOR.g);
        color=0.44*ruby*light+vec3(0.91,0.011,0.006)*glow;
        color+=spec*vec3(0.148,0.098,0.13)*(0.47+edge+f);
        color*=0.69+0.41*grit.b;
    } else {
        vec3 tint=kind==1 ? vec3(1.,0.761,0.55) : vec3(0.674,0.82,0.979);
        vec3 body=exp(-path*(vec3(1.)-tint)*1.17);
        float milk=clamp(0.064+COLOR.r*0.51+0.29*(1.-gate)+0.23*fleck,0.,0.88);
        float rear=reflectance(into_view*outside);
        if (bounce) ground=mix(ground,vec3(rear*0.56+0.094),0.49);
        float cleave=local.y*13.+local.x*2.7+0.31*grit.b;
        float line=1.-smoothstep(0.01,0.15,abs(fract(cleave)-0.58));
        vec3 scatter=tint*(0.39+0.63*light)*(0.82+0.39*grit.b+0.19*line);
        color=mix(ground*body,scatter,milk);
        color+=vec3(0.84,0.89,1.)*reflection*spec;
        color+=edge*vec3(0.065,0.081,0.094);
    }
    ALBEDO=color*(0.45+0.55*gate)*(1.-0.19*grit.a);
}

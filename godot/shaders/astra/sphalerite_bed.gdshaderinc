// The 96-square height map is made from the final displaced triangles.
// Empty space below an overhanging lip is left unfilled.
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D marble : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D ground : repeat_disable, filter_linear;
uniform vec3 host;
uniform vec2 bed;
uniform float phase;
uniform int rock_type;
uniform vec3 dip;

vec2 floor_data(vec2 xz) {
    vec2 g=textureLod(ground,.5+xz/bed*(95./(96.*2.48)),0.).rg;
    return vec2((255.*g.r-170.)/123.,g.g);
}

vec3 broken(vec3 p, vec3 grain, vec3 joints, float rind, float cleavage) {
    float a=dot(grain,vec3(.29,.48,.23));
    float b=dot(joints,vec3(.38,.47,.15));
    float iron=smoothstep(.037,.129,joints.r-joints.b+.048*grain.r);
    float rain=smoothstep(.29,.82,rind*.74+.31*iron+.71*a-.59*b);
    float lay=dot(p,dip)+.136*(a-.13)+.074*(b-.18);
    float ridge=lay+.047*sin(4.29*p.x+phase*13.+1.9*p.z)+.012*sin(12.1*p.z+.46*p.x);
    float band=sin(38.*ridge+phase*12.+.73*iron)+.38*sin(101.*ridge+3.1*grain.r);
    float fresh=smoothstep(-1.11,1.27,band*.69+2.6*(b-.16)+cleavage*.56-.37);
    vec3 dull=vec3(.026,.034,.044);
    vec3 face=vec3(.114,.162,.188);
    vec3 crust=vec3(.092,.077,.063);
    if (rock_type==1) {
        dull=vec3(.097,.083,.073);
        face=vec3(.427,.391,.338);
        crust=vec3(.226,.168,.113);
    } else if (rock_type==2) {
        dull=vec3(.052,.031,.023);
        face=vec3(.277,.175,.105);
        crust=vec3(.122,.054,.024);
    }
    vec3 body=mix(dull,face,fresh*.85+.119);
    body=mix(body,crust,rain*.67);
    float pitch=fract(phase*17.229);
    float lamina=ridge+.107+.314*phase+.046*sin(5.2*p.x+3.1*p.z+phase*8.);
    lamina+=.28*(pitch-.5)*p.x+.086*(a-b);
    float calcite=1.-smoothstep(.004,.016+.039*max(0.,b-.093),abs(lamina));
    float seam=1.-smoothstep(.001,.012,abs(lamina+.031+.044*grain.g));
    float thin=1.-smoothstep(.0,.009,abs(lamina-.072-.043*grain.b));
    float mineral=(.73*calcite+.27*thin)*(.17+.71*iron)*smoothstep(.09,.64,pitch+.51*b);
    body=mix(body,vec3(.399,.353,.291),min(.68,mineral));
    float cracks=smoothstep(.017,.115,b);
    float relief=clamp(.06+3.63*a+1.94*b,.25,1.74);
    return body*relief*(.37+.65*cracks)*(.75+.46*cleavage)*(1.-.72*seam);
}

vec3 substrate(vec3 p) {
    vec3 grain=textureLod(stone,p.xz*.87+phase,1.6).rgb;
    vec3 crack=textureLod(marble,p.xz*.61+phase,1.6).rgb;
    return broken(p,grain,crack,.79,.51)*.88+vec3(.007);
}

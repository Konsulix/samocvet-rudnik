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

vec2 slips(vec3 p) {
    return vec2(.93*p.x-.52*p.z,p.y+.43*p.z+.19*p.x)*vec2(.57,.84)+phase;
}

vec3 broken(vec3 p, vec3 grain, vec3 joints, float rind, float cleavage) {
    float a=dot(grain,vec3(.30,.46,.24));
    float b=dot(joints,vec3(.39,.47,.14));
    float iron=smoothstep(.021,.139,joints.r-joints.b+.048*grain.r);
    float rain=smoothstep(.12,.87,rind*.73+.41*iron+.72*a-.63*b);
    float lay=dot(p,dip)+.114*(a-.13)+.061*(b-.18);
    float ridge=lay+.047*sin(4.29*p.x+phase*13.+1.9*p.z)+.012*sin(12.1*p.z+.46*p.x);
    float band=sin(43.*ridge+phase*12.+.73*iron)+.38*sin(114.*ridge+3.1*grain.r);
    float core=smoothstep(-1.11,1.27,band+1.6*(b-.16)+cleavage*.56-.37);
    vec3 dull=vec3(.021,.031,.042);
    vec3 face=vec3(.129,.164,.179);
    vec3 crust=vec3(.113,.091,.068);
    if (rock_type==1) {
        dull=vec3(.125,.091,.068);
        face=vec3(.435,.396,.331);
        crust=vec3(.279,.188,.107);
    } else if (rock_type==2) {
        dull=vec3(.07,.033,.024);
        face=vec3(.307,.198,.136);
        crust=vec3(.14,.059,.028);
    }
    vec3 body=mix(dull,face,core*.71+.19);
    body=mix(body,crust,rain*.63);
    float lamina=ridge+.158+.184*phase+.046*sin(5.2*p.x+3.1*p.z+phase*8.);
    float quartz=1.-smoothstep(.007,.017+.046*max(0.,b-.093),abs(lamina));
    float seam=1.-smoothstep(.001,.012,abs(lamina+.031+.044*grain.g));
    float thin=1.-smoothstep(.0,.009,abs(lamina-.072-.043*grain.b));
    vec3 pale=vec3(.516,.449,.365);
    body=mix(body,pale,(.69*quartz+.31*thin)*(.34+.68*iron));
    float fractures=smoothstep(.015,.149,b);
    float relief=clamp(.17+3.11*a+1.84*b,.26,1.65);
    return body*relief*(.37+.65*fractures)*(.75+.46*cleavage)*(1.-.72*seam);
}

vec3 substrate(vec3 p) {
    vec3 grain=textureLod(stone,p.xz*.83+phase,1.6).rgb;
    vec3 crack=textureLod(marble,slips(p),1.6).rgb;
    return broken(p,grain,crack,.79,.51)*.88+vec3(.007);
}

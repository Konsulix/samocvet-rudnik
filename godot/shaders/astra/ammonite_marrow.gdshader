shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D tide : filter_linear_mipmap, repeat_enable;
uniform sampler2D plates : filter_linear_mipmap, repeat_enable;
uniform mat4 pose;
uniform int mineral;
uniform float plump;
uniform float speed;
uniform float wear;
uniform vec2 offset;

varying mat3 frame;
varying vec3 entry;

void vertex() {
    // Unroll the local elliptic cylinder. One unit along it is one radius
    // of the lumen, including the straight portion on an uncoiled shell.
    mat3 m=mat3(MODELVIEW_MATRIX)*mat3(pose);
    vec3 outwards=vec3(cos(UV2.x),sin(UV2.x),0.0);
    vec3 along=vec3(outwards.y,-outwards.x,0.0);
    frame=mat3(normalize(m*outwards),normalize(m[2]),normalize(m*along));
    entry=vec3(cos(UV.y),sin(UV.y),UV.x);
}

vec3 body_color(float grade) {
    if (mineral==1 || mineral==3) {
        vec3 c=mix(vec3(0.009,0.002,0.016),vec3(0.091,0.026,0.069),smoothstep(0.12,0.55,grade));
        c=mix(c,vec3(0.429,0.19,0.093),smoothstep(0.42,0.79,grade));
        return mix(c,vec3(0.755,0.634,0.377),smoothstep(0.68,1.06,grade));
    }
    vec3 c=mix(vec3(0.001,0.004,0.013),vec3(0.004,0.043,0.077),smoothstep(0.12,0.51,grade));
    c=mix(c,vec3(0.018,0.206,0.177),smoothstep(0.43,0.79,grade));
    return mix(c,vec3(0.461,0.682,0.51),smoothstep(0.68,1.04,grade));
}

void fragment() {
    vec2 st=offset+entry.xz*vec2(0.37,0.121);
    vec4 skin=texture(tide,st);
    vec4 grit=texture(tide,st*3.89+0.32);
    float flaw=skin.a*(0.14+0.39*wear)+0.124*grit.a;
    vec3 etch=vec3(grit.gb-0.5,skin.g-0.5);
    NORMAL=normalize(NORMAL+frame*etch*(0.037+0.23*flaw));

    // Refract through the skin, then solve the other intersection in
    // cross section. The cast is turbid: the deep wall is opaque opal.
    vec3 ray=transpose(frame)*refract(-VIEW,NORMAL,0.674);
    // At every station the centre moves inward by speed per unit arc.
    // Remove that shear before solving for the opposite wall.
    ray.x+=speed*ray.z;
    ray.y/=plump;
    float path=clamp(-2.0*dot(entry.xy,ray.xy)/max(0.02,dot(ray.xy,ray.xy)),0.0,3.8);
    vec3 bed=entry+ray*path;
    vec4 sand=texture(tide,offset+bed.xz*vec2(0.26,0.114)+0.18*bed.y);
    vec3 deep=body_color(0.16+0.49*sand.r+0.19*sand.b);
    // UV2.y converts distance in local radii to distance in the fossil.
    // Only the bulk gets thinner on the way back to the earliest whorl.
    float extinction=0.17+0.12*wear+UV2.y*(1.08+1.79*skin.b+0.54*wear);
    float clarity=exp(-path*extinction);
    vec3 color=mix(body_color(0.098+0.24*skin.b),deep,clarity);

    // A pressure crest running from the old chambers to the mouth.
    // It turns a bed of pearly platelets below the stationary polish.
    float pulse=TIME*1.193805+offset.x*42.0;
    vec3 probe=entry+ray*(0.32*path);
    float phase=probe.z*0.56+pulse+probe.x*0.81;
    float depth=path*(0.327+0.102*sin(phase)+0.039*sin(phase*2.0-1.6*probe.x));
    vec3 hit=entry+ray*depth;
    vec2 flow=vec2(hit.x,hit.z*0.37)+0.23*hit.y;
    vec4 drift=texture(tide,offset+flow*0.43);
    vec4 flakes=texture(plates,offset+flow*vec2(0.41,0.23)+0.074*drift.rb);
    float ripple=hit.x+0.12*sin(phase+2.6*drift.r)+0.61*(drift.r-0.5)+0.18*hit.y;
    float arc=sin(14.5*ripple+2.0*drift.b);
    float flash=0.5+0.5*sin(phase+1.66*drift.b+4.4*ray.z+3.1*flakes.r);
    float nacre=smoothstep(0.24,0.82,flash+0.28*flakes.a-0.12);
    // A broad return of pearl spans more than one window. The stationary
    // shallow mosaic gives a second depth cue as the tide passes behind it.
    float swell=cos(0.56*hit.z+pulse+0.83*hit.x+0.58*drift.b-0.23*arc);
    float crest=smoothstep(0.22,0.99,swell);
    // A compact wave travels under the surviving septa toward the mouth.
    float wave=pow(max(0.0,cos(0.19*entry.z+pulse*1.87)),11.0);
    float order=0.076+0.35*drift.r+0.248*drift.b+0.21*nacre+0.089*arc+0.184*crest;
    vec3 pearl=body_color(order)*(0.64+0.39*flakes.b+0.24*flakes.g);
    float scattering=exp(-depth*(0.21+UV2.y*(1.13+2.0*skin.r)));
    color=mix(color,pearl,scattering*(0.69+0.18*nacre+0.13*crest));
    vec3 rind=entry+ray*(0.092*path);
    vec4 mosaic=texture(plates,offset+rind.xz*vec2(0.51,0.27)+0.09*rind.y+0.024*skin.rb);
    float gloss=smoothstep(0.52,0.94,mosaic.r+0.45*ray.x-0.18*ray.z);
    vec3 foil=mix(vec3(0.092,0.109,0.247),vec3(0.327,0.477,0.288),mosaic.g);
    color=mix(color,foil,gloss*mosaic.b*mosaic.a*0.36);
    color*=(1.0-flaw)*(0.88+0.15*grit.b+0.09*mosaic.a);
    float ao=COLOR.r;
    float face=clamp(dot(NORMAL,VIEW),0.0,1.0);
    vec3 r=reflect(-VIEW,NORMAL);
    float window=1.0-smoothstep(0.095,0.225,abs(r.x+0.51-r.y*0.37)+0.36*abs(r.y-0.26));
    float rim=1.0-smoothstep(0.047,0.143,abs(r.x-0.83)+0.24*abs(r.y));
    ALBEDO=color*ao;
    ROUGHNESS=0.194+0.092*grit.g+0.18*flaw;
    SPECULAR=0.39*ao;
    EMISSION=ao*(wave*(0.38+0.91*pearl)*vec3(0.31,0.74,0.69)+pearl*scattering*nacre*0.128+vec3(0.071*window+0.102*rim)*smoothstep(-0.15,0.56,r.z)
        +vec3(0.022)*pow(1.0-face,4.0));
}

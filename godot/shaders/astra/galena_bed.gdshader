shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/astra/galena_light.gdshaderinc"
uniform mat3 strata;
uniform vec3 shift;
uniform vec4 fresh : source_color;
uniform vec4 rind : source_color;
uniform sampler2D fissure : repeat_enable, filter_linear_mipmap;
uniform sampler2D marble : repeat_enable, filter_linear_mipmap;

varying vec3 site;
varying vec3 local_n;
varying vec3 ground;
varying float contact;

void vertex() {
    site = strata*VERTEX + shift;
    ground = VERTEX;
    local_n = strata*NORMAL;
    contact = min(guest_shadow(VERTEX),root_shadow(VERTEX));
    for (int i=0;i<8;i++) {
        vec4 c = centers[i];
        if (c.w<=0.0) break;
        vec4 size = spans[i];
        vec3 p = unspin(spins[i],VERTEX-c.xyz+vec3(-.018,.036,.012));
        float a = gap_to(p,size.xyz,c.w);
        float d = smoothstep(-.061,.059+.416/size.w,a);
        contact = min(contact,d);
    }
}

vec3 split(sampler2D scan, vec3 w, vec3 p) {
    return texture(scan,p.zy).rgb*w.x+texture(scan,p.xz).rgb*w.y+texture(scan,p.xy).rgb*w.z;
}

void fragment() {
    vec3 n = abs(normalize(local_n));
    vec3 w = n*n;
    w *= w;
    w /= max(.001,w.x+w.y+w.z);
    vec3 tile = site*vec3(.54,.64,.58);
    vec3 crack = split(fissure,w,tile);
    vec3 chalk = split(marble,w,tile*1.62+crack.g*.017);
    vec3 dust = split(marble,w,tile*4.74);
    float split_d = dot(crack,vec3(.27,.53,.2));
    float stone = dot(chalk,vec3(.27,.53,.2));
    float trace = dot(dust,vec3(.27,.53,.2));
    float breaks = smoothstep(.061,.32,split_d+.23*(stone-.53));
    float strata_t = site.y + .071*split_d+.047*(stone-.5);
    float bands = sin(strata_t*22.0+crack.r)+.41*sin(strata_t*73.);
    float crust = smoothstep(.23,.82,COLOR.r+.63*(split_d-.42)+.72*(stone-.55)+.13*bands);
    float rust = smoothstep(.04,.24,chalk.r-chalk.b+.46*(crack.r-crack.b));
    vec3 color = mix(fresh.rgb,rind.rgb,crust);
    color *= mix(vec3(1.),vec3(1.052,.89,.73),rust);
    float light = clamp(.77+1.33*(stone-.542)+1.08*(trace-.55)+.83*(split_d-.404)+.106*bands+.26*(COLOR.g-.5),.16,1.38);
    vec2 at = .5+ground.xz*vec2(.375,.5);
    vec3 surface = textureLod(roof,at,.54).rgb;
    float blocked = .48*surface.g+.34*textureLod(roof,at,1.83).g+.18*textureLod(roof,at,3.0).g;
    float shade = blocked*(1.-smoothstep(.027,.22,surface.r-.65-ground.y));
    float ao = (.172+.828*contact)*pow(COLOR.a,1.29)*COLOR.b*(1.0-.777*shade);
    vec3 sheet = mix(color,fresh.rgb,0.195*smoothstep(.57,.74,trace));
    float height = .52*stone+.32*split_d+.19*trace;
    vec3 dp = dFdx(VERTEX);
    vec3 dq = dFdy(VERTEX);
    vec3 x = cross(dq,NORMAL);
    vec3 y = cross(NORMAL,dp);
    vec3 bumps = (dFdx(height)*x+dFdy(height)*y)/max(.000001,max(length(x),length(y)));
    NORMAL = normalize(NORMAL-2.36*bumps);
    ALBEDO = sheet*light*ao*(.19+.81*breaks);
    ROUGHNESS = .87+.103*crust;
    SPECULAR = .093*ao;
}

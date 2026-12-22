// Specimen-space inclusion. Only the first transmitted segment can see
// the sphere or either half of the rings. All distance units are radii.
uniform int planet_id = 0;
uniform int planet_host;
uniform vec4 orbit;
uniform mat3 planet_frame;
uniform vec2 cloud_turn;
uniform vec3 moon_center = vec3(0.0);
uniform vec2 solar_flow;
uniform vec4 solar_flare;
uniform vec4 solar_flare_b; // limb direction, loop height, flash
uniform sampler2D planet_noise : repeat_enable, filter_linear_mipmap;

vec2 planet_turn(vec2 p,float a) {
    return p*cos(a)+vec2(-p.y,p.x)*sin(a);
}

float land_mass(vec3 p, vec3 centre, vec2 extent) {
    vec3 n = normalize(centre);
    vec3 east = normalize(vec3(n.z,0,-n.x));
    vec3 north = cross(n,east);
    vec2 uv = vec2(dot(p,east),dot(p,north))/extent;
    return dot(n,p)>0.0 ? 1.0-dot(uv,uv) : -1.0;
}

// The existing inclusion map stores clouding, crystal domains and thin
// fractures in RGB. Project fine grains on the dominant faces of the orb.
// All three coordinates rotate with the lapidary pattern.
vec3 orb_grains(vec3 p, float lod) {
    vec3 w = p*p;
    w *= w;
    w /= dot(w,vec3(1.0));
    return w.z*textureLod(planet_noise,1.31*p.xy,lod).rgb
         + w.x*textureLod(planet_noise,1.31*p.yz,lod).rgb
         + w.y*textureLod(planet_noise,1.31*p.zx,lod).rgb;
}

// A wide trough with fine parallel lines growing along one edge.
// The layers bunch up and separate as the growth rate changes.
vec3 orb_agate(float orb_bed, float orb_grit, float detail, bool onyx) {
    float u = orb_bed+0.46*sin(1.68*orb_bed+0.43)+0.085*orb_grit;
    float layer = 0.53+0.33*sin(u)+0.15*sin(2.43*u+0.8)+0.24*orb_grit;
    vec3 dark = onyx ? vec3(0.081,0.048,0.035) : vec3(0.121,0.039,0.023);
    vec3 middle = onyx ? vec3(0.47,0.302,0.147) : vec3(0.53,0.205,0.095);
    vec3 orb_pale = onyx ? vec3(0.92,0.79,0.56) : vec3(0.85,0.688,0.52);
    vec3 orb_band = mix(dark,middle,smoothstep(0.04,0.52,layer));
    orb_band = mix(orb_band,orb_pale,smoothstep(0.46,0.89,layer));
    float lace = sin(6.0*u+0.53*sin(3.0*u))+0.44*sin(13.0*u);
    orb_band *= 1.0+0.22*detail*lace;
    float seam = smoothstep(0.70,0.99,cos(3.63*u-0.8));
    return mix(orb_band,orb_pale,0.64*seam*detail);
}

// Intersecting lamellae of nickel iron in three directions.
float orb_iron(float x) {
    float orb_cell = fract(x+0.21*sin(2.8*x)+0.085*cos(4.2*x));
    return 0.24*sin(9.0*x)+0.36*orb_cell+0.70*smoothstep(0.77,0.98,orb_cell);
}

vec3 photosphere(vec3 p,vec3 field,vec3 granules) {
    // Two scales of cells churn in the rotating frame. Keep the cooler
    // cores anchored in longitude while their edges break up.
    vec2 convection = textureLod(planet_noise,p.zy*0.78-p.x*0.37-0.017*solar_flow.yx,1.5).rg;
    float heat_v = 0.48+0.63*field.r+0.49*(convection.x-0.5)+0.90*(granules.g-0.5);
    heat_v += dot(solar_flow,vec2(granules.r,convection.y)-0.5)*0.46-0.65*granules.b;
    // Warm translucent matrix with foil-like flashes below the polish.
    vec3 fire = mix(vec3(0.28,0.025,0.009),vec3(1.42,0.32,0.037),smoothstep(0.06,0.66,heat_v));
    fire = mix(fire,vec3(2.27,1.21,0.42),smoothstep(0.57,1.06,heat_v));
    float flash = smoothstep(0.64,0.86,granules.r+0.32*field.g);
    fire += flash*vec3(0.13,0.61,0.42)+vec3(0.73,0.30,0.04)*granules.b;
    float spots = land_mass(p,vec3(-0.19,0.24,0.96),vec2(0.124,0.087));
    spots = max(spots,land_mass(p,vec3(0.02,0.17,0.98),vec2(0.059,0.043)));
    spots = max(spots,land_mass(p,vec3(0.57,-0.28,0.78),vec2(0.102,0.088)));
    spots = max(spots,land_mass(p,vec3(-0.87,-0.35,-0.42),vec2(0.129,0.082)));
    spots = max(spots,land_mass(p,vec3(0.31,0.37,-0.88),vec2(0.15,0.073)));
    spots += 0.83*(granules.r-0.5);
    fire *= 1.0-0.62*smoothstep(-1.3,0.18,spots);
    return mix(fire,vec3(0.128,0.012,0.004),smoothstep(0.08,0.58,spots));
}

vec3 planet_surface(vec3 p,vec3 grains,float detail) {
    // Smooth overlapping fields on the sphere, no longitude seam.
    vec2 uv = p.xy+vec2(0.52,-0.36)*p.z;
    vec3 orb_field = textureLod(planet_noise,uv*0.43,1.8).rgb-0.5;
    if (planet_id==1) return photosphere(p,orb_field,grains);
    vec3 orb_chips = textureLod(planet_noise,p.zy*0.68+p.x*0.25,1.4).rgb;
    float orb_grit = orb_chips.r-0.5;
    float orb_turbulence = sin(8.0*p.x+3.0*sin(6.0*p.z+4.0*p.y))+1.6*orb_field.r+orb_grit;
    float lat = p.y+0.026*orb_turbulence;
    float orb_vein = smoothstep(0.12,0.73,orb_field.b+0.5+0.42*orb_chips.b);
    float fleck = grains.g-0.5;
    if (planet_id==2) {
        // Angular distances produce round craters even near the poles.
        float basin = length(p-normalize(vec3(-0.41,0.28,1.0)))*3.9;
        basin = min(basin,length(p-normalize(vec3(0.13,-0.27,0.97)))*5.7);
        basin = min(basin,length(p-normalize(vec3(0.78,0.44,0.6)))*5.3);
        basin = min(basin,length(p-normalize(vec3(-0.74,-0.56,0.57)))*6.7);
        basin = min(basin,length(p-normalize(vec3(0.1,0.76,0.76)))*7.5);
        basin = min(basin,length(p-normalize(vec3(0.13,0.32,-1.0)))*3.8);
        basin = min(basin,length(p-normalize(vec3(-0.94,0.04,-0.57)))*5.2);
        basin = min(basin,length(p-normalize(vec3(0.64,-0.42,-0.78)))*4.5);
        vec2 iron = vec2(p.x+0.42*p.z,p.y-0.27*p.z);
        float plate = mix(orb_iron(14.0*iron.x+7.0*iron.y),orb_iron(17.0*iron.y-5.0*iron.x),
                          smoothstep(0.28,0.65,orb_chips.g));
        plate = mix(plate,orb_iron(11.0*(iron.x-iron.y)),smoothstep(0.0,0.29,orb_field.g));
        float metal = 0.16+0.29*orb_field.r+0.25*orb_grit+0.12*fleck;
        metal += detail*(plate-0.26)*0.151;
        basin += 0.19*fleck;
        metal *= 0.27+0.73*smoothstep(0.47,1.04,basin);
        metal += 0.32*(1.0-smoothstep(0.0,0.29,abs(basin-1.0)));
        return vec3(0.91,0.94,1.0)*max(0.019,metal);
    }
    if (planet_id==3) {
        vec2 whorl = planet_turn(p.xy,2.1*p.z+0.12*orb_turbulence);
        float clouds = sin(12.0*whorl.x+2.3*sin(3.8*whorl.y)+0.48*orb_grit);
        float orb_honey = 0.46+0.21*clouds+0.52*orb_field.g+0.39*orb_grit+0.14*fleck;
        vec3 calcite = mix(vec3(0.32,0.112,0.027),vec3(0.92,0.54,0.17),smoothstep(0.0,0.59,orb_honey));
        return mix(calcite,vec3(1.0,0.86,0.61),smoothstep(0.45,0.91,orb_honey+orb_vein*0.35));
    }
    if (planet_id==4) {
        // Africa, Europe, Asia, both Americas and Australia. Roughen the
        // coast independently of the high white cloud deck.
        vec3 q = normalize(p+0.19*vec3(orb_field.rg,orb_grit)+0.026*orb_turbulence);
        float orb_land = land_mass(q,vec3(0.26,0.24,0.93),vec2(0.49,0.36));
        orb_land = max(orb_land,land_mass(q,vec3(0.45,-0.18,0.84),vec2(0.22,0.42)));
        orb_land = max(orb_land,land_mass(q,vec3(0.29,0.82,0.5),vec2(0.42,0.25)));
        orb_land = max(orb_land,land_mass(q,vec3(0.74,0.75,0.03),vec2(0.72,0.45)));
        orb_land = max(orb_land,land_mass(q,vec3(0.88,0.52,-0.47),vec2(0.65,0.46)));
        orb_land = max(orb_land,land_mass(q,vec3(-0.88,0.82,-0.18),vec2(0.65,0.45)));
        orb_land = max(orb_land,land_mass(q,vec3(-0.94,0.37,0.18),vec2(0.18,0.29)));
        orb_land = max(orb_land,land_mass(q,vec3(-0.83,-0.1,0.56),vec2(0.39,0.32)));
        orb_land = max(orb_land,land_mass(q,vec3(-0.85,-0.52,0.39),vec2(0.18,0.42)));
        orb_land = max(orb_land,land_mass(q,vec3(0.63,-0.44,-0.69),vec2(0.31,0.22)));
        float coast = orb_land+orb_field.r+0.27*fleck;
        float lazurite = 0.41+0.68*orb_field.g+0.56*orb_grit+0.39*fleck;
        vec3 sea = mix(vec3(0.009,0.021,0.078),vec3(0.043,0.141,0.436),
                       smoothstep(0.08,0.94,lazurite));
        sea += vec3(0.05,0.111,0.126)*smoothstep(-0.41,0.0,coast);
        float pyrite = smoothstep(0.69,0.91,grains.r+0.24*orb_grit)*smoothstep(0.44,0.78,grains.g);
        sea += vec3(1.58,0.87,0.17)*pyrite;
        // Malachite grows outwards from neighbouring centres in scallops.
        vec3 strata_p = p+vec3(0.052*orb_turbulence,0.05*sin(11.0*p.x+3.0*p.y),0.18*orb_field.r);
        float shells = min(length(strata_p-vec3(0.0,0.48,0.89)),length(strata_p-vec3(0.58,-0.39,0.73)));
        shells = min(shells,length(strata_p-vec3(-0.68,0.14,0.62)));
        float orb_growth = 46.0*shells+3.2*orb_field.g+0.91*orb_grit;
        float green = 0.51+0.52*orb_field.r+0.19*sin(orb_growth)+0.11*detail*cos(2.4*orb_growth);
        vec3 land = mix(vec3(0.011,0.105,0.067),vec3(0.146,0.434,0.23),smoothstep(0.17,0.81,green));
        land += vec3(0.24,0.22,0.155)*smoothstep(0.75,1.0,green+0.18*orb_vein);
        vec3 earth = mix(sea,land,smoothstep(-0.09,0.07,coast));
        // A second longitude, continuous across the ground's wrap.
        vec2 wind = p.xz*cloud_turn.x+vec2(-p.z,p.x)*cloud_turn.y;
        vec2 sky_uv = vec2(wind.x,p.y+0.085*sin(wind.y*6.0+4.0*p.y));
        float wisps = textureLod(planet_noise,vec2(wind.y,p.y)*0.72+0.27*wind.x,2.0).r;
        float mist = textureLod(planet_noise,sky_uv*vec2(0.51,0.86)+vec2(0.14,0.12)*wisps,1.9).r;
        float fleece = 0.67*mist+0.33*wisps;
        mist = 0.45*smoothstep(0.53,0.81,fleece)+0.32*smoothstep(0.69,0.85,fleece);
        vec3 quartz = vec3(0.79,0.84,0.86)*(0.86+0.32*wisps+0.21*fleck);
        return mix(earth,quartz,max(mist,smoothstep(0.88,0.97,abs(lat))));
    }
    if (planet_id==5) {
        float plains = max(land_mass(p,vec3(0.25,0.08,0.94),vec2(0.21,0.34)),
                           land_mass(p,vec3(0.08,-0.23,0.98),vec2(0.64,0.18)));
        plains = max(plains,land_mass(p,vec3(-0.52,0.23,-0.82),vec2(0.52,0.27)));
        float silica = 0.45+0.74*orb_field.r+0.46*orb_grit+0.13*sin(8.0*lat+p.z);
        vec3 jasper = mix(vec3(0.23,0.038,0.024),vec3(0.78,0.231,0.086),smoothstep(0.0,0.86,silica));
        jasper = mix(jasper,vec3(0.102,0.039,0.031),smoothstep(-0.36,0.61,plains+2.6*orb_field.r+orb_grit));
        jasper += vec3(0.32,0.192,0.108)*orb_vein*(0.62+fleck);
        return mix(jasper,vec3(0.95,0.90,0.81)*(0.89+0.46*orb_grit),smoothstep(0.82,0.91,abs(lat)+0.03*fleck));
    }
    if (planet_id==6) {
        vec3 q = normalize(p+0.064*vec3(orb_field.rg,orb_grit));
        float spot = land_mass(q,vec3(0.31,-0.26,0.91),vec2(0.34,0.183));
        float orb_bend = 0.145*smoothstep(-2.7,0.21,spot)*clamp((p.y+0.26)*7.0,-1.0,1.0);
        float jet = p.y+orb_bend+0.06*sin(5.2*p.x+2.7*p.z+2.0*p.y)+0.038*orb_turbulence;
        vec3 agate = orb_agate(14.1*jet+0.42*sin(16.0*lat+3.0*p.z),orb_grit,detail,false);
        float eye = sqrt(max(0.0,1.0-spot))+0.084*orb_grit+0.048*fleck;
        float lace = sin(21.0*eye+0.73*sin(8.0*eye));
        vec3 carnelian = mix(vec3(0.18,0.027,0.016),vec3(0.74,0.138,0.041),
                             smoothstep(0.08,0.78,eye+0.14*lace+0.22*orb_field.r));
        carnelian *= 0.81+0.24*lace;
        carnelian = mix(carnelian,vec3(0.94,0.60,0.36),smoothstep(0.86,1.07,eye));
        return mix(agate,carnelian,1.0-smoothstep(1.07,1.28,eye));
    }
    if (planet_id==7) {
        float squall = land_mass(p,vec3(0.28,0.44,0.85),vec2(0.35,0.10));
        float orb_strata = 12.2*p.y+0.44*sin(4.0*p.z+5.0*p.x)+0.46*orb_field.r;
        vec3 onyx = orb_agate(orb_strata,orb_grit,detail,true);
        return mix(onyx,vec3(1.0,0.91,0.72),smoothstep(-0.5,0.55,squall+1.6*orb_field.r));
    }
    if (planet_id==8) {
        float wisp = land_mass(p,vec3(0.31,-0.21,0.92),vec2(0.38,0.12));
        float orb_water = 0.51+0.25*p.y+0.52*orb_field.r+0.29*orb_grit+0.10*sin(15.0*lat);
        vec3 orb_ice = mix(vec3(0.027,0.169,0.207),vec3(0.35,0.77,0.79),smoothstep(0.11,0.86,orb_water));
        orb_ice += vec3(0.18,0.23,0.23)*(orb_vein+orb_chips.b);
        return mix(orb_ice,vec3(0.76,0.98,0.92),smoothstep(-0.32,0.52,wisp+orb_grit));
    }
    float storm = land_mass(p,vec3(-0.35,-0.26,0.91),vec2(0.26,0.15));
    float orb_stone = 0.47+0.72*orb_field.r+0.52*orb_grit+0.15*sin(11.0*lat);
    vec3 blue = mix(vec3(0.011,0.029,0.101),vec3(0.08,0.21,0.61),smoothstep(0.0,0.92,orb_stone));
    blue = mix(blue,vec3(0.73,0.79,0.85),orb_vein*(0.68+0.61*fleck));
    return blue*(1.0-0.89*smoothstep(-0.31,0.47,storm+0.52*orb_grit));
}

const vec3 ORB_KEY = vec3(-0.473,0.657,0.591);

// The studio stays fixed when the mineral turns. A broad window, its
// bright core and a weaker back light reflect off the polished surface.
vec3 orb_polish(vec3 pigment,vec3 n,vec3 d,vec3 grains,float gloss,float metal) {
    float orb_face = clamp(-dot(n,d),0.0,1.0);
    float rim = (1.0-orb_face)*(1.0-orb_face);
    float diffuse = max(0.0,dot(n,ORB_KEY));
    float orb_grain = grains.r-0.5;
    vec3 out_light = pigment*(0.19+0.87*diffuse)*(1.0+0.47*orb_grain-0.18*grains.b);
    vec3 reflected = reflect(d,normalize(n+0.036*(grains-vec3(0.5,0.5,0.08))));
    vec3 off = reflected-ORB_KEY;
    float shape = dot(off,off)+1.55*off.y*off.y;
    float shine = exp2(-shape*6.0)+2.5*exp2(-shape*54.0);
    float edge = smoothstep(0.68,1.0,dot(reflected,normalize(vec3(0.83,0.21,-0.51))));
    out_light += vec3(1.0,0.975,0.91)*gloss*(0.31*shine+0.19*edge);
    out_light += vec3(0.52,0.65,0.78)*rim*(0.12+0.21*gloss);
    // Hematite reflects a dark horizon and the pale sky above it.
    out_light += metal*vec3(0.148,0.16,0.195)*smoothstep(0.04,0.42,reflected.y)*(0.72+orb_grain);
    return out_light;
}

// Hosts supply sigma times the full optical path, in base-2 units.
// Only the part in front of this hit tints it. Zero gives neutral glass.
const float PLANET_GLASS_TINT = 0.32;
vec3 planet_filter(vec3 optical,float front,float limit) {
    vec3 tau = max(optical,vec3(0.0))*clamp(front/max(limit,0.001),0.0,1.0);
    return mix(vec3(1.0),exp2(-tau),PLANET_GLASS_TINT);
}

// Offset the same viewing ray, then depth-test against Earth and
// the far facet. Distances are still in Earth radii.
float moon_trace(inout vec3 body,vec3 p,vec3 d,float limit,float earth_front,vec3 optical) {
    vec3 origin = p-moon_center;
    float t = -dot(origin,d);
    vec3 closest = origin+t*d;
    float r2 = dot(closest,closest);
    if (r2>0.0841) return 0.0;
    float front = t-sqrt(max(0.0,0.27*0.27-r2));
    if (front<0.0 || front>limit || front>earth_front) return 0.0;
    vec3 n = normalize(origin+front*d);
    // Keep the near side facing Earth as the Moon moves.
    vec3 axis = planet_frame[1];
    vec3 inward = -normalize(moon_center);
    vec3 q = vec3(dot(n,cross(axis,inward)),dot(n,axis),dot(n,inward));
    float crater = length(q-normalize(vec3(-0.32,0.18,0.96)))*3.15;
    crater = min(crater,length(q-normalize(vec3(0.39,-0.41,0.86)))*4.7);
    crater = min(crater,length(q-normalize(vec3(0.52,0.36,0.8)))*4.0);
    crater = min(crater,length(q-normalize(vec3(-0.81,-0.3,-0.41)))*3.3);
    crater = min(crater,length(q-normalize(vec3(0.75,0.21,-0.6)))*3.05);
    crater = min(crater,length(q-normalize(vec3(-0.24,0.26,-0.97)))*3.7);
    vec2 rock = textureLod(planet_noise,0.44*q.xy+0.29*q.z,2.1).rg;
    float grey = 0.12+0.81*rock.x+0.24*rock.y;
    grey *= 0.58+0.42*smoothstep(0.29,0.78,rock.x+0.17*q.y);
    grey *= 0.52+0.48*smoothstep(0.34,1.05,crater);
    grey += 0.24*(1.0-smoothstep(0.0,0.36,abs(crater-1.0)));
    vec3 tint = planet_filter(optical,front,limit);
    float cover = 1.0-smoothstep(0.25,0.29,sqrt(r2));
    vec3 grains = textureLod(planet_noise,0.67*q.yz+0.31*q.x,2.1).rgb;
    float sheen = smoothstep(0.48,0.96,rock.y+0.27*q.x);
    vec3 lunar = mix(vec3(0.87,0.84,0.81),vec3(0.55,0.83,1.0),sheen)*grey;
    body = mix(body,tint*orb_polish(lunar,n,d,grains,0.44,0.0),cover);
    return cover;
}

// Project onto the Sun's limb normal to the transmitted ray. The feet
// stay planted at the photosphere while a pair of filaments lift and cool.
float prominence(inout vec3 body,vec3 closest,vec3 d,vec3 tint,vec4 flare) {
    vec3 ref = abs(d.y)<0.95 ? vec3(0,1,0) : vec3(1,0,0);
    vec3 east = normalize(cross(d,ref));
    vec3 radial = east*flare.x+cross(east,d)*flare.y;
    vec2 q = vec2(dot(closest,cross(d,radial)),dot(closest,radial));
    if (q.y<0.58 || abs(q.x)>0.54) return 0.0;
    float lift = flare.z;
    float flash = flare.w;
    float foot = length(q-vec2(-0.18,0.89));
    body += tint*vec3(3.0,1.64,0.53)*exp2(-62.0*foot*foot)*(flash+0.27*lift);
    vec2 a = q-vec2(0.0,0.93);
    a.x += 0.21*a.y;
    float base = smoothstep(-0.04,0.045,a.y);
    a.y *= 0.205/(0.071+0.301*lift);
    float arc = length(a)+0.009*sin(51.0*a.y+7.0*a.x+solar_flow.x*3.0);
    float edge = abs(arc-0.205);
    float arc_core = 1.0-smoothstep(0.006,0.035,edge);
    float thread = 1.0-smoothstep(0.0,0.018,abs(arc-0.157+0.053*a.x));
    float arc_glow = exp2(-19.0*edge);
    float strength = base*sqrt(lift);
    vec3 plasma = vec3(1.87,0.096,0.004)*arc_glow+vec3(2.1,1.45,0.38)*(arc_core+0.40*thread);
    body += tint*plasma*strength;
    return strength*max(arc_core,arc_glow);
}

float planet_trace(inout vec3 body,vec3 site_p,vec3 bent,vec3 straight,float reach,vec3 orb_optical) {
    vec3 p = (site_p-orbit.xyz)/orbit.w;
    // All facets share one line of sight to the inclusion. Bending this
    // ray separately at each facet produced duplicate limbs and highlights.
    bool pair = planet_id==4 && dot(moon_center,moon_center)>0.0;
    vec3 d = normalize(straight);
    float orb_limit = reach/orbit.w;
    float t = -dot(p,d);
    vec3 orb_near_p = p+clamp(t,0.0,orb_limit)*d;
    float r = length(orb_near_p);
    // Approximate the footprint before the ray splits into disc and ring.
    float pixel = max(length(dFdx(orb_near_p)),length(dFdy(orb_near_p)));
    float detail = 1.0-smoothstep(0.017,0.092,pixel);
    if (r>2.65 || t<=0.0) return 0.0;
    float orb_front = t-sqrt(max(0.0,1.0-r*r));
    float orb_cover = (1.0-smoothstep(0.956,1.035,r))*step(0.0,orb_front)*step(orb_front,orb_limit);
    vec3 orb_filter_v = planet_filter(orb_optical,orb_front,orb_limit);
    if (planet_id==1) {
        float bloom = exp2(-4.3*abs(r-1.0))*(1.0-smoothstep(1.4,2.53,r));
        bloom *= 1.0-smoothstep(0.98,1.42,r);
        // Two eruptions share one corona. Only the local arcs add light.
        vec2 envelope = vec2(0.59,0.42);
        float heat_v = max(dot(envelope,solar_flare.zw),dot(envelope,solar_flare_b.zw));
        body += orb_filter_v*vec3(1.0,0.24,0.026)*bloom*(0.28+heat_v);
    }
    vec3 orb_axis = planet_frame[1];
    if (orb_cover>0.0) {
        vec3 n = normalize(p+d*orb_front);
        vec3 q = n*planet_frame;
        vec3 sample_p = q;
        if (planet_id==1) sample_p = normalize(q+0.012*solar_flow.xyx);
        vec3 grains = orb_grains(sample_p,mix(3.2,0.73,detail));
        vec3 pigment = planet_surface(q,grains,detail);
        float metal = planet_id==2 ? 1.0 : 0.0;
        float gloss = planet_id==5 ? 0.49 : (planet_id==8 ? 1.04 : 0.76);
        vec3 sphere = orb_polish(pigment,n,d,grains,gloss+0.66*metal,metal);
        if (planet_id==1) {
            float depth = clamp(-dot(n,d),0.0,1.0);
            sphere = 0.32*sphere+pigment*(0.19+0.54*depth);
        }
        // Project the shadow of the two mica bands along the key light.
        if (planet_id==7) {
            float along = -dot(n,orb_axis)/dot(ORB_KEY,orb_axis);
            float hit = length(n+along*ORB_KEY);
            float shade = smoothstep(1.19,1.36,hit)*(1.0-smoothstep(1.86,2.06,hit));
            sphere *= 1.0-0.37*step(0.0,along)*shade;
        }
        body = mix(body,orb_filter_v*sphere,orb_cover);
    }
    if (planet_id==1 && t<orb_limit && r<1.42) {
        if (solar_flare.z>0.0)
            orb_cover = max(orb_cover,prominence(body,orb_near_p,d,orb_filter_v,solar_flare));
        if (solar_flare_b.z>0.0)
            orb_cover = max(orb_cover,prominence(body,orb_near_p,d,orb_filter_v,solar_flare_b));
    }
    if (pair) {
        float moon_cover = moon_trace(body,p,d,orb_limit,orb_cover>0.5 ? orb_front : orb_limit,orb_optical);
        orb_cover = max(orb_cover,moon_cover);
    }
    if (planet_id==7) {
        float slope = dot(d,orb_axis);
        if (abs(slope)>0.018) {
            float plane = -dot(p,orb_axis)/slope;
            float orb_radius = length(p+plane*d);
            if (plane>0.0 && plane<orb_limit && (orb_cover<0.5 || plane<orb_front)) {
                float rings = smoothstep(1.21,1.28,orb_radius)*(1.0-smoothstep(1.94,2.02,orb_radius));
                if (rings>0.0) {
                    vec3 point_ring = p+plane*d;
                    vec3 orb_local = point_ring*planet_frame;
                    vec3 flakes = textureLod(planet_noise,orb_local.xz*0.73,mix(3.2,0.65,detail)).rgb;
                    float gap = smoothstep(0.034,0.082,abs(orb_radius-1.73));
                    float foil = 0.41+0.45*flakes.r+0.12*sin(orb_radius*61.0);
                    rings *= foil*gap*(1.0-0.7*flakes.b);
                    float glint = smoothstep(0.68,0.92,flakes.g+0.22*flakes.b);
                    vec3 mica = mix(vec3(0.245,0.171,0.12),vec3(1.0,0.858,0.619),flakes.r);
                    mica += vec3(1.9,1.63,1.25)*glint;
                    float along = max(0.0,-dot(point_ring,ORB_KEY));
                    mica *= 0.38+0.62*smoothstep(0.91,1.09,length(point_ring+along*ORB_KEY));
                    body = mix(body,mica*planet_filter(orb_optical,plane,orb_limit),rings);
                }
                orb_cover = max(orb_cover,rings);
            }
        }
    }
    return orb_cover;
}

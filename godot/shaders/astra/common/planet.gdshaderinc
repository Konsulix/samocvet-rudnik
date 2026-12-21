// Specimen-space inclusion. Only the first transmitted segment can see
// the sphere or either half of the rings. All distance units are radii.
uniform int planet_id = 0;
uniform int planet_host;
uniform vec4 orbit;
uniform mat3 planet_frame;
uniform vec2 cloud_turn;
uniform vec3 moon_center = vec3(0.0);
uniform vec2 solar_flow;
uniform vec4 solar_flare; // limb direction, loop height, flash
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

vec3 photosphere(vec3 p,vec3 field) {
    // Two scales of cells churn in the rotating frame. Keep the cooler
    // cores anchored in longitude while their edges break up.
    vec3 weights = p*p;
    vec2 shift = 0.013*solar_flow;
    vec3 granules = weights.z*textureLod(planet_noise,p.xy*1.61+shift,1.3).rgb
                  + weights.x*textureLod(planet_noise,p.zy*1.61-shift.yx,1.3).rgb
                  + weights.y*textureLod(planet_noise,p.xz*1.61+shift.yx,1.3).rgb;
    vec2 convection = textureLod(planet_noise,p.zy*0.78-p.x*0.37-0.017*solar_flow.yx,1.5).rg;
    float heat = 0.48+0.63*field.r+0.49*(convection.x-0.5)+0.90*(granules.g-0.5);
    heat += dot(solar_flow,vec2(granules.r,convection.y)-0.5)*0.46-0.65*granules.b;
    vec3 fire = mix(vec3(0.81,0.033,0.002),vec3(2.16,1.02,0.075),smoothstep(0.12,0.91,heat));
    float spots = land_mass(p,vec3(-0.19,0.24,0.96),vec2(0.124,0.087));
    spots = max(spots,land_mass(p,vec3(0.02,0.17,0.98),vec2(0.059,0.043)));
    spots = max(spots,land_mass(p,vec3(0.57,-0.28,0.78),vec2(0.102,0.088)));
    spots = max(spots,land_mass(p,vec3(-0.87,-0.35,-0.42),vec2(0.129,0.082)));
    spots = max(spots,land_mass(p,vec3(0.31,0.37,-0.88),vec2(0.15,0.073)));
    spots += 0.83*(granules.r-0.5);
    fire *= 1.0-0.62*smoothstep(-1.3,0.18,spots);
    return mix(fire,vec3(0.128,0.012,0.004),smoothstep(0.08,0.58,spots));
}

vec3 planet_surface(vec3 p) {
    // Smooth overlapping fields on the sphere, no longitude seam.
    vec2 uv = p.xy+vec2(0.52,-0.36)*p.z;
    vec3 orb_field = textureLod(planet_noise,uv*0.43,1.8).rgb-0.5;
    if (planet_id==1) return photosphere(p,orb_field);
    float orb_grit = textureLod(planet_noise,p.zy*0.84+p.x*0.25,1.6).r-0.5;
    float orb_turbulence = sin(8.0*p.x+3.0*sin(6.0*p.z+4.0*p.y))+1.6*orb_field.r+orb_grit;
    float lat = p.y+0.026*orb_turbulence;
    float orb_flow = sin(38.0*lat+0.75*sin(8.0*p.z+2.0*p.x));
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
        float terrain = 0.36+0.68*orb_field.r+orb_grit*0.52+0.056*orb_turbulence;
        terrain += 0.37*(1.0-smoothstep(0.0,0.24,abs(basin-1.0)));
        terrain *= 0.38+0.62*smoothstep(0.59,0.96,basin);
        return vec3(0.93,0.87,0.82)*max(0.05,terrain);
    }
    if (planet_id==3) {
        vec2 whorl = planet_turn(p.xy,2.4*p.z+0.24*orb_turbulence);
        float clouds = sin(16.0*whorl.x+2.1*sin(4.0*whorl.y)+0.4*orb_flow);
        return mix(vec3(0.73,0.29,0.049),vec3(1.27,1.02,0.56),0.52+0.38*clouds+orb_field.g);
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
        vec3 orb_sand = mix(vec3(0.035,0.41,0.12),vec3(0.81,0.59,0.18),
            smoothstep(0.04,0.32,q.y+orb_field.r)*(1.0-smoothstep(0.43,0.59,q.y)));
        float coast = orb_land+orb_field.r;
        vec3 sea = mix(vec3(0.004,0.086,0.53),vec3(0.01,0.45,0.72),smoothstep(-0.36,0.02,coast));
        vec3 earth = mix(sea,orb_sand,smoothstep(-0.05,0.04,coast));
        // A second longitude, continuous across the ground's wrap.
        vec2 wind = p.xz*cloud_turn.x+vec2(-p.z,p.x)*cloud_turn.y;
        vec2 sky_uv = vec2(wind.x,p.y+0.085*sin(wind.y*6.0+4.0*p.y));
        float wisps = textureLod(planet_noise,vec2(wind.y,p.y)*0.72+0.27*wind.x,2.0).r;
        float mist = textureLod(planet_noise,sky_uv*vec2(0.51,0.86)+vec2(0.14,0.12)*wisps,1.9).r;
        mist = smoothstep(0.57,0.74,0.64*mist+0.36*wisps);
        return mix(earth,vec3(0.94,1.0,1.14),max(0.79*mist,smoothstep(0.89,0.97,abs(lat))));
    }
    if (planet_id==5) {
        float plains = max(land_mass(p,vec3(0.25,0.08,0.94),vec2(0.21,0.34)),
                           land_mass(p,vec3(0.08,-0.23,0.98),vec2(0.64,0.18)));
        plains = max(plains,land_mass(p,vec3(-0.52,0.23,-0.82),vec2(0.52,0.27)));
        vec3 dust = mix(vec3(0.47,0.052,0.016),vec3(1.19,0.35,0.092),
            smoothstep(-0.7,0.65,0.47*orb_turbulence+orb_field.r+sin(p.y*8.0+p.z)*0.43));
        dust = mix(dust,vec3(0.16,0.055,0.038),smoothstep(-0.36,0.51,plains+2.6*orb_field.r+orb_grit));
        return mix(dust,vec3(1.04,0.95,0.87),smoothstep(0.82,0.9,abs(lat)));
    }
    if (planet_id==6) {
        float spot = land_mass(p,vec3(0.31,-0.26,0.91),vec2(0.34,0.17));
        float jet = lat+0.06*smoothstep(-2.0,0.0,spot)*sign(p.y+0.26);
        float bands = cos(17.0*jet+0.35*orb_flow)+0.37*sin(42.0*jet)+0.5*orb_field.g;
        vec3 gas = mix(vec3(0.55,0.18,0.062),vec3(1.16,0.94,0.66),smoothstep(-1.0,0.85,bands));
        gas += vec3(0.19,0.12,0.08)*orb_flow;
        gas = mix(gas,vec3(1.12,0.84,0.53),smoothstep(-0.86,0.0,spot));
        return mix(gas,vec3(0.93,0.058,0.017)*(0.86+0.23*sin(12.0*spot+orb_field.r*5.0)),smoothstep(-0.1,0.17,spot));
    }
    if (planet_id==7) {
        float squall = land_mass(p,vec3(0.28,0.44,0.85),vec2(0.35,0.10));
        vec3 haze = mix(vec3(0.46,0.19,0.045),vec3(1.09,0.78,0.36),
            0.53+0.33*sin(21.0*lat)+0.14*orb_flow);
        return mix(haze,vec3(1.32,1.19,0.92),smoothstep(-0.5,0.55,squall+1.6*orb_field.r));
    }
    if (planet_id==8) {
        float wisp = land_mass(p,vec3(0.31,-0.21,0.92),vec2(0.38,0.12));
        vec3 ice = mix(vec3(0.012,0.28,0.48),vec3(0.45,1.03,1.14),
            0.46+0.3*p.y+0.13*orb_flow+0.12*orb_turbulence);
        return ice+vec3(0.6,0.42,0.38)*smoothstep(-0.32,0.52,wisp+orb_grit);
    }
    float storm = land_mass(p,vec3(-0.35,-0.26,0.91),vec2(0.23,0.13));
    vec3 blue = mix(vec3(0.024,0.083,0.66),vec3(0.059,0.46,1.26),0.46+0.17*orb_flow+0.24*sin(9.0*lat));
    blue += vec3(0.47)*smoothstep(0.8,1.0,orb_flow)*smoothstep(0.51,0.81,p.y);
    return blue*(1.0-0.81*smoothstep(-0.17,0.62,storm));
}

float planet_light(vec3 n) {
    return 0.12+1.08*max(0.0,dot(n,normalize(vec3(-0.49,0.68,0.61))));
}

vec3 planet_filter(vec3 optical,float front,float limit) {
    return exp2(-min(vec3(1.3),max(optical,vec3(0.0))*0.28*max(front,0.0)/max(limit,0.001)));
}

// Offset the same refracted ray, then depth-test against Earth and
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
    grey *= 0.32+0.68*smoothstep(0.52,0.95,crater);
    grey += 0.52*(1.0-smoothstep(0.0,0.28,abs(crater-1.0)));
    vec3 tint = planet_filter(optical,front,limit);
    float cover = 1.0-smoothstep(0.25,0.29,sqrt(r2));
    body = mix(body,tint*vec3(0.94,0.96,1.0)*grey*planet_light(n),cover);
    return cover;
}

// Project onto the Sun's limb normal to the transmitted ray. The feet
// stay planted at the photosphere while a pair of filaments lift and cool.
float prominence(inout vec3 body,vec3 closest,vec3 d,vec3 tint) {
    vec3 ref = abs(d.y)<0.95 ? vec3(0,1,0) : vec3(1,0,0);
    vec3 east = normalize(cross(d,ref));
    vec3 radial = east*solar_flare.x+cross(east,d)*solar_flare.y;
    vec2 q = vec2(dot(closest,cross(d,radial)),dot(closest,radial));
    if (q.y<0.58 || abs(q.x)>0.54) return 0.0;
    float lift = solar_flare.z;
    float flash = solar_flare.w;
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
    // The thin luminous inclusion has a weaker index contrast than
    // the rear wall. Preserve the facet displacement and depth limit.
    // At full displacement a facet junction can split the small Moon in two.
    bool pair = planet_id==4 && dot(moon_center,moon_center)>0.0;
    vec3 d = normalize(mix(straight,bent,pair || planet_id==1 ? 0.065 : 0.34));
    float orb_limit = reach/orbit.w;
    float t = -dot(p,d);
    vec3 orb_near_p = p+clamp(t,0.0,orb_limit)*d;
    float r = length(orb_near_p);
    if (r>2.65 || t<=0.0) return 0.0;
    float orb_front = t-sqrt(max(0.0,1.0-r*r));
    float orb_cover = (1.0-smoothstep(0.956,1.035,r))*step(0.0,orb_front)*step(orb_front,orb_limit);
    vec3 orb_filter_v = planet_filter(orb_optical,orb_front,orb_limit);
    vec3 orb_sun = vec3(1.0,0.36,0.052);
    vec3 orb_air = planet_id==1 ? orb_sun : (planet_id==4 || planet_id>=8 ? vec3(0.17,0.62,1.0) : vec3(1.0,0.74,0.46));
    float bloom = exp2(-4.3*abs(r-1.0))*(1.0-smoothstep(1.4,2.53,r));
    if (planet_id==1) {
        bloom *= 1.0-smoothstep(0.98,1.42,r);
        body += orb_filter_v*vec3(1.0,0.24,0.026)*bloom*(0.28+0.59*solar_flare.z+0.42*solar_flare.w);
    } else {
        body += orb_filter_v*orb_air*bloom*0.16;
    }
    vec3 orb_axis = planet_frame[1];
    if (orb_cover>0.0) {
        vec3 n = normalize(p+d*orb_front);
        vec3 pigment = planet_surface(n*planet_frame);
        float rim = pow(1.0-clamp(-dot(d,n),0.0,1.0),2.0);
        vec3 sphere = pigment*planet_light(n)+orb_air*rim*0.51;
        if (planet_id==1) sphere = pigment*(1.0-0.47*rim);
        body = mix(body,orb_filter_v*sphere+body*0.032,orb_cover);
    }
    if (planet_id==1 && t<orb_limit && r<1.42 && solar_flare.z>0.0) {
        float loop_cover = prominence(body,orb_near_p,d,orb_filter_v);
        orb_cover = max(orb_cover,loop_cover);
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
                rings *= 0.92-0.85*(1.0-smoothstep(0.014,0.069,abs(orb_radius-1.73)));
                vec3 ice = vec3(1.25,0.91,0.52)*(0.93+0.18*sin(orb_radius*86.0));
                body = mix(body,ice*orb_filter_v,rings);
                orb_cover = max(orb_cover,rings);
            }
        }
    }
    return orb_cover;
}

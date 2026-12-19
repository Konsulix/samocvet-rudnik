// Fragment block for common/grains.gdshader.
// Native silver. Each curved ridge reflects the same warm key,
// blue rim and roof as the crystal. Dark gaps between the lights
// travel along the threads when the specimen turns.
float wire = step(0.94,face);
vec2 pits = texture(relief,p*5.17).rg;
float oxide = 0.34*COLOR.g+0.24*dust+plate.g*0.46+0.25*pits.y+0.18*(grit.x-0.5);
float bare = smoothstep(0.067,0.83,COLOR.a+0.17*COLOR.b-0.29*oxide);
float polish = bare*(1.0-0.64*smoothstep(0.51,0.87,oxide));
vec3 dent = u*(grit.x-0.5)+v*(grit.y-0.5);
rough = 0.39-0.23*polish;
dent += 0.79*(u*(pits.y-0.5)+v*(pits.x-0.5));
vec3 n = normalize(NORMAL+(dent-NORMAL*dot(dent,NORMAL))*rough);
vec3 r = reflect(-VIEW,n);
float blur = 0.14+0.16*(1.0-polish)+0.05*wire;
float key = smoothstep(0.83-blur,0.94,dot(r,vec3(-0.68,0.62,0.39)))
          * (1.0-smoothstep(0.11,0.11+blur,abs(0.497*r.x+0.867*r.z)));
float rim = smoothstep(0.73-blur,0.93,dot(r,vec3(0.92,0.30,-0.25)))
          * (1.0-smoothstep(0.08,0.08+blur,abs(0.262*r.x+0.965*r.z)));
float roof = smoothstep(0.69-blur,0.96,dot(r,vec3(0.08,0.93,-0.36)));
float card = smoothstep(0.77-blur,0.98,dot(r,vec3(0.73,-0.22,0.647)));
float horizon = 1.0-smoothstep(0.035,0.055+blur,abs(r.y+0.16*r.x+0.14));
vec3 lamps = vec3(1.0,0.93,0.79)*(key*2.67+card*0.38)
           + vec3(0.72,0.87,1.0)*(rim*1.39+roof*0.63+horizon*0.21);
vec3 sky = vec3(0.021,0.026,0.038)*(0.69+5.9*smoothstep(0.12,0.81,r.y));
// A broad dark band where the nearest crystal interrupts the
// sky. The vector is in units of that crystal's outer radius.
float along = dot(neighbour,r);
vec3 miss = neighbour-r*along;
float glass = (1.0-smoothstep(0.23,0.81,dot(miss,miss)))*smoothstep(0.27,0.77,along);
vec3 bounce = reflected_glass*(0.12+silver_bounce*polish)+vec3(0.021,0.016,0.02);
vec3 reflection = mix(lamps*silver_shine+sky,bounce,glass*0.91);
reflection *= mix(vec3(0.72)+0.28*reflected_glass,vec3(1.0),contact);
vec3 silver = mix(vec3(0.29,0.16,0.088),vec3(1.0,0.979,0.93),polish);
color = silver*(0.084+0.15*polish)*(1.0-0.31*glass);
grain = 0.69+0.26*COLOR.r;
ao = 0.57+0.43*contact;
shine = 0.48;
gloss = 0.46-0.28*polish;
metal = 1.0;
emission = silver*reflection*(0.052+polish*(0.94-0.26*wire));

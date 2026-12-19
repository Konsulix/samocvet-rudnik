// Fragment block for common/grains.gdshader.
// Cold quartz terminations over smoky bases. Only the faces
// turned toward a studio window catch the white reflection.
vec3 r = reflect(-VIEW,NORMAL);
float sky = smoothstep(0.52,0.94,r.y-0.35*r.x);
vec3 foot = mix(vec3(0.041,0.019,0.014),vec3(0.087,0.079,0.072),COLOR.g);
vec3 cap = mix(vec3(0.208,0.169,0.104),vec3(0.494,0.503,0.53),COLOR.b);
color = mix(foot,cap,face*COLOR.r);
grain = 0.34+COLOR.r*0.53;
ao = 0.74;
rough = 0.066;
shine = 0.41;
gloss = 0.25;
metal = 0.13;
emission = color*(0.094+0.78*sky)*face;

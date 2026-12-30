shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/astra/pyre_heat.gdshaderinc"

uniform mat3 to_scan;
uniform vec4 orbit = vec4(.17,.04,-.29,.12);
varying vec3 site;
varying vec3 to_view;
varying vec3 axis;

void vertex() {
	site = to_scan*VERTEX;
	to_view = to_scan*(transpose(mat3(MODELVIEW_MATRIX))*vec3(0.,0.,1.));
	axis = to_scan*NORMAL;
}

void fragment() {
	vec3 v = unit(to_view);
	vec3 n = unit(axis);
	float f = abs(dot(v,n));
	vec3 r = reflect(-v,n);
	vec3 p = site+vec3(.11,.29,.71);
	vec3 origin = vec3(.0,orbit.y,orbit.z);
	float base = 1.-smoothstep(.096,.72,length(site-origin));
	float place = clamp(.39-.39*site.z+.36*site.y,.10,.9);
	float distance_in = (1.29*heat.x-.145)-place;
	float soot = smoothstep(-.17,.094,distance_in);
	float blaze = peak(distance_in*8.)*smoothstep(.0,.11,heat.x);
	vec4 ore = texture(coals,p*1.35);
	vec4 fire = texture(coals,p*1.02+.078*r+vec3(0.,-.16*rhythm.x,.0));
	float shimmer = .58+.42*sin(dot(r,vec3(5.,6.,-2.))+1.87*rhythm.x+3.1*fire.g);
	float fresnel = (1.-f)*(1.-f);
	float split = 1.-smoothstep(.016,.083,ore.b+.07*(ore.r-.5));
	float facet = smoothstep(-.43,.93,-r.y+.42*r.x);
	float inclusion = .56*fire.g+.34*fire.r+.42*base+.18*facet;
	float flame = smoothstep(.5,.99,inclusion);
	float gleam = fresnel*.56+shimmer*facet*.61+.35*split;
	float power = .18+.28*rhythm.z+.42*heat.y+.57*blaze+.44*rhythm.w;
	float depth = .30*flame+.34*gleam+.102*base;
	vec3 charred = vec3(.032,.015,.022)*(.21+.74*ore.g+.86*facet);
	charred += vec3(.055,.016,.005)*gleam;
	ALBEDO = charred+firelight(depth*(.63+power-.18*soot)+.132*blaze+.068*heat.y)*(.74+.31*blaze);
	ALPHA = clamp(.05+.38*depth*power+.49*heat.y+.38*blaze+.90*soot+.15*rhythm.w,0.,.98);
}

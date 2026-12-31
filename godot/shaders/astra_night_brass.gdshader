shader_type canvas_item;
render_mode unshaded;

// Shade the original kit texture, including its actual nine-patch bevel.
// The position belongs to the card, even on a pressed or translated button.
uniform vec3 map_x = vec3(1.,.0,.0);
uniform vec3 map_y = vec3(.0,1.,.0);
uniform vec4 sun = vec4(.0,.0,160.,.0);
uniform vec4 frame = vec4(350.,568.,405.,24.);
uniform bool key = false;
uniform vec3 runner = vec3(.0);
varying vec2 sheet;

void vertex() {
	vec3 pos = vec3((MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy,1.);
	sheet = vec2(dot(pos,map_x),dot(pos,map_y));
}

void fragment() {
	vec4 base = COLOR;
	if (base.a>.002 && (sun.w>.001 || runner.z>.001)) {
		vec2 d = sheet-sun.xy;
		float pool = sun.w/(1.+dot(d,d)*.000108);
		float luma = dot(base.rgb,vec3(.236,.686,.078));
		vec2 side = min(sheet,frame.xy-sheet);
		float face = min(min(side.x,side.y),abs(sheet.y-frame.z+2.5));
		float bevel = .0;
		if (key) {
			float gilt = smoothstep(.16,.56,luma)*smoothstep(.032,.27,base.r-base.b);
			float sweep = exp2(-abs(d.x+.38*d.y)*.035);
			base.rgb += vec3(.55,.306,.129)*pool*(.092+.36*luma+gilt*(.26+.33*sweep));
		} else {
			bevel = exp2(-abs(face-1.6)*1.62);
			float spec = exp2(-abs(d.x+d.y*.39)*.047)+.81*exp2(-abs(d.y-d.x*.3)*.06);
			base.rgb += vec3(1.,.538,.173)*pool*(.54+luma*.63+bevel*.47);
			base.rgb += vec3(1.,.922,.784)*pool*spec*(.22+luma*.50);
		}
		if (runner.z>.001) {
			float r = length(sheet-runner.xy);
			base.rgb += vec3(.514,.797,1.)*runner.z*exp2(-r*.021)*(.21+bevel+luma);
		}
	}
	COLOR = base;
}

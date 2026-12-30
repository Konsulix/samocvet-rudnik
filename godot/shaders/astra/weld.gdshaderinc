// The fractures of a stone broken and joined with gold (30.12: shared by the kintsugi card and a mended stone).
float teeth(float x) {
	return abs(fract(x)-0.5)*2.0-0.5;
}

float weld_at(vec3 p, float seed, float own) {
	float k = own+seed*0.36;
	float a0 = seed*1.173;
	p.xy = mat2(vec2(cos(a0),sin(a0)),vec2(-sin(a0),cos(a0)))*p.xy;
	p.z += 0.048*sin(seed*2.7);
	vec3 cell = p+0.033*vec3(teeth(p.y*8.6+k),teeth(p.z*6.4+p.x*4.2),teeth(p.x*7.9));
	cell += 0.007*vec3(teeth(p.z*39.0),teeth(p.y*28.0),teeth(p.z*23.0+p.y*8.0));
	float a = cell.y+0.36*cell.x+0.28*cell.z-0.076+0.066*teeth(cell.x*4.31+k);
	float b = cell.x-0.42*cell.y-0.18*cell.z+0.043*teeth(cell.y*4.14+k)-0.028;
	float c = cell.y-0.49*cell.x+0.17*cell.z+0.153+0.039*teeth(cell.x*6.7);
	float d = cell.z+0.45*cell.y-0.23*cell.x+0.022*teeth(9.3*cell.y)-0.039;
	float x = min(abs(a),abs(c)*1.25);
	if (a>0.0 || c<0.0) x = min(x,abs(b)*0.89);
	if (b<0.0 || a<0.0) x = min(x,abs(d)*1.23);
	if (b<0.0 && c>0.0) x = min(x,abs(a-0.61*b-0.14)*1.64);
	return x;
}

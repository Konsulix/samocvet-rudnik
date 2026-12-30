// The optional museum labels are drawn over the viewing pane.
uniform int label_count;
uniform vec4 labels[8];

float unlettered(vec2 p) {
	float mask = 1.0;
	for (int i=0; i<label_count; i++) {
		vec2 delta = max(abs(p-labels[i].xy)-labels[i].zw,vec2(0.0));
		mask = min(mask,smoothstep(0.0,18.0,length(delta)));
	}
	return mask;
}

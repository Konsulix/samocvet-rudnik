shader_type spatial;
render_mode specular_disabled, diffuse_lambert;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void fragment() {
    // Mottled mineral pigment and a chalk wash, continuous across the seam.
    vec3 fleck = texture(grain,UV*vec2(0.125,0.097)).rgb;
    float spots = smoothstep(0.53,0.79,fleck.r+0.19*fleck.g);
    vec3 base = pow(COLOR.rgb,vec3(2.2));
    base *= 0.74+0.48*fleck.g+0.33*spots;
    base += vec3(0.97,0.84,0.68)*(0.042*spots+0.29*fleck.b);

    // Recessed centres with a thin raised lip. Fade subpixel pits on the card.
    float pixel = length(fwidth(UV));
    vec2 grid = UV+0.38*(fleck.rg-0.5);
    // Vary the size and depth per cup without a visible repeating seam.

    grid.x += 0.5*mod(floor(grid.y),2.0);
    vec2 tile = floor(grid);
    float cup = fract(0.75487766*mod(tile.x,8.0)+0.56984029*tile.y);
    vec2 q = fract(grid)-0.5+0.18*vec2(cup-0.5,fract(7.7*cup)-0.5);
    float radius = length(q)*(0.68+0.43*cup+0.46*fleck.g);
    float pit = 1.0-smoothstep(0.07,0.235,radius);
    float rim = 1.0-smoothstep(0.015,0.090,abs(radius-0.225));
    float detail = (1.0-smoothstep(0.24,1.22,pixel))*(0.38+0.61*smoothstep(0.02,0.48,cup));
    float lip = rim*(0.43-0.92*q.y);
    ALBEDO = base*(1.0+detail*(lip-0.72*pit))+detail*lip*vec3(0.17,0.14,0.10);
    ROUGHNESS = 0.98;
}

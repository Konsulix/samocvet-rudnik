// A healed joint runs through the bedding and through the plant fossil.
// X is the hairline, Y its altered wall and Z a thin re-cemented edge.
vec3 parting(vec2 q, vec4 plate) {
    vec2 k = q - vec2(0.52,0.44);
    float warp = (plate.b-0.5)*0.024 + (plate.a-0.5)*0.007;
    float a = k.x + 0.13*k.y + 0.26*abs(k.y+0.19) - 0.17*abs(k.y-0.056);
    float b = k.y - 0.55*k.x + 0.076*abs(k.x) + 0.097*abs(k.x+0.14);
    float u = abs(fract(a + warp + 0.5)-0.5);
    float v = abs(fract(b - warp*0.67+0.5)-0.5);
    float dist = min(u, v*1.41 + 0.064*smoothstep(0.11,0.35,u));
    float pixel = clamp(0.55*fwidth(q.x), 0.00022, 0.01);
    float scale = 0.00074 + 0.00142*plate.b;
    float crack = (1.0-smoothstep(scale-pixel,scale+pixel,dist))*min(1.0,scale/pixel);
    float shade = 1.0 - smoothstep(scale,0.024,dist);
    float lip = 1.0 - smoothstep(0.00038,0.00171+pixel,abs(dist-0.0032));
    return vec3(crack,shade,lip*smoothstep(0.33,0.89,plate.b));
}

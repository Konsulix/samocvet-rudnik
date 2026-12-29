// Opaque calcite in a healed fault. Sample in a single fracture frame,
// including the depth of the folded shell and the far side of the slab.
uniform vec4 seam = vec4(0.0);
uniform vec3 cross_plane;
uniform vec3 tangent_axis;

vec4 spar_vein(sampler2D tx, vec3 point) {
    vec3 dp = point-seam.xyz;
    vec2 uv = vec2(dot(dp,tangent_axis),dot(dp,cross(cross_plane,tangent_axis)));
    vec4 fault = texture(tx,uv*0.52+seam.xy);
    vec4 detail = texture(tx,uv*2.15+seam.yz);
    float h = dot(dp,cross_plane);
    float edge = 0.091*(fault.r-0.5)+0.029*(detail.r-0.5)+0.015*(fault.g-0.5);
    float d = h+edge*smoothstep(0.012,0.154,length(uv));
    float l = seam.w*clamp(0.38+fault.r*0.47+detail.r*0.44+0.29*fault.g,0.36,1.21);
    float aa = max(fwidth(d)*0.46,0.0007);
    float vein = 1.0-smoothstep(l-aa,l+aa,abs(d));
    float fringe = 1.0-smoothstep(l,2.38*l,abs(d));
    float narrow = abs(d+0.032+0.13*fault.r);
    float thread = (1.0-smoothstep(0.001,0.006+aa,narrow))*smoothstep(0.33,0.57,detail.r);
    float wash = clamp(0.15+0.38*detail.b+fault.b*0.23+0.27*detail.g,0.16,0.93);
    vec3 white = mix(vec3(0.142,0.068,0.024),vec3(0.67,0.556,0.416),wash);
    vec3 ferric = vec3(0.114,0.049,0.016)*(0.58+0.72*fault.r);
    return vec4(mix(ferric,white,max(0.72*thread,vein)),max(vein,max(thread*0.68,fringe*0.71)));
}

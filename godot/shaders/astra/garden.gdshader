shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
varying vec3 site;
void vertex() {
    site = VERTEX;
}
void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 eye = normalize(VIEW);
    n = dot(n,eye) < 0.0 ? -n : n;
    vec3 sun = normalize(vec3(-0.43,0.76,0.49));
    vec2 uv = vec2(site.x+site.z*0.58,site.y-0.63*site.z);
    vec3 dust = texture(veils,uv*3.47).rgb;
    float key = max(0.0,dot(n,sun));
    float rim = pow(1.0-clamp(dot(eye,n),0.0,1.0),2.6);
    float light = 0.34+0.81*key+0.32*rim+0.14*n.y;
    vec3 col = COLOR.rgb*COLOR.rgb;
    col *= 0.67+0.55*dust.g+0.21*dust.b;
    vec3 nap = texture(veils,uv*7.7).rgb;
    col *= 0.54+0.98*nap.g+0.81*nap.b;
    vec3 shine = rim*vec3(0.045,0.081,0.013);
    if (UV.x > 0.5 && UV.x < 1.5) {
        float back = max(0.0,-dot(n,sun));
        light = 0.51+0.69*key+0.40*back;
        col *= vec3(0.85,1.02,1.04);
        shine = shine*0.44+vec3(0.038,0.081,0.013)*back;
    }
    if (UV.x > 1.5) {
        vec3 base = COLOR.rgb*COLOR.rgb;
        col = base*(0.84+0.32*dust.g);
        light = 0.38+0.84*key+0.28*rim;
        shine = vec3(0.12,0.038,0.009)*rim*base;
        if (UV.x > 2.5) {
            // Pale flecks of the broken veil anchored in object space.
            vec2 grid = vec2(site.x+0.29*site.y,site.z-0.92*site.y)*14.0;
            vec2 cell = floor(grid);
            vec3 rnd = fract(vec3(cell.xyx)*vec3(0.1031,0.1030,0.0973));
            rnd += dot(rnd,rnd.yzx+33.33);
            rnd = fract((rnd.xxy+rnd.yzz)*rnd.zyx);
            float d = length(fract(grid)-0.5-0.47*(rnd.xy-0.5));
            float spots = (1.0-smoothstep(0.08,0.24,d))*smoothstep(0.41,0.86,rnd.z);
            col = mix(col,vec3(1.0,0.84,0.55),spots);
            float gloss = max(0.0,dot(n,normalize(sun+eye)));
            shine += vec3(0.38,0.23,0.12)*pow(gloss,28.0);
            shine += vec3(0.032,0.003,0.001);
        }
    }
    ALBEDO = col*light + shine;
}

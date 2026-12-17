shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform vec4 shelf;
uniform vec4 cores[10];
uniform vec3 bounce;
uniform float phase;
varying vec3 site;
varying vec3 plane;
varying flat vec3 along;
varying flat vec3 across;
varying float contact;

void vertex() {
    site = VERTEX;
    plane = NORMAL;
    along = normalize(mat3(MODELVIEW_MATRIX)*vec3(1.0,0.0,0.53));
    across = normalize(mat3(MODELVIEW_MATRIX)*vec3(0.0,1.0,-0.83));
    contact = 1.0;
    for (int i = 0; i < 10; ++i) {
        vec4 c = cores[i];
        if (c.w <= 0.0) break;
        float d = length(c.xyz - VERTEX) / c.w;
        contact = min(contact, smoothstep(0.82, 1.86, d));
    }
}

void fragment() {
    vec3 n = normalize(plane);
    vec3 p = site * vec3(0.46, 0.58, 0.54) + phase;
    vec3 w = n*n;
    w *= w;
    w /= dot(w, vec3(1.0));
    vec3 scan = w.x * texture(stone, p.yz).rgb + w.y * texture(stone, p.xz).rgb
              + w.z * texture(stone, p.xy).rgb;
    vec2 uv = vec2(p.x + p.z * 0.53, p.y - p.z * 0.83);
    vec3 seam = texture(veils, uv * 0.84).rgb;
    vec3 granules = texture(veils,uv*2.39).rgb;
    vec3 detail = texture(relief,uv*1.65).rgb*2.0-1.0;
    vec3 bump = detail.x*along + detail.y*across;
    NORMAL = normalize(NORMAL + 0.84*(bump-dot(bump,NORMAL)*NORMAL));
    float depth = -site.y + dot(site.xz, vec2(shelf.z, -shelf.w));
    float luma = clamp(dot(scan, vec3(1.15, 2.64, 1.31)), 0.026, 1.50);
    float quartz = 1.0 - smoothstep(0.028, 0.15, depth + (seam.r - 0.5) * 0.32);
    float iron = smoothstep(0.53, 0.74, seam.r + 0.32 * (seam.g - 0.56)+0.26*(granules.g-0.44));
    vec3 color = mix(vec3(0.021,0.024,0.038), vec3(0.13,0.057,0.026), iron);
    color = mix(color, vec3(0.108,0.117,0.132), quartz * (0.23 + seam.g));
    float vein = 1.0 - smoothstep(0.002,0.017,abs(depth - 0.23 + (seam.r - 0.5)*0.26 + 0.09*site.x + granules.r*0.029));
    color += vec3(0.197, 0.13, 0.058) * (seam.g + 0.16) * (vein+granules.b*iron);
    color *= (0.16 + 0.81*luma) * (0.37 + 1.22*COLOR.r) * (0.16 + 0.84*contact);
    color *= clamp(0.36+1.17*granules.g+0.51*detail.x-0.34*detail.y,0.13,1.60);
    ALBEDO = color;
    ROUGHNESS = clamp(0.89 - 0.44 * granules.g - 0.19 * vein, 0.31, 0.96);
    SPECULAR = 0.15;
    EMISSION = (1.0-contact) * (bounce * 0.077 + vec3(0.006,0.011,0.029)) * quartz * (0.14 + luma);
}

// Citrine is golden quartz. Use the same point builder, local coordinates,
// prism planes and refracted return path as rock crystal. The dissolved
// iron colours long paths more strongly than the sunlit edges.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;

#include "res://shaders/astra/quartz_optics.gdshaderinc"
uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform vec4 widths[16];
uniform vec4 crowns[16];
uniform vec4 cuts[16];
uniform vec4 breaks[16];

void vertex() {
    frame = optical_frame(mat3(MODELVIEW_MATRIX),CUSTOM1);
    site = VERTEX;
    cell = CUSTOM0;
    spin = CUSTOM1;
}

vec4 boundary(int id, vec3 point, vec3 ray) {
    vec4 hit = escape(point,ray,widths[id],crowns[id],cuts[id],cell.w);
    vec4 fracture = breaks[id];
    float slope = dot(fracture.xyz,ray);
    if (slope>0.0001) {
        float t = (fracture.w-dot(fracture.xyz,point))/slope;
        if (t<hit.w) hit = vec4(fracture.xyz,max(0.0001,t));
    }
    return hit;
}

void fragment() {
    int id = int(UV.x+0.5);
    vec3 n = normalize(NORMAL);
    vec3 ray = transpose(frame)*refract(-VIEW,n,1.0/IOR);
    vec3 point = mix(cell.xyz,vec3(0,cell.w*0.5,0),0.009);
    vec4 hit = boundary(id,point,ray);
    vec3 bounce = reflect(ray,hit.xyz);
    float trapped = 1.0-smoothstep(0.72,0.82,dot(ray,hit.xyz));
    vec3 end = point+hit.w*ray;
    vec4 rear = boundary(id,end+0.004*bounce,bounce);
    float chord = hit.w+trapped*rear.w;
    vec3 middle = point+ray*hit.w*0.51;
    vec3 grain = texture(striae,middle.xy*0.18+0.41*middle.z+COLOR.r).rgb;
    float warm = 0.47+0.31*COLOR.r+0.33*grain.g;
    vec3 dye = vec3(0.157,0.82,2.47);
    vec3 trans = exp2(-dye*chord*warm);
    vec3 bank = frame*mix(hit.xyz,rear.xyz,trapped);
    float high = clamp(middle.y/cell.w,0.0,1.0);
    float light = smoothstep(-0.81,0.92,bank.y-0.38*bank.x);
    vec3 source = vec3(0.22+0.72*light)+studio(frame*bounce)*0.23;
    vec3 body = trans*source+(1.0-trans)*vec3(0.53,0.134,0.014)*(0.31+grain.r*0.67);
    float gap = rim_gap(end,widths[id],crowns[id],cuts[id],cell.w);
    body += trans*(1.0-smoothstep(0.019,0.10,gap))*0.27;
    float f = 0.052+0.93*pow(1.0-clamp(dot(VIEW,n),0.0,1.0),5.0);
    vec3 reflection = studio(reflect(-VIEW,n));
    float ao = 0.21+0.79*smoothstep(0.14,0.75,high);
    ALBEDO = ((1.0-f)*body+reflection*f+0.11*COLOR.b)*ao;
    ALPHA = clamp(0.81+0.13*trapped+f+0.13*COLOR.b,0.0,1.0);
}

uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform sampler2D terraces : repeat_enable, filter_linear_mipmap;
uniform vec3 colour_loss;
uniform vec4 fractures[24];
uniform vec4 damage_planes[24];
uniform vec2 roof_params[24];
uniform float clarity = 0.5;
uniform bool graduated = false;
uniform bool frosted = false;
uniform float abrasion = 0.0;
// An optional studio clock makes successive poses repeatable. The live
// material always follows the renderer unless the review sets a time.
uniform float studio_time = -1.0;
float clock_at(float t) { return studio_time<0.0 ? t : studio_time; }
varying flat vec4 fracture;
varying vec2 film_uv;
#include "res://shaders/astra/common/rainbow.gdshaderinc"

varying vec4 cell;
varying vec3 site;
varying flat mat3 frame;
varying flat vec4 spin;
varying flat vec4 habit;
varying flat vec4 crystal_grain;
varying flat vec4 break_plane;

const float INDEX = 1.622;
const vec3 PEARL = vec3(0.80,0.90,1.0);

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/celestine_ray.gdshaderinc"
#include "res://shaders/astra/celestine_surround.gdshaderinc"
#ifdef CELESTINE_LAYERS
#include "res://shaders/astra/celestine_layers.gdshaderinc"
#endif

#ifdef CELESTINE_BREATH
// A wave of openings travels from one gill to the next. Sum positive
// clearances, so the outside plate can never pass through an inner one.
vec2 gill(int index, float t) {
    vec2 shift = vec2(0);
    for (int j=1;j<=4;j++) {
        if (j>index) break;
        float age = clock_at(t)*1.04719755+phase*6.2831853-float(j-1)*0.66;
        float open = smoothstep(-0.88,0.84,sin(age)+0.13*sin(2.0*age));
        shift += (sheets[j].zw-sheets[j-1].zw)*(0.046+0.954*open);
    }
    return shift;
}
#endif

void vertex() {
    cell = CUSTOM0;
    spin = CUSTOM1;
    site = VERTEX;
    habit = vec4(UV,UV2);
    crystal_grain = COLOR;
    int id = int(0.5+255.0*crystal_grain.a);
    film_uv = vec2(0);
    if (irid_area>0.0 && id<24) {
        habit.zw = roof_params[min(id,23)];
        film_uv = UV2;
    }
#ifdef CELESTINE_BREATH
    sheet = vec4(-1,1,0,0);
    flex_span = vec2(0,1);
    if (id>24) {
        // The extra slots are slices of the same first tablet. Keep the
        // original chip, grain and neighbour index on every slice.
        int index = clamp(id-25,0,4);
        vec4 cut = sheets[index];
        flex_span = spans[index];
        float u = (cell.y-flex_span.x)*flex_span.y;
        float profile = max(0.0,1.0-u*u);
        vec2 shift = gill(index,TIME);
        sheet = vec4(cut.xy,shift);
        vec3 move = vec3(shift.x,0,shift.y);
        VERTEX += rotate_by(spin,move-vec3(cut.z,0,cut.w))*(profile*habit.x);
        cell.xyz += move*profile;
        if (abs(u)<0.99999) {
            vec3 n = rotate_by(vec4(-spin.xyz,spin.w),NORMAL);
            n.y += 2.0*u*flex_span.y*dot(n.xz,sheet.zw);
            NORMAL = normalize(rotate_by(spin,n));
        }
        site = VERTEX;
        crystal_grain.a = 0.0;
        id = 0;
    }
#endif
    fracture = id<24 ? damage_planes[min(id,23)] : vec4(0,0,0,10);
    break_plane = id<24 ? fractures[min(id,23)] : vec4(0,0,0,10);
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
                 normalize(m*rotate_by(spin,vec3(0,1,0))),
                 normalize(m*rotate_by(spin,vec3(0,0,1))));
}

// Broad studio sources are at a finite distance. Aperture depends on
// surface etching. The sharper reflected strips break at terrace edges.
vec3 window(vec3 v, float rough) {
    float high = panel(v,vec3(-0.49,0.74,0.46),vec3(0.80,0.23,0.48),vec2(0.42,0.095),rough+0.042);
    float side = panel(v,vec3(0.58,0.045,0.814),vec3(0.816,0,-0.58),vec2(0.077,0.51),rough+0.026);
    float rim = panel(v,vec3(-0.43,0.29,-0.85),vec3(0.89,0,-0.45),vec2(0.18,0.54),0.092);
    return bank_light(v)*0.47+(vec3(1.0,0.95,0.89)*high*7.9+PEARL*side*5.2)/(1.0+rough*10.0)
         + vec3(0.63,0.84,1.0)*rim*2.7;
}

vec3 dome(vec3 r) {
    float top = smoothstep(-0.68,0.85,r.y-0.26*r.x);
    float west = smoothstep(0.42,0.91,-r.z+0.36*r.x+0.21*r.y);
    return vec3(0.006,0.009,0.020)+vec3(0.34,0.40,0.49)*top*top*top
         + vec3(0.016,0.035,0.079)*west+window(r,0.073)*0.21;
}

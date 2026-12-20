uniform float grow_on = 0.0;
uniform float grow_h = -1000.0;
uniform float grow_heat = 0.0;
uniform float grow_sweep = -1000.0;
uniform float grow_w = 0.0001;
uniform vec3 grow_col;

vec3 sprout_light(float y, float edge) {
    float wave = 1.0-smoothstep(0.0,grow_w,abs(y-grow_sweep));
    return grow_col*(grow_heat*(0.39+edge*0.64)+wave*0.95);
}

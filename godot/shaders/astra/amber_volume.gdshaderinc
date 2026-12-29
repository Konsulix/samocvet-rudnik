uniform int guest = 0;
uniform sampler3D amber_fossil : filter_linear, repeat_disable;
uniform vec3 anchor;
uniform mat3 attitude;
uniform vec3 extent;
uniform vec3 pivot;
uniform float size = 1.0;
uniform vec2 flex;
uniform float tint;

float field(vec3 uvw) {
    return textureLod(amber_fossil, uvw, 0.0).r * (255.0/1024.0) - 0.0625;
}

vec3 gradient(vec3 uvw, vec3 dx) {
    vec3 eps = 0.64 / vec3(textureSize(amber_fossil,0));
    vec3 n = vec3(
        field(uvw + vec3(eps.x,0,0)) - field(uvw - vec3(eps.x,0,0)),
        field(uvw + vec3(0,eps.y,0)) - field(uvw - vec3(0,eps.y,0)),
        field(uvw + vec3(0,0,eps.z)) - field(uvw - vec3(0,0,eps.z)));
    return normalize(n * dx / eps + vec3(0.0,0.0,0.0001));
}

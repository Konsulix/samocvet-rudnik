uniform float irid_area = 0.0;

// Thickness varies across growth terraces. The optical path shortens
// as the stone turns. Feather the deposited margins with the host texture.
vec3 rainbow(vec2 fan, vec2 uv, float cosine, vec3 grain, float seed, float strength) {
    float full = step(0.9999,irid_area);
    if (fan.y<=0.0 && full<0.5) return vec3(0);
    float drift = sin(3.2*uv.x+uv.y+seed*15.0)+sin(2.4*uv.y-1.6*uv.x);
    float edge = fan.y-fan.x+0.088*drift+0.46*(grain.r-0.5);
    float mask = mix(smoothstep(-0.09,0.11,edge),1.0,full);
    float path = (3.4+seed+0.23*drift+0.39*grain.g+0.18*uv.y)*sqrt(0.49+0.51*cosine*cosine);
    vec3 wave = 0.5+0.5*cos(6.28318*(path*vec3(0.83,1.0,1.17)+vec3(0.0,0.08,0.18)));
    float fire = 1.0-smoothstep(0.42,1.0,cosine);
    return strength*mask*wave*wave*(0.39+0.94*grain.r)*(0.17+0.64*fire+0.54*irid_area);
}

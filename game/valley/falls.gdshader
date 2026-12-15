shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
    vec4 seeds = dot(i,vec2(17.,97.))+vec4(0.,17.,97.,114.);
    vec4 n = fract(sin(seeds)*43758.54);
    return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}

void fragment() {
    float t = UV.y;
    float flow = sqrt(t+.05)*13.-TIME*3.2;
    float x = UV.x+.036*sin(t*16.-TIME*3.+COLOR.r*4.);
    float surge = noise2(vec2(10.*x,flow));
    float spray = noise2(vec2(28.*x,flow*2.7));
    float streak = noise2(vec2(x*56.+surge*2.,flow*.82));
    float edge = min(x,1.-x)+.18*(spray-.54)+.13*(surge-.5);
    float foam = smoothstep(.27,.8,.41*surge+.32*spray+.27*streak+.14*t);
    ALBEDO = mix(vec3(.09,.27,.32),vec3(.86,.95,1.),foam);
    ALPHA = smoothstep(.0,.13,edge)*(.28+.7*foam)*smoothstep(0.,.11,t);
}

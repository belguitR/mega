shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear;
varying flat vec2 center;

void vertex() {
    float scale = length(MODELVIEW_MATRIX[0].xyz);
    MODELVIEW_MATRIX = mat4(vec4(scale,0,0,0), vec4(0,scale,0,0), vec4(0,0,scale,0), MODELVIEW_MATRIX[3]);
    vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX[3];
    center = 0.5 + 0.5 * clip.xy / max(0.001, clip.w);
}

float dust(vec2 uv) {
    vec2 cell = floor(uv);
    vec3 hash = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
    hash += dot(hash, hash.yzx + 33.33);
    vec2 seed = fract((hash.xx + hash.yz) * hash.zy);
    vec2 delta = fract(uv) - 0.25 - seed * 0.5;
    return exp(-dot(delta, delta) * 114.0) * seed.x * seed.x;
}

void fragment() {
    vec2 p = (UV - 0.5) * 6.2;
    float r = length(p);
    float a = atan(p.y, p.x);
    float pull = exp(-2.8 * abs(r - 1.0));
    vec2 ray = SCREEN_UV - center;
    // Sample outwards to magnify the environment along the event horizon.
    vec3 sky = texture(scene_color, SCREEN_UV + ray * 0.58 * pull).rgb;
    float flow = a * 4.0 + log(r + 0.01) * 23.0 + TIME * 3.7;
    float warp = sin(a * 7.0 - TIME * 2.0 + r * 9.0) + 0.4 * cos(flow * 3.0);
    float wisps = pow(0.5 + 0.5 * sin(flow + warp), 4.0);
    float flare = exp(-24.0 * abs(r - 1.064 + 0.018 * warp));
    float rays = pow(0.5 + 0.5 * sin(71.0 * a + warp * 1.7 + r * 8.0), 6.0);
    float turn = -TIME * 1.05 - log(r + 0.01) * 1.84;
    vec2 field = mat2(vec2(cos(turn),sin(turn)), vec2(-sin(turn),cos(turn))) * p;
    float stars = dust(field * 9.0) + dust(field * 20.0) * 0.49;
    ALBEDO = sky * (1.0 - pull * 0.91);
    ALBEDO += vec3(0.34, 0.026, 1.1) * pull * (0.53 + wisps + rays * 0.66);
    ALBEDO += vec3(0.86, 0.57, 1.53) * (stars + flare * (0.64 + wisps));
    ALPHA = 1.0 - smoothstep(1.48, 3.0, r);
}

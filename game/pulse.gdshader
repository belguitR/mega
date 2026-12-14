shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float charge = 0.0;
void fragment() {
    float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
    float wave = sin(44.0 * UV.y + 4.0 * sin(TIME * 2.0 + UV.x * 18.85) - TIME * 6.0);
    ALBEDO = mix(vec3(0.01,0.65,0.99), vec3(0.97,0.82,0.27), charge);
    ALPHA = min(1.0, edge + pow(max(0.0,wave),12.0)*0.38 + 0.035);
}

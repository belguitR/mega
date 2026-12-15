shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform float strength = 1.0;

void vertex() {
    VERTEX.xy *= mix(0.32, 1.0, sqrt(strength));
    MODELVIEW_MATRIX = mat4(vec4(1, 0, 0, 0), vec4(0, 1, 0, 0), vec4(0, 0, 1, 0), MODELVIEW_MATRIX[3]);
}

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float r = length(p);
    float flicker = 0.90 + 0.06 * sin(TIME * 19.0) + 0.04 * sin(TIME * 29.0);
    float hot = exp(-r * r * 38.0);
    float glow = exp(-r * r * 6.6);
    ALBEDO = vec3(0.88, 0.133, 0.013) * glow + vec3(1.59, 0.66, 0.055) * hot;
    ALPHA = (1.0 - smoothstep(0.48, 1.0, r)) * strength * flicker;
}

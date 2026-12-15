shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform float strength = 1.0;

void vertex() {
    MODELVIEW_MATRIX = mat4(vec4(1, 0, 0, 0), vec4(0, 1, 0, 0), vec4(0, 0, 1, 0), MODELVIEW_MATRIX[3]);
}

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float r = length(p);
    float a = atan(p.y, p.x + 0.00001);
    float spokes = 0.65 + 0.21 * sin(a * 7.0 - TIME * 16.0) + 0.12 * sin(a * 13.0 + TIME * 11.0);
    float flare = exp(-r * 9.0) + (1.0 - smoothstep(0.0, 1.0, r)) * pow(spokes, 3.0) * 0.23;
    ALBEDO = vec3(3.0, 0.65, 0.055) * flare + vec3(3.0, 2.2, 1.3) * exp(-r * r * 55.0);
    ALPHA = (1.0 - smoothstep(0.46, 1.0, r)) * strength;
}

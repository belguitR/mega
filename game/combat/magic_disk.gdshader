shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform bool shockwave = false;
uniform float fade = 1.0;
uniform float wave_seed = 0.0;

float band(float distance, float center, float width) {
	return 1.0 - smoothstep(0.0, width, abs(distance - center));
}

void fragment() {
	vec2 plane = UV * 2.0 - 1.0;
	float radius = length(plane);
	float angle = atan(plane.y, plane.x);
	if (shockwave) {
		float turbulence = sin(angle * 13.0 + wave_seed + TIME * 7.4) * 0.025;
		turbulence += sin(angle * 31.0 - TIME * 5.0) * 0.009;
		float arc = 0.54 + 0.46 * sin(angle * 7.0 + radius * 9.0 + wave_seed);
		float front = band(radius + turbulence, 0.81, 0.033);
		float wake = band(radius + turbulence * 2.7, 0.71, 0.16) * arc;
		float fracture = band(radius + turbulence * 1.5, 0.60, 0.028) * arc * arc;
		ALBEDO = mix(vec3(0.44, 0.10, 1.8), vec3(1.3, 0.93, 2.3), front);
		ALPHA = fade * (front * 0.95 + wake * 0.49 + fracture * 0.39);
	} else {
		float warp = 0.026 * sin(angle * 7.0 - TIME * 5.0) + 0.008 * sin(angle * 19.0 + radius * 39.0);
		float filaments = pow(0.5 + 0.5 * sin(angle * 4.0 - log(radius + 0.08) * 27.0 + TIME * 9.0), 7.0);
		float ridges = pow(0.5 + 0.5 * sin((radius + warp) * 131.0 + angle * 3.0 + TIME * 2.0), 6.0);
		float width = smoothstep(0.40, 0.49, radius + warp) * (1.0 - smoothstep(0.58, 0.99, radius + warp));
		float edge = band(radius + warp * 0.38, 0.51, 0.026);
		float flecks = pow(0.5 + 0.5 * sin(angle * 83.0 + radius * 29.0 - TIME * 14.0), 13.0);
		ALBEDO = mix(vec3(0.51, 0.12, 1.7), vec3(1.24, 0.81, 2.4), edge + filaments * 0.24);
		ALPHA = width * (0.045 + filaments * 0.58 + ridges * 0.17 + flecks * ridges * 0.63) + edge * 0.59;
	}
}

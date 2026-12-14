shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform vec4 shadow_tint : source_color = vec4(0.31, 0.45, 0.19, 1.0);
uniform vec4 tip_tint : source_color = vec4(0.77, 0.76, 0.40, 1.0);
varying float blade_height;
varying float warmth;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	blade_height = clamp(VERTEX.y / 0.72, 0.0, 1.0);
	float swell = sin(root.x * 0.36 + root.z * 0.16 - TIME * 2.4);
	float flutter = sin(root.z * 1.7 + root.x * 0.9 - TIME * 4.1);
	float bend = blade_height * blade_height * (0.12 + swell * 0.15 + flutter * 0.05);
	vec3 wind = vec3(bend, 0.0, bend * 0.36);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(wind, 0.0)).xyz;
	warmth = INSTANCE_CUSTOM.r;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.,1.,0.,0.)).xyz);
	ALBEDO = mix(shadow_tint.rgb, tip_tint.rgb, smoothstep(0.0, 0.9, blade_height));
	ALBEDO *= mix(vec3(0.82, 0.93, 0.79), vec3(1.13, 1.08, 0.91), warmth);
	ROUGHNESS = 1.0;
	BACKLIGHT = ALBEDO * 0.3;
}

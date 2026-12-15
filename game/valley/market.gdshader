shader_type spatial;

uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool timber;
uniform bool pane;
varying vec2 glass;
varying vec3 position;
varying vec3 face;

void vertex() {
	glass = VERTEX.zy;
	position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 plane = face.x > max(face.z, face.y) ? position.zy :
			(face.z > face.y ? position.xy : position.xz);
	// The dark oak scan carries its own strong pigment. Isolate grain for stain variation.
	float relief = timber ? texture(grain, plane * 0.53).r * 15.0 :
			texture(lime, plane * 0.42).r * 3.2;
	ALBEDO = COLOR.rgb * clamp(0.48 + 0.52 * relief, 0.53, 1.65);
	ROUGHNESS = 0.88;
	if (pane) {
		vec2 bars = vec2(glass.x + glass.y, glass.x - glass.y) * 2.0;
		vec2 lead = abs(fract(bars) - 0.5);
		float width = max(0.018, fwidth(bars.x));
		float light = smoothstep(0.04 - width, 0.04 + width, min(lead.x, lead.y));
		ALBEDO = COLOR.rgb * light * 0.28;
		EMISSION = vec3(1.0, 0.39, 0.09) * light * (0.82 - glass.y) * relief;
		ROUGHNESS = 0.34;
	}
}

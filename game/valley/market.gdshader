shader_type spatial;

uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool timber;
varying vec3 position;
varying vec3 face;

void vertex() {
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
}

shader_type spatial;
render_mode cull_disabled;

varying vec3 local;
uniform sampler2D wear : source_color, repeat_enable;

void vertex() {
	local = VERTEX;
	float gust = sin(TIME * 2.4 + local.z * 3.2) + 0.4 * cos(TIME * 4.7 - local.z * 5.3);
	VERTEX.x += gust * UV.y * 0.042;
	VERTEX.y += gust * (UV.y + sin(UV.x * PI)) * 0.014;
}

void fragment() {
	float fold = 0.92 + 0.08 * sin(local.z * 39.0 + local.x * 2.0);
	float stain = texture(wear, vec2(local.z, local.x - local.y) * 0.6).r;
	ALBEDO = COLOR.rgb * fold * (0.48 + 1.65 * stain) * (1.0 - 0.42 * UV.y);
	ROUGHNESS = 0.97;
	BACKLIGHT = COLOR.rgb * 0.48;
}

shader_type spatial;
render_mode specular_disabled;

uniform vec4 shade : source_color = vec4(0.44, 0.35, 0.27, 1.0);
uniform vec4 bark : source_color = vec4(0.53, 0.43, 0.33, 1.0);
uniform vec4 ridge : source_color = vec4(0.61, 0.51, 0.40, 1.0);
uniform sampler2D bark_color : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap;
varying vec3 wood;
varying float branch_height;

void vertex() {
	wood = VERTEX;
	branch_height = length(MODEL_MATRIX[1].xyz);
	float grain = sin(atan(VERTEX.z, VERTEX.x) * 5.0 + VERTEX.y * 1.7);
	VERTEX.xz *= 1.0 + grain * 0.043;
}

void fragment() {
	float angle = atan(wood.z, wood.x);
	float warp = 1.1 * sin(wood.y * 3.1 + angle * 3.0) + 0.56 * sin(wood.y * 7.0 - angle * 5.0);
	float grain = sin(angle * 11.0 + warp) + 0.62 * cos(angle * 19.0 - warp * 1.7);
	float knots = sin(wood.y * (3.0 + branch_height) + angle * 7.0);
	vec3 color = mix(shade.rgb, bark.rgb, smoothstep(-1.6, 0.2, grain + knots * 0.29));
	ALBEDO = mix(color, ridge.rgb, smoothstep(0.61, 1.65, grain) * 0.50);
	vec2 uv = UV * vec2(1.7,branch_height*.56);
	ALBEDO = mix(ALBEDO,texture(bark_color,uv).rgb*.78,.78);
	NORMAL_MAP = texture(bark_normal,uv).rgb;
	NORMAL_MAP_DEPTH = .73;
	ROUGHNESS = .92;
}

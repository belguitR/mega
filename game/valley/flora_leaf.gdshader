shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform vec4 understory : source_color = vec4(0.26, 0.37, 0.23, 1.0);
uniform vec4 moss_green : source_color = vec4(0.39, 0.54, 0.27, 1.0);
uniform vec4 olive_green : source_color = vec4(0.53, 0.61, 0.30, 1.0);
uniform vec4 sunlight : source_color = vec4(0.60, 0.68, 0.38, 1.0);
uniform sampler2D sprig : source_color, filter_linear_mipmap;
varying vec3 canopy_normal;
varying vec3 palette;
varying float height;

void vertex() {
	canopy_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	palette = INSTANCE_CUSTOM.rgb;
	height = VERTEX.y;
	vec3 root = MODEL_MATRIX[3].xyz;
	float sway = sin(dot(root.xz, vec2(0.36, 0.16)) - TIME * 1.8);
	float flutter = sin(palette.b * 6.3 + TIME * 3.2);
	VERTEX.x += sway * 0.027 + flutter * 0.009 * (0.5 + VERTEX.y);
	VERTEX.z += sway * 0.013;
}

void fragment() {
	vec4 leaves = texture(sprig,UV);
	ALPHA = leaves.a;
	ALPHA_SCISSOR_THRESHOLD = .38;
	NORMAL = normalize((VIEW_MATRIX * vec4(canopy_normal, 0.0)).xyz);
	vec3 middle = mix(moss_green.rgb, olive_green.rgb, palette.r);
	float lift = smoothstep(-0.49, 0.48, height + (palette.g - 0.5) * 0.65);
	vec3 green = mix(understory.rgb, middle, min(1.0, lift * 1.8));
	green = mix(green, sunlight.rgb, smoothstep(0.58, 1.0, lift) * 0.68);
	vec3 autumn = mix(vec3(.24,.062,.015),vec3(.73,.36,.065),lift);
	green = mix(green,autumn,smoothstep(.91,.99,palette.r));
	ALBEDO = green * (.42+.67*leaves.r) * (0.64 + COLOR.r * 0.52 + COLOR.g * 0.024);
	ROUGHNESS = 1.0;
	BACKLIGHT = green * 0.24;
	EMISSION = green * 0.07;
}

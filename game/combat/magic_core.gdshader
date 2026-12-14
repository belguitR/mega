shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec3 p = normalize(local_position);
	float latitude = asin(clamp(p.y, -1.0, 1.0));
	float longitude = atan(p.z, p.x);
	float warp = sin(latitude * 8.0 + longitude * 2.0 + TIME * 3.5);
	float filament = pow(0.5 + 0.5 * sin(latitude * 25.0 + longitude * 4.0 + warp * 1.7 - TIME * 9.0), 12.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.65);
	ALBEDO = vec3(0.023, 0.008, 0.034);
	ALBEDO += vec3(0.36, 0.05, 0.97) * filament * (0.46 + 1.4 * rim);
	ALBEDO += vec3(0.72, 0.24, 1.0) * rim * rim * 1.7;
}

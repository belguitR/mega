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
	float warp = sin(latitude * 7.0 + longitude * 3.0 + TIME * 2.4);
	warp += 0.36 * sin(longitude * 13.0 - latitude * 18.0 - TIME * 3.0);
	float threads = pow(0.5 + 0.5 * sin(latitude * 15.0 + longitude * 5.0 + warp * 1.8 - TIME * 3.6), 13.0);
	float weave = pow(0.5 + 0.5 * sin(longitude * 19.0 - latitude * 43.0 + warp * 4.0 + TIME * 4.0), 5.0);
	float grazing = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(grazing, 4.4);
	float edge = pow(grazing, 18.0);
	float knots = 0.22 + 0.78 * pow(0.5 + 0.5 * sin(latitude * 49.0 + longitude * 17.0 - TIME * 5.1), 2.0);
	ALBEDO = vec3(0.002, 0.0004, 0.008);
	ALBEDO += vec3(0.075, 0.01, 0.21) * weave * grazing;
	ALBEDO += vec3(0.28, 0.044, 0.89) * threads * knots * grazing;
	ALBEDO += vec3(0.32, 0.052, 1.0) * rim * (1.55 + 0.62 * warp);
	ALBEDO += vec3(0.64, 0.71, 1.0) * edge * 2.7;
}

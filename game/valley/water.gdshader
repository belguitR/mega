shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 deep_color : source_color = vec4(0.04, 0.39, 0.49, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.24, 0.76, 0.66, 1.0);
uniform float eclipse = 0.0;
uniform vec3 sun_direction = vec3(-0.56, 0.53, -0.64);
uniform float flow_speed : hint_range(0.0, 4.0) = 0.7;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float raw_depth = texture(scene_depth, SCREEN_UV).r;
	// Forward+ uses a reversed depth buffer and a zero-to-one clip-space depth.
	vec4 riverbed_view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_depth, 1.0);
	riverbed_view /= max(riverbed_view.w, 0.00001);
	vec3 riverbed = (INV_VIEW_MATRIX * riverbed_view).xyz;
	float water_depth = raw_depth > 0.00001 ? max(world_position.y - riverbed.y, 0.0) : 20.0;
	float depth_tint = 1.0 - exp(-water_depth * 0.93);

	vec2 p = world_position.xz;
	float flow = TIME * flow_speed;
	p += vec2(sin(p.y*1.9 + p.x*.7-flow), cos(p.x*1.18-flow))*.29;
	float swell = p.x * 0.47 + p.y * 1.04 - flow * 0.47;
	float cross_wave = p.x * 1.61 - p.y * 1.45 - flow * 1.61;
	float fine_wave = p.x * 0.53 + p.y * 4.7 - flow * 0.53;
	vec2 slope = vec2(0.47, 1.04) * cos(swell) * 0.038;
	slope += vec2(1.61, -1.45) * cos(cross_wave) * 0.021;
	slope += vec2(0.53, 4.7) * cos(fine_wave + sin(swell)) * 0.010;
	vec3 water_normal = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world_position);
	float fresnel = pow(1.0 - max(dot(eye, water_normal), 0.0), 4.2);
	float glint = pow(max(dot(water_normal, normalize(normalize(sun_direction) + eye)), 0.0), 88.0);
	float streak = sin(fine_wave + sin(swell) * 1.4) * sin(cross_wave * 0.28 + cos(swell));
	float ripple = smoothstep(0.73, 0.98, streak) * (0.32 + 0.68 * fresnel);
	vec3 color = mix(shallow_color.rgb, deep_color.rgb, depth_tint);
	color = mix(color, vec3(0.25, 0.54, 0.73), fresnel * 0.58);
	color += vec3(0.21, 0.25, 0.22) * ripple;
	color += vec3(0.88, 0.66, 0.39) * glint * (0.55 + ripple);

	// Trace a short reflected ray in camera space. Blend back to sky at screen edges.
	vec3 ray = mat3(VIEW_MATRIX) * reflect(-eye, normalize(mix(vec3(0.,1.,0.),water_normal,.24)));
	vec3 origin = (VIEW_MATRIX*vec4(world_position,1.)).xyz;
	float distance_along = .15;
	for(int step = 0; step < 16; step++){
		distance_along = distance_along*1.32 + .19;
		vec3 sample_point = origin + ray*distance_along;
		vec4 projected = PROJECTION_MATRIX*vec4(sample_point,1.);
		if(projected.w <= .0) break;
		vec2 uv = projected.xy/projected.w*.5+.5;
		vec2 edge = min(uv, 1.-uv);
		if(min(edge.x,edge.y)<.0) break;
		float depth = textureLod(scene_depth,uv,0.).x;
		vec4 hit = INV_PROJECTION_MATRIX*vec4(uv*2.-1.,depth,1.);
		float gap = hit.z/max(hit.w,.00001)-sample_point.z;
		if(gap >= 0. && gap < .45+distance_along*.34){
			float fade = smoothstep(0.,.09,min(edge.x,edge.y));
			color = mix(color,textureLod(scene_color,uv,0.).rgb,fade*(.20+.28*fresnel));
			break;
		}
	}
	float foam_width = 0.19 + sin(swell * 2.1) * 0.045 + sin(cross_wave * 2.3) * 0.025;
	float foam = 1.0 - smoothstep(foam_width * 0.42, foam_width, water_depth);
	foam *= smoothstep(-0.52, 0.55, sin(swell * 2.7 + sin(cross_wave) * 0.9));
	float wash = (1.0 - smoothstep(foam_width, foam_width * 2.25, water_depth)) * 0.19;
	ALBEDO = mix(color, vec3(0.78, 0.94, 0.92), max(foam * 0.77, wash));
	ALBEDO = mix(ALBEDO, ALBEDO.bgr * vec3(.39,.14,1.0) + vec3(.02,.0,.14),eclipse);
	ALPHA = clamp(0.53 + 0.43 * depth_tint + fresnel * 0.22 + foam * 0.32, 0.0, 1.0);
}

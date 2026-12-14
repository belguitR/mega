shader_type sky;
render_mode use_half_res_pass;

uniform float eclipse = 0.0;
uniform vec3 sun_direction = vec3(-0.56, 0.53, -0.64);
uniform vec4 horizon_color : source_color = vec4(0.66, 0.85, 0.97, 1.0);
uniform vec4 zenith_color : source_color = vec4(0.11, 0.41, 0.78, 1.0);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise_value(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), u.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), u.x), u.y);
}

float cloud_density(vec2 p) {
	mat2 turn = mat2(vec2(1.66, 1.13), vec2(-1.13, 1.66));
	float n = noise_value(p) * 0.54;
	p = turn * p + 7.3;
	n += noise_value(p) * 0.25;
	p = turn * p + 4.1;
	n += noise_value(p) * 0.13;
	p = turn * p + 2.8;
	n += noise_value(p) * 0.055;
	n += noise_value(turn * p) * 0.025;
	return n;
}

void sky() {
	vec3 sun = normalize(sun_direction);
	float height = max(EYEDIR.y, 0.0);
	if (AT_HALF_RES_PASS) {
		// An angled projection makes distant cloud banks flatten toward the horizon.
		vec2 p = EYEDIR.xz * (2.9 / (height + 0.30));
		p += vec2(4.3, -7.6) - vec2(TIME * 0.027, TIME * 0.009);
		// Integrate a shallow cloud bank from its broad base to its sunlit crown.
		float density = 0.0;
		float opacity = 0.0;
		for(int layer=0;layer<5;layer++){
			float t = float(layer)*0.25;
			vec2 sample_position = p + EYEDIR.xz * (t-.5) * .40;
			float amount = cloud_density(sample_position) + .027*noise_value(sample_position*36.) - .21*(t-.33)*(t-.33);
			density = max(density, amount);
			opacity += (1.-opacity)*smoothstep(.498,.538,amount)*.8;
		}
		float shadow = cloud_density(p + normalize(sun.xz) * 0.20);
		float thickness = smoothstep(0.47, 0.63, density);
		float lining = clamp(0.15 + (density - shadow) * 6.0, 0.0, 1.0);
		vec3 shade = mix(vec3(0.31, 0.45, 0.65), vec3(1.48, 1.35, 1.22), lining);
		COLOR = mix(vec3(1.54, 1.37, 1.16), shade, thickness);
		ALPHA = opacity * smoothstep(0.025, 0.18, height) * 0.95;
	} else {
		float sun_angle = max(dot(EYEDIR, sun), 0.0);
		vec3 air = mix(horizon_color.rgb, zenith_color.rgb, smoothstep(0.0, 0.57, height));
		air += vec3(0.19, 0.135, 0.06) * pow(sun_angle, 10.0);
		air += vec3(0.32, 0.23, 0.12) * pow(sun_angle, 95.0);
		air += vec3(3.0, 2.62, 1.95) * smoothstep(0.9994, 0.99978, sun_angle);
		COLOR = mix(air, HALF_RES_COLOR.rgb, HALF_RES_COLOR.a);
		if (eclipse > 0.0) {
			vec3 dusk = mix(vec3(.64,.105,.52),vec3(.025,.003,.105),smoothstep(.0,.32,height));
			float cloud = HALF_RES_COLOR.a;
			vec3 thunder = mix(dusk, vec3(.064,.013,.16)*HALF_RES_COLOR.rgb, cloud);
			thunder += vec3(.95,.26,1.3)*cloud*(1.-cloud)*2.1;
			vec2 dome = EYEDIR.xz / (height + .22);
			float bands = noise_value(dome*vec2(2.,11.) + vec2(TIME*.7,0.));
			thunder += vec3(.34,.085,.59)*smoothstep(.58,.86,bands)*height;
			COLOR = mix(COLOR,thunder,eclipse);
		}
	}
}

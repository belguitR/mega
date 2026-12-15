shader_type sky;
uniform sampler2D panorama : filter_linear, repeat_enable;
uniform float eclipse = 0.0;
uniform vec3 sun_direction;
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


void sky() {
    vec3 sun = normalize(sun_direction);
    float h = max(0.,EYEDIR.y);
    // The solar disc in Qwantani is at pixel (1228,402) of 2048x1024.
    float turn = atan(EYEDIR.x,EYEDIR.z) - atan(sun.x,sun.z);
    float altitude = asin(h);
    altitude += (.3375-asin(sun.y))*sin(2.*altitude)/sin(2.*asin(sun.y));
    vec2 uv = vec2(.59961+turn/TAU, .5-min(altitude/PI,.499));
    vec3 light = min(texture(panorama,uv).rgb,vec3(6.));
    float glow = max(dot(EYEDIR,sun),0.);
    vec3 daylight = light*vec3(.7,.67,.63)/(1.+light*.32) + vec3(1.7,.76,.19)*pow(glow,42.) + vec3(4.,3.,1.)*smoothstep(.998,.99996,glow);
    COLOR = mix(vec3(.74,.67,.58),daylight,smoothstep(.0,.11,h));
    if(eclipse>0.){
        vec2 dome = EYEDIR.xz / (h + .22);
        float bands = noise_value(dome*vec2(2.,11.) + vec2(TIME*.7,0.));
        vec3 storm = mix(vec3(.64,.105,.52),vec3(.025,.003,.105),smoothstep(.0,.32,h));
        storm += vec3(.34,.085,.59)*smoothstep(.58,.86,bands)*h;
        COLOR = mix(COLOR, storm + light*vec3(.13,.027,.29), eclipse);
    }
}

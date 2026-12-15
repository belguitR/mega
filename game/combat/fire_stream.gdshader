shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float reach = 1.0;
uniform float strength = 1.0;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 cell = floor(p);
    vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
    return mix(mix(hash(cell), hash(cell + vec2(1, 0)), t.x),
        mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1, 1)), t.x), t.y);
}

void vertex() {
    float distance_along = VERTEX.z * reach;
    float envelope = (0.32 + 0.68 * smoothstep(0.0, 1.4, distance_along)) * (1.0 - 0.20 * UV.y);
    VERTEX.xy *= envelope * mix(0.28, 1.0, strength);
    VERTEX.xy += vec2(sin(distance_along * 2.8 - TIME * 14.0),
        cos(distance_along * 3.1 - TIME * 12.3)) * 0.085 * envelope * strength;
    VERTEX.z = distance_along;
}

void fragment() {
    float forward_flow = UV.y * reach * 2.0 - TIME * 16.0;
    float width = abs(UV.x * 2.0 - 1.0);
    float turbulence = noise(vec2(UV.x * 7.0 + COLOR.r * 8.0, forward_flow));
    turbulence = mix(turbulence, noise(vec2(UV.x * 14.0 - TIME * 2.0, forward_flow * 1.8)), 0.4);
    float tongues = (1.0 - smoothstep(0.02, 0.44 + turbulence * 0.5, width)) * pow(turbulence, 1.25);
    float core = exp(-width * width * 19.0) * (0.72 + turbulence * 0.28);
    float halo = pow(max(1.0 - width, 0.0), 2.0) * 0.13;
    ALBEDO = vec3(1.4, 0.045, 0.004) +
        vec3(2.4, 0.54, 0.012) * tongues +
        vec3(2.2, 1.35, 0.46) * core;
    ALPHA = min(1.0, (core + tongues * 1.8 + halo) * (0.66 + strength * 0.42)) *
        smoothstep(0.0, 0.09, UV.y * reach) * smoothstep(0.0, 0.12, (1.0 - UV.y) * reach);
}

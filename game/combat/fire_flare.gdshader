shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform float strength = 1.0;
uniform bool spiral = false;
uniform float reach = 1.0;
uniform float radius = 1.0;
uniform sampler3D turbulence : repeat_enable, filter_linear;

vec3 helix(float z) {
    float a = 3.8 * log(1.0 + z) + z * 1.26 - TIME * 6.4;
    float growth = 0.06 + 0.58 * smoothstep(0.0, 9.0, z);
    float wave = 0.83 + 0.055 * sin(z * 6.3 - TIME * 18.0);
    return vec3(vec2(cos(a), sin(a)) * wave * growth * radius, z);
}

void vertex() {
    if (spiral) {
        float z = UV.x * reach;
        vec3 p = helix(z);
        vec3 tangent = helix(z + 0.01) - p;
        vec3 side = normalize(cross(tangent, inverse(MODELVIEW_MATRIX)[3].xyz - p));
        VERTEX = p + side * (UV.y - 0.5) * radius * (0.06 + 0.21 * smoothstep(0.0, 7.0, z));
    } else {
        VERTEX.xy *= mix(0.32, 1.0, sqrt(strength));
        MODELVIEW_MATRIX = mat4(vec4(1, 0, 0, 0), vec4(0, 1, 0, 0), vec4(0, 0, 1, 0), MODELVIEW_MATRIX[3]);
    }
}

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float r = length(p);
    if (spiral) {
        float z = UV.x * reach;
        vec3 uvw = vec3(z * 0.34 - TIME * 2.1, p.y * 0.14, TIME * 0.32);
        float n = texture(turbulence, uvw).r;
        float fine = texture(turbulence, uvw * 3.7).r;
        float d = abs(p.y + (n - 0.5) * 0.71);
        float filament = exp(-d * d * 87.0);
        float flame = max(0.0, 1.0 - d * 1.38 + (fine - 0.5) * 0.65);
        ALBEDO = vec3(2.4, 0.16, 0.006) * flame * flame + vec3(2.4, 1.14, 0.18) * filament;
        ALPHA = smoothstep(0.24, 0.63, n + 0.06) * (1.0 - smoothstep(0.65, 1.0, UV.x));
    } else {
        float hot = exp(-r * r * 55.0);
        float glow = exp(-r * r * 7.6);
        float ray = exp(-abs(p.y) * 82.0) * exp(-abs(p.x) * 3.0);
        ALBEDO = vec3(0.69, 0.089, 0.003) * glow + vec3(1.63, 0.64, 0.042) * (hot + ray);
        ALPHA = (1.0 - smoothstep(0.48, 1.0, r)) * strength;
    }
}

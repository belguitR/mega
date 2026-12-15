shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler3D turbulence : repeat_enable, filter_linear;
uniform float reach = 1.0;
uniform float radius = 1.0;
uniform float strength = 1.0;
uniform bool hits_surface = true;

varying vec3 local_position;
varying flat vec3 local_eye;

void vertex() {
    VERTEX.xy *= radius * 2.0;
    VERTEX.z = (VERTEX.z + 0.5) * reach;
    local_position = VERTEX;
    local_eye = inverse(MODELVIEW_MATRIX)[3].xyz;
}

void fragment() {
    vec3 ray = normalize(local_position - local_eye);
    vec2 offset = local_eye.xy;
    float a = max(dot(ray.xy, ray.xy), 0.000001);
    float b = dot(offset, ray.xy);
    float c = dot(offset, offset) - radius * radius;
    float discriminant = b * b - a * c;
    if (discriminant <= 0.0) {
        discard;
    }
    float root = sqrt(discriminant);
    float near_t = max(0.0, (-b - root) / a);
    float far_t = min(length(local_position - local_eye), (-b + root) / a);
    if (abs(ray.z) > 0.0001) {
        near_t = max(near_t, min(-local_eye.z / ray.z, (reach - local_eye.z) / ray.z));
    }

    // Clip the flame against opaque scenery even though the proxy draws its back faces.
    float depth = texture(scene_depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
#else
    vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#endif
    vec4 view_position = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
    far_t = min(far_t, length(view_position.xyz / view_position.w));
    if (far_t <= near_t) {
        discard;
    }

    vec3 light = vec3(0.0);
    float transmission = 1.0;
    // Give the nearer part of the column more samples when looking down its length.
    const int steps = 32;
    float previous_t = near_t;
    float jitter = 0.3 + 0.4 * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
    for (int i = 1; i <= steps; i++) {
        float fraction = float(i) / float(steps);
        float next_t = mix(near_t, far_t, fraction * (0.44 + 0.56 * fraction));
        vec3 p = local_eye + ray * mix(previous_t, next_t, jitter);
        float axial = max(p.z, 0.0);
        float growth = 0.105 + 0.60 * min(1.0, axial / 7.0);
        float tip = hits_surface ? 1.0 : 1.0 - smoothstep(reach * 0.72, reach, axial);
        float flow = axial - TIME * mix(13.0, 23.0, strength);
        vec2 bend = vec2(sin(flow * 1.13), cos(flow * 0.89 + 1.3));
        bend += 0.48 * vec2(sin(flow * 2.77), cos(flow * 2.31));
        vec2 cross_section = p.xy / radius - bend * growth * 0.105;
        float distance_from_core = length(cross_section) / max(growth * (0.68 + tip * 0.32), 0.03);
        vec3 wisps = vec3(cross_section * 0.66, flow * 0.058);
        float billows = texture(turbulence, wisps).r;
        float folds = texture(turbulence, wisps * vec3(2.16, 2.16, 1.54) + vec3(0.16, 0.42, 0.31)).r;
        float combustion = billows * 0.62 + folds * 0.38;
        float body = 1.0 - smoothstep(0.08, 0.44 + billows * 0.66, distance_from_core);
        float pockets = smoothstep(0.32, 0.69, combustion);
        float rim = (1.0 - smoothstep(0.48, 1.03, distance_from_core)) * smoothstep(0.38, 0.74, billows);
        float core = exp(-distance_from_core * distance_from_core * 17.0);
        float density = (core * 2.4 + body * (0.045 + pockets * 1.8) + rim * 0.13) * tip;
        density *= smoothstep(0.0, min(0.09, reach * 0.24), axial);
        density *= smoothstep(0.0, min(0.21, reach * 0.24), reach - axial);
        float opacity = 1.0 - exp(-density * (next_t - previous_t) * (1.4 + 0.38 / radius));

        float heat = combustion + body * 0.13 + core * 0.40;
        vec3 cooled = vec3(0.49, 0.020, 0.002);
        vec3 orange = vec3(1.75, 0.15, 0.011);
        vec3 gold = vec3(3.60, 1.29, 0.098);
        vec3 flame = mix(cooled, orange, smoothstep(0.39, 0.66, heat));
        flame = mix(flame, gold, smoothstep(0.65, 0.89, heat));
        light += flame * opacity * transmission;
        transmission *= 1.0 - opacity;
        previous_t = next_t;
        if (transmission < 0.025) {
            break;
        }
    }
    ALPHA = 1.0 - transmission;
    ALBEDO = light / max(ALPHA, 0.001);
}

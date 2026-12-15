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
        float growth = 0.06 + 0.58 * smoothstep(0.0, 9.0, axial);
        float tip = hits_surface ? 1.0 : 1.0 - smoothstep(reach * 0.72, reach, axial);
        float splash = hits_surface ? smoothstep(0.0, 1.0, 1.0 - (reach - axial) / radius) : 0.0;
        float flow = axial - TIME * mix(6.0, 12.0, strength);
        vec2 section = p.xy / radius;
        // Accelerate and twist a pair of fluted sheets around a thin cutting jet.
        float angle = 3.8 * log(1.0 + axial) + axial * 1.26 - TIME * 6.4;
        vec2 spin = vec2(cos(angle), sin(angle));
        vec2 q = vec2(dot(section, spin), dot(section, vec2(-spin.y, spin.x)));
        q /= growth + splash * 0.23;
        float r = length(q);
        if (r > 1.35) {
            previous_t = next_t;
            continue;
        }
        vec3 uvw = vec3(q * 0.24, flow * 0.046);
        float billow = texture(turbulence, uvw).r - 0.5;
        float fold = texture(turbulence, uvw * vec3(3.42, 3.42, 2.4) + billow * 0.19).r - 0.5;
        float eddy = texture(turbulence, uvw * 7.3 + fold * 0.14).r - 0.5;
        float noise = billow + fold * 0.56 + eddy * 0.25;
        float layers = abs(q.y + billow * 0.72 + fold * 0.29);
        float shell = abs(r - 0.78 - noise * 0.42);
        float jet = 1.0 - smoothstep(0.012, 0.175, length(q + billow * 0.16));
        float tongues = 0.24 - layers - r * 0.22 + noise * 0.74;
        float curl = 0.14 - shell - layers * 0.37 + noise * 0.34;
        float front = max(max(tongues, curl), splash * 0.82 - r + noise * 0.91);
        float fuel = smoothstep(-0.09, 0.10, front) * (1.0 - smoothstep(0.96, 1.27, r));
        float density = (jet * 10.0 + fuel * 3.6) * tip;
        density *= smoothstep(0.0, min(0.07, reach * 0.24), axial);
        density *= smoothstep(0.0, min(0.11, reach * 0.24), reach - axial);
        float opacity = 1.0 - exp(-density * (next_t - previous_t) / (radius * growth + 0.13));
        float heat = jet * 1.25 + 0.12 + front * 1.6 + eddy * 0.46;
        vec3 flame = mix(vec3(0.62, 0.009, 0.001), vec3(2.6, 0.12, 0.004), smoothstep(0.08, 0.39, heat));
        flame = mix(flame, vec3(4.0, 1.02, 0.038), smoothstep(0.39, 0.82, heat));
        flame += vec3(0.6, 1.4, 0.62) * smoothstep(0.88, 1.25, heat);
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

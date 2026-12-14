shader_type spatial;

uniform vec4 tint : source_color;
varying vec3 world;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
    vec2 grid = vec2((world.x+world.z)*1.65, world.y*2.35);
    grid.x += floor(grid.y)*.5;
    vec2 cell = fract(grid);
    float course = cell.y + .14 * sin(3.14159 * cell.x);
    float seam = smoothstep(.91,1.08,course);
    float stone = fract(52.982 * fract(dot(floor(grid),vec2(.0671,.00584))));
    float detail = 1.-smoothstep(.15,.55,fwidth(grid.y));
    ALBEDO = tint.rgb * (1. + detail*(stone*.19-seam*.38-.04));
    ROUGHNESS = .65;
    METALLIC = .11;
}

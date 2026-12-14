shader_type spatial;
varying vec3 world;
varying vec3 orientation;
uniform vec4 tint : source_color;
void vertex(){
    world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    orientation = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
    vec2 p = abs(orientation.x) > abs(orientation.z) ? world.zy : world.xy;
    vec2 block = p * vec2(.68,1.56);
    block.x += floor(block.y)*.5;
    float grain = fract(52.982 * fract(dot(floor(block),vec2(.0671,.00584))));
    vec2 seam = abs(fract(block)-.5);
    float edge = smoothstep(.44,.49,max(seam.x,seam.y));
    float face = 1.-smoothstep(.3,.7,abs(orientation.y));
    float patina = sin(world.y*3.+world.x*.67)*cos(world.z+world.y)*.025;
    vec3 stone = tint.rgb * (.91 + patina + (grain*.14-edge*.14)*face);
    float splash = (1.-smoothstep(.15,1.35,world.y))*.65;
    ALBEDO = mix(stone,stone*vec3(.31,.53,.42),splash);
    ROUGHNESS = .92;
}

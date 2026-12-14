shader_type spatial;
// Implied reflected sky and lozenge leading, independent of the window's orientation.
varying vec2 pane;
void vertex() {
    pane = VERTEX.xy;
}
void fragment() {
    float reflection = smoothstep(.29,.83,pane.y+.24*pane.x);
    vec3 glass = mix(vec3(.012,.030,.055),vec3(.11,.29,.43),reflection);
    vec2 grid = vec2(pane.x+pane.y*1.6,pane.x-pane.y*1.6)*3.;
    vec2 lines = abs(fract(grid)-.5);
    float leading = smoothstep(.425,.49,max(lines.x,lines.y))*(1.-smoothstep(.1,.45,fwidth(grid.x)));
    ALBEDO = glass*(1.-leading*.65);
    EMISSION = glass*.46;
    ROUGHNESS = .35;
}

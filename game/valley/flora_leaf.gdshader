shader_type spatial;
render_mode specular_disabled;
varying vec3 pos;
varying float height;
void vertex(){
    vec3 root = MODEL_MATRIX[3].xyz;
    height = VERTEX.y + 0.5;
    float wave = sin(root.x*0.36+root.z*0.16-TIME*2.4);
    pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float lobes = sin(4.0*pos.x+pos.y)*sin(3.0*pos.z)+cos(pos.y*5.0+pos.x);
    VERTEX *= 1.0 + 0.089*lobes;
    VERTEX.x += wave*0.038*height;
}
void fragment(){
    vec3 p = pos * 3.;
    float mottling = sin(p.x+p.z)*cos(p.y*1.5 + sin(p.z*3.)) + sin(p.x*2.+p.y+p.z);
    float lit = smoothstep(.18,.88,height+.12*mottling);
    ALBEDO = mix(vec3(.021,.09,.04),vec3(.29,.48,.052),lit) * (.8+COLOR.g*.45);
    ROUGHNESS = 1.;
}

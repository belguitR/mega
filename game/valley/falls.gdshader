shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
float streak(float x){
    return fract(sin(floor(x)*78.233)*43758.5453);
}
void fragment(){
    float t = UV.y;
    float x = UV.x + .017*sin(t*19.-TIME*7.+COLOR.r*4.);
    float r = streak(x*62.);
    float foam = sin(x*37.+t*9.)*.14 + sin(t*37.-TIME*13.+r*2.)*.11;
    float white = clamp(.28 + r*.42 + foam + t*.26,0.,1.);
    ALBEDO = mix(vec3(.11,.43,.52),vec3(.98,1.,1.),white);
    ALPHA = smoothstep(0.,.16,min(x,1.-x))*(.48+.49*r)*smoothstep(0.,.09,t);
}

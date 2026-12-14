shader_type spatial;
varying vec3 world;
varying float grade;
void vertex(){
    world = VERTEX;
    grade = NORMAL.y;
}
float hash(vec2 p){
    vec3 a = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
    a += dot(a, a.yzx + 33.33);
    return fract((a.x + a.y) * a.z);
}
float noise2(vec2 p){
    vec2 i = floor(p);
    vec2 f = smoothstep(vec2(0.), vec2(1.),fract(p));
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
    vec2 p = world.xz;
    float n = noise2(p*.12)*.62+noise2(p*.7)*.28+noise2(p*3.)*.1;
    vec3 grass = mix(vec3(.12,.28,.036),vec3(.54,.65,.1),smoothstep(.15,.83,n));
    float sungrass = smoothstep(.43,.88,noise2(p*.038)+.12*sin(.35*p.x+.17*p.y-TIME*1.8));
    grass = mix(grass,vec3(.64,.48,.13),sungrass*.57);
    vec3 rock = mix(vec3(.14,.19,.23),vec3(.43,.43,.38),n);
    vec3 sand = mix(vec3(.41,.25,.115),vec3(.83,.64,.34),n);
    vec3 c = mix(sand,grass,smoothstep(.35,1.4,world.y+n-.4));
    float path = abs(p.x + sin(p.y*.135)*.6 + (n-.5)*1.6);
    float trail = (1.-smoothstep(2.2,3.8,path))*smoothstep(22.,27.,abs(p.y))*(1.-smoothstep(87.,105.,abs(p.y)));
    c = mix(c,sand,trail*.92);
    c = mix(rock,c,smoothstep(.65,.94,grade+n*.085)*(1.-smoothstep(19.,48.,world.y)));
    c = mix(c,vec3(.86,.95,1.),smoothstep(74.,85.,world.y+n*9.)*smoothstep(.4,.8,grade));
    ALBEDO = c;
    ROUGHNESS = .96;
}

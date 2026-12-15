shader_type spatial;
uniform sampler2D street_color : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D street_normal : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D street_rough : filter_linear_mipmap;
uniform sampler2D field_color : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D field_normal : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D field_rough : filter_linear_mipmap;
uniform sampler2D cliff_color : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_normal : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_rough : filter_linear_mipmap;
varying vec3 world;
varying float grade;
void vertex(){
    world = VERTEX;
    grade = NORMAL.y;
    TANGENT = normalize(cross(NORMAL,vec3(0.,0.,1.)));
    BINORMAL = normalize(cross(NORMAL,TANGENT));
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
    // Blend detail toward its average as the pixel footprint grows.
    float footprint = max(length(dFdx(p)), length(dFdy(p)));
    float detail = mix(noise2(p*3.), .5, smoothstep(.12,.34,footprint));
    float n = noise2(p*.12)*.62+noise2(p*.7)*.28+detail*.1;
    vec3 grass = mix(vec3(.13,.25,.062),vec3(.43,.51,.15),smoothstep(.15,.83,n));
    float sungrass = smoothstep(.43,.88,noise2(p*.038));
    grass = mix(grass,vec3(.52,.43,.16),sungrass*.53);
    // Broken bands follow height on the cliffs; planar noise alone stretches at steep angles.
    float strata = noise2(vec2(p.x+p.y,world.y*1.25+p.x*.18)*.15+n*.7);
    vec3 rock = mix(vec3(.074,.115,.182),vec3(.37,.365,.32),smoothstep(.05,.95,mix(strata,n,.59)));
    float shelf = smoothstep(.69,.85,grade) * (1.-smoothstep(27.,58.,world.y));
    rock = mix(rock,grass*.67,shelf);
    vec3 sand = mix(vec3(.36,.25,.15),vec3(.70,.56,.37),n);
    vec3 c = mix(sand,grass,smoothstep(.35,1.4,world.y+n-.4));
    float path = abs(p.x + sin(p.y*.135)*.6 + (n-.5)*1.6);
    float trail = (1.-smoothstep(2.2,3.8,path))*smoothstep(22.,27.,abs(p.y))*(1.-smoothstep(87.,105.,abs(p.y)));
    float flecks = noise2(p*vec2(4.0,6.0));
    float tracks = smoothstep(.62,.86,abs(sin(path*1.32)));
    sand *= .83 + tracks*.21 + smoothstep(.76,.88,flecks)*.37*(1.-smoothstep(.06,.18,footprint));
    c = mix(c,sand,trail*.94);
    c = mix(rock,c,smoothstep(.65,.94,grade+n*.085)*(1.-smoothstep(19.,48.,world.y)));
    c = mix(c,vec3(.86,.95,1.),smoothstep(70.,80.,world.y+strata*14.)*smoothstep(.4,.8,grade));
    // Soft cloud shadows travel over the foothills.
    float cover = noise2(p*.021 - TIME*vec2(.015,.006));
    c *= mix(vec3(.60,.69,.79),vec3(1.),smoothstep(.24,.57,cover));
    float square = smoothstep(24.,29.,p.y)*(1.-smoothstep(65.,70.,p.y))*smoothstep(-15.,-12.,p.x)*(1.-smoothstep(1.,4.,p.x));
    float paving = smoothstep(.18,.86,max(square,trail)+(detail-.5)*.49+(n-.55)*.76);
    float wall = 1.-smoothstep(.59,.87,grade);
    vec2 street = p/3.4;
    vec2 field = p/5.;
    vec2 cliff = vec2(p.x+p.y*.47,world.y)/8.;
    vec3 tiles = texture(street_color,street).rgb*vec3(.91,.88,.86);
    vec3 turf = texture(field_color,field).rgb;
    vec3 face = texture(cliff_color,cliff).rgb;
    c *= mix(vec3(1.),.66+1.95*turf,1.-smoothstep(27.,94.,length(p)));
    float wet = smoothstep(.44,.67,noise2(p*.39)+detail*.22)*paving;
    c = mix(c,tiles*(.68+.54*n-.28*wet),paving);
    c *= vec3(.86,.81,.82);
    c = mix(c,c*(.47+2.6*face),wall*.91);
    ALBEDO = c;
    NORMAL_MAP = mix(mix(texture(field_normal,field).rgb,texture(street_normal,street).rgb,paving),texture(cliff_normal,cliff).rgb,wall);
    NORMAL_MAP_DEPTH = mix(.46,.87,max(wall,paving))*(1.-smoothstep(12.,48.,length(VERTEX)));
    ROUGHNESS = .47+.52*mix(mix(texture(field_rough,field).r,texture(street_rough,street).r,paving),texture(cliff_rough,cliff).r,wall) - wet*.49;
}

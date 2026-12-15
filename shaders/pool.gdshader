shader_type spatial;
render_mode cull_disabled;
uniform sampler2D waves:repeat_enable,filter_linear_mipmap;
varying vec3 world;
void vertex(){
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    VERTEX.y+=.018*sin(world.x*3.+TIME*2.2)+.014*cos(world.z*4.-TIME*3.);
}
void fragment(){
    float n=texture(waves,world.xz*.19+vec2(.032,.01)*TIME).g;
    float p=texture(waves,world.zx*.22-vec2(.022,.015)*TIME).g;
    float foam=smoothstep(.65,.78,n*.6+p*.4);
    vec3 color=mix(vec3(.015,.38,.43),vec3(.44,.81,.72),foam);
    NORMAL=normalize(NORMAL+vec3(n-.5,p-.5,.0)*.43);
    ALBEDO=color;
    EMISSION=color*.072;
    METALLIC=.3;
    ROUGHNESS=.13;
}

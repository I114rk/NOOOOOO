shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform float wind=0.105;
varying float grade;
void vertex(){
    vec3 center=MODEL_MATRIX[3].xyz;
    float offset=sin(TIME*1.67+center.x*.42+center.z*.51)+.38*sin(TIME*3.1+center.x);
    grade=clamp(VERTEX.y+.56,.12,1.);
    VERTEX.x+=wind*grade*offset;
    VERTEX.z+=.35*wind*grade*sin(TIME*2.2+center.z);
}
void fragment(){
    ALBEDO=COLOR.rgb*(.78+.244*grade);
    ROUGHNESS=.89;
    BACKLIGHT=ALBEDO*.32;
    EMISSION=ALBEDO*.058;
}

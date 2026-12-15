shader_type spatial;
uniform vec4 ink:source_color;
uniform float metal=0.1;
uniform float rough=.36;
uniform float light=0.;
void vertex(){
    vec4 clip=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
    clip.z=mix(clip.z,clip.w,.964);
    POSITION=clip;
}
void fragment(){
    ALBEDO=ink.rgb;
    ROUGHNESS=rough;
    METALLIC=metal;
    EMISSION=ink.rgb*light;
}

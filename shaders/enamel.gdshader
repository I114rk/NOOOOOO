shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D fleck : repeat_enable, filter_linear_mipmap;
uniform bool near_layer = false;
instance uniform vec4 skin_tone : source_color = vec4(0.98, 0.66, 0.42, 1.0);
instance uniform vec4 jacket : source_color = vec4(0.12, 0.67, 0.64, 1.0);
instance uniform vec4 accent : source_color = vec4(1.,.75,.25,1.);
instance uniform vec4 hair : source_color = vec4(.25,.15,.13,1.);
instance uniform vec4 trousers : source_color = vec4(.1,.22,.35,1.);
instance uniform vec4 paint : source_color = vec4(.96,.27,.11,1.);
instance uniform float shimmer = 0.0;
varying vec3 local;
varying flat int mask;
varying float metal;

void vertex(){
    local=VERTEX;
    mask=int(floor(UV.x*.5+.005));
    metal=clamp(UV.x-float(mask)*2.,0.,1.);
    vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX,1.);
    // The view model shares the lighting, but it never enters a wall.
    if (near_layer) {
        clip.z=mix(clip.z,clip.w,.964);
    }
    POSITION=clip;
}
void fragment(){
    vec3 col=COLOR.rgb;
    float gloss=clamp(UV.y,0.12,1.);
    if(mask==1)col=skin_tone.rgb;
    if(mask==2)col=jacket.rgb;
    if(mask==3)col=accent.rgb;
    if(mask==4)col=hair.rgb;
    if(mask==5)col=trousers.rgb;
    if(mask==6)col=paint.rgb;
    if(mask==9)col=skin_tone.rgb*vec3(1.,.61,.64);
    if(mask==7){
        vec2 st=vec2(local.x*1.41+local.y*2.35,local.z)*1.84;
        vec3 n=texture(fleck,st).rgb;
        col*=.67+.55*n.b+.18*n.r;
        gloss+=.16*n.b;
    }
    if(mask==10 || near_layer){
        vec3 n=texture(fleck,local.xy*5.2+local.z*vec2(1.47,3.8)).rgb;
        gloss+=.22*(n.r-.44);
        col*=.947+n.r*.123;
    }
    if(mask==8)EMISSION=col*.48;
    if(mask==11){
        col=mix(col,vec3(.11,.29,.43),.55*clamp(local.y-.5,0.,1.));
        gloss=.13;
    }
    ALBEDO=col;
    ROUGHNESS=gloss;
    METALLIC=metal;
    float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    EMISSION+=col*(.045+.15*rim+shimmer)+(near_layer?vec3(.06,.069,.075)*rim:vec3(0.));
}

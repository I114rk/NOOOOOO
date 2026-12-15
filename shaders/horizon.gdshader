shader_type sky;
uniform sampler2D clouds : repeat_enable,filter_linear_mipmap;
uniform vec3 zenith : source_color=vec3(.11,.55,.915);
uniform vec3 horizon : source_color=vec3(.77,.94,1.);
uniform vec3 cloud_tint : source_color=vec3(1.,.98,.94);
uniform vec3 solar : source_color=vec3(1.,.91,.54);
uniform vec3 sun = vec3(.38,.72,.68);
uniform float daylight=1.;
uniform float twilight=0.;
uniform float drift=0.;

float hash(vec2 p){
    vec3 a=fract(vec3(p.xyx)*.1031);
    a+=dot(a,a.yzx+33.33);
    return fract((a.x+a.y)*a.z);
}
float density(vec2 p){
    return texture(clouds,p).r*.56 + texture(clouds,p*2.52+.13).r*.31 + texture(clouds,p*6.93-.21).r*.13;
}
void sky(){
    vec3 dir=EYEDIR;
    float height=max(dir.y,0.);
    float facing=clamp(dot(dir,sun),0.,1.);
    vec3 skycol=mix(horizon,zenith,smoothstep(.0,.97,pow(height,.61)));
    skycol+=solar*(pow(facing,14.)*.29+pow(facing,260.)*.35)*(.44+.56*daylight);
    skycol+=solar*pow(facing,5.)*twilight*.43;
    if(dir.y>0.013){
        vec2 coord=dir.xz/(dir.y+.08);
        vec2 p=coord*.088+vec2(drift,.3);
        float dens=density(p);
        float alpha=smoothstep(.535,.616,dens);
        float below=density(p*1.022+vec2(.001,.002));
        float n=smoothstep(.51,.68,dens);
        float shading=clamp(.65+n*.26+(dens-below)*3.,.14,1.);
        vec3 plume=mix(horizon*.64,cloud_tint*1.17,shading)+solar*.28*pow(facing,6.);
        vec2 box=floor(coord*92.);
        float star=smoothstep(.997,1.,hash(box))*(1.-smoothstep(.0,.24,length(fract(coord*92.)-.5)));
        skycol+=vec3(star*(1.-daylight)*.94);
        skycol=mix(skycol,plume,alpha*smoothstep(.012,.115,height));
    }
    skycol+=solar*smoothstep(.99914,.99936,facing)*(1.6+daylight*3.2);
    COLOR=max(vec3(.001),skycol);
}

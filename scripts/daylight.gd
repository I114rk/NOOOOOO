extends WorldEnvironment
var star:DirectionalLight3D
var dome:ShaderMaterial
var hour=14.
var cycle=false
var timer=0.
var tick=0.
var drift=0.
var lights=[]
var night=false
var simple=false
var last_bucket=-1
var glow_materials=[]
var lamps=[]
var follow_cam
var cached_pos=Vector3(500,500,500)

func _ready():
    environment=Environment.new()
    var e=environment
    e.background_mode=Environment.BG_SKY
    e.sky=Sky.new()
    e.sky.radiance_size=Sky.RADIANCE_SIZE_64
    e.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
    dome=ShaderMaterial.new()
    dome.shader=preload("res://shaders/horizon.gdshader")
    dome.set_shader_parameter("clouds",preload("res://textures/cloud.png"))
    e.sky.sky_material=dome
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_sky_contribution=.09
    e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
    e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    e.tonemap_exposure=1.04
    e.tonemap_white=5.1
    e.ssao_radius=1.44
    e.ssao_intensity=2.11
    e.ssao_power=1.36
    e.ssao_detail=.66
    e.ssao_light_affect=.34
    e.glow_normalized=true
    e.glow_intensity=.45
    e.glow_strength=.86
    e.glow_bloom=.044
    e.glow_hdr_threshold=1.22
    e.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
    e.ssr_max_steps=40
    e.fog_enabled=true
    e.fog_mode=Environment.FOG_MODE_DEPTH
    e.fog_depth_begin=16.
    e.fog_depth_end=318.
    e.fog_depth_curve=1.45
    e.fog_density=.73
    e.fog_sky_affect=.015
    e.fog_sun_scatter=.08
    e.adjustment_enabled=true
    e.adjustment_saturation=1.14
    e.adjustment_contrast=1.055
    star=DirectionalLight3D.new()
    star.name="Солнце"
    star.light_angular_distance=.45
    star.directional_shadow_blend_splits=true
    star.shadow_bias=.046
    star.shadow_normal_bias=.92
    star.shadow_blur=1.24
    add_child(star)
    for i in range(12):
        var light=OmniLight3D.new()
        light.omni_range=10.6
        light.omni_attenuation=1.21
        light.light_color=Color("ffcc82")
        light.light_energy=3.0
        light.visible=false
        add_child(light)
        lights.append(light)
    Prefs.changed.connect(quality)
    quality()
    set_time(hour,false)

func quality():
    var q=Prefs.cfg.quality
    environment.ssao_enabled=q>=1 and not simple
    environment.glow_enabled=q>0
    environment.ssr_enabled=q>=2 and not simple
    environment.ssil_enabled=q==3 and not simple
    environment.ssil_radius=2.
    environment.ssil_intensity=.72
    star.shadow_enabled=true
    star.directional_shadow_max_distance=[32.,55.,80.,115.][q]
    star.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL if q==0 else (DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q<3 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
    cached_pos=Vector3(500,500,500)

func set_time(h:float,advance:bool):
    hour=fposmod(h,24.)
    cycle=advance
    update_light()

func sky_value(id,c):
    dome.set_shader_parameter(id,c)

func update_light():
    var rad=(hour-6.)*TAU/24.
    var raw=sin(rad)
    var sun=smoothstep(-.19,.18,raw)
    var day=smoothstep(-.22,.47,raw)
    var gold=(1.-smoothstep(.0,.58,absf(raw)))*smoothstep(-.34,-.03,raw)
    night=raw<.06
    var elevation=.184+absf(raw)*.99
    var angle=rad-1.11 if raw>=0 else rad+PI-1.11
    star.rotation=Vector3(-elevation,angle,0.)
    var facing=star.global_basis.z
    sky_value("sun",facing)
    sky_value("daylight",day)
    sky_value("twilight",gold)
    sky_value("zenith",Color("091636").lerp(Color("2084de"),day).lerp(Color("6550a0"),gold*.38))
    sky_value("horizon",Color("325982").lerp(Color("c3e8fa"),day).lerp(Color("ff9f69"),gold*.92))
    sky_value("solar",Color("a7dcff").lerp(Color("ffeba0"),sun))
    sky_value("cloud_tint",Color("344972").lerp(Color("fffaf0"),day).lerp(Color("ffbd91"),gold*.86))
    star.light_color=Color("9cbffa").lerp(Color("ffefd0"),sun).lerp(Color("ff9d59"),gold*.95)
    star.light_energy=.34+sun*(1.12+.48*maxf(0.,raw))-.06*gold
    var e=environment
    e.background_energy_multiplier=.88+.16*day
    e.ambient_light_color=Color("758fca").lerp(Color("c4dfff"),day).lerp(Color("cfbef5"),gold*.51)
    e.ambient_light_energy=.41+.275*day
    e.fog_light_color=Color("253e74").lerp(Color("bee2ff"),day).lerp(Color("ffab84"),gold*.8)
    e.fog_light_energy=.36+.64*day
    for m in glow_materials:m.emission_energy_multiplier=lerpf(1.75,.035,sun)
    cached_pos=Vector3.ONE*500.

func relocate():
    var cam=get_viewport().get_camera_3d()
    if not cam:return
    var p=cam.global_position
    if cached_pos.distance_squared_to(p)<9.:return
    cached_pos=p
    var pts=[]
    if night:
        for pt in lamps:
            if pt!=null and pt.distance_squared_to(p)<2704.:pts.append(pt)
        pts.sort_custom(func(a,b):return a.distance_squared_to(p)<b.distance_squared_to(p))
    for j in lights.size():
        var on=j<pts.size() and j<[3,6,9,12][Prefs.cfg.quality]
        lights[j].visible=on
        if on:lights[j].position=pts[j]

func _process(dt):
    timer+=dt
    tick+=dt
    if cycle:hour=fposmod(hour+dt/45.,24.)
    if tick>.32:
        tick=0.
        relocate()
    if timer>1.3:
        if cycle:update_light()
        drift=fmod(drift+timer*.00087,1.)
        sky_value("drift",drift)
        timer=0.

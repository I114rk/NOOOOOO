extends Node3D
# Pooled materials for confetti, grit, smoke and glass.
const SWEETS=["fd4451","ffc435","1cdaca","f8eff1","6992ff","ff8397"]
var mats={}
var root_node
var dust:GPUParticles3D
var splashes
var flat:QuadMesh
var flake:BoxMesh
var soot:SphereMesh
var pool=[]
var index=0

func _ready():
    splashes=preload("res://scripts/splashes.gd").new()
    add_child(splashes)
    flat=QuadMesh.new()
    flat.size=Vector2(.065,.144)
    flake=BoxMesh.new()
    flake.size=Vector3(.059,.026,.13)
    soot=SphereMesh.new()
    soot.radius=.166
    soot.height=.32
    soot.radial_segments=7
    soot.rings=4
    for i in range(24):
        var p=GPUParticles3D.new()
        p.emitting=false
        p.one_shot=true
        p.explosiveness=.943
        p.local_coords=false
        p.visibility_aabb=AABB(Vector3(-12,-10,-12),Vector3(24,22,24))
        p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(p)
        pool.append(p)
    var m=ParticleProcessMaterial.new()
    m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
    m.emission_box_extents=Vector3(12,5,12)
    m.gravity=Vector3(.012,.024,-.1)
    m.initial_velocity_min=.024
    m.initial_velocity_max=.29
    m.scale_min=.008
    m.scale_max=.058
    dust=GPUParticles3D.new()
    dust.process_material=m
    dust.lifetime=7.
    dust.amount=127
    dust.preprocess=2.
    dust.visibility_aabb=AABB(Vector3(-17,-8,-17),Vector3(34,17,34))
    dust.draw_pass_1=soot
    dust.material_override=Art.surface("ffe7bb",.5,.0,.53)
    dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    dust.visible=Prefs.cfg.quality>0
    add_child(dust)

func _process(_dt):
    if dust:
        var c=get_viewport().get_camera_3d()
        if c:dust.global_position=c.global_position

func reset_round():
    splashes.clear()
    for burst in pool:
        burst.emitting=false
        burst.visible=false

func material(kind):
    if mats.has(kind):return mats[kind]
    var m=ParticleProcessMaterial.new()
    var c=StandardMaterial3D.new()
    c.vertex_color_use_as_albedo=true
    c.cull_mode=BaseMaterial3D.CULL_DISABLED
    c.roughness=.51
    m.spread=78.
    m.gravity=Vector3(0,-7.3,0)
    m.direction=Vector3(0,0,-1)
    m.initial_velocity_min=2.3
    m.initial_velocity_max=6.4
    m.scale_min=.52
    m.scale_max=1.38
    m.angular_velocity_min=-500
    m.angular_velocity_max=500
    m.angle_min=-180
    m.angle_max=180
    var colors=Gradient.new()
    colors.offsets=PackedFloat32Array([0.,.2,.4,.6,.8,1.])
    colors.colors=PackedColorArray(SWEETS.map(func(k):return Color(k)))
    colors.interpolation_mode=Gradient.GRADIENT_INTERPOLATE_CONSTANT
    var palette=GradientTexture1D.new()
    palette.gradient=colors
    m.color_initial_ramp=palette
    var shape=flake
    match kind:
        "pop":
            m.initial_velocity_min=7.6
            m.initial_velocity_max=16.5
            m.spread=22.
            m.damping_min=4.
            m.damping_max=8.
            m.gravity.y=-5.
        "burst":
            shape=soot
            m.color_initial_ramp=null
            m.spread=180.
            m.gravity=Vector3.UP*3.
            m.initial_velocity_min=2.
            m.initial_velocity_max=9.
            m.damping_min=4.
            m.damping_max=7.
            m.scale_min=2.4
            m.scale_max=6.2
            var gradient=Gradient.new()
            gradient.offsets=PackedFloat32Array([0.,.16,.41,.69,1.])
            gradient.colors=PackedColorArray([Color("fff9b8"),Color("ffb02b"),Color("f45f21"),Color("674944aa"),Color("53434a00")])
            var ramp=GradientTexture1D.new()
            ramp.gradient=gradient
            m.color_ramp=ramp
            c.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
            c.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        "glass":
            m.color_initial_ramp=null
            m.color=Color("c4faff")
            m.scale_max=2.1
            m.gravity.y=-17.
            c.metallic=.55
            c.roughness=.19
        "puff","steam":
            m.color_initial_ramp=null
            m.direction=Vector3.UP
            m.gravity=Vector3(0,1.7,0)
            m.initial_velocity_min=.23
            m.initial_velocity_max=.93
            m.scale_min=.25
            m.scale_max=1.4 if kind=="puff" else 4.5
            m.color=Color("fff1cd")
            var gradient=Gradient.new()
            gradient.colors=PackedColorArray([Color(1,1,1,.29),Color(1,1,1,0.)])
            var ramp=GradientTexture1D.new()
            ramp.gradient=gradient
            m.color_ramp=ramp
            c.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
            shape=soot
        "water":
            m.color_initial_ramp=null
            m.color=Color("c2fbff")
            m.direction=Vector3.UP
            m.spread=15.
            m.initial_velocity_min=5.
            m.initial_velocity_max=6.
            m.gravity.y=-12.
            m.scale_min=.35
            m.scale_max=.84
    mats[kind]=[m,c,shape]
    return mats[kind]

func spray(at,dir=Vector3.UP,kind="paper",amount=32,seconds=1.1):
    if not is_inside_tree() or DisplayServer.get_name()=="headless":return
    var c=get_viewport().get_camera_3d()
    if c and c.global_position.distance_squared_to(at)>5100:return
    var p=pool[index%pool.size()]
    p.visible=true
    index+=1
    p.emitting=false
    var a=material(kind)
    p.process_material=a[0]
    p.material_override=a[1]
    p.draw_pass_1=a[2]
    p.amount=int(maxf(3.,amount*[.5,.78,1.,1.4][Prefs.cfg.quality]))
    p.lifetime=seconds
    p.global_position=at
    p.basis=Basis(Quaternion(Vector3.FORWARD,dir.normalized())) if kind in ["pop","paper","glass"] else Basis.IDENTITY
    p.restart()
    p.emitting=true

func barrel_burst(at):
    if DisplayServer.get_name()=="headless":return
    spray(at,Vector3.UP,"burst",54,.84)
    spray(at,Vector3.UP,"paper",104,1.26)
    var light=OmniLight3D.new()
    light.position=at+Vector3.UP*.45
    light.light_color=Color("ffac4f")
    light.omni_range=13.
    light.light_energy=24.
    add_child(light)
    var tween=light.create_tween()
    tween.tween_property(light,"light_energy",0.,.33).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tween.tween_callback(light.queue_free)

func plume(at,kind):
    if DisplayServer.get_name()=="headless":return
    var a=material(kind)
    var p=GPUParticles3D.new()
    p.position=at
    p.process_material=a[0]
    p.material_override=a[1]
    p.draw_pass_1=a[2]
    p.lifetime=1.34 if kind=="water" else 4.
    p.amount=42 if kind=="water" else 16
    p.visibility_aabb=AABB(Vector3(-5,-1,-5),Vector3(10,21,10))
    p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    p.visibility_range_end=120.
    add_child(p)
    p.emitting=true

extends Node3D
# A toy confetti pump. All first-person animation is local to the camera.
const Curves=preload("res://animations/pop_curves.gd")
var variant_id=-1
var profile=Prefs.POPPERS[0]
var ammo=6
var busy=0.
var fill=false
var requested=false
var inspect=false
var remaining=0.
var aim=0.
var kick=0.
var slide_travel=0.
var tilt=0.
var examine=0.
var other_side=0.
var insert=0.
var load_weight=0.
var phase=0.
var sway=Vector2.ZERO
var step_weight=0.
var body:Node3D
var carriage:Node3D
var left:Node3D
var hand_a:MeshInstance3D
var hand_b:MeshInstance3D
var needle:Node3D
var spare:MeshInstance3D
var pulse:OmniLight3D
var glow:MeshInstance3D
var spout:Marker3D
var barrel:Node3D
var cases=[]
var cycle_step=0
var flash=0.
var hold=0.
var load_tick=false
var fire_num=0
var anim:AnimationPlayer

func _ready():
    anim=$AnimationPlayer
    Curves.build(anim)
    body=Node3D.new()
    body.name="Хлопушка"
    add_child(body)
    Art.model("popper",body,Vector3.ZERO,"",true)
    Art.model("grip",body,Vector3.ZERO,"",true)
    barrel=Node3D.new()
    body.add_child(barrel)
    Art.model("bell",barrel,Vector3.ZERO,"",true)
    carriage=Node3D.new()
    body.add_child(carriage)
    Art.model("slide",carriage,Vector3.ZERO,"",true)
    left=Node3D.new()
    carriage.add_child(left)
    Art.model("mitt",left,Vector3.ZERO,"",true)
    hand_a=Art.model("sleeve",left,Vector3(-.052,-.15,-.35),"",true)
    hand_b=Art.model("sleeve",body,Vector3(.069,-.138,.009),"",true)
    spare=Art.model("pop",left,Vector3(-.058,-.085,-.387),"",true)
    spare.rotation.x=-1.52
    spare.visible=false
    needle=Node3D.new()
    body.add_child(needle)
    needle.position=Vector3(0,.024,.096)
    Art.box(needle,Vector3(.006,.036,.003),Vector3(0,.016,.001),Art.surface("fa352e",.22,.25,.27),true)
    Art.box(body,Vector3(.048,.026,.153),Vector3(-.075,.064,-.07),Art.surface("1b4051",.29,.43),true)
    for i in 3:
        var c=Art.model("pop",body,Vector3(-.089,.052,-.022-.048*i),"",true)
        c.rotation.x=-.19
        c.rotation.z=.27
        cases.append(c)
        Art.box(body,Vector3(.028,.021,.044),Vector3(-.083,.062,-.023-.048*i),Art.surface("1d3244",.41,.68),true)
    spout=Marker3D.new()
    spout.position=Vector3(0,.019,-.86)
    barrel.add_child(spout)
    pulse=OmniLight3D.new()
    pulse.omni_range=4.2
    pulse.light_energy=0.
    pulse.light_color=Color("ffbb60")
    spout.add_child(pulse)
    glow=Art.solid(spout,Art.round_mesh(.166,.28),Vector3(0,0,-.071),Art.surface("fff29e",.3,.04,5.),true)
    glow.visible=false
    reset()

func reset(selected=Prefs.cfg.popper):
    if variant_id!=selected:
        variant_id=selected
        profile=Prefs.POPPERS[variant_id]
        Art.pop_style(body,variant_id,true)
    ammo=profile.size
    stop_anim()
    requested=false
    fill=false
    remaining=0.
    busy=0.
    aim=0.
    load_weight=0.
    flash=0.
    hold=0.
    sway=Vector2.ZERO
    pose(.01,0.,0.,false,0.)

func stop_anim():
    anim.stop()
    inspect=false
    examine=0.
    other_side=0.
    kick=0.
    tilt=0.
    slide_travel=0.
    insert=0.
    spare.visible=false

func peek():
    if busy>0. or fill:return
    if inspect:
        stop_anim()
        return
    inspect=true
    anim.play("Peek")
    Sound.ui("latch",-14.,1.24)

func reload():
    if ammo<profile.size and not fill:requested=true
    elif ammo==profile.size and busy<=0.:Sound.ui("latch",-14.,1.2)

func start_fill():
    stop_anim()
    fill=true
    requested=false
    remaining=.45
    load_tick=false
    anim.play("Fill")

func fire() -> bool:
    if busy>0.:return false
    if ammo<=0:
        if not fill:
            Sound.ui("empty",-6.)
            requested=true
        return false
    stop_anim()
    requested=false
    fill=false
    load_weight=0.
    ammo-=1
    busy=profile.interval
    cycle_step=0
    flash=.086
    anim.play("Pop")
    fire_num+=1
    Sound.at("blast",spout.global_position,[-.4,-3.,-6.][variant_id],profile.pitch*randf_range(.96,1.04))
    return true

func physics(dt):
    busy=maxf(0.,busy-dt)
    if requested and busy<=0. and not fill:start_fill()
    var anim_dt=dt*(1.+.19*Prefs.cfg.perks[3]) if fill else dt
    if fill:anim_dt/=[1.,2.,3.][variant_id]
    anim.advance(anim_dt*(.72/profile.interval if busy>0. and not fill else 1.))
    if inspect and not anim.is_playing():stop_anim()
    if fill:
        remaining-=anim_dt
        if remaining<.235 and not load_tick:
            load_tick=true
            ammo=mini(ammo+1,profile.size) if variant_id==0 else profile.size
            Sound.at("insert",global_position,-7.,.92+ammo*.204/profile.size)
        if remaining<=0.:
            if ammo>=profile.size:
                fill=false
                stop_anim()
                Sound.at("latch",global_position,-9.,1.11)
            else:start_fill()
    if busy>0. and variant_id==0:
        if cycle_step==0 and busy<.53:
            cycle_step=1
            Sound.at("slide0",global_position,-6.)
        if cycle_step==1 and busy<.398:
            cycle_step=2
            ejection()
        if cycle_step==2 and busy<.29:
            cycle_step=3
            Sound.at("slide1",global_position,-6.)
    if busy<=0. and ammo==0 and not fill:requested=true
    flash=maxf(0.,flash-dt)
    pulse.light_energy=flash*66.
    glow.visible=flash>.019
    glow.scale=Vector3.ONE*(.67+flash*6.)

func ejection():
    if not is_inside_tree() or not get_tree().current_scene:return
    var shell=RigidBody3D.new()
    shell.mass=.058
    shell.collision_mask=1
    shell.collision_layer=128
    var mat=PhysicsMaterial.new()
    mat.bounce=.52
    shell.physics_material_override=mat
    Art.model("pop",shell,Vector3(0,-.036,0))
    Art.box_col(shell,Vector3(.044,.075,.044))
    get_tree().current_scene.add_child(shell)
    shell.global_transform=body.global_transform*Transform3D(Basis.IDENTITY,Vector3(.09,.07,-.19))
    shell.linear_velocity=global_basis*Vector3(2.4,2.38,-1.7)
    shell.angular_velocity=Vector3(18,9,19)
    get_tree().create_timer(3.1,false).timeout.connect(shell.queue_free)

func sleeve(n,dir):
    var segment=n.position-n.get_parent().to_local(to_global(dir))
    n.basis=Basis(Quaternion(Vector3.UP,segment.normalized())).scaled_local(Vector3(.91,maxf(.93,segment.length()/.52),.91))

# Both views sample the same manual animation clock.
func seat_pose() -> Vector4:
    return Vector4(load_weight,insert,examine,other_side*examine)

func pose(dt,speed,cycle,ads,land):
    phase+=dt
    step_weight=lerpf(step_weight,clampf(speed*.153,0.,1.25),1.-exp(-dt*12.))
    var want=ads and not fill and not inspect and hold<.04
    aim=lerpf(aim,1. if want else 0.,1.-exp(-dt*17.))
    load_weight=lerpf(load_weight,float(fill),1.-exp(-dt*12.))
    sway=sway.lerp(Vector2.ZERO,1.-exp(-dt*10.))
    var walk=step_weight*(1.-.84*aim)
    var breath=sin(phase*1.72)
    var t=load_weight
    var side=other_side
    var bob=Prefs.cfg.bob*.01
    var offset=Vector3(sin(cycle)*.029*walk+sway.x,absf(sin(cycle))*.026*walk+.004*breath+sway.y+land*.62,cos(cycle*2)*.012*walk)*bob
    var origin=Vector3(.221,-.231,-.403).lerp(Vector3(0.,-.165,-.401),aim)
    var turn=Vector3(.042,.129,-.042).lerp(Vector3(.001,0,0),aim)
    origin+=offset+Vector3(-tilt*.028,-.028*tilt+.031*kick,.091*kick)
    turn+=Vector3(kick*.224-.081*tilt,tilt*.051,kick*.071+tilt*.23)
    turn.z+=sin(cycle)*.039*walk*bob+sway.x*1.3
    turn.x+=land*.71-.033*maxf(0.,walk-.85)
    origin+=Vector3(.017,.048,-.076)*t
    turn+=Vector3(.16,.27,-.82)*t
    origin+=Vector3(.085-.28*side,.091,-.206)*examine
    turn+=Vector3(.17,1.06-2.27*side,-.51+1.01*side)*examine
    origin+=Vector3(.22,-.45,.05)*hold
    turn.x-=hold*.67
    body.position=origin
    body.rotation=turn
    barrel.position.z=kick*.038
    carriage.position.z=slide_travel*.108
    left.position=Vector3(-.114,-.146,.21)*t+Vector3(.021,.126,.112)*insert
    left.rotation=Vector3(.019,.14,-.27)*t
    sleeve(hand_a,Vector3(-.42,-.75,-.126))
    sleeve(hand_b,Vector3(.47,-.75,-.09))
    needle.rotation.z=lerp_angle(needle.rotation.z,1.924-3.85*ammo/float(profile.size)-.53*kick,1.-exp(-dt*18.))
    for i in cases.size():cases[i].visible=variant_id==0 and i<ceili(ammo*.5)
    spare.visible=fill and not load_tick

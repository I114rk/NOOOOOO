extends CharacterBody3D

@onready var cam:Camera3D=$Camera
@onready var gun=$Camera/Shotgun
@onready var shape:CollisionShape3D=$Shape
var game
var live=false
var disabled=false
var pitch=0.
var stamina=100.
var out_of_breath=false
var crouch=0.
var speed=0.
var coyote=0.
var queue_jump=0.
var kick=0.
var bob=0.
var camera_height=1.67
var bank=0.
var impact=0.
var fall=0.
var step_count=0
var boost=0.
var throw_cd=0.
var press_cd=0.
var rescue=0.
var last_safe=Vector3.ZERO
var motion=Vector2.ZERO
var saved_velocity=Vector3.ZERO
var flying=0.
var jumping=false
var sprinting=false
var dispersion=0.
var cooldown=0.
var at_wheel=false
var bare=false
var hands
var swap_block=0.

func _ready():
    hands=preload("res://scripts/hands.gd").new()
    cam.add_child(hands)
    hands.visible=false
    set_active(false)

func fists(on):
    if bare==on:return
    bare=on
    gun.stop_anim()
    gun.fill=false
    gun.requested=false
    gun.visible=not on
    if on:hands.draw_hands()
    else:
        hands.visible=false
        gun.hold=.88
    Sound.ui("latch",-14.,1.4 if on else .97)
    swap_block=.206

func set_active(on):
    live=on
    visible=on
    collision_layer=8 if on else 0
    collision_mask=67 if on else 0
    if on:cam.make_current()

func spawn(at,heading):
    set_active(true)
    global_position=at
    last_safe=at
    rotation=Vector3(0,heading,0)
    pitch=0.
    cam.rotation=Vector3.ZERO
    cam.position=Vector3(0,1.67,0)
    cam.fov=Prefs.cfg.fov
    shape.shape.height=1.86
    shape.position.y=.93
    stamina=100.
    out_of_breath=false
    speed=0.
    crouch=0.
    velocity=Vector3.ZERO
    camera_height=1.67
    disabled=false
    fists(false)
    impact=0.
    kick=0.
    boost=0.
    flying=0.
    jumping=false
    sprinting=false
    dispersion=0.
    at_wheel=false
    press_cd=.29
    gun.reset(Prefs.equipped(game.link.protocol))

func rotate_view(relative:Vector2):
    if not live or disabled:return
    var sens=(.00028+float(Prefs.cfg.sens)*.000044)*(1.-.33*gun.aim)
    rotation.y=wrapf(rotation.y-relative.x*sens,-PI,PI)
    pitch=clampf(pitch+relative.y*sens*(1. if Prefs.cfg.invert else -1.),-1.482,1.478)
    gun.sway=(gun.sway+Vector2(-relative.x,relative.y)*.000155).limit_length(.042)
    cam.rotation.x=pitch+kick

func _input(event):
    if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        rotate_view(event.screen_relative)

func ray(d=3.45,mask=71):
    var origin=cam.global_position
    var params=PhysicsRayQueryParameters3D.create(origin,origin-cam.global_basis.z*d,mask,[get_rid()])
    params.collide_with_areas=(mask&32)>0
    return get_world_3d().direct_space_state.intersect_ray(params)

func overhead():
    var p=global_position+Vector3.UP*1.03
    var q=PhysicsRayQueryParameters3D.create(p,p+Vector3.UP*.9,67,[get_rid()])
    return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func force_jump(strength):
    velocity.y=strength
    jumping=true
    coyote=0.
    flying=.32
    Sound.at("boing",cam.global_position,-3.,.81)

func _physics_process(dt):
    if not live or not game or at_wheel:return
    var can=not disabled
    var ads=can and Input.is_action_pressed("aim")
    motion=Input.get_vector("west","east","north","south") if can else Vector2.ZERO
    var crouching=(can and Input.is_action_pressed("duck")) or (crouch>.1 and overhead())
    crouch=move_toward(crouch,1. if crouching else 0.,dt*6.66)
    shape.shape.height=1.86-crouch*.68
    shape.position.y=shape.shape.height*.5
    var planar=global_basis*Vector3(motion.x,0,motion.y)
    var running=can and motion.length()>.3 and Input.is_action_pressed("sprint") and not out_of_breath and not ads and crouch<.15
    sprinting=running
    var top_speed=(9.85*(1.+Prefs.cfg.perks[0]*.105) if running else (3.42 if ads else 5.86))*(1.-crouch*.56)*(1.26 if boost>0. else 1.)
    boost=maxf(0.,boost-dt)
    flying=maxf(0.,flying-dt)
    if running:
        stamina=maxf(0.,stamina-14.9*dt/(1.+Prefs.cfg.perks[1]*.26))
        if stamina<=.01:out_of_breath=true
    else:
        stamina=minf(100.,stamina+21.4*dt)
        if stamina>24.:out_of_breath=false
    var grounded=is_on_floor() and flying<=0.
    if grounded:
        jumping=false
        coyote=.116
        if velocity.y<0.:velocity.y=-.14
        if global_position.y>-.6:last_safe=global_position
    else:
        coyote=maxf(0.,coyote-dt)
        velocity.y=maxf(-35.,velocity.y-22.4*dt)
    if can and Input.is_action_just_pressed("jump"):queue_jump=.147
    if queue_jump>0. and coyote>0. and not crouching:
        velocity.y=8.27*(1.+Prefs.cfg.perks[2]*.074)
        jumping=true
        Sound.at("jump",global_position,-12.,randf_range(.9,1.2))
        coyote=0.
        queue_jump=0.
        flying=.1
    queue_jump=maxf(0.,queue_jump-dt)
    var current=Vector3(velocity.x,0,velocity.z)
    var accel=(43. if motion.length()>.05 else 52.) if grounded else (13.8 if motion.length()>.05 else 3.8)
    current=current.move_toward(planar*top_speed,accel*dt)
    velocity.x=current.x
    velocity.z=current.z
    fall=velocity.y
    move_and_slide()
    if is_on_floor() and flying<=0.:jumping=false
    var factor=(1. if sprinting else 0.)+ (1.42 if jumping else 0.)
    dispersion=lerpf(dispersion,factor,1.-exp(-dt*17.))
    if not grounded and is_on_floor() and fall< -2.2:
        impact=-clampf(-fall*.011,.038,.169)
        Sound.at("land",global_position,-8.,randf_range(.91,1.))
    for j in get_slide_collision_count():
        var hit=get_slide_collision(j)
        var thing=hit.get_collider()
        if thing is RigidBody3D and not thing.freeze and thing.collision_layer==2:
            thing.apply_central_impulse(-hit.get_normal()*minf(thing.mass*1.17,3.8)*minf(current.length()/5.,1.))
    speed=Vector2(velocity.x,velocity.z).length()
    if is_on_floor():
        bob+=dt*speed*(1.77 if running else 2.19)
        if int(bob/PI)!=step_count and speed>.9:
            step_count=int(bob/PI)
            Sound.at("step%d"%(step_count%2),global_position,-18. if crouching else -11.,randf_range(.89,1.12))
    press_cd=maxf(0.,press_cd-dt)
    throw_cd=maxf(0.,throw_cd-dt)
    swap_block=maxf(0.,swap_block-dt)
    if can:
        if Input.is_action_just_pressed("interact") and throw_cd<=0.:
            game.interact(false)
            throw_cd=.21
        if Input.is_action_just_pressed("ping"):game.ping_here()
        if Input.is_action_pressed("respawn"):
            rescue+=dt
            if rescue>=1.15:
                game.rescue()
                rescue=0.
        else:rescue=0.
        if Input.is_action_just_pressed("swap"):fists(not bare)
        if Input.is_action_just_pressed("use_gun"):fists(false)
        if Input.is_action_just_pressed("use_fist"):fists(true)
        if game.held_id<0 and bare:
            if Input.is_action_just_pressed("inspect"):hands.check()
            if hands.step(dt,Input.is_action_pressed("blast") and swap_block<=0. and press_cd<=0.):
                game.player_shot(cam.global_position,-cam.global_basis.z,false,true)
                kick=.026
        elif game.held_id<0 and not at_wheel and swap_block<=0.:
            if Input.is_action_just_pressed("reload"):gun.reload()
            if Input.is_action_just_pressed("inspect"):gun.peek()
            if Input.is_action_pressed("blast") and press_cd<=0. and throw_cd<=0.:
                if gun.fire():
                    game.player_shot(cam.global_position,-cam.global_basis.z,gun.aim>.6)
                    kick=.076
                    gun.sway.x+=randf_range(-.012,.012)
        elif game.held_id>=0 and Input.is_action_just_pressed("blast") and throw_cd<=0.:
            game.interact(true)
            throw_cd=.31
    if not bare:gun.physics(dt)
    if global_position.y< -6. or global_position.length()>450.:game.rescue()

func _process(dt):
    if not live or not game or at_wheel:return
    var ads=not disabled and Input.is_action_pressed("aim")
    var k=1.-exp(-dt*12.7)
    var amount=Prefs.cfg.bob*.01
    var weight=clampf(speed*.122,0.,1.18)*amount*(1.-.61*gun.aim) if is_on_floor() else .0
    bank=lerpf(bank,-.025*motion.x-.0076*sin(bob)*weight,k)
    camera_height=lerpf(camera_height,1.67-.69*crouch,k)
    impact=lerpf(impact,0.,1.-exp(-dt*10.))
    kick=lerpf(kick,0.,1.-exp(-dt*15.))
    cam.position=Vector3(.028*sin(bob)*weight,camera_height-.026*cos(2*bob)*weight+impact*amount,0.)
    cam.rotation=Vector3(pitch+kick,0.,bank*amount)
    var target=Prefs.cfg.fov-(hands.guard*7. if bare else gun.aim*19.)+clampf((speed-6.)*1.12,0.,6.)
    cam.fov=lerpf(cam.fov,target,k)
    gun.hold=lerpf(gun.hold,1. if game.held_id>=0 else 0.,k)
    if bare:hands.pose(dt,speed,bob,ads,gun.hold)
    else:gun.pose(dt,speed,bob,ads,impact)

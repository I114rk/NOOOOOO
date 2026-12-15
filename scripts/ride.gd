extends CharacterBody3D
# Arcade car. The authority simulates acceleration, grip and world contacts.
const VARY=["Комета","Ракета","Табурет","Батон","Шмель","Метеор"]
var game
var idx=0
var van=false
var initial:Transform3D
var target:Transform3D
var frame:Node3D
var hatch:MeshInstance3D
var wheels=[]
var signs=[]
var driver=0
var passenger=0
var pedals=Vector2.ZERO
var brake=false
var wheel=0.
var rpm=0.
var speed=0.
var spin=0.
var drift=0.
var skid=0.
var crash_cd=0.
var control_time=0.
var active=false
var sound:AudioStreamPlayer3D
var beams:SpotLight3D
var dirty=0.
var mark=-1
var moved=false
var received=false
var label=""
var headlights=[]
var tick=0.
var cargo=-1
var shove=Vector3.ZERO
var pushed_by=0

func trunk():
    return global_transform*Vector3(0,.82,2.24)

func push_car(direction,amount,source):
    shove=(shove+direction*amount).limit_length(19.)
    pushed_by=source
    dirty=2.
    active=true
    set_physics_process(true)

func setup(g,id,at,ang,color,bus):
    game=g
    idx=id
    van=bus
    label="Буханка" if van else VARY[id%VARY.size()]
    name="Ride%d"%idx
    motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
    collision_layer=1
    collision_mask=1|64
    set_meta("car",id)
    initial=Transform3D(Basis(Vector3.UP,ang),at)
    transform=initial
    target=initial
    Art.box_col(self,Vector3(1.82,.846,4.27),Vector3(0,.554,0))
    Art.box_col(self,Vector3(1.616,1.14 if bus else .698,3.664 if bus else 2.084),Vector3(0,1.209,.17))
    frame=Node3D.new()
    add_child(frame)
    var base="bus" if bus else "sedan"
    Art.model(base,frame,Vector3.ZERO,color)
    for axle in [0,1]:
        for side in [-1,1]:
            var steer=Node3D.new()
            steer.position=Vector3(side*.82,.37,1.38 if axle==0 else -1.37)
            frame.add_child(steer)
            var rubber=Art.model(base+"_wheel",steer)
            rubber.rotation.y=PI if side>0 else 0.
            wheels.append(steer)
    for i in [-1,1]:
        signs.append(Art.box(frame,Vector3(.357,.128,.057),Vector3(i*.575,.825,2.164),Art.surface("bf2229",.31,.1,.18)))
        headlights.append(Art.box(frame,Vector3(.315,.142,.066),Vector3(i*.565,.795,-2.14),Art.surface("fff0b3",.24,.04,.32)))
    set_physics_process(false)

func roof_height():
    return 1.925 if van else 1.63

func seat_center(side):
    return frame.global_transform*Vector3(.33 if side==1 else -.33,roof_height()-.808,.015)

func drive(peer):
    driver=peer
    active=true
    control_time=.24
    dirty=1.5
    set_physics_process(true)
    if peer and not hatch:
        hatch=Art.model("hatch",frame,Vector3(0,roof_height(),.015))
    if hatch:hatch.visible=peer!=0
    if peer:
        if not sound:
            sound=AudioStreamPlayer3D.new()
            var loop=Sound.clip("motor")
            loop.loop=true
            sound.stream=loop
            sound.bus="Town"
            sound.max_distance=42.
            sound.unit_size=6.
            sound.volume_db=-14.
            add_child(sound)
            beams=SpotLight3D.new()
            beams.position=Vector3(0,.881,-2.27)
            beams.rotation.x=-.19
            beams.spot_angle=37.
            beams.spot_range=23.
            beams.light_color=Color("ffefbe")
            beams.light_energy=4.4
            add_child(beams)
        if not Sound.silent:sound.play()
        Sound.at("ignition",global_position,-6.)
    else:
        pedals=Vector2.ZERO
        brake=true
        if beams:beams.visible=false
        if sound:sound.stop()
        Sound.at("door",position,-5.,.85)

func input_state(axis:Vector2,handbrake:bool):
    pedals=axis.clamp(Vector2(-1,-1),Vector2.ONE)
    brake=handbrake
    control_time=.38

func remote(tr,amount,angle,stop):
    target=tr
    speed=amount
    wheel=angle
    brake=stop
    received=true
    set_physics_process(true)
    if position.distance_squared_to(target.origin)>180.:transform=target

func reset():
    cargo=-1
    shove=Vector3.ZERO
    pushed_by=0
    if sound:sound.stop()
    if beams:beams.visible=false
    if hatch:hatch.visible=false
    driver=0
    passenger=0
    active=false
    spin=0.
    speed=0.
    wheel=0.
    velocity=Vector3.ZERO
    pedals=Vector2.ZERO
    brake=false
    control_time=0.
    crash_cd=0.
    skid=0.
    transform=initial
    target=initial
    received=false
    dirty=0.
    moved=false
    frame.rotation=Vector3.ZERO
    for w in wheels:w.rotation=Vector3.ZERO
    for light in signs:light.material_override=Art.surface("bf2229",.31,.1,.18)
    for light in headlights:light.material_override=Art.surface("fff0b3",.24,.04,.32)
    set_physics_process(false)

func _physics_process(dt):
    if game and game.quitting:return
    tick+=dt
    if received or (game and game.city and game.city.is_replica):
        transform=transform.interpolate_with(target,1.-exp(-dt*17.))
        visual(dt)
        if driver==0 and position.distance_squared_to(target.origin)<.00025 and absf(speed)<.02:
            transform=target
            set_physics_process(false)
        return
    if not active:return
    control_time-=dt
    if control_time<=0.:
        pedals=Vector2.ZERO
        brake=true
    wheel=move_toward(wheel,pedals.x,dt*4.86)
    var throttle=-pedals.y
    var prev=speed
    var accel=11.2 if van else 14.5
    var top=21.5 if van else 26.3
    if brake:
        speed=move_toward(speed,0.,dt*27.)
    elif absf(throttle)>.014:
        if signf(speed)*throttle<0.:
            speed=move_toward(speed,0.,dt*21.)
        else:
            speed=clampf(speed+dt*throttle*accel*(1.-absf(speed)*.019),-9.2,top)
    else:
        speed=move_toward(speed,0.,dt*(2.84+.129*absf(speed)))
    var yaw=-wheel*signf(speed)*clampf(absf(speed)/5.,0.,1.)*(2.095-minf(1.,absf(speed)/24.)*.84)*(1.37 if brake else 1.)*dt
    var tr=transform
    tr.basis=Basis(Vector3.UP,rotation.y+yaw)
    if absf(yaw)>.0001 and not test_move(tr,Vector3.ZERO,null,.001,true):
        rotation.y+=yaw
    var front=-global_basis.z
    var want=front*speed
    velocity=velocity.lerp(want,1.-exp(-dt*(4.1 if brake else 10.1)))
    velocity.y=0.
    if absf(speed)>.05:dirty=1.86
    var old=position
    velocity+=shove
    var approach=velocity
    move_and_slide()
    position.y=initial.origin.y
    if position.distance_squared_to(initial.origin)>.1:moved=true
    crash_cd-=dt
    for i in get_slide_collision_count():
        var hit=get_slide_collision(i)
        var obj=hit.get_collider()
        if obj and obj.has_meta("car"):
            var n=hit.get_normal().slide(Vector3.UP).normalized()
            var closing=(obj.velocity+obj.shove-approach).dot(n)
            if closing>7.:
                var ratio=(1.65 if van else 1.)/(1.65 if obj.van else 1.)
                var transfer=closing*1.12/(1.+ratio)
                obj.push_car(-n,transfer*ratio,driver if driver else pushed_by)
                speed+=n.dot(front)*transfer
                velocity=approach+n*transfer
                shove=Vector3.ZERO
                dirty=2.
                Sound.at("metal",hit.get_position(),-2.,.72)
                game.fx.spray(hit.get_position(),n,"paper",14)
                break
        if obj and obj.has_method("threshold"):
            var loss=game.fixture_hit(obj,hit.get_position(),hit.get_normal(),approach,self)
            if loss>0.:
                # The support gave way. Retain the tangential motion and spend
                # only part of the forward momentum tearing it loose.
                speed*=1.-loss
                approach-=hit.get_normal()*approach.dot(hit.get_normal())*loss
                velocity=approach
                velocity.y=0.
                dirty=1.86
                continue
        var impact=absf(hit.get_normal().dot(want))
        if obj and obj.has_meta("pane") and impact>3.2:
            game.smash(obj.get_meta("pane"),hit.get_position(),front,driver)
        elif impact>3. and crash_cd<0.:
            Sound.at("metal",position,-2.,.61)
            game.fx.spray(hit.get_position(),hit.get_normal(),"paper",18)
            crash_cd=.34
        if impact>absf(speed)*.71:
            speed=-speed*.196
            velocity=front*speed
        else:speed=move_toward(speed,0.,impact*dt*5.)
        break
    if shove!=Vector3.ZERO:
        if get_slide_collision_count():shove=shove.slide(get_slide_collision(0).get_normal()).slide(Vector3.UP)
        velocity-=shove
        shove=shove.move_toward(Vector3.ZERO,dt*9.)
    var motion=front*speed+shove
    if motion.length()>1.65:game.car_contacts(self,motion.normalized(),motion.length())
    if shove==Vector3.ZERO:pushed_by=0
    frame.rotation.x=lerpf(frame.rotation.x,clampf((speed-prev)*.13,-.084,.044),dt*7.)
    visual(dt)
    if driver==0 and shove==Vector3.ZERO and absf(speed)<.02 and velocity.length_squared()<.059:
        active=false
        dirty=2.
        set_physics_process(false)

func visual(dt):
    frame.rotation.z=lerpf(frame.rotation.z,.0047*wheel*clampf(speed,-10.,15.),1.-exp(-dt*7.1))
    spin=wrapf(spin-speed*dt/.376,-PI,PI)
    for j in range(4):
        wheels[j].rotation=Vector3(spin,-wheel*.411 if j>1 else 0.,0.)
    var slowing=brake or (speed>0 and pedals.y>0)
    for lamp in signs:lamp.material_override=Art.surface("ff2422",.21,.1,2.1) if slowing else Art.surface("bf2229",.31,.1,.18)
    var on=driver!=0 and game.env.night
    if beams:beams.visible=on
    for lamp in headlights:lamp.material_override=Art.surface("ffefbf",.26,.04,2.4) if on else Art.surface("fff0b3",.24,.04,.32)
    if sound and sound.playing:
        var pitch=.836+fmod(absf(speed),9.)*.075+absf(speed)*.025
        sound.pitch_scale=lerpf(sound.pitch_scale,pitch,dt*5.5)
        sound.volume_db=-14.+absf(speed)*.29
    skid-=dt
    if brake and absf(speed)>5. and skid<=0.:
        skid=.42
        Sound.at("brake",position,-11.,randf_range(.85,1.3))
        game.fx.spray(position+global_basis.z*1.83,Vector3.UP,"puff",12,.68)

func exit_pos():
    var space=get_world_3d().direct_space_state
    var shape=CapsuleShape3D.new()
    shape.height=1.77
    shape.radius=.387
    var q=PhysicsShapeQueryParameters3D.new()
    q.shape=shape
    q.collision_mask=67
    for offset in [Vector3(-1.72,0,0),Vector3(1.72,0,0),Vector3(0,0,2.96),Vector3(0,0,-2.96),Vector3(0,2.08,0)]:
        var at=global_transform*offset+Vector3.UP*.091
        if not game.city.in_bounds(at,shape.radius):continue
        q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.935)
        if space.intersect_shape(q,1).is_empty():return at
    return position+Vector3.UP*2.33

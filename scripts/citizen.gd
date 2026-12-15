extends CharacterBody3D
const Cast=preload("res://scripts/cast.gd")
@onready var agent:NavigationAgent3D=$Nav
var rig
var game
var city
var idx=0
var state=0
var fright=0.
var decision=0.
var speech=0.
var hush=0.
var danger=Vector3.ZERO
var home=Vector3.ZERO
var anim_time=0.
var get_up=0.
var seat=-1
var target=Vector3.ZERO
var think=0.
var pace=0.
var stalled=0.
var remote=false
var net_pos=Vector3.ZERO
var net_yaw=0.
var net_speed=0.
var distraction=0.
var rng=RandomNumberGenerator.new()
var speed_base=1.5
var got_path=false
var recoveries=0
var chatter=false
var demo=false
var hp=100
var carrier=0
var officer=false

func create(g,k,p,client=false):
    game=g
    city=g.city
    idx=k
    name="NPC_%02d"%idx
    home=p
    set_meta("npc",k)
    remote=client
    rng.seed=81818+idx*4321
    speed_base=rng.randf_range(1.34,2.1)
    rig=Cast.new()
    add_child(rig)
    rig.create(83+8*(k%4) if officer else k,officer)
    if officer:
        rig.empty_hands=true
        rig.actor.set_instance_shader_parameter("jacket",Color("153c76"))
        rig.actor.set_instance_shader_parameter("accent",Color("4886dc"))
        rig.actor.set_instance_shader_parameter("trousers",Color("142945"))
        var badge=BoneAttachment3D.new()
        rig.sk.add_child(badge)
        badge.bone_name="Body"
        Art.box(badge,Vector3(.105,.128,.045),Vector3(-.14,.36,-.195),Art.surface("ffd858"))
        Art.label3(badge,"ПОЛИЦИЯ",Vector3(0,.35,.235),.084)
    reset()

func reset():
    visible=true
    if officer:
        rig.empty_hands=true
        rig.held.visible=false
    hp=100
    carrier=0
    $Capsule.disabled=false
    rig.cross_eyes(false)
    rig.recover()
    collision_layer=4
    collision_mask=67
    position=home
    rotation.y=rng.randf_range(-PI,PI)
    velocity=Vector3.ZERO
    net_pos=home
    frightease()
    decision=rng.randf_range(.15,1.97)
    state=0
    think=.2*float(idx%6)/6.
    got_path=false
    get_up=0.
    seat=-1
    hush=0.
    if idx>=8 and idx%5==3 and city.seats.size():
        seat=(idx/5)%city.seats.size()
        position=city.seats[seat][0]
        rotation.y=city.seats[seat][1]
        decision=rng.randf_range(11.,29.)
        state=3
    if idx in [1,2]:state=2
    if idx==0:rotation.y=PI
    if game.menu_mode and idx<8:
        position=Vector3((-1. if idx%2==0 else 1.)*(5.2+idx*.55),.055,-2.62-float(idx%4)*1.61)
        decision=.12+.08*(idx%4)
        state=4
        rotation.y=PI*.5 if position.x>0 else -PI*.5
    rig.visible=true
    if officer:
        visible=false
        collision_layer=0
        collision_mask=0
        $Capsule.disabled=true

func frightease():
    fright=0.
    distraction=0.
    speech=0.
    stalled=0.

func visible_from(point):
    var to=global_position+Vector3.UP*1.41
    var ray=PhysicsRayQueryParameters3D.create(point,to,65)
    return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func say(line,urgent=false):
    if hush>0.:return
    var remote_listeners=not remote and not game.menu_mode and game.link.hosting() and not game.link.active.is_empty()
    if Sound.say(idx,rig.hip_world()+Vector3.UP*.71,line,urgent) or remote_listeners:
        speech=1.04
        hush=2.8
        if remote_listeners:game.voice_event(idx,line)

func stand():
    if seat>=0:
        position=city.seats[seat][3]
        seat=-1

func panic(where,loud=false):
    if officer or not visible or rig.flail or remote:return
    if game and not game.menu_mode and not loud and game.peaceful(where):return
    var first=fright<=0.
    stand()
    danger=where
    fright=maxf(fright,rng.randf_range(3.21,6.71))
    state=4
    if first or loud:
        decision=0.
        if hush<=0.:say(0 if idx==0 else Sound.PANIC[rng.randi_range(0,Sound.PANIC.size()-1)],true)

func throw_body(force):
    if officer:rig.held.visible=false
    stand()
    $Capsule.disabled=true
    collision_layer=0
    collision_mask=0
    state=5
    velocity=Vector3.ZERO
    rig.launch(force)
    if hp==0:
        rig.cross_eyes(true)
        for bone in rig.bones:bone.set_meta("body_index",idx)
        net_pos=position+Vector3.UP*.85
        return
    get_up=3.12+idx%4*.24
    hush=0.
    if not remote:say([0,1,29,30][idx%4],true)

func wake(p):
    rig.recover()
    recoveries+=1
    $Capsule.disabled=false
    collision_layer=4
    collision_mask=67
    position=p
    velocity=Vector3.ZERO
    state=4
    fright=2.67
    decision=0.
    get_up=0.
    got_path=false

func destination(p):
    target=city.nav_pos(p)
    agent.target_position=target
    got_path=true
    stalled=0.

func plan():
    if game.menu_mode and idx<8:
        stand()
        state=4
        var line=(idx%4)*1.51-6.46
        var x=(-9. if position.x>0 else 9.)
        destination(Vector3(x,.04,line))
        decision=5.1
        return
    if fright>0.:
        var dir=position-danger
        dir.y=0.
        if dir.length_squared()<.04:dir=Vector3.FORWARD
        var where=position+dir.normalized().rotated(Vector3.UP,rng.randf_range(-.92,.92))*rng.randf_range(8.,18.)
        if rng.randf()<.52:
            for spot in city.shelters:
                if spot.distance_squared_to(position)<320. and spot.distance_to(danger)>dir.length()+3.:
                    var q=PhysicsRayQueryParameters3D.create(danger+Vector3.UP,spot+Vector3.UP,1)
                    if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
                        where=spot
                        break
        destination(where)
        decision=rng.randf_range(1.35,2.75)
        state=4
        return
    if state==3:stand()
    if rng.randf()<.24:
        state=2
        decision=rng.randf_range(1.2,3.8)
        got_path=false
        say(Sound.TALK[rng.randi_range(0,Sound.TALK.size()-1)])
        return
    var p=position+Vector3(rng.randf_range(-13.,13.),0,rng.randf_range(-13.,13.))
    if rng.randf()<.28:
        p=city.lanes[rng.randi_range(0,city.lanes.size()-1)]
        if p.distance_to(position)>43.:p=home
    state=1
    destination(p)
    decision=rng.randf_range(5.4,11.3)

func _physics_process(dt):
    if not visible or not rig or not game:return
    if officer and not rig.flail:
        if game.patrol.suspect==0:
            rig.animate(dt,0.,false,true,0,false)
        else:
            if remote:
                position=position.lerp(net_pos,1.-exp(-dt*17.))
                rotation.y=lerp_angle(rotation.y,net_yaw,1.-exp(-dt*20.))
                pace=net_speed
            rig.animate(dt,pace,false,false,0,false)
        return
    var cam=get_viewport().get_camera_3d()
    if not cam:return
    var distance=cam.global_position.distance_squared_to(position)
    if game.menu_mode:
        rig.visible=distance>13. and not (absf(position.x)<5.4 and position.z>1.3 and position.z<10.5)
    else:rig.visible=true
    if rig.flail:
        if hp==0:
            var hip=rig.hip_world()
            var goal=net_pos if remote else game.hand_target(carrier) if carrier else null
            if goal!=null:
                var delta=goal-hip
                if carrier or delta.length_squared()>.16:
                    var pull=(delta*12.).limit_length(32.)+Vector3.UP*.32
                    for bone in rig.bones:bone.linear_velocity=pull
            return
        if not remote:
            get_up-=dt
            if get_up<=0.:
                var pos=rig.hip_world()
                var where=city.nav_pos(pos if pos.is_finite() and absf(pos.x)<city.limit and absf(pos.z)<city.limit else home)+Vector3.UP*.031
                game.recovered(idx,where)
                wake(where)
        return
    hush=maxf(hush-dt,0.)
    speech=maxf(speech-dt,0.)
    if remote:
        position=position.lerp(net_pos,1.-exp(-dt*15.))
        rotation.y=lerp_angle(rotation.y,net_yaw,1.-exp(-dt*17.))
        pace=net_speed
    else:
        think-=dt
        decision-=dt
        fright=maxf(0.,fright-dt)
        if think<=0.:
            think=.21 if distance<2500. else .52
            if not game.menu_mode:
                var near=game.nearest_actor(position)
                if near!=null and near.distance_squared_to(position)< (139. if fright>0. else 82.) and visible_from(near+Vector3.UP*1.31):
                    var toward=near-position
                    if toward.length()<5.7 or fright>0. or (-global_basis.z).dot(toward.normalized())>-.08:
                        panic(near)
            if get_world_3d().navigation_map.is_valid() and NavigationServer3D.map_get_iteration_id(get_world_3d().navigation_map)>0 and city.can_route():
                if decision<=0. or (got_path and agent.is_navigation_finished()) or stalled>1.17:plan()
        var dir=Vector3.ZERO
        if got_path and not agent.is_navigation_finished():
            dir=agent.get_next_path_position()-global_position
            dir.y=0.
            dir=dir.normalized()
        if state==3:dir=Vector3.ZERO
        if dir.length_squared()>.01:
            var offset=Vector3.ZERO
            if distance<3600.:
                for other in game.crowd:
                    if other==self:continue
                    var diff=position-other.position
                    var len2=diff.length_squared()
                    if len2<1.46 and len2>.0001:offset+=diff.normalized()*(1.46-len2)
            offset.y=0.
            dir=(dir+offset*.924).normalized()
            rotation.y=lerp_angle(rotation.y,atan2(-dir.x,-dir.z),1.-exp(-dt*10.4))
        elif state==2 and game.crowd.size()>2:
            var other=game.crowd[1 if idx==2 else 2]
            if other.position.distance_squared_to(position)<20.:
                var d=other.position-position
                rotation.y=lerp_angle(rotation.y,atan2(-d.x,-d.z),1.-exp(-dt*4.2))
        var s=speed_base*(3.46 if state==4 else 1.)
        if game.menu_mode:s*=.75
        velocity=velocity.move_toward(Vector3(dir.x*s,velocity.y,dir.z*s),dt*16.)
        if state!=3:
            velocity.y=maxf(-12.,velocity.y-22.*dt)
            move_and_slide()
        pace=Vector2(velocity.x,velocity.z).length()
        if got_path and pace<.36:stalled+=dt
        else:stalled=0.
        if position.y< -3.:position=home
    anim_time+=dt
    if distance<484. or anim_time>(.065 if distance<2340. else .16):
        rig.animate(anim_time,pace,state==4,state==3,1 if state==2 else 0,speech>0.)
        anim_time=0.

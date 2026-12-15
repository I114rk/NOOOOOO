extends CharacterBody3D

const HOUR=45.
const ROUTE=[
    Vector2(-110,28),Vector2(84,28),Vector2(84,-84),Vector2(-28,-84),
    Vector2(-28,84),Vector2(28,84),Vector2(28,-28),Vector2(-84,-28),
    Vector2(-84,84),Vector2(-110,84)]
var game
var roster=[]
var crew=[]
var wheels=[]
var lamps=[]
var next_at=0.
var profile=Prefs.DIFFICULTY[1]
var restart_at=-1.
var reason=""
var suspect=0
var last_seen=Vector3.ZERO
var lost_at=0.
var fire_at=0.
var next_shooter=0
var shift=0
var waypoint=1
var elapsed=0.
var check_at=0.
var blocked=0.
var goal:Transform3D
var backup_stop=null

func setup(g):
    game=g
    collision_layer=0
    collision_mask=65
    visible=false
    Art.box_col(self,Vector3(1.86,.84,4.24),Vector3(0,.61,0))
    var navy=Art.surface("173964")
    var white=Art.surface("eaf3f8")
    var steel=Art.surface("364659",.37,.65)
    Art.box(self,Vector3(1.85,.61,4.18),Vector3(0,.67,0),white)
    Art.box(self,Vector3(1.88,.34,4.19),Vector3(0,.75,0),navy)
    Art.box(self,Vector3(1.77,.27,1.27),Vector3(0,1.04,-1.37),white)
    Art.box(self,Vector3(1.8,.28,1.),Vector3(0,1.,1.54),white)
    Art.box(self,Vector3(.88,.24,.05),Vector3(0,.81,-2.11),steel)
    Art.box(self,Vector3(1.76,.08,.08),Vector3(0,1.89,.8),steel)
    for side in [-1,1]:
        Art.box(self,Vector3(.09,1.,.09),Vector3(.83*side,1.42,.8),steel)
        Art.box(self,Vector3(.54,.65,.2),Vector3(.42*side,1.21,.55),navy)
        Art.box(self,Vector3(.36,.19,.05),Vector3(.64*side,.81,-2.11),Art.surface("fff3b1",.3,0.,1.6))
        Art.box(self,Vector3(.36,.19,.05),Vector3(.64*side,.81,2.11),Art.surface("ff4136",.3,0.,1.))
        Art.label3(self,"ПОЛИЦИЯ",Vector3(.95*side,.75,.07),.19,"ffffff",side*PI*.5)
        var color="1e87ff" if side<0 else "ff3944"
        var beacon=Art.box(self,Vector3(.61,.19,.24),Vector3(.35*side,2.02,.8),Art.surface(color,.25,0.,2.))
        var light=OmniLight3D.new()
        light.light_color=Color(color)
        light.omni_range=6.
        beacon.add_child(light)
        lamps.append(light)
        for z in [-1.37,1.38]:
            var wheel=Art.model("sedan_wheel",self,Vector3(.84*side,.37,z))
            if side>0:wheel.rotation.y=PI
            wheels.append(wheel)

func reset(hour):
    backup_stop=null
    suspect=0
    reason=""
    profile=Prefs.DIFFICULTY[game.link.difficulty]
    next_at=(profile.hours-fposmod(hour,profile.hours))*HOUR
    restart_at=-1.
    shift=0
    crew.clear()
    collision_layer=0
    visible=false

func point(i):
    var p=ROUTE[i].rotated((shift%4)*PI*.5)
    return Vector3(p.x,.045,p.y)

func dispatch(backup=false):
    var incident=position
    backup_stop=null
    # A long pursuit can span a scheduled departure. Skip missed shifts.
    while next_at<=game.game_clock:next_at+=profile.hours*HOUR
    shift+=1
    waypoint=1
    elapsed=0.
    blocked=0.
    check_at=0.
    var ids=[]
    for a in roster:
        if a.hp>0:ids.append(a.idx)
    for a in roster:
        if ids.size()>=2:break
        if not a.hp and not a.carrier and a.visible and not a.idx in crew:ids.append(a.idx)
    # A previous shift can still occupy trunks or be carried by players.
    if ids.size()<2:
        var first=game.crowd.size()
        game.link.distribute("roster_size",[first+2-ids.size()])
        for i in range(first,game.crowd.size()):ids.append(i)
    position=point(0)
    look_at(point(1))
    if backup:
        # Approach the stopped patrol along its street, not across buildings.
        var space=get_world_3d().direct_space_state
        var lane=Vector3.RIGHT if absf(incident.z-snappedf(incident.z-28.,56.)-28.)<3. else Vector3.BACK
        for side in [-1,1]:
            var start=incident+lane*side*24.
            if not game.city.in_bounds(start,3.):continue
            var ray=PhysicsRayQueryParameters3D.create(start+Vector3.UP*.7,incident+Vector3.UP*.7,65,[get_rid()])
            if space.intersect_ray(ray):continue
            position=start
            look_at(incident)
            backup_stop=incident
            break
        game.link.distribute("backup",[])
    game.link.distribute("patrol_state",[ids.slice(0,2),transform,next_at-game.game_clock,shift])

func snapshot():
    return [crew.duplicate(),transform,next_at-game.game_clock,shift,chase_state()]

func chase_state():
    var feet=[]
    for id in crew:feet.append(game.crowd[id].position)
    return [suspect,reason,feet]

func begin_chase(data):
    suspect=data[0]
    reason=data[1]
    fire_at=game.game_clock+profile.reaction
    next_shooter=0
    lost_at=game.game_clock+profile.search
    for i in crew.size():
        var a=game.crowd[crew[i]]
        if not a.hp:continue
        a.position=data[2][i]
        a.net_pos=a.position
        a.net_yaw=a.rotation.y
        a.rig.empty_hands=false
        a.collision_mask=67
        a.state=4
        a.think=0.
        a.got_path=false
    Sound.at("horn",position,-3.,1.24)

func sync(data):
    if suspect and data[0].is_empty():game.announce(Prefs.loc("Погоня окончена","Pursuit ended"))
    suspect=0
    reason=""
    for id in crew:
        var old=game.crowd[id]
        if old.hp:old.reset()
    crew=data[0].duplicate()
    goal=data[1]
    transform=goal
    next_at=game.game_clock+data[2]
    shift=data[3]
    visible=not crew.is_empty()
    collision_layer=1 if visible else 0
    for id in crew:
        var a=game.crowd[id]
        if data.size()>4 and (a.rig.flail or not a.hp):continue
        a.reset()
        a.visible=true
        a.get_node("Capsule").disabled=false
        a.collision_layer=4
        a.state=3
    if visible:
        if data.size()>4 and data[4][0]:begin_chase(data[4])
        else:seats()
        Sound.at("horn",position,-5.,1.45)

func seats():
    for i in crew.size():
        var a=game.crowd[crew[i]]
        if a.rig.flail or not a.hp:continue
        a.position=transform*Vector3(-.41 if i==0 else .41,.4,.12)
        a.rotation.y=rotation.y

func packet():
    return PackedFloat32Array([shift,position.x,position.z,rotation.y])

func receive(buf):
    if visible and buf.size()==4 and int(buf[0])==shift:
        goal=Transform3D(Basis(Vector3.UP,buf[3]),Vector3(buf[1],.045,buf[2]))

func clear_view(origin,at,car):
    var query=PhysicsRayQueryParameters3D.create(origin,at,65)
    var skip:Array[RID]=[]
    if not suspect:skip.append(get_rid())
    if car>=0:skip.append(game.city.cars[car].get_rid())
    query.exclude=skip
    return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func spotted():
    var origin=position+Vector3.UP*1.82
    for u in game.units.values():
        if not u.ready or not u.hp:continue
        var at=game.eye(u)
        var delta=at-origin
        if delta.length_squared()>32.*32. or delta.normalized().dot(-basis.z)<-.22:continue
        if not clear_view(origin,at,u.car):continue
        if not u.empty and u.bench<0:return [u,"item"]
        for a in game.crowd:
            if a.hp or not a.visible:continue
            var hip=a.rig.hip_world()
            if hip.distance_squared_to(u.pos)<25. and clear_view(origin,hip,-1):return [u,"body"]
    return []

func dismount(u,why):
    var feet=[]
    var q=PhysicsShapeQueryParameters3D.new()
    q.shape=CapsuleShape3D.new()
    q.shape.height=1.85
    q.shape.radius=.36
    q.collision_mask=67
    for i in crew.size():
        var side=-1. if i==0 else 1.
        var at=position+Vector3.UP*1.1
        for offset in [Vector3(side*1.65,0,0),Vector3(side*1.65,0,-1.7),Vector3(side*.6,0,-2.8),Vector3(side*.6,0,2.8)]:
            var candidate=transform*offset
            q.transform=Transform3D(Basis.IDENTITY,candidate+Vector3.UP*.96)
            if get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():
                at=candidate
                break
        feet.append(at)
    last_seen=u.pos
    game.link.distribute("chase",[u.id,why,feet])

func chase(dt,now):
    var u=game.units.get(suspect)
    if not u or not u.hp or now>=lost_at:
        game.link.distribute("patrol_state",[[],transform,next_at-now,shift])
        return
    var shooters=[]
    var at=game.eye(u)
    for id in crew:
        var a=game.crowd[id]
        if not a.hp:continue
        var origin=a.position+Vector3.UP*1.38
        var distance=origin.distance_to(at)
        var seen=distance<38. and clear_view(origin,at,u.car)
        if seen:
            lost_at=now+profile.search
            last_seen=u.pos
            if distance<19.:shooters.append(a)
        a.think-=dt
        if not seen and a.think<=0. and game.city.can_route():
            a.destination(last_seen)
            a.think=.36
        var dest=last_seen
        if not seen and a.got_path and not a.agent.is_navigation_finished():dest=a.agent.get_next_path_position()
        var dir=(dest-a.position).slide(Vector3.UP)
        var moving=dir.length()>(3. if seen else .25)
        if dir.length_squared()>.01:a.rotation.y=lerp_angle(a.rotation.y,atan2(-dir.x,-dir.z),1.-exp(-dt*13.))
        var desired=dir.normalized()*profile.run if moving else Vector3.ZERO
        for other in crew:
            if other==id or not game.crowd[other].hp:continue
            var gap=(a.position-game.crowd[other].position).slide(Vector3.UP)
            if gap.length()<1.25:desired+=gap.normalized()*(1.25-gap.length())*5.
        desired.y=maxf(-12.,a.velocity.y-22.*dt)
        a.velocity=a.velocity.move_toward(desired,dt*32.)
        a.move_and_slide()
        a.pace=a.velocity.slide(Vector3.UP).length()
    if now<fire_at or shooters.is_empty() or u.safe_until>now:return
    var shooter=shooters[next_shooter%shooters.size()]
    next_shooter+=1
    fire_at=now+profile.delay
    var hp=maxi(0,u.hp-20)
    game.link.distribute("patrol_pop",[shooter.idx,at,u.id])
    game.link.distribute("health",[u.id,hp,u.max_hp])
    if not hp:
        u.respawn=now+4.
        game.link.distribute("caught",[reason])

func step(dt):
    if not game.link.police:return
    var now=game.game_clock
    var host=game.link.authority()
    if restart_at>=0.:
        if host and now>=restart_at:game.link.start_round()
        return
    if host and now>=next_at and not visible:dispatch()
    if not visible:return
    var before=position
    for i in 2:lamps[i].light_energy=5. if int(now*6.)%2==i else .05
    if host:
        elapsed+=dt
        var alive=false
        for id in crew:
            var a=game.crowd[id]
            if a.hp and not a.rig.flail:alive=true
        if not alive:
            suspect=0
            dispatch(true)
            return
        if suspect and alive:
            chase(dt,now)
            return
        var delta=(backup_stop if backup_stop!=null else point(waypoint))-position
        if backup_stop!=null and (delta.length()<3. or blocked>1.):
            var nearest=null
            var best=38.
            for u in game.units.values():
                var distance=u.pos.distance_to(position)
                if u.ready and u.hp and distance<best and clear_view(position+Vector3.UP*1.82,game.eye(u),u.car):
                    nearest=u
                    best=distance
            if nearest:dismount(nearest,"backup")
            else:game.link.distribute("patrol_state",[[],transform,next_at-now,shift])
            return
        if delta.length()<2.:
            waypoint+=1
            if waypoint<ROUTE.size():delta=point(waypoint)-position
        if waypoint>=ROUTE.size() or elapsed>140. or blocked>9.:
            game.link.distribute("patrol_state",[[],transform,next_at-now,shift])
            return
        rotation.y=lerp_angle(rotation.y,atan2(-delta.x,-delta.z),1.-exp(-dt*7.))
        var hit=move_and_collide(-basis.z*dt*profile.drive)
        blocked=blocked+dt if hit else 0.
        if now>=check_at:
            check_at=now+profile.scan
            var caught=spotted()
            if not caught.is_empty():dismount(caught[0],caught[1])
    else:transform=transform.interpolate_with(goal,1.-exp(-dt*18.))
    if not suspect:seats()
    for wheel in wheels:wheel.rotation.x-=before.distance_to(position)/.37

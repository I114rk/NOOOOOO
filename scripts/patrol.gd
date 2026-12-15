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
var restart_at=-1.
var reason=""
var shift=0
var waypoint=1
var elapsed=0.
var check_at=0.
var blocked=0.
var goal:Transform3D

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
    next_at=(4.-fposmod(hour,4.))*HOUR
    restart_at=-1.
    shift=0
    crew.clear()
    collision_layer=0
    visible=false

func point(i):
    var p=ROUTE[i].rotated((shift%4)*PI*.5)
    return Vector3(p.x,.045,p.y)

func dispatch():
    next_at+=4.*HOUR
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
        if not a.hp and not a.carrier and a.visible:ids.append(a.idx)
    # A previous shift can still occupy trunks or be carried by players.
    if ids.size()<2:
        var first=game.crowd.size()
        game.link.distribute("roster_size",[first+2-ids.size()])
        for i in range(first,game.crowd.size()):ids.append(i)
    position=point(0)
    look_at(point(1))
    game.link.distribute("patrol_state",[ids.slice(0,2),transform,next_at-game.game_clock,shift])

func snapshot():
    return [crew.duplicate(),transform,next_at-game.game_clock,shift,true]

func sync(data):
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
        seats()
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
    var query=PhysicsRayQueryParameters3D.create(origin,at,65,[get_rid()])
    if car>=0:query.exclude=[get_rid(),game.city.cars[car].get_rid()]
    return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func spotted():
    var origin=position+Vector3.UP*1.82
    for u in game.units.values():
        if not u.ready or not u.hp:continue
        var at=game.eye(u)
        var delta=at-origin
        if delta.length_squared()>32.*32. or delta.normalized().dot(-basis.z)<-.22:continue
        if not clear_view(origin,at,u.car):continue
        if not u.empty and u.bench<0:return "item"
        for a in game.crowd:
            if a.hp or not a.visible:continue
            var hip=a.rig.hip_world()
            if hip.distance_squared_to(u.pos)<25. and clear_view(origin,hip,-1):return "body"
    return ""

func step(dt):
    var now=game.game_clock
    var host=game.link.authority()
    if restart_at>=0.:
        if host and now>=restart_at:game.link.start_round()
        return
    if host and now>=next_at:dispatch()
    if not visible:return
    var before=position
    if host:
        elapsed+=dt
        var target=point(waypoint)
        var delta=target-position
        if delta.length()<2.:
            waypoint+=1
            if waypoint<ROUTE.size():delta=point(waypoint)-position
        var alive=false
        for id in crew:
            var a=game.crowd[id]
            if a.hp and not a.rig.flail:alive=true
        if waypoint>=ROUTE.size() or elapsed>140. or blocked>9. or not alive:
            game.link.distribute("patrol_state",[[],transform,next_at-now,shift])
            return
        rotation.y=lerp_angle(rotation.y,atan2(-delta.x,-delta.z),1.-exp(-dt*7.))
        var hit=move_and_collide(-basis.z*dt*10.4)
        blocked=blocked+dt if hit else 0.
        if now>=check_at:
            check_at=now+.12
            var caught=spotted()
            if caught!="":game.link.distribute("caught",[caught])
    else:transform=transform.interpolate_with(goal,1.-exp(-dt*18.))
    seats()
    for wheel in wheels:wheel.rotation.x-=before.distance_to(position)/.37
    for i in 2:lamps[i].light_energy=5. if int(now*6.)%2==i else .05

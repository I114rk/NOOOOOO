extends Node3D
const Cast=preload("res://scripts/cast.gd")
const NPC=preload("res://scenes/NPC.tscn")
const SHOOT=1
const GRAB=2
const DROP=3
const USE=4
const EXIT_CAR=5
const BEEP=6
const RESCUE=7
const PING=8
const PERK=11
const TRUNK=12
const FOOD=13
const MEALS=[{"price":10,"hp":25},{"price":20,"hp":60}]
var trunk_id=-1
var patrol
var duck_returns={}
var barrel_returns={}
var found={}
const GET_UP=9
const CLAIM=10
var stage
var link
var city
var env
var fx
var crowd=[]
var player
var cam
var ui
var avatars={}
var rider
var units={}
var game_clock=0.
var menu_mode=true
var paused=false
var held_id=-1
var points=0
var combo=0
var combo_left=0.
var ducks=0
var clock=0.
var hud_note=""
var note_left=0.
var prompt=""
var target=-1
var prop_id=-1
var caption=""
var cap_left=0.
var hit_left=0.
var sitting=-1
var music_time=0.
var quitting=false
var ready_world=false
var last_pad=0.
var drive_id=-1
var passenger=false
var hood=false
var cam_pan=Vector2.ZERO
var horn_cd=0.
var riding:Camera3D
var driving_since=0.
var xp=0
var xp_flash=0.
var xp_last=0
var xp_air=false
var shopping=false
var guidance=0.
var marker_at=null
var team_point=Vector3.ZERO
var team_time=0.
var team_label=""
var team_last=-5000
var stolen={}
var round_mode=0
const GOAL=120
const STOWED=GOAL/3
var day_number=1
var win_xp=0
var popped=0
var stored=0
var arrivals={}
var next_arrival=0.
var time_left=180.
var finished=false
var atlas=false
var net_dirty={}
var prop_records={}
var voice_last=0
var game_start=0
var local_status=""
var ping_text=""
var spawn_protect=.0
var ball_hits={}
var goal_locks={}
var capture_requested=false
var advice=0.
var last_nav=0.
var net_events=0
var ride_reset=false
var pop_effects=0
var running_state=0
var recent_hit_id=-1
var duration=0.
var nicknames=[]

func reset_objective():
    win_xp=0
    day_number=1
    popped=0
    stored=0
    next_arrival=0.
    arrivals.clear()
    while crowd.size()>city.locals.size()+4:
        var a=crowd.pop_back()
        if a.officer:patrol.roster.erase(a)
        a.set_physics_process(false)
        a.queue_free()

func ensure_crowd(count):
    while crowd.size()<count:
        var i=crowd.size()
        var a=NPC.instantiate()
        stage.add_child(a)
        a.officer=i>=city.locals.size() and not arrivals.has(i)
        var home=Vector3(0,-20,0) if a.officer else city.locals[arrivals.get(i,i)]
        a.create(self,i,home,city.is_replica)
        if a.officer:patrol.roster.append(a)
        crowd.append(a)

func create_unit(id):
    var i=link.slots.get(id,link.members.keys().find(id))
    var p=city.spawns[maxi(i,0)%city.spawns.size()]
    return {"pos":p,"yaw":0.,"pitch":0.,"speed":0.,"bent":false,"air":false,"fast":false,
        "empty":false,"car":-1,"role":0,"hold":-1,"bench":-1,"score":0,"xp":0,"chain":0,"until":0.,
        "stolen":[],"last_fire":-2.,"last_horn":-2.,"soda":0.,"healing":0,"heal_at":0.,"id":id,"ready":id==link.me,
        "hp":100,"max_hp":100,"respawn":0.,"safe_until":0.,"levels":[0,0,0,0],"seat_pose":0,
        "popper":Prefs.equipped(link.protocol) if id==link.me else 0,
        "uid":clampi(i,0,7),"pose_time":-1.,"tag":link.members[id],"revision":0}

func clear_players():
    if rider:
        rider.queue_free()
        rider=null
    for row in avatars.values():
        if is_instance_valid(row[0]):row[0].queue_free()
    avatars.clear()
    units.clear()
    net_dirty.clear()
    prop_records.clear()
    ball_hits.clear()
    goal_locks.clear()

func net_roster():
    if menu_mode:return
    for id in units.keys():
        if not link.members.has(id):remove_member(id)
    for id in link.members:
        if id==1 and link.slots.get(1)==-1:continue
        if not units.has(id):units[id]=create_unit(id)
        units[id].tag=link.members[id]
        if id==link.me:continue
        if not avatars.has(id):
            var root=Node3D.new()
            root.name="Friend_"+str(id)
            stage.add_child(root)
            root.position=units[id].pos
            var a=Cast.new()
            root.add_child(a)
            a.create(32+units[id].uid,true)
            var label=Art.label3(root,link.members[id],Vector3(0,2.38,0),.204,"8affe0")
            label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
            label.outline_size=13
            label.outline_modulate=Color("122436")
            label.visibility_range_end=57.
            avatars[id]=[root,a,label]
        avatars[id][2].text=link.members[id]

func remove_member(id):
    if menu_mode:return
    if units.has(id):
        var u=units[id]
        if link.authority():
            if u.car>=0:server_exit(id)
            if u.hold>=0:drop(id)
        if avatars.has(id):
            avatars[id][0].queue_free()
            avatars.erase(id)
        units.erase(id)

func animate_guests(dt):
    for id in avatars:
        if not units.has(id):continue
        var n=avatars[id]
        var u=units[id]
        n[0].visible=u.ready and u.hp>0
        if not n[0].visible:continue
        var desired=u.pos
        if u.car>=0:
            var ride=city.cars[u.car]
            desired=ride.seat_center(u.role)
            n[1].scale=Vector3.ONE*.864
            n[0].position=desired
        else:
            n[1].scale=Vector3.ONE
            if n[0].position.distance_squared_to(desired)>27.:n[0].position=desired
            n[0].position=n[0].position.lerp(desired,1.-exp(-dt*17.))
        n[0].rotation.y=lerp_angle(n[0].rotation.y,u.yaw,1.-exp(-dt*20.))
        n[1].empty_hands=u.empty
        if u.car>=0:
            var pose=Vector4.ZERO
            for i in 4:pose[i]=float((u.seat_pose>>(4*i))&15)/15.
            n[1].seat_pose=n[1].seat_pose.lerp(pose,1.-exp(-dt*30.))
        else:n[1].seat_pose=Vector4.ZERO
        n[1].animate(dt,u.speed if u.car<0 else 0.,false,u.bench>=0,0,link.voice.in_chat.has(id),u.pitch,u.bent and u.car<0)
        n[2].text=("●  " if link.voice.in_chat.has(id) else "")+u.tag
        if link.pvp:n[2].text+="  %d HP"%u.hp
        if u.car==drive_id and drive_id>=0:
            n[1].visible=not hood and not Input.is_action_pressed("aim") and riding.global_position.distance_squared_to(desired)>5.
            n[2].visible=false
        else:
            n[1].visible=true
            n[2].visible=true

func pose_data():
    var look=riding if drive_id>=0 else player.cam
    var next_yaw=look.global_rotation.y if drive_id>=0 else player.rotation.y
    var next_pitch=look.global_rotation.x if drive_id>=0 else player.pitch
    var axis=Input.get_vector("west","east","north","south") if not paused and drive_id>=0 else Vector2.ZERO
    var flags=(1 if player.crouch>.45 else 0)|(2 if player.bare else 0)|(4 if player.jumping and drive_id<0 else 0)|(8 if player.sprinting and drive_id<0 else 0)
    if drive_id>=0:
        # Preserve the integer flags and the motion packet's numeric range.
        # A float32 below 16 has room for 16 exact fractional bits.
        var pose=player.gun.seat_pose()
        var packed=0
        for i in 4:packed|=roundi(clampf(pose[i],0.,1.)*15.)<<(4*i)
        flags+=packed/65536.
    return PackedFloat32Array([player.position.x,player.position.y,player.position.z,next_yaw,next_pitch,player.speed,flags,axis.x,axis.y,1. if paused or Input.is_action_pressed("jump") else 0.,player.stamina,player.gun.ammo,units[link.me].revision])

# Reliable changes of seat / position and unreliable movement arrive on
# independent channels. Never let an old frame overwrite a new spawn.
func relocate(id,where,dir,rescue=false):
    if not units.has(id) or not link.authority():return
    var u=units[id]
    u.revision=(u.revision+1)%256
    u.pos=where
    u.yaw=dir
    u.pose_time=game_clock
    link.direct(id,"teleport",[where,dir,u.revision,rescue])

func receive_pose(id,data,verify):
    if not units.has(id) or menu_mode or data.size()<7:return
    var u=units[id]
    if verify and (data.size()<13 or int(data[12])!=u.revision):return
    var pos=Vector3(data[0],data[1],data[2])
    if not pos.is_finite():return
    if u.car>=0:
        var ride=city.cars[u.car]
        u.pos=ride.position
        if verify and ride.driver==id:
            ride.input_state(Vector2(data[7],data[8]),data[9]>.5)
    elif u.bench<0:
        if verify:
            if not city.in_bounds(pos) or pos.y>63 or pos.y< -4.:return
            var elapsed=clampf(game_clock-u.pose_time,.03,.81)
            if u.pose_time>=0. and pos.distance_to(u.pos)>elapsed*40.+3.45:
                if link.throttle(id,"adjust",820):relocate(id,u.pos,u.yaw)
                return
        u.pos=pos
    u.pose_time=game_clock
    u.ready=true
    u.yaw=wrapf(data[3],-PI,PI)
    u.pitch=clampf(data[4],-1.57,1.57)
    u.speed=clampf(data[5],0.,19.)
    var f=int(data[6])
    u.bent=bool(f&1)
    u.empty=bool(f&2)
    u.air=bool(f&4)
    u.fast=bool(f&8)
    u.seat_pose=clampi(roundi((data[6]-f)*65536.),0,65535) if u.car>=0 else 0

func replay_pose():
    var buf=PackedFloat32Array()
    for id in units:
        var u=units[id]
        if not u.ready:continue
        if u.car>=0:u.pos=city.cars[u.car].position
        var f=int(u.bent)+int(u.empty)*2+int(u.air)*4+int(u.fast)*8
        f+=u.seat_pose/65536.
        buf.append_array(PackedFloat32Array([id>>16,id&65535,u.pos.x,u.pos.y,u.pos.z,u.yaw,u.pitch,u.speed,f]))
    return buf

func body_record(b):
    var q=b.basis.get_rotation_quaternion()
    return [b.idx,b.position.x,b.position.y,b.position.z,q.x,q.y,q.z,q.w]

func car_record(c):
    return [c.idx,c.position.x,c.position.y,c.position.z,c.rotation.y,c.speed,c.wheel,float(c.brake)]

func npc_packet():
    var ret=PackedFloat32Array()
    for a in crowd:
        var pos=a.rig.hip_world() if a.hp==0 else a.position
        ret.append_array(PackedFloat32Array([pos.x,pos.y,pos.z,a.rotation.y,a.pace,a.state]))
    return ret

func send_world(id):
    if not units.has(id):return
    link.direct(id,"roster_size",[crowd.size(),arrivals])
    var taken=[]
    var broken=[]
    var people=[]
    var ranks=[]
    for j in city.treasures.size():
        if city.treasures[j][2]:taken.append(j)
    for j in city.panes.size():
        if city.panes[j][2]>0.:broken.append(j)
    for a in crowd:
        if a.rig.flail:people.append([a.idx,a.rig.hip_world(),a.hp])
    for uid in units:
        var u=units[uid]
        if uid!=id:link.direct(id,"loadout",[uid,u.popper])
        ranks.append([uid,u.score,u.xp,u.car,u.role,u.hold,u.bench,u.pos,u.yaw,u.hp,u.max_hp])
    link.direct(id,"baseline",[taken,broken,people,ranks,ducks,env.hour,time_left,found.keys()])
    for car in city.cars:
        if car.cargo>=0:link.direct(id,"cargo",[car.idx,car.cargo])
    if round_mode==Prefs.MIDNIGHT:link.direct(id,"progress",[day_number,popped,stored])
    link.direct(id,"patrol_state",patrol.snapshot())
    if patrol.restart_at>=0.:link.direct(id,"caught",[patrol.reason])
    for index in barrel_returns:link.direct(id,"spent",[index])
    send_fixtures(0,id)
    for offset in range(0,city.props.size(),23):
        var data=PackedFloat32Array()
        for i in range(offset,mini(offset+23,city.props.size())):data.append_array(PackedFloat32Array(body_record(city.props[i])))
        link.direct(id,"initial_props",[data])
    for offset in range(0,city.cars.size(),22):
        var data=PackedFloat32Array()
        for i in range(offset,mini(offset+22,city.cars.size())):data.append_array(PackedFloat32Array(car_record(city.cars[i])))
        link.direct(id,"initial_cars",[data])
    if finished:link.direct(id,"finish",[])

func send_fixtures(frame,peer=0):
    # Late joiners get the entire wreckage once. Moving pieces use the same
    # compact transform format as props, with sparse corrections after sleep.
    var data=PackedFloat32Array()
    var channel=100
    for b in city.fallen.values():
        if not peer:
            if not b.sleeping:b.dirty=6
            if b.dirty<=0 and frame%120!=(b.idx%60)*2:continue
            b.dirty=maxi(0,b.dirty-1)
        data.append_array(PackedFloat32Array(body_record(b)))
        if data.size()>=208:
            if peer:link.direct(peer,"initial_fixtures",[data])
            else:link.send_stream(channel,data)
            data=PackedFloat32Array()
            channel+=1
    if data.is_empty():return
    if peer:link.direct(peer,"initial_fixtures",[data])
    else:link.send_stream(channel,data)

func apply_fixtures(buf,initial=false):
    if buf.size()%8!=0:return
    for i in range(0,buf.size(),8):
        var idx=int(buf[i])
        if idx<0 or idx>=city.fixtures.size():continue
        var b=city.fixtures[idx]
        if not b.broken and not initial:continue
        var pos=Vector3(buf[i+1],buf[i+2],buf[i+3])
        var q=Quaternion(buf[i+4],buf[i+5],buf[i+6],buf[i+7])
        var tr=Transform3D(Basis(q.normalized()),pos)
        if initial:
            b.detach(true)
            b.transform=tr
            b.draw_parts()
        b.stream(tr)

func send_tick(frame):
    if menu_mode:return
    link.send_stream(0,replay_pose())
    if frame%2==0:
        var people=npc_packet()
        link.send_stream(1,people.slice(0,300))
        for offset in range(300,people.size(),300):
            link.send_stream(4+offset/300,people.slice(offset,offset+300))
        if patrol.visible:link.send_stream(4,patrol.packet())
        if not city.fallen.is_empty():send_fixtures(frame)
    var car_buf=PackedFloat32Array()
    for car in city.cars:
        if car.driver!=0 or car.passenger!=0 or car.active or car.dirty>0. or (car.moved and frame%64==car.idx%64):
            car_buf.append_array(PackedFloat32Array(car_record(car)))
            car.dirty=maxf(0.,car.dirty-.042)
    if not car_buf.is_empty():link.send_stream(2,car_buf)
    if frame%3==0:
        var data=PackedFloat32Array()
        var channel=10
        for b in city.props:
            if not b.active:continue
            if not b.sleeping or b.held_by:
                net_dirty[b.idx]=8
            if net_dirty.get(b.idx,0)>0 or frame%117==(b.idx%39)*3:
                data.append_array(PackedFloat32Array(body_record(b)))
                net_dirty[b.idx]=net_dirty.get(b.idx,0)-1
                if data.size()>=208:
                    link.send_stream(channel,data)
                    data=PackedFloat32Array()
                    channel+=1
        if not data.is_empty():link.send_stream(channel,data)
    if frame%23==0:link.send_stream(3,PackedFloat32Array([env.hour,time_left]))

func accept_stream(packet,buf):
    if menu_mode:return
    net_events+=1
    match packet:
        0:
            if buf.size()%9!=0:return
            for i in range(0,buf.size(),9):
                var id=(int(buf[i])<<16)|int(buf[i+1])
                if id!=link.me:receive_pose(id,buf.slice(i+2,i+9),false)
        1,5,6,7,8,9:
            var start=0 if packet==1 else (packet-4)*50
            if buf.size()%6 or start+buf.size()/6>crowd.size():return
            for i in range(0,buf.size(),6):
                var a=crowd[start+i/6]
                a.net_pos=Vector3(buf[i],buf[i+1],buf[i+2])
                a.net_speed=buf[i+4]
                if not a.rig.flail and (not a.officer or patrol.suspect):
                    if a.net_pos.distance_squared_to(a.position)>80.:a.position=a.net_pos
                    a.net_yaw=buf[i+3]
                    a.state=int(buf[i+5])
        2:apply_cars(buf)
        4:patrol.receive(buf)
        3:
            if buf.size()==2:
                if absf(env.hour-buf[0])>.033:env.hour=buf[0]
                time_left=buf[1]
        _:
            if packet>=100:apply_fixtures(buf)
            else:apply_props(buf)

func apply_cars(buf):
    if buf.size()%8!=0:return
    for i in range(0,buf.size(),8):
        var idx=int(buf[i])
        if idx<0 or idx>=city.cars.size():continue
        var position3=Vector3(buf[i+1],buf[i+2],buf[i+3])
        var tr=Transform3D(Basis(Vector3.UP,buf[i+4]),position3)
        city.cars[idx].remote(tr,buf[i+5],buf[i+6],buf[i+7]>.5)

func apply_props(buf):
    if buf.size()%8!=0:return
    for i in range(0,buf.size(),8):
        var idx=int(buf[i])
        if idx<0 or idx>=city.props.size():continue
        var pos=Vector3(buf[i+1],buf[i+2],buf[i+3])
        var q=Quaternion(buf[i+4],buf[i+5],buf[i+6],buf[i+7])
        if q.length_squared()>.2:city.props[idx].stream(Transform3D(Basis(q.normalized()),pos))

func nearest_actor(at):
    if menu_mode or units.is_empty():return null
    var best=null
    var d=300.
    for u in units.values():
        if not u.ready or (u.empty and u.car<0):continue
        var m=at.distance_squared_to(u.pos)
        if m<d:
            d=m
            best=u.pos
    return best

func peaceful(at):
    for u in units.values():
        if u.pos.distance_squared_to(at)<.1:return u.empty and u.car<0
    return false

func recovered(idx,where):
    if link.hosting():link.distribute("wake",[idx,where],false)

func voice_event(k,line):
    if link.hosting():link.distribute("speak",[k,line],false)

func hand_target(id):
    if not units.has(id):return null
    if id==link.me:return player.cam.global_position-player.cam.global_basis.z*2.12-Vector3.UP*.29
    var u=units[id]
    return u.pos+Vector3.UP*(.79 if u.bent else 1.38)-Basis.from_euler(Vector3(u.pitch,u.yaw,0)).z*2.12

func drop(id,force=Vector3.ZERO):
    if not units.has(id):return
    var u=units[id]
    if u.hold<0:return
    var power=15.*(1.+.2*u.levels[2])
    if u.hold>=city.props.size():
        var index=u.hold-city.props.size()
        var push=force.normalized()*power+Vector3.UP*3. if force.length_squared()>.2 else Vector3.ZERO
        link.distribute("release_body",[index,push])
        link.distribute("hand",[id,-1])
        return
    var b=city.props[u.hold]
    net_dirty[b.idx]=20
    b.held_by=0
    b.collision_mask=95
    if force.length_squared()>.2:
        b.toss(force.normalized(),power,id)
        b.armed=b.kind=="drum"
    u.hold=-1
    link.distribute("hand",[id,-1])

func server_exit(id):
    if not units.has(id):return
    var u=units[id]
    if u.car<0:return
    var car=city.cars[u.car]
    var exit_at=car.exit_pos()
    var promote=car.passenger if car.driver==id else 0
    link.distribute("seat",[id,-1,0,exit_at,car.rotation.y])
    if promote and units.has(promote):
        link.distribute("seat",[promote,car.idx,0,car.position,car.rotation.y])

func car_shot_origin(ride,side):
    return ride.global_transform*Vector3(.39 if side==1 else -.39,ride.roof_height()+.323,-.14)

func player_look(u):
    return -Basis.from_euler(Vector3(u.pitch,u.yaw,0)).z

func eye(u):
    if u.car>=0:return car_shot_origin(city.cars[u.car],u.role)
    return u.pos+Vector3.UP*(.992 if u.bent else 1.669)

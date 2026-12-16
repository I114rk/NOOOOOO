extends "res://scripts/players.gd"

func announce(s):
    hud_note=s
    note_left=2.24

func captioned(s,_p,_id):
    caption=s
    cap_left=1.36

func add_points(n,message,id=1,air=false):
    if not link.authority() or not units.has(id) or finished or menu_mode:return
    var u=units[id]
    u.chain=mini(12,u.chain+1 if u.until>game_clock else 1)
    u.until=game_clock+4.2
    var gain=maxi(1,roundi(n*.1*(1.+u.levels[3]*.25)))*(3 if air else 1)
    u.score+=n*u.chain
    u.xp+=gain
    link.distribute("award",[id,u.score,u.xp,u.chain,n*u.chain,gain,air,message])

func midnight_tick():
    if popped>=GOAL and stored>=STOWED:
        link.distribute("finish",[Prefs.WIN_XP])
        return
    # Add a new citizen away from players, leaving existing bodies intact.
    if game_clock<next_arrival or arrivals.size()>=mini(popped,GOAL-city.locals.size()):return
    next_arrival=game_clock+.65
    for j in city.locals.size():
        var index=(arrivals.size()*13+j)%city.locals.size()
        var point=city.locals[index]
        if units.values().any(func(u):return u.pos.distance_squared_to(point)<225.):continue
        if crowd.any(func(a):return a.visible and a.hp and a.position.distance_squared_to(point)<4.):continue
        link.distribute("arrival",[crowd.size(),index])
        break

func tick_round():
    if round_mode==Prefs.MIDNIGHT and patrol.restart_at<0.:midnight_tick()
    for i in barrel_returns.keys():
        if game_clock>=barrel_returns[i] and pane_clear(city.props[i].initial.origin):
            barrel_returns.erase(i)
            link.distribute("new_barrel",[i])
    for i in duck_returns.keys():
        if game_clock>=duck_returns[i]:
            duck_returns.erase(i)
            link.distribute("duck_return",[i])
    for id in units:
        var u=units[id]
        if not u.hp:u.healing=0
        if u.healing and game_clock>=u.heal_at:
            var gain=mini(5,mini(u.healing,u.max_hp-u.hp))
            u.heal_at=game_clock+.5
            u.healing-=gain
            if gain:link.distribute("health",[id,u.hp+gain,u.max_hp])
            if u.hp>=u.max_hp:u.healing=0
        if u.hp==0 and game_clock>=u.respawn:
            relocate(id,city.spawns[u.uid],0.)
            u.safe_until=game_clock+2.
            link.distribute("health",[id,u.max_hp,u.max_hp])

func damage_for(u,melee,distance):
    var base=15. if melee else clampf(100.-(distance-8.)*3.,12.,100.)
    if not melee and u.popper!=0:base=55. if u.popper==1 else 28.
    return roundi(base*(1.+.25*u.levels[0]))

func harm_player(id,amount,source):
    if not link.authority() or not link.pvp or id==source or not units.has(id):return
    var u=units[id]
    if u.hp<=0 or u.safe_until>game_clock:return
    var left=maxi(0,u.hp-amount)
    if left==0:
        if u.hold>=0:drop(id)
        if u.car>=0:server_exit(id)
        if u.bench>=0:link.distribute("sit",[id,-1])
        u.respawn=game_clock+3.
    link.distribute("health",[id,left,u.max_hp])
    add_points(150 if not left else 15,"PvP",source)

func fixture_hit(body,point,normal,approach,car):
    if not link.authority() or menu_mode or finished:return 0.
    var impact=maxf(0.,-approach.dot(normal))
    var resistance=body.threshold()*(.81 if car.van else 1.)
    if body.broken or impact<resistance:return 0.
    var direction=(approach.normalized()-normal*.7).slide(Vector3.UP).normalized()
    link.distribute("break_fixture",[body.idx,point,impact])
    body.strike(direction,impact,point,car)
    return clampf((body.mass/340.+.06)*resistance/impact,.035,.43)

const BURST_DAMAGE=[400,300,200,100,50]
const BURST_RADIUS=15.

func burst_damage(spot,center):
    var distance=spot.distance_to(center)
    if distance>BURST_RADIUS:return 0
    if distance>.01:
        var ray=PhysicsRayQueryParameters3D.create(spot,center,65)
        if get_world_3d().direct_space_state.intersect_ray(ray):return 0
    var band=maxi(0,ceili(distance*BURST_DAMAGE.size()/BURST_RADIUS)-1)
    return BURST_DAMAGE[band]

func burst(index,spot,source,epoch):
    if not link.authority() or menu_mode or finished or epoch!=link.epoch:return
    var barrel=city.props[index]
    if not barrel.active or barrel.kind!="drum":return
    if barrel.held_by:drop(barrel.held_by)
    barrel_returns[index]=game_clock+25.
    link.distribute("burst",[index,spot])
    net_dirty.erase(index)
    for a in crowd:
        if not a.hp:continue
        var center=a.rig.hip_world() if a.rig.flail else a.position+Vector3.UP
        var amount=burst_damage(spot,center)
        if amount>0:
            var dir=spot.direction_to(center)
            bonk(a.idx,dir if dir!=Vector3.ZERO else Vector3.UP,source,"Бум!",false,false,null,amount)
    if link.pvp:
        for id in units:
            var u=units[id]
            var center=eye(u) if u.car>=0 else u.pos+Vector3.UP*(.65 if u.bent else 1.)
            var amount=burst_damage(spot,center)
            if amount>0:harm_player(id,amount,source)
    for b in city.props:
        var diff=b.position-spot
        if b.active and not b.held_by and diff.length()<5.:
            b.toss(diff.normalized(),10.,source)
            net_dirty[b.idx]=22

func bonk(id,dir,source=1,message="В полёт!",air=false,melee=false,where=null,damage=0):
    if menu_mode or not link.authority() or id<0 or id>=crowd.size():return
    var a=crowd[id]
    if not a.visible or a.hp==0 or (a.rig.flail and damage==0):return
    if a.officer and not damage:return
    if damage>0:
        a.hp=maxi(0,a.hp-damage)
        if a.hp>0:
            a.hush=0.
            a.panic(units[source].pos if units.has(source) else a.position-dir,true)
            add_points(15,"%d HP"%a.hp,source,air)
            return
    var force=Vector3(dir.x,0,dir.z).normalized()*(5.6 if melee else 9.2)+Vector3.UP*(5.6 if melee else 7.)
    var hit=where if where!=null else a.position+Vector3.UP*1.14
    link.distribute("rag",[id,a.position,force,hit,dir.normalized(),melee,a.hp])
    add_points(100,message,source,air)

func smash(id,p,dir,source=1,air=false):
    if not link.authority() or id<0 or id>=city.panes.size() or city.panes[id][2]>0.:return
    link.distribute("glass",[id,p,dir])
    add_points(45,"Сквозняк!",source,air)

func pane_clear(p):
    for u in units.values():
        if u.pos.distance_squared_to(p)<9.:return false
    return true

func restore_pane(i):link.distribute("restore",[i])

func record_local():
    if units.has(link.me):receive_pose(link.me,pose_data(),false)

func player_shot(origin,dir,ads,melee=false):
    if not link.live or finished:return
    record_local()
    var in_car=drive_id>=0
    var flags=int(ads)+int(player.jumping and not in_car)*2+int(player.sprinting and not in_car)*4+int(melee)*8
    var hue=player.gun.spout.global_position
    if in_car:hue=origin+dir*.6
    if not melee:
        fx.spray(hue,dir,"pop",29,.83)
        fx.spray(hue,Vector3.UP,"puff",9,.78)
    link.request(SHOOT,flags,0,origin,dir)

func host_shot(id,flags,origin,dir):
    var u=units[id]
    var melee=bool(flags&8)
    var style=Prefs.POPPERS[u.popper]
    if game_clock-u.last_fire<(.292 if melee else style.interval*.78) or u.hold>=0 or u.bench>=0:return
    if dir.length_squared()<.85 or dir.length_squared()>1.16 or u.car>=0 and melee:return
    if u.car>=0:origin=eye(u)
    elif origin.distance_to(eye(u))>2.65:return
    if u.car<0:
        var trace=PhysicsRayQueryParameters3D.create(eye(u),origin,65)
        if trace.from.distance_squared_to(trace.to)>.05 and not get_world_3d().direct_space_state.intersect_ray(trace).is_empty():origin=eye(u)
    u.last_fire=game_clock
    dir=dir.normalized()
    var ads=bool(flags&1) and not melee
    var air=bool(flags&2) and u.car<0
    var movement=(1. if flags&4 else 0.)+(1.42 if air else 0.)
    var jitter=Vector2.from_angle(randf()*TAU)*randf_range(.006,.039)*movement
    var spread=(.039 if ads else .083)+.062*movement
    spread*=style.spread
    if melee:
        spread=.276
        jitter=Vector2.ZERO
    var basis=Basis.looking_at(dir,Vector3.UP if absf(dir.y)<.999 else Vector3.RIGHT)
    var objects={}
    var drums=[]
    var contact=Vector3.ZERO
    var normal=Vector3.ZERO
    var success=false
    var shots=9 if melee else style.rays
    for i in shots:
        var off=jitter+Vector2.from_angle(i*2.39)*sqrt(i/float(maxi(1,shots-1)))*spread
        var vec=(dir+basis.x*off.x+basis.y*off.y).normalized()
        var q=PhysicsRayQueryParameters3D.create(origin,origin+vec*(2.14 if melee else 62.),71)
        if u.car>=0:q.exclude=[city.cars[u.car].get_rid()]
        var result=get_world_3d().direct_space_state.intersect_ray(q)
        if link.pvp:
            var nearest=origin.distance_to(result.position if result else q.to)
            var victim=0
            for other in units.values():
                if other.id==id or not other.ready or not other.hp:continue
                var top=eye(other)
                var low=top-Vector3.UP*(.46 if other.bent or other.car>=0 else 1.28)
                var points_on_lines=Geometry3D.get_closest_points_between_segments(origin,q.to,low,top)
                var distance=origin.distance_to(points_on_lines[0])
                if distance<nearest and points_on_lines[0].distance_to(points_on_lines[1])<.36:
                    victim=other.id
                    nearest=distance
            if victim:
                if not objects.has(victim):
                    objects[victim]=true
                    harm_player(victim,damage_for(u,melee,nearest),id)
                if melee:break
                continue
        if result.is_empty():continue
        var obj=result.collider
        if objects.has(obj):continue
        objects[obj]=true
        if normal==Vector3.ZERO:
            contact=result.position
            normal=result.normal
        if obj.has_meta("npc"):
            bonk(obj.get_meta("npc"),dir,id,"Кулак удачи!" if melee else "В полёт!",air,melee,result.position,damage_for(u,melee,origin.distance_to(result.position)))
            success=true
        elif obj.has_meta("pane"):
            smash(obj.get_meta("pane"),result.position,dir,id,air)
            success=true
        elif obj is RigidBody3D and obj.has_method("toss"):
            if not obj.active:continue
            if obj.kind=="drum" and not melee:
                drums.append([obj.idx,obj.position])
                continue
            if obj.held_by:drop(obj.held_by)
            obj.toss(dir,8.5 if melee else 13.,id)
            net_dirty[obj.idx]=22
            add_points(25,"Есть контакт!",id,air)
            success=true
        if melee and success:break
    link.distribute("pop",[id,origin,dir,contact,normal,melee])
    for drum in drums:burst(drum[0],drum[1],id,link.epoch)
    for a in crowd:
        if a.position.distance_squared_to(origin)<(43. if melee else 635.):a.panic(origin,true)

func authorize(id,op,a,b,p,dir):
    if menu_mode or not link.authority() or not units.has(id) or finished:return
    var u=units[id]
    if id==link.me:record_local()
    if op==PERK:
        if a<4 or a>7 or b<1 or b>3 or b!=u.levels[a-4]+1:return
        u.levels[a-4]=b
        if a==5:link.distribute("health",[id,u.hp+25 if u.hp else 0,u.max_hp+25])
        return
    if not u.ready or not u.hp:return
    match op:
        FOOD:
            if a<0 or a>=MEALS.size():return
            var meal=MEALS[a]
            var gain=mini(meal.hp,u.max_hp-u.hp-u.healing)
            if gain<=0 or u.xp<meal.price:
                link.direct(id,"meal",[id,u.xp,0 if gain<=0 else -1])
                return
            u.healing+=gain
            link.distribute("meal",[id,u.xp-meal.price,gain])
        TRUNK:
            if a<0 or a>=city.cars.size() or u.car>=0 or u.bench>=0:return
            var car=city.cars[a]
            if not can_reach_trunk(car,eye(u)):return
            if car.cargo<0 and u.hold>=city.props.size():
                var index=u.hold-city.props.size()
                if crowd[index].carrier!=id:return
                link.distribute("hand",[id,-1])
                link.distribute("cargo",[a,index])
            elif car.cargo>=0 and u.hold<0:
                var index=car.cargo
                link.distribute("cargo",[a,-1])
                link.distribute("hand",[id,city.props.size()+index])
        SHOOT:host_shot(id,a,p,dir)
        GRAB:
            if a<0 or a>=city.props.size()+crowd.size() or u.car>=0 or u.hold>=0 or u.bench>=0:return
            if a>=city.props.size():
                var body=crowd[a-city.props.size()]
                if body.hp or body.carrier or not body.rig.flail:return
                var hip=body.rig.hip_world()
                if eye(u).distance_to(hip)>4.8:return
                if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye(u),hip,65)):return
                link.distribute("hand",[id,a])
                return
            var obj=city.props[a]
            if not obj.active or obj.held_by or obj.armed or eye(u).distance_squared_to(obj.position)>22.:return
            var q=PhysicsRayQueryParameters3D.create(eye(u),obj.position,65)
            if get_world_3d().direct_space_state.intersect_ray(q):return
            obj.held_by=id
            obj.collision_mask=67
            obj.sleeping=false
            link.distribute("hand",[id,a])
        DROP:drop(id,dir if a==1 else Vector3.ZERO)
        USE:
            if a<0 or a>=city.interactions.size() or u.hold>=0 or u.car>=0 or u.bench>=0:return
            var row=city.interactions[a]
            var k=row[0]
            var ref=row[4]
            var pos=city.cars[ref].position+Vector3.UP if k=="car" else row[1]
            if eye(u).distance_to(pos)>row[3]+1.1:return
            match k:
                "car":
                    var ride=city.cars[ref]
                    if ride.driver and ride.passenger:return
                    var seat=1 if ride.driver else 0
                    link.distribute("seat",[id,ref,seat,ride.position,ride.rotation.y])
                    if seat==0 and not u.stolen.has(ref):
                        u.stolen.append(ref)
                        add_points(60,"Угон века!  "+ride.label,id)
                    for npc in crowd:
                        if npc.position.distance_squared_to(ride.position)<220.:npc.panic(ride.position,true)
                "duck":
                    if city.treasures[ref][2]:return
                    var first=not found.has(ref)
                    duck_returns[ref]=game_clock+45.
                    link.distribute("collect",[id,ref,ducks+int(first)])
                    add_points(250,"Находка!",id)
                    if first and ducks==city.treasures.size():link.distribute("all_ducks",[])
                "bench":
                    for peer in units.values():
                        if peer.bench==ref:return
                    link.distribute("sit",[id,ref])
                "soda":
                    if game_clock<u.soda:return
                    u.soda=game_clock+10.
                    u.healing=mini(u.healing+25,u.max_hp-u.hp)
                    link.distribute("activate",[id,a])
                _:
                    if link.throttle(id,"activate"+str(a),520):link.distribute("activate",[id,a])
        EXIT_CAR:server_exit(id)
        GET_UP:
            if u.bench>=0:link.distribute("sit",[id,-1])
        BEEP:
            if u.car<0 or game_clock-u.last_horn<.476:return
            u.last_horn=game_clock
            var spot=city.cars[u.car].position
            link.distribute("horn",[spot])
            for npc in crowd:
                if npc.position.distance_squared_to(spot)<310.:npc.panic(spot,true)
        PING:
            if link.throttle(id,"pin",620) and absf(p.x)<=city.limit and absf(p.z)<=city.limit and p.y>=.0 and p.y<39.:
                link.distribute("ping",[id,p])
        RESCUE:
            if u.hold>=0:drop(id)
            if u.car>=0:server_exit(id)
            if u.bench>=0:link.distribute("sit",[id,-1])
            var start=city.spawns[u.uid]
            relocate(id,start,0.,true)

func activate(id,i):
    var a=city.interactions[i]
    var mine=id==link.me
    match a[0]:
        "soda":
            Sound.at("boop",a[1])
            if mine:
                player.boost=15.
                player.stamina=100.
                announce(Prefs.loc("Газировка · восстановление HP и ускорение на 15 с","Soda · healing and 15 s speed boost"))
        "radio":
            music_time=20.
            Sound.music.volume_db=-1.
            announce(Prefs.loc("Танцуют все!","Everybody dance!"))
            fx.spray(a[1]+Vector3.UP,Vector3.UP,"paper",90)
        "entry":
            Sound.at("door",a[1])
            Sound.say(8,a[1],28)
        "pose":
            if mine and DisplayServer.get_name()!="headless":
                capture_requested=true
                take_photo()
        "spring":
            if mine:player.force_jump(15.)
        "duck_boss":
            Sound.at("duck",a[1])
            fx.spray(a[1]+Vector3.UP,Vector3.UP,"paper",84)
            if mine:player.force_jump(12.)

func take_photo():
    ui.visible=false
    player.gun.visible=false
    player.hands.visible=false
    await RenderingServer.frame_post_draw
    if quitting:return
    var path="user://Duck_%s.png"%str(Time.get_unix_time_from_system()).replace(".","_")
    var err=get_viewport().get_texture().get_image().save_png(path)
    ui.visible=true
    player.gun.visible=not player.bare
    player.hands.visible=player.bare
    capture_requested=false
    if err==OK:announce(Prefs.loc("Фото сохранено в %APPDATA% / NEEEET","Photo saved to %APPDATA% / NEEEET"))

func receive_event(type,data):
    if menu_mode:return
    match type:
        "meal":
            if not units.has(data[0]):return
            units[data[0]].xp=data[1]
            if data[0]==link.me:
                xp=data[1]
                if data[2]>0:
                    Sound.ui("collect")
                    ui.note(Prefs.loc("Восстановление: +%d HP","Healing: +%d HP")%data[2])
                else:ui.note(Prefs.loc("Лечение не требуется","No healing needed") if not data[2] else Prefs.loc("Не хватает XP раунда","Not enough round XP"))
        "backup":announce(Prefs.loc("Едет подкрепление!","Backup is coming!"))
        "roster_size":
            if data.size()>1:arrivals=data[1].duplicate()
            ensure_crowd(data[0])
        "arrival":
            arrivals[data[0]]=data[1]
            ensure_crowd(data[0]+1)
        "progress":
            if data[0]>day_number:announce(Prefs.loc("День %d · Продолжаем!","Day %d · Keep going!")%data[0])
            day_number=data[0]
            popped=data[1]
            stored=data[2]
        "patrol_state":patrol.sync(data)
        "chase":patrol.begin_chase(data)
        "patrol_pop":
            var a=crowd[data[0]]
            a.rig.recoil=1.
            var from=a.position+Vector3.UP*1.28
            var dir=from.direction_to(data[1])
            Sound.at("blast",from,-4.,1.25)
            fx.spray(from+dir*.85,dir,"pop",28,.53)
            fx.spray(data[1]-dir*.48,-dir,"paper",15,.4)
            if link.me==data[2]:player.impact=.38
        "caught":
            patrol.restart_at=game_clock+2.6
            patrol.reason=data[0]
            Sound.ui("timeout")
        "cargo":
            var car=city.cars[data[0]]
            var storing=data[1]>=0
            var body=crowd[data[1] if storing else car.cargo]
            if round_mode==Prefs.MIDNIGHT and not body.officer:stored+=1 if storing else -1
            car.cargo=data[1]
            body.carrier=0
            body.hp=0
            body.visible=not storing
            body.rig.recover()
            body.velocity=Vector3.ZERO
            body.collision_layer=0
            body.get_node("Capsule").disabled=true
            if not storing:
                body.position=car.trunk()+car.basis.z*.56-Vector3.UP*.54
                body.throw_body(Vector3.ZERO)
            Sound.at("door",car.trunk(),-5.,.85)
        "break_fixture":
            var body=city.fixtures[data[0]]
            if body.broken:return
            body.detach(city.is_replica)
            Sound.at("metal",data[1],clampf(data[2]*.54-11.,-9.,1.),clampf(1.35-body.mass*.006,.73,1.3))
            fx.spray(data[1],Vector3.UP,"puff",16,.65)
            if body.lamp_index>=0:
                var bulb=body.initial*Vector3(0,4.81-2.28,1.24)
                Sound.at("glass",bulb,-9.)
                fx.spray(bulb,Vector3.DOWN,"glass",23,.92)
        "initial_fixtures":apply_fixtures(data[0],true)
        "health":
            if not units.has(data[0]):return
            var unit=units[data[0]]
            var old=unit.hp
            unit.hp=data[1]
            unit.max_hp=data[2]
            if not unit.hp and old>0:fx.spray(unit.pos+Vector3.UP,Vector3.UP,"paper",90)
            if data[0]==link.me:
                player.disabled=not unit.hp or paused or drive_id>=0 or sitting>=0
                if unit.hp<old:Sound.ui("bonk")
        "spent":city.props[data[0]].spent()
        "new_barrel":city.props[data[0]].reset()
        "burst":
            city.props[data[0]].spent()
            Sound.at("blast",data[1],1.,.63)
            fx.barrel_burst(data[1])
        "release_body":
            var body=crowd[data[0]]
            body.carrier=0
            if body.rig.flail and data[1]!=Vector3.ZERO:body.rig.launch(data[1])
        "duck_return":
            city.set_taken(data[0],false)
        "award":
            var id=data[0]
            if not units.has(id):return
            var u=units[id]
            u.score=data[1]
            u.xp=data[2]
            u.chain=data[3]
            if id==link.me:
                points=u.score
                xp=u.xp
                combo=u.chain
                combo_left=4.2
                xp_air=data[6]
                xp_last=data[5]
                xp_flash=1.65
                hit_left=.221
                Prefs.reward(0,xp_last)
                announce(Prefs.loc(data[7],"Nice one!")+"    +"+str(data[4]))
                if combo in [3,6,9,12]:Sound.ui("combo",-11.,1.+.025*combo)
        "loadout":
            var id=data[0]
            if not units.has(id):return
            units[id].popper=data[1]
            if avatars.has(id):avatars[id][1].style_pop(data[1])
        "pop":
            pop_effects+=1
            var id=data[0]
            if id==link.me and rider and drive_id>=0:rider.recoil=1.
            if id!=link.me:
                if avatars.has(id):avatars[id][1].recoil=1.
                if not data[5]:
                    Sound.at("blast",data[1],-2.,Prefs.POPPERS[units[id].popper].pitch if units.has(id) else 1.)
                    fx.spray(data[1]+data[2]*.94,data[2],"pop",30,.86)
                    fx.spray(data[1]+data[2]*.94,Vector3.UP,"puff",9,.73)
            if data[4]!=Vector3.ZERO:
                fx.spray(data[3],data[4],"paper",11 if data[5] else 21)
                if data[5]:Sound.at("card",data[3],-5.)
        "rag":
            var a=crowd[data[0]]
            if a.rig.flail and data[6]!=0:return
            if round_mode==Prefs.MIDNIGHT and not a.officer and not data[6]:popped+=1
            a.hp=data[6]
            if not a.rig.flail:a.position=data[1]
            a.throw_body(data[2])
            Sound.at("bonk",a.position,-3.,randf_range(.79,1.2))
            if Prefs.cfg.blood:fx.splashes.impact(data[3],data[4],a,data[5])
            else:fx.spray(a.position+Vector3.UP)
        "wake":
            var a=crowd[data[0]]
            a.net_pos=data[1]
            a.wake(data[1])
        "speak":
            var a=crowd[data[0]]
            a.speech=1.
            Sound.say(a.idx,a.rig.hip_world()+Vector3.UP*.71,data[1],true)
        "glass":
            city.set_broken(data[0],true)
            Sound.at("glass",data[1])
            fx.spray(data[1],data[2],"glass",43)
        "restore":city.set_broken(data[0],false)
        "collect":
            if city.treasures[data[1]][2]:return
            city.set_taken(data[1],true)
            found[data[1]]=true
            ducks=data[2]
            guidance=0.
            Prefs.reward(1,0)
            Sound.ui("collect",-8.)
            fx.spray(city.treasures[data[1]][1],Vector3.UP,"paper",38)
            announce(Prefs.loc("В копилку +1 утка","Duck bank +1")+"   •   "+str(ducks)+"/"+str(city.treasures.size()))
        "all_ducks":
            Sound.ui("victory",-3.)
            announce(Prefs.loc("Все утки найдены!","All ducks collected!"))
            note_left=6.
        "activate":activate(data[0],data[1])
        "goal":
            fx.spray(data[0],Vector3.UP,"paper",90)
            Sound.at("victory",data[0],-5.)
        "horn":Sound.at("horn",data[0],-2.)
        "seat":seat_event(data[0],data[1],data[2],data[3],data[4])
        "hand":
            if data[1]>=city.props.size():crowd[data[1]-city.props.size()].carrier=data[0]
            if units.has(data[0]):units[data[0]].hold=data[1]
            if data[0]==link.me:
                held_id=data[1]
                if held_id>=0:Sound.ui("latch")
        "teleport":
            units[link.me].revision=data[2]
            player.position=data[0]
            player.rotation.y=data[1]
            player.velocity=Vector3.ZERO
            player.pitch=0.
            player.jumping=false
            if data[3]:announce(Prefs.loc("Снова на площади!","Back at the square!"))
        "ping":
            if units.has(data[0]):
                team_point=data[1]
                team_time=32.
                team_label=units[data[0]].tag if data[0]!=link.me else Prefs.loc("Моя метка","My pin")
                Sound.ui("hover",-9.)
        "sit":
            if not units.has(data[0]):return
            var u=units[data[0]]
            var index=data[1]
            var row=city.seats[index if index>=0 else u.bench]
            u.revision=(u.revision+1)%256
            u.bench=index
            u.pos=row[0] if index>=0 else row[3]+Vector3.UP*.08
            if data[0]==link.me:
                sitting=index
                player.position=u.pos
                player.rotation.y=row[1]
                player.pitch=0.
                player.disabled=paused or index>=0
                player.at_wheel=index>=0
                player.velocity=Vector3.ZERO
                player.collision_layer=0 if index>=0 else 8
                player.collision_mask=0 if index>=0 else 67
                player.cam.position.y=1.25 if index>=0 else 1.67
                player.cam.rotation=Vector3.ZERO
                player.throw_cd=.26
                player.gun.visible=index<0 and not player.bare
                player.hands.visible=index<0 and player.bare
        "finish":
            if finished:return
            finished=true
            if Prefs.server:return
            if round_mode==Prefs.MIDNIGHT and not data.is_empty():
                win_xp=Prefs.WIN_XP
                Prefs.cfg.lvl_xp+=win_xp
            player.disabled=true
            Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
            Sound.ui("victory" if points>0 else "timeout")
            Prefs.cfg.records[0]=maxi(Prefs.cfg.records[0],points)
            Prefs.save()
            ui.open("result")
        "baseline":
            for j in data[0]:city.set_taken(j,true)
            for j in data[1]:city.set_broken(j,true)
            for pair in data[2]:
                var npc=crowd[pair[0]]
                npc.visible=true
                npc.hp=pair[2]
                npc.position=pair[1]-Vector3.UP*.78
                npc.throw_body(Vector3.ZERO)
            var ranked=data[3].duplicate()
            ranked.sort_custom(func(a,b):return a[4]<b[4])
            for row in ranked:
                if not units.has(row[0]):continue
                var u=units[row[0]]
                u.score=row[1]
                u.xp=row[2]
                u.pos=row[7]
                u.yaw=row[8]
                if row[3]>=0:seat_event(row[0],row[3],row[4],row[7],row[8])
                u.hold=row[5]
                if u.hold>=city.props.size():crowd[u.hold-city.props.size()].carrier=row[0]
                u.bench=row[6]
                u.hp=row[9]
                u.max_hp=row[10]
            ducks=data[4]
            for index in data[7]:found[index]=true
            var fixed_hour=0. if round_mode==Prefs.MIDNIGHT else link.room_hour
            env.set_time(data[5] if link.room_cycle else fixed_hour,link.room_cycle)
            env.hour=data[5]
            time_left=data[6]
        "initial_cars":apply_cars(data[0])
        "initial_props":apply_props(data[0])

func seat_event(id,idx,role,where,yaw):
    if not units.has(id):return
    var u=units[id]
    u.revision=(u.revision+1)%256
    if u.car>=0:
        var old=city.cars[u.car]
        if old.passenger==id:old.passenger=0
        if old.driver==id:old.drive(0)
    u.car=idx
    u.role=role
    u.pos=where
    u.yaw=yaw
    u.pose_time=-1.
    if idx<0:
        if id==link.me:detach_local(where,yaw)
        return
    var car=city.cars[idx]
    if role==0:car.drive(id)
    else:car.passenger=id
    if id!=link.me:return
    var switch=drive_id==idx
    drive_id=idx
    passenger=role==1
    driving_since=0.
    cam_pan=Vector2.ZERO
    player.at_wheel=true
    player.disabled=true
    player.velocity=Vector3.ZERO
    player.collision_layer=0
    player.collision_mask=0
    player.visible=false
    player.jumping=false
    player.sprinting=false
    player.dispersion=0.
    if not switch:
        hood=passenger
        if not rider:
            rider=Cast.new()
            stage.add_child(rider)
            rider.create(32+units[id].uid,true)
            rider.style_pop(units[id].popper)
            rider.scale=Vector3.ONE*.864
        player.gun.reparent(riding,false)
        # Keep the camera model clear of the roof when looking down.
        player.gun.scale=Vector3.ONE*.52
        player.gun.hold=0.
        player.gun.visible=not player.bare
        riding.make_current()
    ride_camera(.33)
    Sound.at("horn",car.position,-7.,1.32)
    announce(Prefs.loc("Стрелок • мышь и ЛКМ","Passenger • mouse and fire") if passenger else Prefs.loc("За рулём • WASD","Driving • WASD"))

func detach_local(where,yaw):
    if rider:rider.visible=false
    if drive_id>=0 and player.gun.get_parent()==riding:
        player.gun.reparent(player.cam,false)
        player.gun.scale=Vector3.ONE
    drive_id=-1
    passenger=false
    player.at_wheel=false
    player.set_active(true)
    player.position=where
    player.rotation.y=yaw
    player.pitch=0.
    player.press_cd=.28
    player.throw_cd=.26
    player.disabled=paused
    player.velocity=Vector3.ZERO
    player.jumping=false
    player.gun.visible=not player.bare
    player.gun.hold=0.

func ride_camera(dt):
    var car=city.cars[drive_id]
    var focus=car.position+Vector3.UP*(car.roof_height()+.407)
    var spin=car.rotation.y+cam_pan.x
    var first=hood or (Input.is_action_pressed("aim") and not paused)
    var orbit=Basis.from_euler(Vector3(-.295+cam_pan.y,spin,0.))
    var off=orbit*Vector3(0,0,6.18+absf(car.speed)*.054)
    var head=focus+off
    var ray=PhysicsRayQueryParameters3D.create(focus,head,65,[car.get_rid()])
    var contact=get_world_3d().direct_space_state.intersect_ray(ray)
    if contact:
        var high=off.normalized().lerp(Vector3.UP,.46).normalized()
        ray.to=focus+high*off.length()
        var high_contact=get_world_3d().direct_space_state.intersect_ray(ray)
        var near=contact.position+contact.normal*.33
        var far=high_contact.position+high_contact.normal*.33 if high_contact else ray.to
        head=far if near.distance_to(focus)<3.74 and far.distance_to(focus)>near.distance_to(focus)+.86 else near
    if first:
        var side=.39 if passenger else -.39
        riding.global_position=car.global_transform*Vector3(side,car.roof_height()+.463,-.36)
        riding.rotation=Vector3(cam_pan.y-.065,spin,0.)
    else:
        riding.global_position=riding.global_position.lerp(head,1.-exp(-dt*21.))
        if riding.global_position.distance_to(focus)>.013:
            riding.look_at(focus-orbit.z*1.31+Vector3.UP*.45)
    player.gun.visible=first and not player.bare
    player.gun.pose(dt,0.,clock*5.,Input.is_action_pressed("aim") and not paused,0.)
    if rider:
        rider.empty_hands=player.bare
        rider.position=car.seat_center(int(passenger))
        rider.rotation.y=spin
        rider.visible=not first and rider.position.distance_squared_to(riding.position)>5.
        rider.seat_pose=player.gun.seat_pose()
        if rider.visible:rider.animate(minf(dt,.04),0.,false,false,0,link.voice.talking,cam_pan.y)
    riding.fov=Prefs.cfg.fov+absf(car.speed)*.29-player.gun.aim*17.

func ride_fire():
    if drive_id<0:return
    var car=city.cars[drive_id]
    var view=-riding.global_basis.z
    var ray=PhysicsRayQueryParameters3D.create(riding.global_position,riding.global_position+view*67.,71,[car.get_rid()])
    var contact=get_world_3d().direct_space_state.intersect_ray(ray)
    var aim_point=contact.position if contact else ray.to
    var origin=car_shot_origin(car,int(passenger))
    var dir=(aim_point-origin).normalized()
    if not hood and not Input.is_action_pressed("aim") and dir.dot(view)<-.13:dir=view
    player_shot(origin,dir,Input.is_action_pressed("aim"))

func control_ride(dt):
    var car=city.cars[drive_id]
    driving_since+=dt
    prompt=Prefs.keyname("interact")+Prefs.loc("   Выйти","   Exit")
    player.position=car.position
    if Input.is_action_just_pressed("interact") and driving_since>.33:
        link.request(EXIT_CAR)
        return
    if Input.is_action_just_pressed("camera"):
        hood=not hood
        cam_pan=Vector2.ZERO
        ride_camera(.6)
    if Input.is_action_just_pressed("horn") and horn_cd<=0.:
        horn_cd=.49
        link.request(BEEP)
    if Input.is_action_just_pressed("duck") or (Input.is_action_just_pressed("swap") and not Input.is_action_just_pressed("camera")):
        player.fists(not player.bare)
    if Input.is_action_just_pressed("use_fist"):player.fists(true)
    if Input.is_action_just_pressed("use_gun"):player.fists(false)
    if not player.bare:
        if Input.is_action_just_pressed("reload"):player.gun.reload()
        if Input.is_action_just_pressed("inspect"):player.gun.peek()
        if driving_since>.25 and Input.is_action_pressed("blast") and player.gun.fire():ride_fire()
    player.gun.physics(dt)
    if Input.is_action_just_pressed("ping"):ping_here()
    if not passenger and link.authority():car.input_state(Input.get_vector("west","east","north","south"),Input.is_action_pressed("jump"))
    if absf(car.speed)>2. and not passenger and not hood and not Input.is_action_pressed("aim") and not Input.is_action_pressed("blast") and Prefs.pad_look(dt)==Vector2.ZERO:
        cam_pan=cam_pan.lerp(Vector2.ZERO,1.-exp(-dt*1.41))

func car_contacts(car,dir,speed):
    var source=car.driver if car.driver else car.pushed_by
    if not link.authority() or not source:return
    for a in crowd:
        if not a.visible or a.rig.flail:continue
        var local=car.to_local(a.position)
        if absf(local.x)<1.224 and absf(local.z)<2.438 and absf(local.y)<1.93:
            if speed>3.1:bonk(a.idx,dir,source,"Страховой случай!",false,false,null,100)
            else:a.panic(car.position)
        elif local.length_squared()<68. and a.fright<.6:a.panic(car.position)
    for b in city.props:
        if not b.active or b.held_by or b.immunity>0.:continue
        var d=car.to_local(b.position)
        if absf(d.x)<1.26 and absf(d.z)<2.564 and absf(d.y)<1.69:
            b.toss((dir+Vector3.UP*.13).normalized(),minf(24.,speed+4.),source)
            Sound.at("card",b.position,-9.,1.13)

func ping_here():
    var d=1000.
    for i in city.treasures.size():
        if ducks<city.treasures.size() and found.has(i):continue
        var a=city.treasures[i]
        if not a[2] and a[1].distance_to(player.position)<d:
            d=a[1].distance_to(player.position)
            marker_at=a[1]+Vector3.UP*.66
    guidance=12. if d<999 else 0.
    ping_text=Prefs.loc("Утка","Duck")
    announce(Prefs.loc("До утки %d м","Duck %d m away")%roundi(d) if d<999 else Prefs.loc("Утки скоро вернутся!","Ducks will return soon!"))

func team_pin(spot):
    if not link.live or menu_mode or finished:return
    var now=Time.get_ticks_msec()
    if now-team_last<700:return
    team_last=now
    var x=clampf(spot.x,-city.limit+.5,city.limit-.5)
    var z=clampf(spot.y,-city.limit+.5,city.limit-.5)
    link.request(PING,0,0,Vector3(x,.79,z))

func rescue():link.request(RESCUE)

func can_reach_trunk(car,at):
    if absf(car.speed)>.8 or car.shove.length()>.8 or car.to_local(at).z<1.6:return false
    if at.distance_squared_to(car.trunk())>7.84:return false
    var ray=PhysicsRayQueryParameters3D.create(at,car.trunk(),65,[car.get_rid()])
    return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func interact(toss):
    if trunk_id>=0 and not toss:
        link.request(TRUNK,trunk_id)
    elif sitting>=0:
        link.request(GET_UP)
    elif held_id>=0:
        link.request(DROP,int(toss),0,Vector3.ZERO,-player.cam.global_basis.z)
    elif prop_id>=0:link.request(GRAB,prop_id)
    elif target>=0:link.request(USE,target)

func context():
    trunk_id=-1
    target=-1
    prop_id=-1
    prompt=""
    var bind=Prefs.keyname("interact")+"   "
    if sitting<0 and (held_id<0 or held_id>=city.props.size()):
        for car in city.cars:
            if (held_id<0)==(car.cargo<0):continue
            var at=player.cam.global_position
            if not can_reach_trunk(car,at) or at.direction_to(car.trunk()).dot(-player.cam.global_basis.z)<.57:continue
            trunk_id=car.idx
            prompt=bind+(Prefs.loc("Спрятать в багажник","Stow in trunk") if held_id>=0 else Prefs.loc("Достать тело","Take body out"))
            return
    if held_id>=0:
        prompt=Prefs.keyname("blast")+Prefs.loc("  Бросить    /    ","  Throw    /    ")+bind+Prefs.loc("Отпустить","Release")
        return
    if sitting>=0:
        prompt=bind+Prefs.loc("Встать","Stand up")
        if Input.is_action_just_pressed("interact"):interact(false)
        return
    var ray=player.ray(3.45,87)
    if ray and ray.collider.has_meta("body_index"):
        var index=ray.collider.get_meta("body_index")
        if not crowd[index].hp and not crowd[index].carrier:
            prop_id=city.props.size()+index
            prompt=bind+Prefs.loc("Поднять тело","Pick up body")
            return
    if ray and ray.collider is RigidBody3D and ray.collider.has_method("toss") and not ray.collider.held_by:
        prop_id=ray.collider.idx
        prompt=bind+Prefs.loc("Взять "+ray.collider.LABELS[ray.collider.kind],"Pick up")
        return
    var best=0.
    for j in city.interactions.size():
        var a=city.interactions[j]
        var txt=Prefs.loc(a[2],{"bench":"Sit down","car":"Drive","soda":"Drink soda","duck":"Collect duck","duck_boss":"High five","radio":"Disco","pose":"Take a photo","spring":"Bounce","entry":"Ring bell"}.get(a[0],"Use"))
        if a[0]=="car":
            var car=city.cars[a[4]]
            if car.driver!=0 and car.passenger!=0:continue
            if car.driver:txt=Prefs.loc("Сесть пассажиром","Ride shotgun")
            a[1]=car.position+Vector3.UP
        if a[0]=="duck" and city.treasures[a[4]][2]:continue
        var delta=a[1]-player.cam.global_position
        if delta.length()>a[3]:continue
        var align=delta.normalized().dot(-player.cam.global_basis.z)
        if align>.49 and align>best:
            best=align
            target=j
            prompt=bind+txt

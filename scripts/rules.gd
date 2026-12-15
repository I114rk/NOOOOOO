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
    var gain=maxi(1,roundi(n*.1))*(3 if air else 1)
    u.score+=n*u.chain
    u.xp+=gain
    link.distribute("award",[id,u.score,u.xp,u.chain,n*u.chain,gain,air,message])

func bonk(id,dir,source=1,message="В полёт!",air=false,melee=false,where=null):
    if menu_mode or not link.authority() or id<0 or id>=crowd.size():return
    var a=crowd[id]
    if a.rig.flail:return
    var force=Vector3(dir.x,0,dir.z).normalized()*(5.6 if melee else 9.2)+Vector3.UP*(5.6 if melee else 7.)
    var hit=where if where!=null else a.position+Vector3.UP*1.14
    link.distribute("rag",[id,a.position,force,hit,dir.normalized(),melee])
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
    if game_clock-u.last_fire<(.292 if melee else .566) or u.hold>=0 or u.bench>=0:return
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
    if melee:
        spread=.276
        jitter=Vector2.ZERO
    var basis=Basis.looking_at(dir,Vector3.UP if absf(dir.y)<.999 else Vector3.RIGHT)
    var objects={}
    var contact=Vector3.ZERO
    var normal=Vector3.ZERO
    var success=false
    var shots=9 if melee else 13
    for i in shots:
        var off=jitter+Vector2.from_angle(i*2.39)*sqrt(i/float(shots-1))*spread
        var vec=(dir+basis.x*off.x+basis.y*off.y).normalized()
        var q=PhysicsRayQueryParameters3D.create(origin,origin+vec*(2.14 if melee else 62.),71)
        if u.car>=0:q.exclude=[city.cars[u.car].get_rid()]
        var result=get_world_3d().direct_space_state.intersect_ray(q)
        if result.is_empty():continue
        var obj=result.collider
        if objects.has(obj):continue
        objects[obj]=true
        if normal==Vector3.ZERO:
            contact=result.position
            normal=result.normal
        if obj.has_meta("npc"):
            bonk(obj.get_meta("npc"),dir,id,"Кулак удачи!" if melee else "В полёт!",air,melee,result.position)
            success=true
        elif obj.has_meta("pane"):
            smash(obj.get_meta("pane"),result.position,dir,id,air)
            success=true
        elif obj is RigidBody3D and obj.has_method("toss"):
            if obj.held_by:drop(obj.held_by)
            obj.toss(dir,8.5 if melee else 13.,id)
            net_dirty[obj.idx]=22
            add_points(25,"Есть контакт!",id,air)
            success=true
        if melee and success:break
    link.distribute("pop",[id,origin,dir,contact,normal,melee])
    for a in crowd:
        if a.position.distance_squared_to(origin)<(43. if melee else 635.):a.panic(origin,true)

func authorize(id,op,a,b,p,dir):
    if menu_mode or not link.authority() or not units.has(id) or finished:return
    var u=units[id]
    if id==link.me:record_local()
    if not u.ready:return
    match op:
        SHOOT:host_shot(id,a,p,dir)
        GRAB:
            if a<0 or a>=city.props.size() or u.car>=0 or u.hold>=0 or u.bench>=0:return
            var obj=city.props[a]
            if obj.held_by or eye(u).distance_squared_to(obj.position)>22.:return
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
                    link.distribute("collect",[id,ref,ducks+1])
                    add_points(250,"Находка!",id)
                    if ducks==city.treasures.size():link.distribute("all_ducks",[])
                "bench":
                    for peer in units.values():
                        if peer.bench==ref:return
                    link.distribute("sit",[id,ref])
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
                announce(Prefs.loc("Газ в пол! Ускорение на 15 с","Sugar rush! Faster for 15 s"))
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
        "pop":
            pop_effects+=1
            var id=data[0]
            if id==link.me and rider and drive_id>=0:rider.recoil=1.
            if id!=link.me:
                if avatars.has(id):avatars[id][1].recoil=1.
                if not data[5]:
                    Sound.at("blast",data[1],-2.)
                    fx.spray(data[1]+data[2]*.94,data[2],"pop",30,.86)
                    fx.spray(data[1]+data[2]*.94,Vector3.UP,"puff",9,.73)
            if data[4]!=Vector3.ZERO:
                fx.spray(data[3],data[4],"paper",11 if data[5] else 21)
                if data[5]:Sound.at("card",data[3],-5.)
        "rag":
            var a=crowd[data[0]]
            if a.rig.flail:return
            a.position=data[1]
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
            finished=true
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
                u.bench=row[6]
            ducks=data[4]
            env.set_time(data[5],link.room_cycle)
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
    player.fists(false)
    if not switch:
        hood=passenger
        if not rider:
            rider=Cast.new()
            stage.add_child(rider)
            rider.create(32+units[id].uid,true)
            rider.scale=Vector3.ONE*.864
        player.gun.reparent(riding,false)
        player.gun.hold=0.
        player.gun.visible=true
        riding.make_current()
    ride_camera(.33)
    Sound.at("horn",car.position,-7.,1.32)
    announce(Prefs.loc("Стрелок • мышь и ЛКМ","Passenger • mouse and fire") if passenger else Prefs.loc("За рулём • WASD","Driving • WASD"))

func detach_local(where,yaw):
    if rider:rider.visible=false
    if drive_id>=0 and player.gun.get_parent()==riding:
        player.gun.reparent(player.cam,false)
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
    player.gun.stop_anim()
    player.gun.visible=true
    player.gun.fill=false
    player.gun.busy=0.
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
    if rider:
        rider.position=car.seat_center(int(passenger))
        rider.rotation.y=spin
        rider.visible=not first and rider.position.distance_squared_to(riding.position)>5.
        if rider.visible:rider.animate(minf(dt,.04),0.,false,false,0,link.voice.talking,cam_pan.y)
    riding.fov=Prefs.cfg.fov+absf(car.speed)*.29-player.gun.aim*17.
    player.gun.visible=first or player.gun.inspect or player.gun.fill
    player.gun.pose(dt,absf(car.speed)*.09,clock*5.,Input.is_action_pressed("aim"),0.)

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
    if Input.is_action_just_pressed("reload"):player.gun.reload()
    if Input.is_action_just_pressed("inspect"):player.gun.peek()
    if driving_since>.25 and Input.is_action_pressed("blast") and player.gun.fire():ride_fire()
    player.gun.physics(dt)
    if Input.is_action_just_pressed("ping"):ping_here()
    if not passenger and link.authority():car.input_state(Input.get_vector("west","east","north","south"),Input.is_action_pressed("jump"))
    if absf(car.speed)>2. and not passenger and not hood and not Input.is_action_pressed("aim") and not Input.is_action_pressed("blast"):
        cam_pan=cam_pan.lerp(Vector2.ZERO,1.-exp(-dt*1.41))

func car_contacts(car,dir):
    if not link.authority() or not car.driver:return
    var speed=absf(car.speed)
    for a in crowd:
        if a.rig.flail:continue
        var local=car.to_local(a.position)
        if absf(local.x)<1.224 and absf(local.z)<2.438 and absf(local.y)<1.93:
            if speed>3.1:bonk(a.idx,dir,car.driver,"Страховой случай!")
            else:a.panic(car.position)
        elif local.length_squared()<68. and a.fright<.6:a.panic(car.position)
    for b in city.props:
        if b.held_by or b.immunity>0.:continue
        var d=car.to_local(b.position)
        if absf(d.x)<1.26 and absf(d.z)<2.564 and absf(d.y)<1.69:
            b.toss((dir+Vector3.UP*.13).normalized(),minf(24.,speed+4.),car.driver)
            Sound.at("card",b.position,-9.,1.13)

func ping_here():
    var d=1000.
    for a in city.treasures:
        if not a[2] and a[1].distance_to(player.position)<d:
            d=a[1].distance_to(player.position)
            marker_at=a[1]+Vector3.UP*.66
    guidance=12. if d<999 else 0.
    ping_text=Prefs.loc("Утка","Duck")
    announce(Prefs.loc("До утки %d м","Duck %d m away")%roundi(d) if d<999 else Prefs.loc("Все утки найдены!","All ducks collected!"))

func team_pin(spot):
    if not link.live or menu_mode or finished:return
    var now=Time.get_ticks_msec()
    if now-team_last<700:return
    team_last=now
    var x=clampf(spot.x,-city.limit+.5,city.limit-.5)
    var z=clampf(spot.y,-city.limit+.5,city.limit-.5)
    link.request(PING,0,0,Vector3(x,.79,z))

func rescue():link.request(RESCUE)

func interact(toss):
    if sitting>=0:
        link.request(GET_UP)
    elif held_id>=0:
        link.request(DROP,int(toss),0,Vector3.ZERO,-player.cam.global_basis.z)
    elif prop_id>=0:link.request(GRAB,prop_id)
    elif target>=0:link.request(USE,target)

func context():
    target=-1
    prop_id=-1
    prompt=""
    var bind=Prefs.keyname("interact")+"   "
    if held_id>=0:
        prompt=Prefs.keyname("blast")+Prefs.loc("  Бросить    /    ","  Throw    /    ")+bind+Prefs.loc("Отпустить","Release")
        return
    if sitting>=0:
        prompt=bind+Prefs.loc("Встать","Stand up")
        if Input.is_action_just_pressed("interact"):interact(false)
        return
    var ray=player.ray()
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

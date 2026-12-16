extends Node
# Deterministic opt-in regression harness. --qa suppresses preferences, real voice
# capture and the router. No outside traffic: network tests bind only to loopback.
var game
var net
var ui
var args
var errors=[]
var frames=0
var local_host=false
var path=""
var joined=0
var peer_id=0
var running=false
var timeout=0
var file_prefix=""
var duration=0
var port=36957

func setup(g):
    process_mode=Node.PROCESS_MODE_ALWAYS
    game=g
    net=g.link
    ui=g.ui.panel
    args=OS.get_cmdline_user_args()
    duration=Time.get_ticks_msec()
    for arg in args:
        if arg.begins_with("--port="):port=clampi(int(arg.trim_prefix("--port=")),1024,65535)
        if arg.begins_with("--prefix="):file_prefix=arg.trim_prefix("--prefix=").validate_filename()
    call_deferred("begin")

func _process(_dt):
    frames+=1
    if running and Time.get_ticks_msec()>timeout:
        running=false
        print("QA FAILED timeout page ",ui.page," peer ",net.me," step ",frames," errors ",errors)
        game.quit_game()

func begin():
    timeout=Time.get_ticks_msec()+85000
    running=true
    await steps(6)
    if "--server-test" in args:
        await server_test()
    elif "--host-test" in args or "--client-test" in args:
        if "--rejoin" in args:await rejoin()
        else:await pair()
    elif "--bonus" in args:
        await bonus()
    elif "--loadout" in args:
        await loadout()
    elif "--midnight" in args:
        await midnight()
    elif "--routes" in args:
        await routes()
    elif "--patrol" in args:
        await patrol_test()
    elif "--pad" in args:
        await gamepad()
    elif "--barrels" in args:
        await barrels()
    elif "--crash" in args:
        await crash_course()
    elif "--bounds" in args:
        await bounds()
    elif "--beta5" in args:
        await beta5()
    elif "--world" in args:
        await world()
    elif "--effects" in args:
        await effects()
    elif "--inputs" in args:
        await inputs()
    elif "--gallery" in args:
        await gallery()
    elif "--smoke" in args:
        await smoke()
    else:
        running=false
        return
    running=false
    print("QA ",("PASS" if errors.is_empty() else "FAILED")," ",errors,"  time_ms=",Time.get_ticks_msec()-duration," frames=",frames)
    game.quit_game()

func check(ok,msg):
    if not ok:
        errors.append(msg)
        print("QA FAILED ",msg)

func steps(n):
    for i in n:await get_tree().process_frame

func wait_for(predicate,ms=9000):
    var until=Time.get_ticks_msec()+ms
    while not predicate.call() and Time.get_ticks_msec()<until:await get_tree().process_frame
    return predicate.call()

func delay(t):
    await get_tree().create_timer(t,true).timeout

func snap(label):
    if DisplayServer.get_name()=="headless":return
    await RenderingServer.frame_post_draw
    var image=get_viewport().get_texture().get_image()
    var err=image.save_png("user://"+file_prefix+label+".png")
    check(err==OK,"save "+label)

func hit(id):
    await steps(2)
    for el in ui.bounds:
        if el[1]!=id:continue
        click_at(el[0].get_center())
        await steps(2)
        return true
    if DisplayServer.get_name()=="headless":
        ui.click(id)
        await steps(2)
        return true
    check(false,"button "+id+" on "+ui.page)
    return false

func click_at(pos):
    for on in [true,false]:
        var e=InputEventMouseButton.new()
        e.global_position=pos
        e.position=pos
        e.button_index=MOUSE_BUTTON_LEFT
        e.pressed=on
        e.button_mask=MOUSE_BUTTON_MASK_LEFT if on else 0
        get_viewport().push_input(e,true)

func shortcut(button,unicode=0):
    for on in [true,false]:
        var e=InputEventKey.new()
        e.keycode=button
        e.physical_keycode=button
        if on:e.unicode=unicode
        e.pressed=on
        Input.parse_input_event(e)
        await steps(2)

func key(id,t=.075):
    Input.action_press(id)
    await delay(t)
    Input.action_release(id)
    await steps(2)

func smoke():
    print("QA SMOKE")
    check(game.crowd.size()==34+game.patrol.roster.size(),"34 civilians and patrol")
    check(game.city.can_route(),"navigation ready")
    await snap("menu")
    await hit("play")
    check(ui.page=="lobby","play opens lobby")
    await snap("lobby")
    if "--pages" in args:
        ui.edit.nick.text="Кря-Кря"
        await hit("invite")
        await snap("invite")
        ui.edit.port.text=str(port)
        await hit("create")
        await snap("created")
        check(net.hosting(),"created local room")
        check(net.members[1]=="Кря-Кря","nickname")
        await hit("back")
        await snap("roster")
        await hit("cancel_room")
        await hit("join")
        await snap("join")
        await hit("back")
        await hit("general")
        await snap("settings")
        await hit("lang+")
        await hit("controls")
        await snap("controls")
        await hit("rebind_north")
        var press=InputEventKey.new()
        press.physical_keycode=KEY_S
        press.keycode=KEY_S
        press.pressed=true
        game._input(press)
        check(Prefs.cfg.bindings.get("south")==KEY_W,"rebind swap")
        await hit("defaults")
        await hit("general")
        await hit("lang-")
        await hit("back")
        check(ui.page=="lobby","settings to lobby")
    if "--night" in args:net.apply_time(23,false,0)
    await hit("start")
    await delay(.58)
    check(not game.menu_mode and net.live,"new round")
    var p=game.player
    print("QA world ",p.position,"  rpm ",Engine.get_frames_per_second())
    await snap("town")
    if "--pages" in args:
        game.pause()
        await steps(4)
        await snap("pause")
        await hit("map")
        await snap("map")
        await hit("back")
        await hit("store")
        await snap("store")
        Prefs.cfg.wallet=1
        await hit("buy_0")
        check(Prefs.cfg.perks[0]==1 and Prefs.cfg.wallet==0,"upgrade")
        await hit("back")
        await hit("resume")
        # The click closing a panel is intentionally guarded from firing.
        check(p.press_cd>0. or not game.paused,"pause click guard")
        await delay(.34)
    await key("blast")
    check(p.gun.ammo==5,"ammo after fire")
    await delay(.79)
    await key("reload")
    await delay(.5)
    check(p.gun.ammo==6,"reload")
    await key("swap")
    await delay(.36)
    await snap("fists")
    check(p.bare and not p.gun.visible and p.hands.visible,"fists")
    var last=game.pop_effects
    await key("blast",.19)
    await delay(.22)
    check(game.pop_effects>last,"punch")
    await key("swap")
    await delay(.4)
    var pos=p.position
    Input.action_press("sprint")
    Input.action_press("north")
    await delay(.28)
    check(p.position.distance_to(pos)>.5 and p.dispersion>.4 and p.stamina<99.,"sprint")
    # Keep the target close enough that random spread cannot miss every ray.
    var target=game.crowd[1]
    target.set_physics_process(false)
    target.position=p.position+Vector3.FORWARD*3.
    Input.action_press("jump")
    await delay(.17)
    check(p.jumping and p.dispersion>1.3,"jump dispersion")
    Input.action_release("jump")
    Input.action_release("north")
    Input.action_release("sprint")
    var before=game.xp
    var v=target.position+Vector3.UP-p.cam.global_position
    game.player_shot(p.cam.global_position,v.normalized(),true)
    target.set_physics_process(true)
    print("QA air ",p.jumping," xp change ",game.xp-before," npc ",target.rig.flail)
    check(game.xp>before and game.xp_air and game.xp_last%3==0,"air XP")
    await delay(.72)
    game.ping_here()
    if "--drive" in args:
        var car=game.city.cars[0]
        p.position=car.exit_pos()
        p.velocity=Vector3.ZERO
        await steps(4)
        net.request(game.USE,car.mark)
        check(game.drive_id==0 and car.driver==net.me,"take wheel")
        await delay(.42)
        await snap("drive")
        Input.action_press("north")
        await key("blast",.14)
        await delay(.38)
        Input.action_release("north")
        check(car.position.distance_to(car.initial.origin)>.38 and p.gun.ammo==5,"drive and fire")
        await key("reload")
        check(await wait_for(func():return p.gun.fill and game.rider.seat_pose.y>.4,1700),"driver reload motion")
        check(not p.gun.visible and game.rider.visible,"no camera arms over chase camera")
        await snap("ride_reload")
        check(await wait_for(func():return not p.gun.fill and p.gun.ammo==6,1500),"driver reload finishes")
        await key("inspect")
        await delay(.41)
        check(not p.gun.visible and game.rider.held.rotation.y>.4,"driver inspects in chase view")
        await snap("ride_inspect")
        await key("camera")
        await key("horn")
        await delay(.24)
        check(p.gun.visible and p.gun.inspect and not game.rider.visible,"inspection survives camera switch")
        await snap("hood")
        await key("blast")
        await key("reload")
        check(await wait_for(func():return p.gun.fill and p.gun.insert>.45,1800),"first person reload")
        await snap("hood_reload")
        await key("interact")
        check(game.drive_id<0 and p.gun.get_parent()==p.cam and p.live,"exit seat")
        check(await wait_for(func():return p.gun.ammo==6 and not p.gun.fill,1500),"reload survives exit")
        print("QA car ",car.position," player ",p.position)
    game.rescue()
    await delay(.2)
    game.back()
    await steps(4)
    check(game.menu_mode and ui.page=="title","back to menu")

func tone():
    var raw=PackedVector2Array()
    for i in net.voice.period:raw.append(Vector2.ONE*.11*sin(i*.14))
    var compressed=net.voice.compress(raw)
    var expanded=net.voice.expand(compressed)
    check(expanded.size()==640 and absf(expanded[3].x)>.02,"voice codec")
    return compressed

func server_test():
    path="user://dedicated_%d.code"%port
    if Prefs.server:
        check(net.hosting() and ui.page=="server" and not net.live,"LAN ready")
        await snap("server")
        await hit("server_stop")
        check(not net.hosting(),"stop")
        await hit("server_open")
        check(net.hosting() and net.port==port,"reopen")
        net.enable_beacon()
        var f=FileAccess.open(path,FileAccess.WRITE)
        f.store_line(net.local_code())
        f.close()
        if not await wait_for(func():return net.active.size()==1,18000):
            check(false,"join dedicated")
            return
        var guest=net.peers()[0]
        check(await wait_for(func():return game.units[guest].ready),"first motion")
        check(game.units.size()==1 and not game.units.has(1) and not game.player.live,"no local avatar")
        await snap("playing")
        game.add_points(100,"QA",guest)
        check(await wait_for(func():return game.pop_effects>0,5000),"guest action")
        net.distribute("finish",[])
        check(await wait_for(func():return net.next_round_at>0),"automatic round timer")
        net.next_round_at=Time.get_ticks_msec()
        check(await wait_for(func():return not net.live and net.members.size()==1,7000),"empty reset")
        check(net.hosting() and not game.units.size() and game.menu_mode,"server stays available")
    else:
        check(await wait_for(func():return FileAccess.file_exists(path),18000),"server code")
        if not FileAccess.file_exists(path):return
        var code=FileAccess.get_file_as_string(path).strip_edges()
        net.browse()
        check(await wait_for(func():return not net.rooms.is_empty(),3200),"LAN server discovery")
        check(net.join_room(code),"connect via code")
        if not await wait_for(func():return net.live and game.points>0,8000):
            check(false,"dedicated baseline and points")
            return
        check(game.units.size()==1 and game.round_mode==Prefs.MIDNIGHT,"dedicated world")
        var old=net.epoch
        net.request(game.SHOOT,0,0,game.player.cam.global_position,Vector3.UP)
        check(await wait_for(func():return net.epoch!=old and net.live,5000),"auto replay")
        await delay(.4)
        game.back()

func pair():
    local_host="--host-test" in args
    print("QA net test ",("host" if local_host else "guest"))
    path="user://room_%d.code"%port
    Prefs.cfg.port=port
    await hit("play")
    ui.edit.nick.text="Маргарин" if local_host else "Плюшка"
    if local_host:
        net.apply_time(16.,false,0)
        await hit("invite")
        ui.edit.port.text=str(port)
        await hit("create")
        check(net.hosting(),"host bind")
        if not net.hosting():return
        var f=FileAccess.open(path,FileAccess.WRITE)
        f.store_line(net.local_code())
        f.close()
        await hit("back")
        check(await wait_for(func():return net.members.size()==2,21000),"guest joined")
        if net.members.size()!=2:return
        peer_id=net.members.keys()[1]
    else:
        await hit("join")
        check(await wait_for(func():return FileAccess.file_exists(path),21000),"invite available")
        if not FileAccess.file_exists(path):return
        ui.edit.join.text=FileAccess.get_file_as_string(path).strip_edges()
        await hit("connect")
        check(await wait_for(func():return net.mode==net.CLIENT,14000),"room accepted")
        if net.mode!=net.CLIENT:return
        peer_id=1
    print("QA joined ",net.members," hour=",net.room_hour)
    if not local_host:ui.click("blood")
    check(net.members[peer_id]==("Плюшка" if local_host else "Маргарин"),"peer nick")
    check(int(net.room_hour)==16,"synced lobby time")
    var packet=tone()
    for i in 6:
        net.broadcast_voice(i+1,packet)
        await delay(.047)
    check(await wait_for(func():return net.voice.incoming>=2,4400),"voice exchange")
    check(not net.voice.talking,"test mic off")
    await snap("netroom")
    if local_host:
        await delay(.42)
        await hit("start")
    else:check(await wait_for(func():return net.live),"received launch")
    if not net.live:return
    check(await wait_for(func():return game.units.has(peer_id) and game.units[peer_id].ready),"peer transform")
    print("QA round host=",local_host," peers=",game.units.size()," voice=",net.voice.incoming," events=",game.net_events)
    if local_host:
        game.harm_player(peer_id,100,1)
        check(not net.pvp and game.units[peer_id].hp==100,"PvP disabled by default")
        launch_car(closest_fixture("lamp",Vector3(21.9,0,-44)),Vector3.FORWARD,18.)
        game.team_pin(Vector2(51.,-87.))
        check(game.team_time>0. and game.team_point.z== -87.,"host map pin")
    else:
        check(await wait_for(func():return game.team_time>0.,3000),"shared map pin")
        check(game.team_point.x==51. and game.team_label=="Маргарин","map label and position")
    await snap("netspawn")
    var ride=game.city.cars[0]
    var p=game.player
    if local_host:
        await delay(.32)
        game.bonk(2,Vector3.RIGHT)
        check(game.fx.splashes.emitted>0,"host blood effects on")
        p.position=ride.exit_pos()
        p.velocity=Vector3.ZERO
        net.request(game.USE,ride.mark)
        check(game.drive_id==0 and not game.passenger and ride.driver==1,"host drives")
        var dest=ride.global_transform*Vector3(1.95,.1,.0)
        game.relocate(peer_id,dest,ride.rotation.y)
        var old=game.pose_data()
        old[12]=game.units[peer_id].revision-1
        old[0]=101.
        game.receive_pose(peer_id,old,true)
        check(game.units[peer_id].pos.is_equal_approx(dest),"late pose ignored")
        check(await wait_for(func():return ride.passenger==peer_id,6200),"passenger joined")
        if ride.passenger!=peer_id:return
    else:
        check(await wait_for(func():return ride.driver==1 and p.position.distance_to(ride.position)<3.15),"guest near car")
        check(game.crowd[2].rig.flail and game.fx.splashes.emitted==0,"guest independently disabled blood")
        await delay(.36)
        net.request(game.USE,ride.mark)
        check(await wait_for(func():return game.drive_id==0 and game.passenger,3200),"guest seated")
    print("QA seats ",ride.driver," ",ride.passenger," passenger=",game.passenger," driving=",game.drive_id)
    if game.drive_id<0:return
    await delay(.38)
    await snap("netcar")
    if local_host:Input.action_press("north")
    await key("blast",.15)
    await key("horn")
    check(await wait_for(func():return game.pop_effects>=2,2600),"both shots replicate")
    check(await wait_for(func():return ride.position.distance_to(ride.initial.origin)>1.1,2200),"car movement")
    Input.action_release("north")
    print("QA shared drive shots=",game.pop_effects," distance=",ride.position.distance_to(ride.initial.origin))
    await key("reload")
    check(await wait_for(func():return game.avatars[peer_id][1].seat_pose.x>.25,1800),"peer reload motion")
    check(await wait_for(func():return p.gun.ammo==6 and not p.gun.fill,1600),"seat reload complete")
    await key("inspect")
    check(await wait_for(func():return game.avatars[peer_id][1].seat_pose.z>.4,1800),"peer inspection motion")
    var lamp=closest_fixture("lamp",Vector3(21.9,0,-44))
    check(lamp.broken and lamp.position.distance_to(lamp.initial.origin)>.4,"moving lamp replicated")
    if local_host:
        await delay(.42)
        net.request(game.EXIT_CAR)
        check(ride.driver==peer_id and ride.passenger==0,"host sees promotion")
        check(await wait_for(func():return ride.driver==0,6500),"guest got out")
        check(await wait_for(func():return game.units.has(peer_id) and game.units[peer_id].empty,3200),"holster pose")
        for i in game.city.interactions.size():
            var row=game.city.interactions[i]
            if row[0]=="duck":
                p.position=row[1]-Vector3.UP*.43
                net.request(game.USE,i)
                break
        check(game.ducks==1,"host collect")
        await delay(1.24)
        var old_epoch=net.epoch
        game.patrol.next_at=game.game_clock
        await physics(3)
        place(game.patrol.position-game.patrol.basis.z*17.)
        check(await wait_for(func():return net.epoch!=old_epoch and net.active.size()==1,11000),"host restart after patrol")
        await delay(.4)
        game.back()
        await delay(.24)
    else:
        check(await wait_for(func():return game.drive_id==0 and not game.passenger and ride.driver==net.me,6000),"guest promoted")
        await key("south",.52)
        await key("interact")
        check(await wait_for(func():return game.drive_id<0,3000),"guest leaves car")
        await key("swap")
        check(p.bare,"guest fists")
        check(await wait_for(func():return game.ducks==1,4100),"shared treasure")
        check(game.net_events>10,"received state stream")
        print("QA received ",game.net_events," score host=",game.units[1].score," ducks=",game.ducks)
        var old_epoch=net.epoch
        check(await wait_for(func():return game.patrol.reason=="item",3600),"patrol alert on guest")
        check(await wait_for(func():return game.units[1].hp<100,3500),"police damage replicated")
        check(await wait_for(func():return old_epoch!=net.epoch and game.ducks==0,9500),"guest restart after patrol")
        check(await wait_for(func():return ui.page=="lobby",5500),"host lobby reset")
    check(game.menu_mode and not net.live and net.members.size()==2,"back in lobby")
    if local_host:
        net.apply_time(21.,true,1)
        await hit("difficulty+")
        await hit("police")
        await hit("pvp")
        await delay(.58)
        await hit("start")
        check(await wait_for(func():return net.active.size()==1,5200),"second game handshake")
        await delay(.53)
        check(net.pvp,"host enabled PvP")
        var victim=game.units[peer_id]
        check(victim.popper==(0 if net.peer_versions[peer_id]==10011 else 2) and game.units[1].popper==0,"independent loadouts")
        var from=game.eye(game.units[1])
        game.host_shot(1,1,from,from.direction_to(game.eye(victim)))
        check(victim.hp==0,"host hit guest")
        check(await wait_for(func():return victim.hp==100,4200),"guest respawn")
        await delay(.24)
        game.time_left=.33
    else:
        Prefs.cfg.all_poppers=true
        if net.protocol==10012:Prefs.cfg.lvl_xp=6000
        if net.protocol>=10012:await hit("popper_2")
        check(await wait_for(func():return net.live and game.round_mode==1,5600),"replay")
        check(absf(game.env.hour-21.)<.47,"night selected")
        check(net.pvp,"guest received PvP")
        check(not net.police,"host disabled police")
        check(net.difficulty==2,"host difficulty")
        check(await wait_for(func():return game.units[net.me].hp==0,2400),"guest down")
        check(await wait_for(func():return game.units[net.me].hp==100,4200),"guest back")
        check(game.player.gun.ammo==(6 if net.protocol==10011 else 36),"loadout survives respawn")
    check(game.ducks==0 and game.drive_id<0,"clean restart")
    check(game.city.fallen.is_empty(),"fixture reset in second round")
    check(await wait_for(func():return game.finished and ui.page=="result",5500),"round over")
    check(game.win_xp==0,"timed round gives no completion XP")
    await snap("netresult")
    if local_host:
        await delay(.58)
        game.back()
        check(await wait_for(func():return net.members.size()==1,6000),"guest leaves room")
    else:
        check(await wait_for(func():return game.menu_mode),"second return")
        await delay(.21)
        await hit("back")
        check(ui.page=="title","leave room")
    await delay(.3)
    print("QA pair done")

func rejoin():
    local_host="--host-test" in args
    print("QA late join ",("host" if local_host else "guest"))
    Prefs.cfg.port=port
    path="user://late_%d.code"%port
    var code=""
    var ride=game.city.cars[0]
    var p=game.player
    var prop=game.city.props.back()
    var barrel=game.city.props.filter(func(b):return b.kind=="drum").back()
    var pane=game.city.panes[0][0]
    var marker_id=0
    for i in game.city.interactions.size():
        if game.city.interactions[i][0]=="duck":
            marker_id=i
            break
    var row=game.city.interactions[marker_id]
    var start=ride.initial.origin
    await hit("play")
    if local_host:
        ui.edit.nick.text="Капитан"
        await hit("invite")
        ui.edit.port.text=str(port)
        await hit("create")
        net.enable_beacon()
        check(net.hosting() and net.beacon!=null,"discovery bind")
        if not net.hosting():return
        code=net.local_code()
        await hit("back")
        net.apply_time(19.,true,Prefs.MIDNIGHT)
        await hit("difficulty-")
        await hit("start")
        p.position=row[1]-Vector3.UP*.43
        net.request(game.USE,marker_id)
        game.smash(0,pane.position,Vector3.FORWARD)
        launch_car(closest_fixture("lamp",Vector3(21.9,0,-44)),Vector3.FORWARD,18.)
        game.burst(barrel.idx,barrel.position,1,net.epoch)
        game.bonk(0,Vector3.BACK)
        game.bonk(6,Vector3.UP,1,"",false,false,null,100)
        net.distribute("cargo",[1,6])
        game.patrol.next_at=game.game_clock
        p.position=ride.exit_pos()
        net.request(game.USE,ride.mark)
        await delay(.26)
        await key("north",.54)
        await key("jump",.4)
        check(game.ducks==1 and game.drive_id==0 and ride.position.distance_to(start)>.7,"seed live state")
        var f=FileAccess.open(path,FileAccess.WRITE)
        f.store_line(code)
        f.close()
        check(await wait_for(func():return net.active.size()==1,21000),"guest joined live room")
        if net.active.is_empty():return
        peer_id=net.peers()[0]
        check(await wait_for(func():return game.units[peer_id].ready),"first guest motion")
        check(await wait_for(func():return net.members[peer_id]=="Кот в кепке",9000),"live nickname")
        var dest=ride.exit_pos()
        game.relocate(peer_id,dest,ride.rotation.y)
        check(await wait_for(func():return ride.passenger==peer_id,5300),"late passenger")
        net.request(game.EXIT_CAR)
        check(await wait_for(func():return net.active.size()==0,4200),"driver disconnect")
        check(ride.driver==0 and ride.passenger==0,"clear seats on leave")
        check(await wait_for(func():return net.active.size()==1,8200),"same room reconnect")
        if net.active.is_empty():return
        peer_id=net.peers()[0]
        check(await wait_for(func():return game.units[peer_id].ready),"second motion")
        await delay(.47)
        check(game.units[peer_id].xp==0,"fresh player after rejoin")
        prop.position=game.units[peer_id].pos+Vector3(0,1.4,-1.62)
        prop.linear_velocity=Vector3.ZERO
        prop.angular_velocity=Vector3.ZERO
        prop.sleeping=false
        game.net_dirty[prop.idx]=22
        check(await wait_for(func():return prop.held_by==peer_id,7100),"replicated pickup")
        await delay(.52)
        print("QA host holding ",prop.held_by,"  late transfer dropped after close")
        game.back()
        await delay(.4)
        net.close()
        check(not net.connected_room() and net.beacon==null,"disconnect and release port")
        await delay(.32)
    else:
        ui.edit.nick.text="Уточка"
        await hit("join")
        check(await wait_for(func():return FileAccess.file_exists(path),23000),"room ready")
        if not FileAccess.file_exists(path):return
        code=FileAccess.get_file_as_string(path).strip_edges()
        net.browse()
        check(await wait_for(func():return net.rooms.size()>0,3800),"LAN unicast discovery")
        if net.rooms.size()>0:
            var r=net.rooms[0]
            print("QA LAN result name=",r[1]," count=",r[2]," live=",r[3])
            check(r[0]==code and r[1]=="Капитан" and r[2]==1 and r[3],"correct room details")
            await hit("room_0")
        else:
            ui.edit.join.text=code
            await hit("connect")
        check(await wait_for(func():return net.live,5500),"late launch")
        if not net.live:return
        check(await wait_for(func():return game.ducks==1 and ride.driver==1,2600),"late baseline")
        check(game.city.panes[0][2]>0.,"broken pane baseline")
        check(await wait_for(func():return not game.city.fallen.is_empty(),1500),"fallen fixture baseline")
        check(not barrel.active and not barrel.visible,"spent barrel baseline")
        check(game.city.cars[1].cargo==6 and not game.crowd[6].visible,"trunk baseline")
        check(game.round_mode==Prefs.MIDNIGHT and net.difficulty==0,"live mode and difficulty")
        check(game.popped>=1 and game.stored==1 and not game.arrivals.is_empty(),"late objective")
        for idx in game.arrivals:check(not game.crowd[idx].officer,"late civilian")
        check(game.patrol.visible and game.patrol.crew.size()==2,"patrol baseline")
        check(game.units[1].score>0 and game.units[1].xp>0,"score baseline")
        check(Prefs.cfg.wallet==0,"no payout for prior duck")
        check(await wait_for(func():return ride.position.distance_to(start)>.8,3500),"moving car baseline")
        print("QA late state ducks=",game.ducks," points=",game.units[1].score," car_delta=",ride.position.distance_to(start))
        net.rename_local("Кот в кепке")
        check(await wait_for(func():return game.player.position.distance_to(ride.position)<3.6),"guest near moving car")
        await delay(.27)
        net.request(game.USE,ride.mark)
        check(await wait_for(func():return game.drive_id==0 and ride.driver==net.me,4100),"guest takes over")
        await key("south",.28)
        game.back()
        check(game.menu_mode and net.mode==net.OFF and game.drive_id<0,"leave while driving")
        await delay(.65)
        await hit("play")
        await hit("join")
        ui.edit.join.text=code
        await hit("connect")
        check(await wait_for(func():return net.live and game.ducks==1,6700),"rejoin state")
        check(await wait_for(func():return p.position.distance_to(prop.position)<3.,4500),"see prop")
        net.request(game.GRAB,prop.idx)
        check(await wait_for(func():return game.held_id==prop.idx,2600),"guest grabs")
        print("QA guest held ",game.held_id," events ",game.net_events)
        check(await wait_for(func():return net.mode==net.OFF and ui.page=="join",6500),"host connection loss")
        check(game.held_id==-1 and not net.live,"clear prop on disconnect")
    print("QA late join complete")

func place(at,angle=0.):
    var p=game.player
    p.position=at
    p.rotation=Vector3(0,angle,0)
    p.pitch=0.
    p.cam.rotation=Vector3.ZERO
    p.velocity=Vector3.ZERO
    p.throw_cd=0.
    p.press_cd=0.
    p.queue_jump=0.
    p.jumping=false
    p.flying=0.
    p.impact=0.
    game.last_pad=0.

func look_at_point(at):
    var p=game.player
    var dir=(at-p.cam.global_position).normalized()
    p.rotation.y=atan2(-dir.x,-dir.z)
    p.pitch=asin(dir.y)
    p.cam.rotation=Vector3(p.pitch,0,0)

func physics(n):
    for i in n:await get_tree().physics_frame

func approach(row,ground):
    var p=game.player
    var space=game.get_world_3d().direct_space_state
    var q=PhysicsShapeQueryParameters3D.new()
    q.collision_mask=67
    q.shape=p.shape.shape
    for radius in [1.32,.93,1.71,.62,2.1]:
        for i in range(12):
            var feet=Vector3(row[1].x,ground+.093,row[1].z)+Vector3.BACK.rotated(Vector3.UP,i*TAU/12.)*radius
            q.transform=Transform3D(Basis.IDENTITY,feet+Vector3.UP*.94)
            if not space.intersect_shape(q,1).is_empty():continue
            var support=PhysicsRayQueryParameters3D.create(feet+Vector3.UP*.14,feet-Vector3.UP*.45,65)
            if space.intersect_ray(support).is_empty():continue
            var query=PhysicsRayQueryParameters3D.create(feet+Vector3.UP*1.65,row[1],65)
            if space.intersect_ray(query):continue
            place(feet)
            look_at_point(row[1])
            game.context()
            if game.target==game.city.interactions.find(row):return true
    return false

func world():
    game.play()
    var p=game.player
    await physics(40)
    print("QA course ramps ",game.city.ramp_tests.size()," interactions ",game.city.interactions.size())
    var angry=game.crowd.filter(func(n):return n.state==4)
    check(angry.size()>=2,"nearby reaction")
    var walker=game.crowd[0]
    var was=walker.position
    await physics(24)
    check(walker.position.distance_to(was)>.16,"NPC running")
    game.bonk(walker.idx,Vector3.LEFT)
    check(walker.rig.flail and walker.rig.bones.size()==11,"physics ragdoll")
    await physics(38)
    check(walker.rig.hip_world().distance_to(was)>.86,"ragdoll motion")
    await physics(218)
    check(walker.recoveries>=1 and not walker.rig.flail and not walker.get_node("Capsule").disabled,"recover after bonk")
    await key("duck",.22)
    check(p.crouch>.25,"crouch")
    await physics(15)
    await key("inspect")
    check(p.gun.inspect,"inspect")
    await key("aim",.28)
    await physics(125)
    Input.action_press("aim")
    await physics(24)
    check(p.gun.aim>.75 and p.cam.fov<Prefs.cfg.fov-7,"aim")
    Input.action_release("aim")
    await physics(18)
    var failure=[]
    var index=0
    for ramp in game.city.ramp_tests:
        var a=ramp[0]
        var b=ramp[1]
        place(a,ramp[2])
        await physics(9)
        Input.action_press("north")
        var best=p.position.y
        var closest=100.
        for n in 132:
            await get_tree().physics_frame
            best=maxf(best,p.position.y)
            closest=minf(closest,b.distance_to(p.position))
            if closest<.29:break
        Input.action_release("north")
        if best<b.y-.31 or closest>.52:
            print("QA ramp ",index," from ",a," to ",b," pos ",p.position," best ",best," gap ",closest)
            failure.append(index)
        await physics(4)
        index+=1
    check(failure.is_empty(),"stairs "+str(failure))
    for x in [-2.,-54.]:
        var front=-41.5 if x==-2. else -4.8
        place(Vector3(x,.13,front+3.))
        await physics(12)
        await key("north",.84)
        check(p.position.z<front-1.11,"enter store "+str(x))
    place(Vector3(-55.,.15,-47.6))
    await key("north",3.17)
    check(p.position.z< -64.,"walk through building arch")
    var pad=game.city.bounce_pads[0]
    place(pad+Vector3.UP*.35)
    await physics(26)
    check(p.position.y>3. and p.jumping,"trampoline")
    var pick=[]
    for row in game.city.interactions:
        if row[0]!="duck":continue
        var i=row[4]
        var near=approach(row,row[1].y-.32)
        if near:
            await physics(5)
            look_at_point(row[1])
            await key("interact")
        if not game.city.treasures[i][2]:
            pick.append(i)
            print("QA duck missed ",i," at ",row[1]," player ",p.position," target ",game.target," reachable=",near)
    check(pick.is_empty(),"collect all "+str(pick))
    check(game.ducks==game.city.treasures.size() and Prefs.cfg.wallet==13,"wallet")
    print("QA checked ",index," ramps, ducks ",game.ducks," wallet ",Prefs.cfg.wallet)
    for k in ["bench","soda","radio","entry","duck_boss"]:
        var used=false
        for row in game.city.interactions:
            if row[0]!=k:continue
            if not approach(row,.638 if k=="radio" else .025):continue
            await physics(4)
            look_at_point(row[1])
            await key("interact")
            used=true
            if k=="bench":
                check(game.sitting>=0 and p.disabled,"sit")
                await physics(19)
                await key("interact")
                check(game.sitting<0 and not p.disabled,"stand")
            if k=="soda":check(p.boost>10.,"soda speed")
            if k=="radio":check(game.music_time>12.,"music trigger")
            if k=="duck_boss":check(p.velocity.y>3.,"duck bounce")
            break
        check(used,"approach "+k)
    var ball=game.city.props.filter(func(b):return b.kind=="ball")[0]
    ball.reset()
    place(ball.position+Vector3(0,-.099,1.75))
    await physics(13)
    look_at_point(ball.position)
    await physics(4)
    print("QA pick ball ",ball.idx," at ",ball.position," from ",p.position," prop ",game.prop_id," held ",game.held_id," prompt ",game.prompt," cd ",p.throw_cd)
    await key("interact")
    print("QA hold ",game.held_id," holder ",ball.held_by," vel ",ball.linear_velocity)
    check(game.held_id==ball.idx and ball.held_by==net.me,"ball pickup")
    await physics(24)
    await key("blast")
    check(game.held_id<0 and ball.linear_velocity.length()>2.2,"prop throw")
    var before=game.points
    var goal=game.city.centers[0]
    ball.position=goal+Vector3(0,1.02,17.)
    ball.toss(Vector3.BACK,9.,net.me)
    await physics(26)
    check(game.points>before,"score goal")
    var pane=game.city.panes[0][0]
    place(pane.position+Vector3(0,-1.79,4.6))
    await physics(10)
    look_at_point(pane.position)
    await key("blast")
    check(game.city.panes[0][2]>0.,"break pane")
    game.city.panes[0][2]=.12
    await physics(16)
    check(game.city.panes[0][0].visible,"pane recovery")
    print("QA world finished score=",game.points," xp=",game.xp," fps=",Engine.get_frames_per_second())

func gallery():
    await snap("cover")
    game.play()
    await physics(31)
    var p=game.player
    var stops=[
        ["plaza",Vector3(-1.16,.11,11.76),Vector3(-1.29,1.75,-.37),14.],
        ["market",Vector3(-2,.15,-35),Vector3(-2,2.78,-43),11.],
        ["inside",Vector3(0,.15,-43),Vector3(-5,1.23,-48),13.],
        ["roof",Vector3(-52,16.33,-53),Vector3(-2,3,-2),17.],
        ["playground",Vector3(50,.14,18.3),Vector3(55,1.5,9),16.],
        ["construction",Vector3(59,.14,-36),Vector3(57,5.6,-53),17.3],
        ["stadium",Vector3(-56,.15,69),Vector3(-56,1.15,41),12.],
        ["park",Vector3(.1,.12,38.),Vector3(1.,1.4,55.8),8.],
        ["garages",Vector3(59,.14,54.),Vector3(50,1.46,42),18.3],
        ["night",Vector3(-1.16,.11,11.76),Vector3(-1.29,1.75,-.37),23.],
        ["sunrise",Vector3(-1.16,.11,11.76),Vector3(-1.29,1.75,-.37),6.1]
    ]
    for frame in stops:
        place(frame[1])
        game.env.set_time(frame[3],false)
        game.env.relocate()
        await physics(10)
        look_at_point(frame[2])
        await physics(7)
        print("QA view ",frame[0]," pos ",p.position," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," FPS ",Engine.get_frames_per_second())
        await snap(frame[0])
    game.back()

func effects():
    await snap("cover")
    await hit("general")
    await snap("settings")
    await hit("back")
    await hit("play")
    await hit("start")
    var paint=game.fx.splashes
    var p=game.player
    var target=game.crowd[0]
    await physics(26)
    target.position=p.position+Vector3(.0,0,-3.04)
    target.velocity=Vector3.ZERO
    target.rotation.y=PI
    look_at_point(target.position+Vector3.UP*1.12)
    await physics(3)
    Input.action_press("blast")
    await physics(7)
    Input.action_release("blast")
    await snap("impact")
    check(paint.drops.size()>0 and target.rig.flail,"droplets on actual hit")
    await physics(29)
    look_at_point(target.position+Vector3.UP*.12)
    await snap("trail")
    await physics(85)
    await snap("settle")
    print("QA splashes events ",paint.emitted," marks ",paint.active_count," drops ",paint.drops.size())
    check(paint.active_count>=1 and paint.drops.is_empty(),"ground mark and droplet cleanup")
    game.pause()
    await hit("general")
    await hit("blood")
    check(not Prefs.cfg.blood and paint.active_count==0 and paint.tracks.is_empty(),"instant disable")
    await hit("back")
    await hit("resume")
    var before=paint.emitted
    game.bonk(1,Vector3.LEFT)
    check(paint.emitted==before and paint.drops.is_empty(),"confetti only")
    await snap("off")
    ui.click("blood")
    paint.impact(Vector3(-2,1.56,-39.2),Vector3.FORWARD,null)
    await physics(26)
    print("QA projection count ",paint.active_count)
    check(paint.active_count>0,"mark reenabled")
    if DisplayServer.get_name()=="headless":
        for i in 62:paint.impact(Vector3(0,1.21,6),Vector3.LEFT,null)
        await physics(22)
        check(paint.marks.size()<=paint.MAX_MARKS and paint.drops.size()<=paint.LIMIT,"bounded pool")
        for i in range(248):paint._physics_process(.1)
        check(paint.active_count==0 and paint.drops.is_empty(),"all marks expired")
    game.back()
    check(paint.active_count==0 and paint.drops.is_empty(),"effects reset")

func bonus():
    for i in 4:await hit("logo")
    check(ui.page=="title","four taps")
    await hit("logo")
    check(ui.page=="bonus" and ui.edit.bonus.has_focus(),"five taps and focus")
    await snap("bonus")
    ui.edit.bonus.text="invalid"
    await hit("redeem")
    check(not Prefs.cfg.all_poppers and ui.page=="bonus","reject invalid")
    await shortcut(KEY_ESCAPE)
    check(ui.page=="title" and not ui.edit.bonus.visible,"cancel")
    for i in 5:await hit("logo")
    var code=OS.get_environment("NEEEET_QA_CODE")
    for ch in code:await shortcut(KEY_K,ch.unicode_at(0))
    await shortcut(KEY_ENTER)
    check(ui.page=="title" and Prefs.cfg.all_poppers and ui.edit.bonus.text=="","submit and clear")
    if not Prefs.cfg.all_poppers:return
    await hit("play")
    for i in [1,2]:
        await hit("popper_"+str(i))
        check(Prefs.cfg.popper==i and Prefs.cfg.lvl_xp==0 and Prefs.level()==1,"bonus without XP")
    await hit("start")
    await physics(4)
    check(game.player.gun.variant_id==2,"bonus equipped")

func loadout():
    await hit("play")
    await hit("kind-")
    await snap("loadout")
    await hit("popper_1")
    check(Prefs.cfg.popper==0 and Prefs.level()==1,"locked at level one")
    for win in range(1,7):
        if win==3:await hit("popper_1")
        if win==6:await hit("popper_2")
        await hit("start")
        await physics(5)
        var gun=game.player.gun
        check(gun.variant_id==(0 if win<=2 else 1),"equipped before win "+str(win))
        if win==3:
            await snap("pistol")
            check(gun.ammo==12 and gun.fire(),"pistol selected")
            gun.reload()
            await physics(88)
            check(gun.ammo==12 and not gun.fill,"pistol reload")
        game.popped=game.GOAL
        game.stored=game.STOWED
        await physics(3)
        game.receive_event("finish",[1000])
        check(Prefs.cfg.lvl_xp==win*1000,"single award "+str(win))
        if win==2 or win==6:
            check(Prefs.level()==(10 if win==2 else 20),"unlock level")
            await snap("win_"+str(win))
        await hit("leave")
        await hit("play")
    await hit("popper_2")
    await snap("all_unlocked")
    await hit("start")
    await physics(20)
    var rapid=game.player.gun
    check(rapid.ammo==36,"rapid selected")
    await snap("rapid")
    Input.action_press("blast")
    await physics(40)
    Input.action_release("blast")
    check(rapid.ammo<=32 and game.pop_effects>=4,"rapid fire")
    rapid.reload()
    await physics(100)
    check(rapid.ammo==36 and not rapid.fill,"rapid refill")

func midnight():
    await hit("play")
    await hit("kind-")
    await hit("difficulty+")
    await snap("midnight_lobby")
    await hit("start")
    await physics(8)
    check(game.round_mode==Prefs.MIDNIGHT and game.env.hour<1.,"midnight start")
    var patrol=game.patrol
    check(patrol.next_at==90.,"two-hour interval")
    patrol.next_at=game.game_clock
    await physics(3)
    var old=patrol.crew.duplicate()
    for id in old:game.bonk(id,Vector3.RIGHT,1,"",false,false,null,100)
    await physics(4)
    check(patrol.visible and patrol.shift==2 and patrol.crew[0] not in old and game.popped==0,"backup, officers excluded")
    check(patrol.next_at-game.game_clock>89.,"regular schedule preserved")
    var u=game.units[1]
    net.distribute("health",[1,35,100])
    var soda=game.city.interactions.filter(func(row):return row[0]=="soda")[0]
    place(soda[1]+Vector3(0,-1.,1.))
    net.request(game.USE,game.city.interactions.find(soda))
    await physics(4)
    check(u.hp==40 and u.healing==20,"soda starts healing")
    game.add_points(500,"QA",1)
    var balance=u.xp
    game.shop_toggle()
    await steps(4)
    await snap("meals")
    await hit("meal_1")
    game.shop_toggle()
    check(u.xp==balance-20 and u.healing==60,"food cost and cap")
    net.request(game.FOOD,0)
    check(u.xp==balance-20,"no double charge")
    for i in 12:
        u.heal_at=0.
        game.tick_round()
    check(u.hp==100 and not u.healing,"full healing")
    game.player.fists(true)
    var civilians=[]
    var index=0
    while civilians.size()<120 and index<game.crowd.size():
        var a=game.crowd[index]
        index+=1
        if a.officer:continue
        game.bonk(a.idx,Vector3.UP,1,"",false,false,null,100)
        civilians.append(a.idx)
        if civilians.size()<=39:net.distribute("cargo",[civilians.size()-1,a.idx])
        game.next_arrival=0.
        game.tick_round()
        if index%6==0:await physics(1)
    check(game.popped==120 and game.stored==39 and not game.finished,"120 alone is insufficient")
    game.env.hour=23.99999
    await steps(5)
    check(game.day_number==2 and game.popped==120 and game.stored==39,"rollover")
    await snap("second_day")
    net.distribute("cargo",[39,civilians[39]])
    net.distribute("cargo",[39,-1])
    game.tick_round()
    check(game.stored==39 and not game.finished,"unloading removes credit")
    net.distribute("cargo",[39,civilians[39]])
    await physics(3)
    check(game.finished and ui.page=="result","win after 40 stored")
    check(Prefs.cfg.lvl_xp==1000 and game.win_xp==1000,"midnight completion XP")
    await snap("midnight_win")
    net.start_round()
    await physics(4)
    check(game.crowd.size()==38 and game.stored==0 and game.popped==0 and game.day_number==1,"clean replay")

func routes():
    await hit("play")
    await hit("start")
    game.player.fists(true)
    game.record_local()
    var patrol=game.patrol
    for turn in 4:
        patrol.next_at=game.game_clock
        patrol.step(.05)
        for i in 3000:
            if not patrol.visible:break
            patrol.step(.05)
        print("QA route ",turn," waypoint=",patrol.waypoint," at ",patrol.position," elapsed=",patrol.elapsed)
        check(patrol.waypoint==patrol.ROUTE.size(),"complete shift "+str(turn))

func patrol_test():
    await hit("play")
    net.apply_time(14.,false,0)
    await hit("police")
    await hit("start")
    game.patrol.next_at=0.
    await physics(8)
    check(not net.police and not game.patrol.visible,"patrol off")
    game.back()
    await steps(4)
    if ui.page=="title":await hit("play")
    await hit("police")
    await hit("start")
    await physics(8)
    for lang in ["ru","en"]:
        check(Sound.phrases[lang].size()==32,"subtitles "+lang)
        for i in 64:
            var clip=Sound.clip("voices/%s_%d_%02d"%[lang,i/32,i%32])
            check(clip and clip.get_length()>.19,"voice "+lang+str(i))
    var patrol=game.patrol
    check(patrol.next_at==90. and game.env.hour>14.,"clock runs with locked light")
    var cars=game.city.cars
    var car=cars[0]
    var other=cars[1]
    car.position=Vector3(0,.045,-28)
    car.rotation.y=0.
    other.position=Vector3(0,.045,-36)
    other.rotation.y=PI*.5
    var npc=game.crowd[0]
    npc.position=Vector3(0,.045,-31.)
    car.drive(1)
    car.input_state(Vector2.UP,false)
    car.speed=21.
    car.velocity=Vector3.FORWARD*21.
    await physics(48)
    print("QA car impact ",other.position," hp ",npc.hp)
    check(not npc.hp and npc.rig.flail,"lethal car contact")
    check(other.position.z< -37.5 and other.moved,"parked car pushed sideways")
    car.reset()
    car.position=Vector3(0,.045,-28)
    car.rotation.y=0.
    place(Vector3(0,.06,-24.3))
    net.distribute("hand",[1,game.city.props.size()])
    await physics(6)
    look_at_point(car.trunk())
    game.context()
    check(game.trunk_id==0,"rear prompt")
    game.interact(false)
    await physics(4)
    check(car.cargo==0 and not npc.visible and not npc.rig.flail and game.held_id<0,"body stored")
    game.context()
    game.interact(false)
    await physics(4)
    check(npc.visible and npc.rig.flail and npc.carrier==1 and car.cargo<0,"retrieve")
    game.context()
    game.interact(false)
    game.player.fists(true)
    patrol.next_at=game.game_clock
    await physics(4)
    check(patrol.visible and patrol.crew.size()==2 and patrol.next_at-game.game_clock>179.,"dispatch")
    var start=patrol.position
    place(start-patrol.basis.z*18.+patrol.basis.x*2.)
    await physics(30)
    look_at_point(patrol.position+Vector3.UP)
    await snap("patrol")
    check(patrol.position.distance_to(start)>2. and patrol.restart_at<0.,"safe with fists")
    var officer=game.crowd[patrol.crew[0]]
    game.bonk(officer.idx,Vector3.RIGHT,1,"",false,false,null,100)
    await physics(4)
    check(not officer.hp and officer.rig.flail,"officer damage")
    var id=net.epoch
    game.player.fists(false)
    await physics(12)
    check(patrol.reason=="item","item spotted")
    var cop=game.crowd[patrol.crew[1]]
    var distance=cop.position.distance_to(game.player.position)
    await physics(54)
    check(cop.position.distance_to(game.player.position)<distance-2. and patrol.restart_at<0.,"officer runs")
    look_at_point(cop.position+Vector3.UP)
    await snap("pursuit")
    await physics(50)
    check(game.units[1].hp==80 and not net.pvp,"patrol damage independent of pvp")
    check(await wait_for(func():return patrol.restart_at>=0.,6000),"caught after hp depleted")
    await snap("caught")
    await physics(170)
    check(net.epoch>id and car.cargo<0 and npc.visible and npc.hp==100 and not patrol.visible,"restart")
    game.player.fists(true)
    patrol.next_at=game.game_clock
    await physics(3)
    place(patrol.position-patrol.basis.z*15.)
    npc.position=game.player.position+Vector3.RIGHT
    game.bonk(0,Vector3.RIGHT,1,"",false,false,null,100)
    await physics(12)
    check(patrol.reason=="body","body spotted")
    place(Vector3(0,.15,9.))
    await physics(385)
    check(not patrol.visible and not patrol.suspect and game.units[1].hp==100,"escape without restart")

func pad_press(button):
    for down in [true,false]:
        var e=InputEventJoypadButton.new()
        e.button_index=button
        e.pressed=down
        Input.parse_input_event(e)
        await steps(4)

func pad_axis(axis,value):
    var e=InputEventJoypadMotion.new()
    e.axis=axis
    e.axis_value=value
    Input.parse_input_event(e)
    await steps(5)

func gamepad():
    await pad_press(JOY_BUTTON_DPAD_DOWN)
    check(ui.key_focus=="store","pad focus")
    await snap("pad_title")
    await pad_press(JOY_BUTTON_A)
    check(ui.page=="store","open upgrades")
    await snap("pad_store")
    await pad_press(JOY_BUTTON_B)
    await pad_press(JOY_BUTTON_DPAD_DOWN)
    await pad_press(JOY_BUTTON_DPAD_DOWN)
    await pad_press(JOY_BUTTON_A)
    await pad_press(JOY_BUTTON_DPAD_RIGHT)
    await pad_press(JOY_BUTTON_A)
    check(ui.page=="controls" and ui.slides.has("pad_sens"),"pad settings")
    await snap("pad_controls")
    await pad_press(JOY_BUTTON_B)
    await pad_press(JOY_BUTTON_A)
    await pad_press(JOY_BUTTON_A)
    check(ui.page=="game","pad starts round")
    if ui.page!="game":return
    var p=game.player
    var yaw=p.rotation.y
    var start=p.position
    await pad_axis(JOY_AXIS_RIGHT_X,.1)
    check(is_equal_approx(yaw,p.rotation.y),"stick deadzone")
    await pad_axis(JOY_AXIS_RIGHT_X,.8)
    await pad_axis(JOY_AXIS_LEFT_Y,-.85)
    await physics(12)
    await pad_axis(JOY_AXIS_LEFT_Y,0.)
    await pad_axis(JOY_AXIS_RIGHT_X,0.)
    check(absf(yaw-p.rotation.y)>.05 and start.distance_to(p.position)>.3,"walk and look")
    await pad_press(JOY_BUTTON_BACK)
    check(ui.page=="map","map")
    var old=ui.cursor
    await pad_axis(JOY_AXIS_LEFT_X,1.)
    await pad_axis(JOY_AXIS_LEFT_X,0.)
    await pad_press(JOY_BUTTON_A)
    check(ui.cursor.x>old.x and game.team_time>0.,"pin from stick")
    await pad_press(JOY_BUTTON_B)
    await pad_press(JOY_BUTTON_START)
    check(ui.page=="pause","pause")
    await pad_press(JOY_BUTTON_B)
    check(ui.page=="game","resume")
    var car=game.city.cars[0]
    place(car.exit_pos())
    await physics(24)
    await pad_press(JOY_BUTTON_X)
    check(game.drive_id==0,"pad enter car")
    if game.drive_id==0:
        var hood=game.hood
        await pad_press(JOY_BUTTON_Y)
        await pad_axis(JOY_AXIS_LEFT_Y,-1.)
        await physics(24)
        check(car.speed>1. and game.hood!=hood,"pad throttle and camera")
        await pad_axis(JOY_AXIS_LEFT_Y,0.)
        await pad_press(JOY_BUTTON_X)
        check(game.drive_id<0,"pad exit car")
    await shortcut(KEY_F3)
    check(not Prefs.pad_active,"keyboard prompts")

func barrels():
    await hit("play")
    await hit("start")
    await physics(12)
    var drum=game.city.props.filter(func(b):return b.kind=="drum")[0]
    var spot=Vector3(0,1.,-28.)
    place(spot+Vector3(0,-.93,5.))
    drum.freeze=true
    drum.position=spot
    var distances=[1.,4.,7.,10.,14.,15.,15.2]
    var expected=[400,300,200,100,50,50,0]
    for i in distances.size():
        var a=game.crowd[i]
        a.set_physics_process(false)
        a.hp=500 if i<4 else 100
        a.position=spot+Vector3(distances[i],-1.,0.)
    await physics(4)
    look_at_point(spot)
    game.player_shot(game.player.cam.global_position,game.player.cam.global_position.direction_to(spot),true)
    check(not drum.active and drum.collision_layer==0,"shot spent drum")
    await physics(5)
    await snap("burst")
    for i in distances.size():
        var damage=(500 if i<4 else 100)-game.crowd[i].hp
        print("QA burst ",distances[i]," m: ",damage)
        check(damage==expected[i],"damage at "+str(distances[i]))
        game.crowd[i].set_physics_process(true)
    check(game.burst_damage(Vector3(0,1,-124),Vector3(0,1,-127))==0,"solid cover")
    game.barrel_returns[drum.idx]=0.
    game.tick_round()
    check(drum.active and drum.visible and drum.collision_layer==2,"drum respawn")

func closest_fixture(kind,near):
    var closest=null
    for b in game.city.fixtures:
        if b.kind!=kind:continue
        if not closest or b.initial.origin.distance_to(near)<closest.initial.origin.distance_to(near):closest=b
    return closest

func launch_car(b,dir,speed):
    var car=game.city.cars.back()
    car.reset()
    car.position=b.initial.origin-dir*(3. if speed<3. else 5.)
    car.position.y=car.initial.origin.y
    car.rotation.y=atan2(-dir.x,-dir.z)
    car.drive(0)
    car.input_state(Vector2(0,-1),false)
    car.speed=speed
    car.velocity=dir*speed
    return car

func crash_course():
    await hit("play")
    net.apply_time(22,false,0)
    await hit("start")
    await physics(12)
    var pole=closest_fixture("lamp",Vector3(21.9,0,-44))
    var slow=launch_car(pole,Vector3.FORWARD,2.)
    slow.input_state(Vector2.ZERO,false)
    slow.position.z=pole.position.z+2.42
    await physics(14)
    check(not pole.broken and slow.position.z>pole.position.z+2.1,"slow contact leaves pole standing")
    for row in [["lamp",Vector3(21.9,0,-44),Vector3.FORWARD],["sign",Vector3(-21.63,0,-21.79),Vector3.BACK],["panel",Vector3(56,0,-74),Vector3.BACK],["rail",Vector3(-73.24,0,56),Vector3.RIGHT],["billboard",Vector3(57,0,-38),Vector3.FORWARD],["edge",Vector3(0,0,-125),Vector3.FORWARD]]:
        var b=closest_fixture(row[0],row[1])
        var dir=row[2]
        var start=b.initial.origin
        place(Vector3(start.x,.1,start.z)-dir*6.+dir.cross(Vector3.UP)*4.)
        look_at_point(start)
        var car=launch_car(b,dir,18.)
        await physics(17)
        print("QA hit ",b.kind," at ",start," broken=",b.broken," speed=",car.speed," body=",b.position)
        check(b.broken and not b.freeze and (b.kind=="edge" or car.speed>0.) and car.speed<20.,b.kind+" impact response")
        if b==pole:
            check(game.env.lamps[b.lamp_index]==null,"lamp off")
            await snap("pole_hit")
        await physics(26)
        if b.kind=="panel":await snap("panel_hit")
        if b.kind=="edge":check(game.city.in_bounds(car.position,2.),"edge remains closed")
        else:check((car.position-start).dot(dir)>0.,b.kind+" passage cleared")
        await physics(58)
        check(b.position.distance_to(start)>.35 and absf(b.basis.y.y)<.9,b.kind+" tipped over")
        if b==pole:await snap("pole_down")
    print("QA fixtures ",game.city.fixtures.size()," broken ",game.city.fallen.size())
    net.start_round()
    await physics(3)
    check(game.city.fallen.is_empty() and game.env.lamps[pole.lamp_index]!=null,"restore lights")
    for body in game.city.fixtures:
        check(body.freeze and not body.broken and body.transform.is_equal_approx(body.initial),"restore "+body.name)

func bounds():
    await hit("play")
    await hit("start")
    await physics(12)
    var city=game.city
    var p=game.player
    var car=city.cars[0]
    var space=game.get_world_3d().direct_space_state
    for side in 4:
        var angle=side*PI*.5
        var outward=Vector3.FORWARD.rotated(Vector3.UP,angle)
        var along=Vector3.RIGHT.rotated(Vector3.UP,angle)
        var edge=outward*city.limit+along*28.
        for offset in [0.,city.limit]:
            var corner=outward*city.limit+along*offset+Vector3.UP*33.
            var dir=(outward+along*offset/city.limit).normalized()
            check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(corner-dir*3.,corner+dir*3.,1)).is_empty(),"high edge %d / %s"%[side,offset])
        place(edge-outward*9.+Vector3.UP*.1,angle)
        await physics(5)
        if side==0:await snap("closure")
        Input.action_press("north")
        Input.action_press("sprint")
        await physics(81)
        Input.action_release("north")
        Input.action_release("sprint")
        check(city.in_bounds(p.position) and p.position.dot(outward)>city.limit-1.,"pedestrian edge %d"%side)
        car.position=edge-outward*6.+Vector3.UP*.034
        car.rotation.y=angle
        place(car.position+along*1.6)
        net.request(game.USE,car.mark)
        check(game.drive_id==0,"enter car at edge")
        car.speed=26.
        car.velocity=outward*26.
        Input.action_press("north")
        await physics(28)
        Input.action_release("north")
        check(city.in_bounds(car.position,2.) and car.position.dot(outward)>city.limit-4.,"vehicle edge %d"%side)
        car.rotation.y=angle-PI*.5
        car.position=edge-outward*1.24+Vector3.UP*.034
        net.request(game.EXIT_CAR)
        check(game.drive_id<0 and city.in_bounds(p.position,.38),"exit inside %d"%side)
        car.reset()
    place(Vector3(0,29,-112))
    look_at_point(Vector3(0,0,-134))
    await physics(4)
    await snap("roof_edge")

func beta5():
    await hit("play")
    await hit("start")
    await physics(28)
    var u=game.units[1]
    var npc=game.crowd[0]
    var p=game.player
    npc.set_physics_process(false)
    npc.position=p.position+Vector3.FORWARD*1.6
    await physics(3)
    for i in 7:
        u.last_fire=-2.
        game.host_shot(1,8,game.eye(u),game.eye(u).direction_to(npc.position+Vector3.UP))
        if i<6:check(npc.hp==100-(i+1)*15 and not npc.rig.flail and npc.fright>0.,"nonfatal punch "+str(i))
    npc.set_physics_process(true)
    check(npc.hp==0 and npc.rig.flail and npc.rig.crosses.visible,"seven punches")
    await physics(245)
    check(npc.rig.flail,"no automatic recovery")
    var hip=npc.rig.hip_world()
    place(Vector3(hip.x,.1,hip.z+1.5))
    await physics(10)
    look_at_point(npc.rig.hip_world())
    game.context()
    game.interact(false)
    await physics(20)
    check(npc.carrier==1 and game.held_id==game.city.props.size(),"body pickup")
    look_at_point(p.cam.global_position+Vector3.FORWARD)
    game.interact(true)
    var start=npc.rig.hip_world()
    await physics(14)
    check(npc.carrier==0 and npc.rig.hip_world().distance_to(start)>1.,"body throw")
    check(game.damage_for(u,false,3.)==100 and game.damage_for(u,false,26.)<100,"distance")
    var duck=game.city.interactions.filter(func(row):return row[0]=="duck")[0]
    if u.hold>=0:game.drop(1)
    place(duck[1])
    game.authorize(1,game.USE,game.city.interactions.find(duck),0,Vector3.ZERO,Vector3.ZERO)
    check(game.ducks==1 and Prefs.cfg.wallet==1,"first duck")
    game.duck_returns[duck[4]]=0.
    game.tick_round()
    check(not game.city.treasures[duck[4]][2],"duck returns")
    game.authorize(1,game.USE,game.city.interactions.find(duck),0,Vector3.ZERO,Vector3.ZERO)
    check(game.ducks==1 and Prefs.cfg.wallet==2,"repeat payout without duplicate progress")
    game.buy(4)
    game.buy(5)
    check(u.hp==125 and game.damage_for(u,true,1.)>15,"damage and HP perks")
    var barrel=game.city.props.filter(func(b):return b.kind=="drum")[0]
    place(Vector3(0,.1,12))
    barrel.position=Vector3(0,1.3,10)
    barrel.sleeping=false
    await physics(3)
    net.request(game.GRAB,barrel.idx)
    net.request(game.DROP,1,0,Vector3.ZERO,Vector3.FORWARD)
    check(barrel.armed,"barrel thrown")
    await physics(100)
    check(not barrel.armed and not barrel.active and not barrel.visible,"thrown barrel exploded")
    place(Vector3(-66.9,.12,-47.6))
    Input.action_press("north")
    await physics(51)
    Input.action_release("north")
    print("QA entrance ",p.position)
    check(p.position.z< -51.,"walk inside apartment building")
    var bank=Prefs.cfg.total_xp
    net.start_round()
    check(Prefs.cfg.total_xp==bank and bank>0 and Prefs.cfg.perks.max()==0,"round reset keeps XP")
    check(npc.hp==100 and not npc.rig.flail and (not npc.rig.crosses or not npc.rig.crosses.visible),"citizen reset")

func inputs():
    if DisplayServer.get_name()=="headless":
        check(false,"inputs need visible rendering")
        return
    print("QA viewport ",get_viewport().get_visible_rect()," control ",ui.size)
    await hit("play")
    check(ui.page=="lobby","play via GUI")
    if ui.page!="lobby":return
    click_at(ui.edit.nick.get_rect().get_center())
    await steps(3)
    check(ui.edit.nick.has_focus(),"nickname keyboard focus")
    ui.edit.nick.select_all()
    for ch in "Кеша":
        await shortcut(KEY_K,ch.unicode_at(0))
    print("QA nickname ",ui.edit.nick.text)
    await shortcut(KEY_ENTER)
    check(ui.page=="lobby" and Prefs.cfg.nickname=="Кеша" and not ui.focused(),"submit nick without starting")
    var where=ui.slides.get("hour",[])
    if not where.is_empty():
        var top=0
        for r in ui.bounds:
            if r[1]=="hour":top=r[0].get_center().y
        click_at(Vector2(where[0]+where[1]*.825,top))
        check(int(net.room_hour)==19,"hour slider")
    else:check(false,"hour not rendered")
    await hit("kind+")
    if not net.room_cycle:await hit("day_cycle")
    check(net.room_mode==1 and net.room_cycle,"mode and day cycle")
    await hit("general")
    await hit("quality+")
    await hit("resolution+")
    await hit("captions")
    await hit("hints")
    await hit("voice_chat")
    await hit("blood")
    await hit("device+")
    await hit("fps")
    await hit("vsync")
    check(Prefs.cfg.quality==3 and Prefs.cfg.resolution==2 and not Prefs.cfg.vsync and Prefs.cfg.fps,"quality display settings")
    check(not Prefs.cfg.blood and not Prefs.cfg.voice_chat and not Prefs.cfg.hints and not Prefs.cfg.captions,"toggles")
    await hit("controls")
    await hit("rebind_swap")
    await shortcut(KEY_Z)
    check(Prefs.cfg.bindings.get("swap")==KEY_Z,"input assignment")
    await hit("back")
    await shortcut(KEY_ESCAPE)
    check(ui.page=="title","lobby escapes")
    await hit("play")
    await hit("join")
    await hit("connect")
    check(ui.page=="join" and not net.joining() and ui.banner!="","empty code rejected")
    await hit("back")
    await hit("start")
    await delay(.41)
    check(ui.page=="game" and game.round_mode==1 and int(game.env.hour)==19,"mouse starts game")
    await shortcut(KEY_Z)
    check(game.player.bare,"rebound swap works")
    await shortcut(KEY_1)
    check(not game.player.bare,"select popper")
    await shortcut(KEY_B)
    check(ui.page=="store" and get_tree().paused,"keyboard shop")
    Prefs.cfg.wallet=6
    for i in 3:await hit("buy_1")
    check(Prefs.cfg.wallet==0 and Prefs.cfg.perks[1]==3,"three tiers with escalating costs")
    await shortcut(KEY_B)
    check(not game.paused and not get_tree().paused,"resume shop")
    await shortcut(KEY_M)
    check(ui.page=="map","keyboard map")
    click_at(ui.size*.5+Vector2(-20,-131))
    await steps(3)
    check(game.team_time>0. and absf(game.team_point.x-70.43)<.4,"map pin from viewport")
    await snap("map")
    await shortcut(KEY_M)
    await shortcut(KEY_Q)
    check(game.guidance>0. and game.marker_at!=null,"personal hint")
    await snap("pinned")
    await shortcut(KEY_ESCAPE)
    check(game.paused and ui.page=="pause","pause by key")
    await hit("general")
    await hit("controls")
    await hit("defaults")
    await shortcut(KEY_ESCAPE)
    await hit("leave")
    check(ui.page=="title" and not net.live,"leave via pause")
    await hit("exit")
    check(ui.ask_exit,"quit confirmation")
    await hit("stay")
    print("QA UI finished page=",ui.page," tag=",Prefs.cfg.nickname)

extends "res://scripts/rules.gd"
const City=preload("res://scenes/City.tscn")
const Player=preload("res://scenes/Player.tscn")
const Weather=preload("res://scripts/daylight.gd")
const Effects=preload("res://scripts/fx.gd")
const Link=preload("res://scripts/session.gd")
var qa
var ready_time=0.
var saved_record=0
var world_busy=false
var menu_tick=0.
var menu_flicker=0
var total_projectiles=0

func _ready():
    process_mode=Node.PROCESS_MODE_ALWAYS
    get_tree().auto_accept_quit=false
    link=Link.new()
    link.name="Session"
    add_child(link)
    link.setup(self)
    ui=load("res://scenes/MainMenu.tscn").instantiate()
    ui.game=self
    add_child(ui)
    Sound.spoken.connect(captioned)
    await get_tree().process_frame
    await get_tree().process_frame
    if quitting:return
    stage=Node3D.new()
    stage.name="Town"
    stage.process_mode=Node.PROCESS_MODE_PAUSABLE
    add_child(stage)
    env=Weather.new()
    stage.add_child(env)
    fx=Effects.new()
    stage.add_child(fx)
    cam=Camera3D.new()
    stage.add_child(cam)
    riding=Camera3D.new()
    riding.near=.038
    stage.add_child(riding)
    city=City.instantiate()
    stage.add_child(city)
    city.build(self,0)
    cam.position=city.menu_cam
    cam.look_at(city.menu_look)
    cam.fov=city.menu_fov
    cam.make_current()
    player=Player.instantiate()
    player.game=self
    stage.add_child(player)
    patrol=preload("res://scripts/patrol.gd").new()
    stage.add_child(patrol)
    patrol.setup(self)
    ensure_crowd(city.locals.size()+4)
    for j in range(60):
        await get_tree().physics_frame
        if city.can_route():break
    if quitting:return
    ready_world=true
    print("READY ",crowd.size()," NPC, nav ",city.nav_pos(Vector3(2,0,9))," cars ",city.cars.size())
    env.set_time(14.,false)
    if Prefs.server:
        for arg in OS.get_cmdline_user_args():
            if arg.begins_with("--port="):Prefs.cfg.port=clampi(int(arg.trim_prefix("--port=")),1024,65535)
        player.set_active(false)
        link.open_room("--upnp" in OS.get_cmdline_user_args())
        ui.open("server")
        if link.hosting():print("NOOO Server LAN: ",link.local_code()," UDP ",link.port)
    else:ui.open("title")
    if Prefs.is_test:
        qa=load("res://scripts/checks.gd").new()
        qa.name="Checks"
        add_child(qa)
        qa.setup(self)

func play():
    if ready_world and link.authority():link.start_round()

func new_round(h,day,rules,remaining):
    reset_objective()
    patrol.reset(h)
    trunk_id=-1
    Prefs.reset_perks()
    duck_returns.clear()
    barrel_returns.clear()
    found.clear()
    get_tree().paused=false
    fx.reset_round()
    if drive_id>=0:detach_local(city.spawns[0],.0)
    clear_players()
    city.is_replica=not link.authority()
    menu_mode=false
    for b in city.props:b.network_mode(city.is_replica)
    city.reset_state()
    for a in crowd:
        a.remote=city.is_replica
        a.reset()
    finished=false
    round_mode=rules
    time_left=remaining
    game_clock=0.
    net_events=0
    game_start=Time.get_ticks_msec()
    player.set_active(not Prefs.server)
    net_roster()
    if not Prefs.server:
        player.spawn(units[link.me].pos,0.)
        player.gun.visible=true
        player.cam.make_current()
        record_local()
    points=0
    ducks=0
    xp=0
    xp_flash=0.
    stolen.clear()
    guidance=0.
    team_time=0.
    team_last=-5000
    marker_at=null
    shopping=false
    atlas=false
    combo=0
    combo_left=0.
    held_id=-1
    sitting=-1
    paused=false
    prompt=""
    cap_left=0.
    music_time=0.
    env.set_time(h,day)
    Sound.state(false)
    Sound.ui("start")
    ui.open("server" if Prefs.server else "game")
    if not Prefs.server and not Prefs.is_test:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if rules==Prefs.MIDNIGHT:
        announce(Prefs.loc("До полуночи: хлопните 120 горожан, спрячьте 40","By midnight: pop 120 townsfolk, stow 40"))
    else:announce(Prefs.loc("Найдите все утки в городе!","Find all the ducks in town!") if rules==0 else Prefs.loc("Наберите максимум очков за 3 минуты!","Score as much as you can in 3 minutes!"))
    advice=10.
    print("ROUND ",link.me," players ",units.size()," client ",city.is_replica)

func set_pause(on,page="pause"):
    if menu_mode or finished:return
    paused=on
    get_tree().paused=on and not link.connected_room()
    player.disabled=on or sitting>=0 or drive_id>=0
    if not Prefs.is_test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
    player.press_cd=.26
    player.throw_cd=.26
    shopping=on and page=="store"
    atlas=on and page=="map"
    ui.open(page if on else "game")

func pause():
    set_pause(not paused)

func back():
    if link.hosting():link.lobby_again()
    else:
        link.close()
        to_title(false)

func to_title(lobby=false):
    reset_objective()
    patrol.reset(14.)
    Prefs.reset_perks()
    get_tree().paused=false
    fx.reset_round()
    if drive_id>=0:detach_local(city.spawns[0],.0)
    menu_mode=true
    paused=false
    finished=false
    shopping=false
    atlas=false
    held_id=-1
    sitting=-1
    clear_players()
    player.set_active(false)
    player.at_wheel=false
    city.is_replica=false
    for b in city.props:b.network_mode(false)
    city.reset_state()
    for a in crowd:
        a.remote=false
        a.reset()
    cam.make_current()
    env.set_time(link.room_hour if lobby else 14.,false)
    Sound.state(true)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    ui.open("server" if Prefs.server else ("lobby" if lobby else "title"))

func joined_lobby():
    ui.open("lobby")
    Sound.ui("collect",-10.)

func connection_lost(was,msg):
    if quitting:return
    if was:to_title(false)
    ui.open("join")
    ui.note(msg)

func shop_toggle():
    if menu_mode or finished:return
    if shopping:set_pause(false)
    else:set_pause(true,"store")

func buy(id):
    if menu_mode or finished:return
    if Prefs.buy(id):
        if id>=4:link.request(PERK,id,Prefs.cfg.perks[id])
        Sound.ui("collect",-7.)
        ui.note(Prefs.loc("Улучшение куплено","Upgrade purchased"))
    else:
        Sound.ui("empty",-10.)
        ui.note(Prefs.loc("Недостаточно уток или достигнут максимум","Not enough ducks or already maxed out"))

func _physics_process(dt):
    if not ready_world or quitting or menu_mode or finished:return
    if paused and not link.connected_room():return
    record_local()
    patrol.step(dt)
    if link.authority():tick_round()
    if Prefs.server:return
    if units[link.me].hp<=0:
        player.disabled=true
        return
    if paused:
        if drive_id>=0 and not passenger and link.authority():city.cars[drive_id].input_state(Vector2.ZERO,true)
        return
    var look=Prefs.pad_look(dt)
    if look!=Vector2.ZERO:
        look.y*=1. if Prefs.cfg.invert else -1.
        if drive_id>=0:
            cam_pan.x=wrapf(cam_pan.x-look.x,-PI,PI)
            cam_pan.y=clampf(cam_pan.y+look.y*.78,-1.11,1.08)
        elif not player.disabled:
            look*=1.-.33*player.gun.aim
            player.rotation.y=wrapf(player.rotation.y-look.x,-PI,PI)
            player.pitch=clampf(player.pitch+look.y*.78,-1.482,1.478)
    horn_cd=maxf(0.,horn_cd-dt)
    if drive_id>=0:
        control_ride(dt)
        return
    context()
    last_pad-=dt
    for p in city.bounce_pads:
        if player.position.distance_to(p)<2.13 and last_pad<=0. and player.velocity.y<=0.:
            player.force_jump(16.)
            last_pad=.8

func _process(dt):
    if not ready_world or quitting:return
    if paused and not link.connected_room():return
    clock+=dt
    guidance-=dt
    team_time-=dt
    xp_flash-=dt
    city.decorate(dt,clock)
    if menu_mode:
        cam.position=city.menu_cam+Vector3(.32*sin(clock*.26),.072*sin(clock*.41),.17*sin(clock*.27))
        cam.look_at(city.menu_look)
        return
    animate_guests(dt)
    if drive_id>=0:ride_camera(dt)
    if finished:return
    game_clock+=dt
    # Locking the lighting in the lobby doesn't stop the patrol clock.
    var next_hour=env.hour+dt/patrol.HOUR
    env.hour=fposmod(next_hour,24.)
    if round_mode==Prefs.MIDNIGHT and next_hour>=24. and link.authority():
        link.distribute("progress",[day_number+1,popped,stored])
    advice-=dt
    note_left-=dt
    cap_left-=dt
    hit_left-=dt
    combo_left-=dt
    if combo_left<=0.:combo=0
    if music_time>0.:
        music_time-=dt
        if music_time<=0.:Sound.mix()
    if round_mode==1 and patrol.restart_at<0.:
        time_left=maxf(0.,time_left-dt)
        if time_left<=0. and link.authority():
            link.distribute("finish",[])
    if link.authority():track_goals()

func track_goals():
    for b in city.props:
        if b.kind!="ball" or b.sleeping or b.touched<=0.:continue
        for p in city.centers:
            var delta=b.position-p
            if absf(delta.x)<3.54 and delta.y<2.74 and absf(absf(delta.z)-18.54)<.62 and game_clock>goal_locks.get(b.idx,-1.):
                goal_locks[b.idx]=game_clock+3.2
                add_points(500,"ГООООЛ!",b.last_owner)
                link.distribute("goal",[b.position])

func _input(e):
    if not ready_world or quitting:return
    Prefs.track_input(e)
    if ui.receive_input(e):
        get_viewport().set_input_as_handled()
        return
    if Prefs.server or menu_mode or finished:return
    if e is InputEventMouseMotion and drive_id>=0 and not paused:
        var factor=.00032+Prefs.cfg.sens*.000056
        cam_pan.x=wrapf(cam_pan.x-e.screen_relative.x*factor,-PI,PI)
        cam_pan.y=clampf(cam_pan.y+e.screen_relative.y*factor*(1. if Prefs.cfg.invert else -1.),-1.11,1.08)
    if e.is_action_pressed("store") and (not paused or shopping):
        shop_toggle()
        return
    if e.is_action_pressed("atlas") and (not paused or atlas):
        set_pause(not atlas,"map")
        return
    if e.is_action_pressed("pause_game"):pause()

func _notification(what):
    if what==NOTIFICATION_WM_CLOSE_REQUEST:quit_game()
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and ready_world and not menu_mode and not paused and not Prefs.is_test and not quitting:pause()

func quit_game():
    if quitting:return
    quitting=true
    get_tree().paused=false
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    if link:link.close()
    if city:
        for car in city.cars:
            if car.sound:car.sound.stop()
    Sound.finish()
    await get_tree().create_timer(.25).timeout
    get_tree().quit()

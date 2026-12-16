extends "res://ui/painter.gd"
const VERSION="BETA 14   /   PC"
var title_taps=0
var last_tap=-10.
var stick_dir=Vector2.ZERO
var repeat_at=0.
const KEYS_RU=["Вперёд","Назад","Влево","Вправо","Бег","Прыжок / тормоз","Присесть","Выстрел / удар","Прицел / блок","Перезарядка","Действие / выход","Осмотр","Убрать / достать","Говорить","Гудок","Камера машины","Улучшения","Карта и метки","Счёт","Найти утку","На площадь · держать"]
const KEYS_EN=["Forward","Back","Left","Right","Sprint","Jump / brake","Crouch","Fire / punch","Aim / guard","Reload","Use / exit","Inspect","Holster / draw","Hold to talk","Horn","Car camera","Upgrades","Town map / ping","Score","Find a duck","Respawn · hold"]
var wants_upnp=false
var ask_exit=false
var pin_mode=false
var ptt_info=0.
var last_route=""
var scroll_lan=0

func _ready():
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    make_entry("nick",tr2("Как вас зовут?","Nickname"),16)
    make_entry("join",tr2("Код или IP:порт","Code or IP:port"),65)
    make_entry("port","27842",5)
    make_entry("bonus","",64)
    edit.bonus.secret=true
    net.status.connect(note)
    net.changed.connect(room_event)

func room_event():
    if page=="join":edit.join.editable=not net.joining()
    if page=="invite" and net.hosting():edit.port.visible=false
    queue_redraw()

func _process(dt):
    age+=dt
    now+=dt
    if Prefs.pad_active and page not in ["game","load"] and rebinding=="" and not bounds.is_empty():
        pad_navigation(dt)
    if dragging!="" and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        dragging=""
        Prefs.save()
    queue_redraw()

func open(id):
    title_taps=0
    edit.bonus.clear()
    if net.voice.testing or id=="general":net.voice.stop_mic()
    if id=="general":net.voice.refresh_devices()
    if page=="join" and id!="join":net.stop_browse()
    if page in ["general","controls"]:Prefs.save()
    last_route=page
    if id in ["general","controls","store","map"] and page in ["title","pause","game","lobby"]:returning=page
    if id=="invite" and page!="invite":prev=page
    page=id
    if id=="map":cursor=size*.5-Vector2(201.,-1.)+Vector2(game.player.position.x,game.player.position.z)*2.57
    if id=="game":note_until=0.
    age=0.
    key_focus=""
    nav_index=-1
    rebinding=""
    dragging=""
    set_hover("")
    ask_exit=false
    bounds.clear()
    slides.clear()
    hide_entries()
    if id=="server" and not net.hosting():edit.port.text=str(Prefs.cfg.port)
    if id=="bonus":
        edit.bonus.placeholder_text=tr2("Введите код","Enter code")
        field("bonus",size.x*.5-272,size.y*.5-36,544)
        edit.bonus.grab_focus()
    if id=="title" and game.env:game.env.set_time(14.,false)
    if id=="lobby":
        edit.nick.editable=true
        edit.nick.text=Prefs.cfg.nickname
        edit.nick.placeholder_text=tr2("Ваш ник","Nickname")
        game.env.set_time(net.room_hour,false)
        wants_upnp=false
    if id=="invite":
        edit.port.text=str(Prefs.cfg.port)
    if id=="join":
        scroll_lan=0
        edit.join.placeholder_text=tr2("Код приглашения или IP:порт","Invite code or IP:port")
        edit.join.editable=not net.joining()
        edit.nick.text=Prefs.cfg.nickname
        if not Prefs.is_test:net.browse()
    queue_redraw()

func back_page():
    if ask_exit:
        ask_exit=false
        return
    match page:
        "title":ask_exit=true
        "bonus":open("title")
        "general","controls":
            Prefs.save()
            open(returning)
        "store","map":
            if returning=="game":game.set_pause(false)
            else:
                game.shopping=false
                game.atlas=false
                open(returning)
        "lobby":
            commit_nick()
            if net.connected_room():net.close()
            open("title")
        "invite":open(prev)
        "join":
            if net.joining():
                net.close()
                open("join")
            else:
                commit_nick()
                open("lobby")
        "pause":game.set_pause(false)
        "result":game.back()

func find_target(pos):
    for item in bounds:
        if item[0].has_point(pos):return item[1]
    return ""

func focused():
    var control=get_viewport().gui_get_focus_owner()
    return control is LineEdit and control.visible

func pad_focus():
    if bounds.is_empty():return
    set_hover("")
    var preferred="stay" if ask_exit else {"title":"play","lobby":"start","pause":"resume","map":"pin"}.get(page,"")
    var ids=bounds.map(func(item):return item[1])
    if not key_focus in ids:key_focus=preferred if preferred in ids else ids[0]
    nav_index=ids.find(key_focus)

func pad_navigation(dt):
    pad_focus()
    var axis=Input.get_vector("west","east","north","south",.26)
    if page=="map":
        var mid=size*.5-Vector2(201.,-1.)
        var edge=Vector2.ONE*(game.city.limit-.25)*2.57
        cursor=(cursor+axis*dt*475.).clamp(mid-edge,mid+edge)
        return
    var dir=Vector2.ZERO
    if axis.length()>.45:
        dir=Vector2(signf(axis.x),0) if absf(axis.x)>absf(axis.y) else Vector2(0,signf(axis.y))
    if dir!=Vector2.ZERO and (dir!=stick_dir or now>=repeat_at):
        repeat_at=now+(.33 if dir!=stick_dir else .105)
        move_focus(dir)
    stick_dir=dir

func move_focus(dir):
    pad_focus()
    if bounds.is_empty():return
    if dir.x and slides.has(key_focus):
        var info=slides[key_focus]
        var cur=net.room_hour if key_focus=="hour" else Prefs.cfg[key_focus]
        set_slider(key_focus,info[0]+info[1]*(cur+dir.x*info[4]-info[2])/(info[3]-info[2]))
        return
    var origin=bounds[nav_index][0].get_center()
    var best=INF
    for item in bounds:
        var delta=item[0].get_center()-origin
        var forward=delta.dot(dir)
        if forward<8.:continue
        var cost=forward+absf(delta.cross(dir))*2.
        if cost<best:
            best=cost
            key_focus=item[1]

func pad_button(button):
    if rebinding!="":
        if button==JOY_BUTTON_B:rebinding=""
        return
    if focused():get_viewport().gui_release_focus()
    pad_focus()
    if button in [JOY_BUTTON_B,JOY_BUTTON_START] or (page=="map" and button==JOY_BUTTON_BACK):
        back_page()
    elif button==JOY_BUTTON_A:
        if key_focus!="" and not slides.has(key_focus):click(key_focus)
    elif button in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
        var dir={JOY_BUTTON_DPAD_UP:Vector2.UP,JOY_BUTTON_DPAD_DOWN:Vector2.DOWN,JOY_BUTTON_DPAD_LEFT:Vector2.LEFT,JOY_BUTTON_DPAD_RIGHT:Vector2.RIGHT}[button]
        if page=="map":cursor+=dir*12.
        else:move_focus(dir)

func input_event(e):
    if page not in ["game","load"] and e is InputEventJoypadButton:
        if e.pressed:pad_button(e.button_index)
        return true
    if rebinding!="":
        if e is InputEventKey and e.pressed and not e.echo or e is InputEventMouseButton and e.pressed:
            var code= -e.button_index if e is InputEventMouseButton else (e.physical_keycode if e.physical_keycode!=0 else e.keycode)
            if code!=KEY_ESCAPE:
                if not Prefs.remap(rebinding,code):note(tr2("Эта клавиша зарезервирована","This key is reserved"))
                else:Sound.ui("latch",-14.,1.4)
            rebinding=""
        return true
    if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F3 and not focused():
        Prefs.cfg.fps=not Prefs.cfg.fps
        Prefs.save()
        return true
    if page=="game" or page=="load":return false
    if e is InputEventKey and e.pressed and not e.echo:
        if e.keycode==KEY_ESCAPE:
            if page=="bonus":
                back_page()
                return true
            if focused():
                if edit.nick.has_focus():commit_nick()
                else:get_viewport().gui_release_focus()
            else:back_page()
            return true
        if focused():return false
        if (page=="store" and e.is_action_pressed("store")) or (page=="map" and e.is_action_pressed("atlas")):
            back_page()
            return true
        if e.keycode in [KEY_UP,KEY_DOWN,KEY_TAB] and not bounds.is_empty():
            var step=-1 if e.keycode==KEY_UP or e.shift_pressed else 1
            nav_index=posmod(nav_index+step,bounds.size())
            key_focus=bounds[nav_index][1]
            set_hover("")
            return true
        if key_focus!="" and slides.has(key_focus) and e.keycode in [KEY_LEFT,KEY_RIGHT]:
            var cur=net.room_hour if key_focus=="hour" else Prefs.cfg[key_focus]
            var info=slides[key_focus]
            var next=clampf(cur+(info[4] if e.keycode==KEY_RIGHT else -info[4]),info[2],info[3])
            set_slider(key_focus,info[0]+info[1]*(next-info[2])/(info[3]-info[2]))
            Prefs.save()
            return true
        if e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
            if key_focus!="":click(key_focus)
            elif ask_exit:click("quit")
            elif page=="title":click("play")
            elif page=="bonus":click("redeem")
            elif page=="lobby" and net.authority():click("start")
            elif page=="join" and not net.joining():click("connect")
            return true
    if e is InputEventMouseMotion:
        cursor=e.position
        key_focus=""
        nav_index=-1
        if dragging!="":
            set_slider(dragging,cursor.x)
            return true
        set_hover(find_target(cursor))
    if e is InputEventMouseButton:
        cursor=e.position
        if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed and not focused():
            back_page()
            return true
        if e.button_index!=MOUSE_BUTTON_LEFT:return false
        if not e.pressed:
            if dragging!="":
                dragging=""
                Prefs.save()
                return true
            return false
        for box in edit.values():
            if box.visible and box.get_rect().has_point(cursor):return false
        if edit.nick.has_focus():commit_nick()
        if focused():get_viewport().gui_release_focus()
        var id=find_target(cursor)
        if slides.has(id):
            dragging=id
            set_slider(id,cursor.x)
        elif id!="":click(id)
        return true
    return false

func set_slider(id,x):
    if not slides.has(id):return
    var item=slides[id]
    var t=clampf((x-item[0])/float(item[1]),0.,1.)
    var v=roundi(snappedf(lerpf(item[2],item[3],t),float(item[4])))
    if id=="hour":
        if int(net.room_hour)!=v:net.apply_time(v,net.room_cycle,net.room_mode)
        return
    Prefs.cfg[id]=v
    if id in ["music","volume","voices"]:Sound.mix()

func rotate_option(id,d):
    var c=Prefs.cfg
    match id:
        "lang":c.locale="en" if c.locale=="ru" else "ru"
        "quality":
            c.quality=posmod(c.quality+d,4)
            Prefs.apply_quality()
        "resolution":
            c.resolution=posmod(c.resolution+d,Prefs.SIZES.size())
            Prefs.apply_screen()
        "device":
            net.voice.stop_mic()
            var list=net.voice.devices
            c.device=list[posmod(list.find(c.device)+d,list.size())]
        "kind":net.apply_time(net.room_hour,net.room_cycle,posmod(net.room_mode+d,Prefs.MODES.size()))
        "difficulty":
            if not net.authority() or net.live or not net.police:return
            net.difficulty=posmod(net.difficulty+d,Prefs.DIFFICULTY.size())
            c.difficulty=net.difficulty
            net.update_room()
    Prefs.save()

func copy_code(code):
    if code=="":return
    if DisplayServer.get_name()!="headless":DisplayServer.clipboard_set(code)
    note(tr2("Код скопирован. Отправьте его другу.","Code copied. Send it to your friend."))

func click(id):
    if id=="":return
    if page=="server":
        match id:
            "server_stop":
                net.close()
                game.to_title()
                return
            "server_open":
                if commit_port() and net.open_room():open("server")
                return
            "server_restart":
                if net.live:net.start_round()
                return
            "server_exit":
                game.quit_game()
                return
            "kind+","kind-","difficulty+","difficulty-","police","pvp","day_cycle":
                if net.live:return
    if id=="logo" and page=="title" and not ask_exit:
        title_taps=title_taps+1 if now-last_tap<2. else 1
        last_tap=now
        Sound.ui("latch",-13.,.9+.1*title_taps)
        if title_taps==5:open("bonus")
        return
    if id=="redeem" and page=="bonus":
        if Prefs.redeem(edit.bonus.text):
            open("title")
            Sound.ui("collect")
            note(tr2("Всё оружие открыто! Выбери его в «Играть».","All weapons unlocked! Choose one in Play."))
        else:
            note(tr2("Неверный код","Invalid code"))
            edit.bonus.grab_focus()
            edit.bonus.select_all()
        return
    if id.begins_with("popper_") and page=="lobby" and not net.live:
        var index=int(id.trim_prefix("popper_"))
        if net.protocol==10011 or (net.protocol==10012 and Prefs.cfg.lvl_xp<Prefs.POPPERS[index].xp):
            note(tr2("Недоступно у этого хоста","Unavailable on this host"))
            return
        if Prefs.allowed_pop(index,Prefs.cfg.lvl_xp,Prefs.cfg.all_poppers)!=index:
            note(tr2("Осталось побед в «До полуночи»: %d","Till Midnight wins needed: %d")%ceili((Prefs.POPPERS[index].xp-Prefs.cfg.lvl_xp)/float(Prefs.WIN_XP)))
            return
        Prefs.cfg.popper=index
        Prefs.save()
        Sound.ui("latch")
        return
    if id.begins_with("meal_") and page=="store" and not game.menu_mode:
        net.request(game.FOOD,int(id.trim_prefix("meal_")))
        return
    if id=="police" and net.authority() and not net.live:
        net.police=not net.police
        Prefs.cfg.police=net.police
        Prefs.save()
        net.update_room()
        return
    if id=="pvp" and net.authority() and not net.live:
        net.pvp=not net.pvp
        net.own_pvp=net.pvp
        net.update_room()
        return
    Sound.ui("hover",-14.,.84)
    if id.begins_with("rebind_"):
        rebinding=id.trim_prefix("rebind_")
        return
    if id.begins_with("buy_"):
        game.buy(int(id.trim_prefix("buy_")))
        return
    if id.begins_with("room_"):
        var n=int(id.trim_prefix("room_"))
        if n<net.rooms.size():
            edit.join.text=net.rooms[n][0]
            click("connect")
        return
    if id.ends_with("+") or id.ends_with("-"):
        rotate_option(id.left(-1),1 if id.ends_with("+") else -1)
        return
    if id in ["invert","day_cycle","full","vsync","fps","captions","voice_chat","hints","blood"]:
        Prefs.cfg[id]=not Prefs.cfg[id]
        if id in ["full","vsync"]:Prefs.apply_screen()
        if id=="day_cycle":net.apply_time(net.room_hour,not net.room_cycle,net.room_mode)
        if id=="voice_chat" and not Prefs.cfg.voice_chat:net.voice.clear()
        if id=="blood":game.fx.splashes.set_visible_effects(Prefs.cfg.blood)
        Prefs.save()
        return
    match id:
        "play":open("lobby")
        "pin":
            var origin=size*.5-Vector2(201.,-1.)
            game.team_pin((cursor-origin)/2.57)
        "start":
            if page=="lobby":commit_nick()
            game.play()
        "store","map","general","controls":
            if page=="lobby":commit_nick()
            if page=="pause" and id=="store":game.shopping=true
            if page=="pause" and id=="map":game.atlas=true
            open(id)
        "leave":game.back()
        "defaults":
            Prefs.defaults()
            Prefs.cfg.sens=45
            Prefs.cfg.pad_sens=48
            Prefs.cfg.invert=false
            Prefs.save()
            note(tr2("Управление сброшено","Controls reset"))
        "invite":
            if page=="lobby":commit_nick()
            open("invite")
        "join":
            commit_nick()
            open("join")
        "upnp":
            if net.hosting():net.open_gateway()
            else:wants_upnp=not wants_upnp
        "create":
            if commit_port():
                if net.open_room(wants_upnp,Prefs.is_test):edit.port.visible=false
        "copy":copy_code(net.local_code())
        "internet":copy_code(net.external_code())
        "address":net.select_ip()
        "cancel_room":
            net.close()
            open("lobby")
        "discover":
            if not Prefs.is_test:net.browse()
            scroll_lan=0
        "next_lan":scroll_lan=4 if scroll_lan==0 else 0
        "paste":
            if DisplayServer.get_name()!="headless":edit.join.text=DisplayServer.clipboard_get().strip_edges().left(65)
        "connect":
            if net.joining():return
            commit_nick()
            if net.join_room(edit.join.text.strip_edges()):edit.join.release_focus()
        "resume":game.set_pause(false)
        "back":back_page()
        "exit":ask_exit=true
        "quit":game.quit_game()
        "stay":ask_exit=false

func bonus_page():
    shade()
    var x=size.x*.5-312
    var y=size.y*.5-150
    rect(x,y,624,300,INK,24)
    center(tr2("Секретный код","Secret code"),x+40,y+74,544,36,PAPER,Art.font_title)
    btn("redeem",tr2("Активировать","Redeem"),x+274,y+202,310,60,1)
    btn("back",tr2("Назад","Back"),x+40,y+202,218,60)

func title_page():
    left_shade()
    var y=size.y*.5-311.
    var x=maxf(68.,size.x*.048)
    rect(x,y-7,211,38,MINT,9)
    center(VERSION,x+4,y+20,203,21,INK,HEAD)
    draw_set_transform(Vector2(x-8,y+157+sin(now*1.6)*2.1),-.068)
    text("НЕЕЕЕТ!",6,11,101,Color("f8523f"),Art.font_title,-1,HORIZONTAL_ALIGNMENT_LEFT,20)
    text("НЕЕЕЕТ!",0,0,101,PAPER,Art.font_title,-1,HORIZONTAL_ALIGNMENT_LEFT,10)
    draw_set_transform(Vector2.ZERO)
    text(tr2("ГОРОД ПЕРЕПОЛОХ","TOWN OF TURMOIL"),x,y+218,26,GOLD,HEAD)
    menu_item("play",tr2("ИГРАТЬ","PLAY"),x,y+259,true)
    menu_item("store",tr2("УЛУЧШЕНИЯ","UPGRADES"),x,y+350)
    menu_item("general",tr2("НАСТРОЙКИ","SETTINGS"),x,y+428)
    menu_item("exit",tr2("ВЫХОД","EXIT"),x,y+506)
    profile()
    hot("logo",x-18,y+36,Art.font_title.get_string_size("НЕЕЕЕТ!",HORIZONTAL_ALIGNMENT_LEFT,-1,101).x+30,139)
    text(tr2("Соло или с друзьями   /   до 8 игроков","Play solo or bring friends   /   up to 8 players"),x,size.y-52,21,SKY,Art.font_bold,515,HORIZONTAL_ALIGNMENT_LEFT,3)
    if ask_exit:
        bounds.clear()
        var a=size.x*.5-316
        var b=size.y*.5-128
        shade()
        rect(a,b,632,256,INK,24)
        center(tr2("Уже уходите?","Leaving so soon?"),a+24,b+81,584,37,PAPER,Art.font_title)
        btn("stay",tr2("Остаться","Stay"),a+40,b+142,259,66,1)
        btn("quit",tr2("Выйти","Quit"),a+320,b+142,269,66,0)

func profile():
    var a=size.x-427
    rect(a,36,386,87,Color("102339ec"),19)
    draw_texture_rect(BADGE,Rect2(a+14,46,66,66),false)
    text(Prefs.cfg.nickname,a+94,74,25,PAPER,HEAD,178)
    text("%d XP"%Prefs.cfg.total_xp,a+94,102,19,SKY,Art.font_bold,178)
    duck(a+304,80,19.)
    text(str(Prefs.cfg.wallet),a+333,89,25,GOLD,HEAD,43)

func pause_page():
    shade(.31)
    left_shade()
    var x=76
    var y=size.y*.5-340
    text(tr2("ПАУЗА","PAUSE") if not net.connected_room() else tr2("В СЕТИ","ONLINE"),x,y+57,60,PAPER,Art.font_title)
    if net.connected_room():
        text(tr2("Игра продолжается","Game still running"),x,y+102,24,MINT)
    else:text(tr2("Переполох","Turmoil"),x,y+102,24,GOLD)
    menu_item("resume",tr2("ПРОДОЛЖИТЬ","RESUME"),x,y+144,true)
    menu_item("store",tr2("УЛУЧШЕНИЯ","UPGRADES"),x,y+236)
    menu_item("map",tr2("КАРТА","TOWN MAP"),x,y+313)
    menu_item("general",tr2("НАСТРОЙКИ","SETTINGS"),x,y+390)
    var off=0
    if net.hosting():
        menu_item("invite",tr2("ПРИГЛАШЕНИЕ","INVITE"),x,y+467)
        off=77
    menu_item("leave",tr2("В ЛОББИ","BACK TO LOBBY") if net.hosting() else tr2("В ГЛАВНОЕ МЕНЮ","MAIN MENU"),x,y+467+off)
    text(tr2("Зажмите %s в игре для возврата на площадь","Hold %s in game to respawn")%Prefs.keyname("respawn"),x,size.y-46,20,SKY)
    profile()

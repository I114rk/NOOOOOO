extends "res://ui/settings.gd"
const BACK=Color("0a1e32df")
const MAP_EN={"Супермаркет":"Supermarket","Продукты":"Grocery","Двор":"Yard","Парковка":"Car park","Гаражи":"Garages","Промзона":"Factory","Стройка":"Construction","Остановка":"Bus stop","Площадь Утки":"Duck Square","Стадион":"Stadium","Парк Мира":"Peace Park"}

func _draw():
    if not game:return
    bounds.clear()
    slides.clear()
    if not game.ready_world:
        var middle=size*.5
        draw_rect(Rect2(Vector2.ZERO,size),INK)
        duck(middle.x,middle.y-98+sin(now*4.)*6.,45)
        center("НЕЕЕЕТ!",0,middle.y+33,size.x,81,PAPER,Art.font_title)
        center(tr2("ГОТОВИМ ПЕРЕПОЛОХ","PREPARING THE TOWN")+".".repeat(int(now*3)%4),0,middle.y+113,size.x,25,GOLD,HEAD)
        return
    match page:
        "title":title_page()
        "bonus":bonus_page()
        "lobby":lobby_page()
        "invite":invite_page()
        "join":join_page()
        "general","controls":settings_page()
        "store":store_page()
        "pause":pause_page()
        "game":render_game()
        "map":map_page()
        "result":scores(true)
    if Prefs.cfg.fps:right(str(Engine.get_frames_per_second())+" FPS",size.x-162,24,142,18,MINT,HEAD,4)
    if now<note_until and banner!="":
        var width=clampf(Art.font_bold.get_string_size(banner,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+72.,272.,size.x-156)
        rect((size.x-width)*.5,17,width,54,MINT,15)
        center(banner,(size.x-width)*.5+17,52,width-34,22,INK)

func clock_text():
    var mins=int(ceilf(game.time_left)) if game.round_mode==1 else int(fposmod(game.env.hour,24.)*60.)
    return "%02d:%02d"%[mins/60,mins%60]

func render_game():
    var cx=size.x*.5
    var cy=size.y*.5
    var w=size.x
    var h=size.y
    var p=game.player
    var gun=p.gun
    var car=game.drive_id>=0
    var patrol=game.patrol
    if patrol.restart_at>=0.:
        shade(.53)
        var caught=tr2("Полиция вас догнала","Police caught you") if patrol.suspect==net.me else tr2("Полиция догнала напарника","Police caught your teammate")
        center(caught,0,cy-16,w,41,SALMON,HEAD,5)
        center(tr2("Раунд начнётся заново","Restarting round"),0,cy+44,w,28,PAPER,HEAD,4)
        return
    var eta=maxi(0,ceili(patrol.next_at-game.game_clock))
    var status=tr2("Патруль через %d:%02d","Patrol in %d:%02d")%[eta/60,eta%60]
    if patrol.visible:status=tr2("Патруль в городе","Patrol on duty")
    if net.police:
        var chase=patrol.suspect!=0
        if chase:status=tr2("ЗА ВАМИ ПОГОНЯ","IN PURSUIT") if patrol.suspect==net.me else tr2("Погоня за другом","Chasing teammate")
        rect(35,235,255,42,BACK,12)
        var flash=patrol.visible and int(now*6.)%2==0
        draw_circle(Vector2(57,256),7,SALMON if flash else Color("58acff"),true,-1,true)
        text(status,76,263,19,SALMON if chase else PAPER,HEAD,207)
    if patrol.visible and not patrol.suspect and not p.bare and game.sitting<0:
        var key=Prefs.keyname("duck" if car else "swap")
        text(key+tr2("   Убрать хлопушку","   Holster"),36,308,21,GOLD,HEAD,310,HORIZONTAL_ALIGNMENT_LEFT,4)
    if game.units.has(net.me):
        var me=game.units[net.me]
        rect(35,169,221,53,BACK,14)
        text(("PvP   " if net.pvp else "")+"%d / %d HP"%[me.hp,me.max_hp],49,203,21,MINT if me.hp>30 else SALMON,HEAD)
        if me.hp==0:
            rect(cx-250,cy-45,500,90,BACK,18)
            center(tr2("Возрождение…","Respawning…"),cx-240,cy+10,480,32,GOLD,HEAD)
            return
    var bonus=game.combo>1 and game.combo_left>0.
    rect(35,34,205 if bonus else 164,83,BACK,18)
    text(tr2("ОЧКИ","SCORE"),54,64,17,SKY,HEAD)
    text(game.points,53,102,35,PAPER,HEAD,118)
    if bonus:
        text("×"+str(game.combo),173,99,29,GOLD,HEAD,54)
        rect(55,109,159*game.combo_left/4.2,4,GOLD,2)
    if game.xp_flash>0.:
        var val="+%d XP"%game.xp_last+ (tr2("  ·  ПРЫЖОК ×3","  ·  AIR ×3") if game.xp_air else "")
        text(val,41,151-(1.65-game.xp_flash)*8,23,MINT,HEAD,312,HORIZONTAL_ALIGNMENT_LEFT,5)
    rect(w-327,34,292,66,BACK,16)
    duck(w-289,69,20)
    text("%d / %d"%[game.ducks,game.city.treasures.size()],w-256,77,24,GOLD,HEAD,85)
    line(Vector2(w-156,50),Vector2(w-156,84),MID,3)
    right(clock_text(),w-151,77,95,24,SALMON if game.round_mode==1 and game.time_left<20. else PAPER,HEAD)
    if game.round_mode==Prefs.MIDNIGHT:
        rect(w-327,108,292,110,BACK,15)
        text(tr2("ДЕНЬ %d","DAY %d")%game.day_number,w-309,136,18,GOLD,HEAD)
        for i in 2:
            var n=game.popped if i==0 else game.stored
            var goal=game.GOAL if i==0 else game.STOWED
            var y=166+32*i
            text(tr2(["Горожане","В багажниках"],["Townsfolk","In trunks"])[i],w-309,y,19,SKY)
            right("%d / %d"%[n,goal],w-155,y,102,19,MINT if n>=goal else PAPER,HEAD)
    if net.connected_room():
        var pos=247 if game.round_mode==Prefs.MIDNIGHT else 129
        var online=tr2("В сети","Online")+"   "+str(net.members.size())
        if Prefs.cfg.voice_chat:online+="    /    "+Prefs.keyname("voice")+"  "+tr2("голос","talk")
        right(online,w-365,pos,315,20,ICE,Art.font_bold,4)
        if net.voice.talking:
            pos+=38
            rect(w-274,pos-24,224,31,BACK,8)
            text(tr2("Микрофон","Microphone"),w-262,pos,19,MINT,HEAD,127)
            rect(w-134,pos-15,70,10,MID,5)
            rect(w-134,pos-15,minf(net.voice.peak*2.,1.)*70,10,MINT,5)
        for id in net.voice.in_chat:
            if not net.members.has(id):continue
            pos+=35
            right("●  "+net.members[id],w-397,pos,350,21,MINT,Art.font_bold,5)
    if game.note_left>0.:
        var msg=game.hud_note
        var span=clampf(Art.font_bold.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+68,230,774)
        rect(cx-span*.5,42,span,51,BACK,14)
        center(msg,cx-span*.5+14,76,span-28,24,GOLD)
    if game.guidance>0. and game.marker_at!=null:marker(game.marker_at,game.ping_text,GOLD)
    if game.team_time>0.:marker(game.team_point,game.team_label,MINT,true)
    if game.sitting<0 and not gun.inspect:
        var distance=(10.-gun.aim*5.+gun.kick*48.+p.dispersion*15.) if not p.bare else 13.
        var color=GOLD if game.hit_left>0. else ICE
        var mid=Vector2(cx,cy)
        for i in 4:
            var axis=Vector2.from_angle(PI*.5*i+(.7854 if game.hit_left>0. else 0.))
            line(mid+axis*distance,mid+axis*(distance+9),INK,5.3)
            line(mid+axis*distance,mid+axis*(distance+9),color,2.65)
        draw_circle(mid,3.,INK,true,-1,true)
        draw_circle(mid,1.8,color,true,-1,true)
    if game.prompt!="" and not car:
        var wid=clampf(Art.font_bold.get_string_size(game.prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+58.,143.,834.)
        rect(cx-wid*.5,cy+96,wid,51,BACK,12)
        center(game.prompt,cx-wid*.5+10,cy+131,wid-20,24,MINT)
    if Prefs.cfg.captions and game.cap_left>0.:
        var l=clampf(Art.font_bold.get_string_size(game.caption,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x+56.,99.,780.)
        rect(cx-l*.5,h-213,l,52,Color("071629c2"),12)
        center(game.caption,cx-l*.5+13,h-177,l-26,26,PAPER)
    if car:vehicle_hud(p,w,h)
    else:
        rect(35,h-112,276,77,BACK,15)
        text(tr2("ВЫНОСЛИВОСТЬ","STAMINA"),55,h-78,17,SKY,HEAD)
        right(str(ceili(p.stamina)),218,h-78,71,20,PAPER,HEAD)
        rect(55,h-64,234,11,MID,5)
        rect(55,h-64,2.34*p.stamina,11,SALMON if p.stamina<22. or p.out_of_breath else MINT,5)
        if p.boost>0.:text(tr2("ГАЗИРОВКА  %d с","SODA  %d s")%ceili(p.boost),43,h-129,22,GOLD,HEAD,265,HORIZONTAL_ALIGNMENT_LEFT,5)
        if p.rescue>.0:
            rect(cx-106,cy+30,212,7,BACK,3)
            rect(cx-106,cy+30,212*minf(1.,p.rescue/1.15),7,MINT,3)
        if Prefs.cfg.hints and game.advice>0.:
            var hotkeys=tr2("%s   найти утку     %s   киоск     %s   карта     %s   кулаки","%s   find duck     %s   shop     %s   map     %s   fists")%[Prefs.keyname("ping"),Prefs.keyname("store"),Prefs.keyname("atlas"),Prefs.keyname("swap")]
            rect(cx-314,h-84,628,48,BACK,13)
            if Prefs.pad_active:
                var labels=tr2(["Поиск","Киоск","Карта","Кулаки"],["Locate","Shop","Map","Fists"])
                for i in 4:
                    var left=cx-278+i*150
                    pad_icon(["ping","store","atlas","swap"][i],left,h-60)
                    text(labels[i],left+34,h-53,20,PAPER)
            else:center(hotkeys,cx-295,h-52,590,21,PAPER)
    if game.sitting<0 and game.held_id<0:
        if p.bare:
            rect(w-233,h-112,196,77,BACK,16)
            center(tr2("КУЛАКИ","FISTS"),w-220,h-64,170,24,GOLD,HEAD)
        else:
            rect(w-251,h-119,216,84,BACK,16)
            center(str(gun.ammo),w-243,h-61,74,42,PAPER,HEAD)
            center(Prefs.pop_name(gun.variant_id),w-169,h-82,122,18,GOLD,HEAD)
            rect(w-165,h-70,114,10,MID,4)
            if gun.ammo:rect(w-165,h-70,114.*gun.ammo/gun.profile.size,10,GOLD,4)
            if gun.fill or gun.ammo==0:
                var msg=tr2("Зарядка…","Reloading…") if gun.fill else Prefs.keyname("reload")+tr2("  Зарядить","  Reload")
                right(msg,w-320,h-134,279,21,GOLD,HEAD,5)
    if Input.is_action_pressed("scores"):scores(false)

func vehicle_hud(p,w,h):
    var car=game.city.cars[game.drive_id]
    var speed=roundi(absf(car.speed)*3.6)
    var cx=w*.5
    rect(35,h-156,306,121,BACK,17)
    text(tr2("ПАССАЖИР","PASSENGER") if game.passenger else tr2("ВОДИТЕЛЬ","DRIVER"),56,h-120,20,MINT,HEAD)
    text(str(speed),54,h-63,49,PAPER,HEAD,109)
    text(tr2("км/ч","km/h"),167,h-66,23,SKY,HEAD)
    text("R" if car.speed<-.1 else "D",273,h-65,31,GOLD,HEAD)
    if car.cargo>=0:text(tr2("Багажник занят","Trunk occupied"),41,h-172,21,GOLD,HEAD,294,HORIZONTAL_ALIGNMENT_LEFT,4)
    if Prefs.cfg.hints:
        var hint=tr2("%s  камера     %s  гудок     %s  выйти","%s  camera     %s  horn     %s  exit")%[Prefs.keyname("camera"),Prefs.keyname("horn"),Prefs.keyname("interact")]
        var aim=tr2("%s  огонь    %s  прицел","%s  fire    %s  aim")%[Prefs.keyname("blast"),Prefs.keyname("aim")]
        if p.bare:aim=Prefs.keyname("duck")+tr2("  достать хлопушку","  draw popper")
        if not game.passenger:aim+=tr2("     %s  тормоз","     %s  brake")%Prefs.keyname("jump")
        rect(cx-303,h-128,606,93,BACK,16)
        center(hint,cx-289,h-89,578,22,PAPER)
        center(aim,cx-289,h-56,578,21,GOLD)

func marker(p,label,color,team=false):
    var cam=get_viewport().get_camera_3d()
    var q=cam.unproject_position(p)
    var c=color
    if cam.is_position_behind(p):
        q=Vector2(65 if (cam.to_local(p)).x<0. else size.x-65,size.y*(.65 if team else .46))
    q.x=clampf(q.x,95,size.x-95)
    q.y=clampf(q.y,team_min_height(team),size.y-168)
    if q.distance_to(size*.5)<47.:q.y-=68.
    map_pin(q,c,14.)
    var dist=roundi(game.player.position.distance_to(p))
    var diff=p.y-game.player.position.y
    var suffix=""
    if not team and absf(diff)>2.7:suffix="  ↑" if diff>0 else "  ↓"
    center(label+"   "+str(dist)+tr2(" м"," m")+suffix,q.x-94,q.y-26,188,20,c,HEAD,5)

func team_min_height(team):
    return 199. if team else 148.

func scores(done):
    var x=size.x*.5-485
    var y=size.y*.5-355
    var title=tr2("Время вышло","Time is up") if done else tr2("Результаты","Scores")
    var aside=tr2("Переполох","Turmoil")
    if game.round_mode==Prefs.MIDNIGHT:
        if done:title=tr2("Город пройден!","Town complete!")
        aside=tr2("День %d · %d / %d · Спрятано: %d","Day %d · %d / %d · Stowed: %d")%[game.day_number,game.popped,game.GOAL,game.stored]
    cover(x,y,970,710,title,aside)
    text(tr2("ИГРОК","PLAYER"),x+80,y+155,19,SKY,HEAD)
    right(tr2("ОЧКИ","POINTS"),x+458,y+155,211,19,SKY,HEAD)
    right("XP",x+750,y+155,125,19,SKY,HEAD)
    var rows=game.units.values()
    rows.sort_custom(func(a,b):return a.score>b.score)
    for i in rows.size():
        var u=rows[i]
        var yy=y+177+i*(47 if game.win_xp else 51)
        rect(x+50,yy,870,45,MID if u.id==net.me else NAVY,10)
        text(str(i+1),x+76,yy+32,23,GOLD,HEAD)
        text(u.tag,x+139,yy+32,23,PAPER,Art.font_bold,311)
        right(str(u.score),x+466,yy+32,201,23,GOLD,HEAD)
        right(str(u.xp),x+700,yy+32,175,23,MINT,HEAD)
    if done:
        if game.win_xp:
            var reward="+%d LVL XP  ·  "%game.win_xp+tr2("Ур. %d","Lv. %d")%Prefs.level()
            for i in [1,2]:
                if not Prefs.cfg.all_poppers and Prefs.cfg.lvl_xp==Prefs.POPPERS[i].xp:reward+=tr2("  ·  Открыто: ","  ·  Unlocked: ")+Prefs.pop_name(i)
            center(reward,x+50,y+584,870,24,MINT,HEAD)
        btn("leave",tr2("В лобби","To lobby") if net.hosting() else tr2("Выйти","Leave"),x+50,y+608,287,60)
        if net.authority():btn("start",tr2("ЕЩЁ РАЗ","PLAY AGAIN"),x+497,y+608,423,60,1)
        else:right(tr2("Ожидаем хоста","Waiting for host"),x+450,y+647,456,24,MINT)
    else:
        text(tr2("Личный опыт","Total experience")+"     %d XP"%Prefs.cfg.total_xp,x+51,y+645,24,SKY)
        duck(x+799,y+637,21)
        text(str(Prefs.cfg.wallet),x+837,y+647,28,GOLD,HEAD)

func map_coord(mid,p):
    return mid+Vector2(p.x,p.z)*2.57

func map_page():
    var x=size.x*.5-589
    var y=size.y*.5-413
    var mid=Vector2(x+388,y+414)
    shade()
    rect(x,y,1178,826,INK,30)
    rect(mid.x-344,mid.y-344,688,688,Color("244654"),16)
    for zone in [[Vector2(0,55.8),Color("235747")],[Vector2(-56,55.8),Color("2f6556")],[Vector2(56,-56),Color("594b47")],[Vector2(55,0),Color("2d4d52")],[Vector2(0,0),Color("385364")]]:
        var m=mid+zone[0]*2.57
        rect(m.x-53,m.y-53,106,106,zone[1],8)
    for tree in game.city.trees:
        draw_circle(map_coord(mid,tree),3.7,Color("3c8366"))
    for obstacle in game.city.obstacles:
        var box=obstacle[1]
        if maxf(box.x,box.z)<3.:continue
        draw_set_transform(map_coord(mid,obstacle[0]),-obstacle[2])
        var ext=Vector2(maxf(box.x,1.),maxf(box.z,1.))*2.57
        draw_rect(Rect2(-ext*.5,ext),Color("476579"))
    draw_set_transform(Vector2.ZERO)
    var edge=(game.city.limit-.25)*2.57
    for a in game.city.road_centers():
        var v=Vector2(a*2.57,0)
        line(mid+v+Vector2(0,-edge),mid+v+Vector2(0,edge),NAVY,27.)
        v=Vector2(0,a*2.57)
        line(mid+v+Vector2(-edge,0),mid+v+Vector2(edge,0),NAVY,27.)
    draw_rect(Rect2(mid-Vector2.ONE*edge,Vector2.ONE*edge*2.),SKY,false,2.)
    for ramp in game.city.ramp_tests:
        if ramp[0].y>.5:continue
        var pos=map_coord(mid,ramp[0])
        for i in 3:
            rect(pos.x+i*4,pos.y-i*4,4,4*(i+1),GOLD,0)
    for a in game.city.beacons:
        var q=map_coord(mid,a[1])
        var col=[GOLD,ICE,MINT,Color("84c4ef"),SALMON][a[2]]
        var name_str=tr2(a[0],MAP_EN.get(a[0],a[0]))
        draw_circle(q,6.,col,true,-1,true)
        center(name_str,q.x-65,q.y+(-11 if a[2]==0 else 24),130,17,col,Art.font_bold,4)
    for ride in game.city.cars:
        if ride.driver!=0 or (game.round_mode==Prefs.MIDNIGHT and ride.cargo>=0):continue
        var q=map_coord(mid,ride.position)
        rect(q.x-5,q.y-4,10,8,SKY,2)
    if game.patrol.visible:
        var q=map_coord(mid,game.patrol.position)
        if game.patrol.suspect:
            for idx in game.patrol.crew:
                var officer=game.crowd[idx]
                if officer.hp:draw_circle(map_coord(mid,officer.position),6,SALMON,true,-1,true)
        draw_circle(q,12,INK,true,-1,true)
        draw_circle(q,9,SALMON if int(now*6.)%2 else Color("58acff"),true,-1,true)
        center(tr2("Патруль","Patrol"),q.x-65,q.y-17,130,18,PAPER,HEAD,4)
    for id in game.units:
        var u=game.units[id]
        var q=map_coord(mid,u.pos)
        var me=id==net.me
        var color=GOLD if me else MINT
        draw_set_transform(q,-u.yaw)
        var coords=PackedVector2Array([Vector2(0,-16),Vector2(12,11),Vector2(0,7),Vector2(-12,11)])
        draw_colored_polygon(coords,color)
        draw_set_transform(Vector2.ZERO)
        if not me:center(u.tag,q.x-85,q.y-20,170,18,MINT,HEAD,5)
    if game.guidance>0. and game.marker_at!=null:map_pin(map_coord(mid,game.marker_at)-Vector2(0,19),GOLD)
    if game.team_time>0.:
        var team_pos=map_coord(mid,game.team_point)
        draw_dashed_line(map_coord(mid,game.player.position),team_pos,MINT,2.4,8.,true,true)
        map_pin(team_pos-Vector2(0,19),MINT)
    if hot("pin",mid.x-edge,mid.y-edge,edge*2.,edge*2.) and (Prefs.pad_active or key_focus!="pin"):
        draw_circle(cursor,11.,INK,false,4.,true)
        draw_circle(cursor,9.,MINT,false,2.5,true)
    var a=x+785
    text(tr2("Переполох","Turmoil"),a,y+125,39,PAPER,Art.font_title,344)
    text(clock_text(),a,y+186,33,MINT,HEAD)
    duck(a+21,y+252,21)
    text("%d / %d"%[game.ducks,game.city.treasures.size()],a+65,y+264,29,GOLD,HEAD)
    var labels=tr2(["Вы","Друзья","Свободные машины","Лестницы"],["You","Friends","Free cars","Stairs"])
    if game.round_mode==Prefs.MIDNIGHT:labels[2]=tr2("Пустые багажники","Empty trunks")
    for i in 4:
        if i==3:
            for j in 3:rect(a+7+j*6,y+330+i*44-j*6,6,6*(j+1),GOLD,0)
        else:draw_circle(Vector2(a+16,y+325+i*44),8.,[GOLD,MINT,SKY][i])
        text(labels[i],a+48,y+333+i*44,23,PAPER,Art.font_bold,302)
    var action=Prefs.pad_name("jump") if Prefs.pad_active else tr2("ЛКМ","LMB")
    text(action+("   "+tr2("метка для всех","ping for everyone") if net.connected_room() else "   "+tr2("поставить метку","pin location")),a,y+506,22,MINT)
    text(tr2("%s   поиск утки","%s   locate a duck")%Prefs.keyname("ping"),a,y+540,22,SKY)
    text(tr2("%s   улучшения","%s   upgrades")%Prefs.keyname("store"),a,y+584,22,SKY)
    text(tr2("Держите %s, чтобы вернуться","Hold %s to respawn")%Prefs.keyname("respawn"),a,y+627,21,SKY,Art.font_bold,344)
    btn("back",tr2("Закрыть","Close"),a,y+691,342,66,1)

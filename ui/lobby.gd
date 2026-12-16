extends "res://ui/menu.gd"

func skyline(x,y,w,h,hour):
    var daytime=sin((hour-6.)*PI/12.)
    var c=Color("2b3a68").lerp(Color("ef8c63"),smoothstep(-.4,.04,daytime)).lerp(Color("79cced"),smoothstep(.0,.63,daytime))
    rect(x,y,w,h,c,17)
    var daylight=daytime>.0
    var u=fposmod(hour-6.,12.)/12.
    var p=Vector2(x+42+(w-84)*u,y+h-24.-(h-67)*sin(PI*u))
    draw_circle(p,28.,GOLD if daylight else PAPER,true,-1,true)
    if not daylight:draw_circle(p+Vector2(-12,-9),25.,c,true,-1,true)
    for i in 12:
        var left=x+i*w/12.+1.
        var j=h*(.12+.05*(i*7%6))
        rect(left,y+h-j-11,w/12.+1,j+6,Color("22435c"),2)
        for k in range(2 if i%2 else 1):
            rect(left+8+k*14,y+h-j+1,7,9,SKY if daylight else GOLD,1)
    rect(x,y+h-14,w,15,NAVY,5)

func lobby_page():
    var x=size.x*.5-622
    var y=size.y*.5-386
    var host=net.authority()
    var off=not net.connected_room()
    var hint=tr2("Соло или с друзьями","Solo or with friends") if off else (tr2("Вы — хост","You are the host") if host else tr2("В гостях","Guest"))
    cover(x,y,1244,772,tr2("Играть","Play"),hint)
    var a=x+48
    var b=x+664
    text(tr2("Ваш ник","Nickname"),a,y+165,24,SKY)
    field("nick",a+142,y+126,397)
    var midnight=net.room_mode==Prefs.MIDNIGHT
    var start_hour=0 if midnight else int(net.room_hour)
    skyline(a,y+196,539.,106.,start_hour)
    rect(a+14,y+211,293,59,Color("102339ec"),12)
    text(tr2("Переполох","Turmoil"),a+31,y+251,31,PAPER,HEAD,258)
    right("%02d:00"%start_hour,a+383,y+277,134,31,PAPER,HEAD,6)
    var mode_label=tr2(Prefs.MODES,Prefs.MODES_EN)[net.room_mode]
    if host:choice("kind",tr2("Режим","Game mode"),a,y+315,539.,mode_label)
    else:
        text(tr2("Режим","Game mode"),a,y+346,24,PAPER)
        right(mode_label,a+239,y+346,300,23,GOLD,HEAD)
    var title=tr2("Сложность","Difficulty")
    var level=tr2(["Лёгкая","Обычная","Сложная"],["Easy","Normal","Hard"])[net.difficulty]
    if host and net.police:choice("difficulty",title,a,y+370,539.,level)
    else:
        text(title,a,y+401,22,SKY)
        right(level if net.police else tr2("Без полиции","Police off"),a+239,y+401,300,22,GOLD if net.police else SKY,HEAD)
    toggle("pvp","PvP",a,y+425,207,net.pvp,host)
    toggle("police",tr2("Полиция","Police"),a+264,y+425,275,net.police,host)
    if midnight:
        text(tr2("Хлопнуть 120 горожан · 40 в багажниках","Pop 120 townsfolk · 40 in trunks"),a,y+501,22,GOLD,HEAD,539)
        text(tr2("Старт в 00:00. В полночь прогресс сохраняется.","Start at 00:00. Progress carries over at midnight."),a,y+532,19,SKY)
    else:slider("hour",tr2("Время начала","Start time"),a,y+479,539.,net.room_hour,0,23,":00",1,host)
    toggle("day_cycle",tr2("Смена освещения","Day and night lighting"),a,y+551,539,net.room_cycle,host)
    var profile=Prefs.DIFFICULTY[net.difficulty]
    var tip=tr2("Объезд раз в %d ч  ·  Поиск %s с","Patrol every %d h  ·  Search %s s")%[profile.hours,str(profile.search).trim_suffix(".0")]
    text(tip if net.police else tr2("Без патрулей и погонь","No patrols or pursuits"),a,y+622,19,SKY)
    line(Vector2(x+625,y+137),Vector2(x+625,y+615),MID)
    text(tr2("В лобби","In the lobby"),b,y+165,30,PAPER,HEAD)
    right("%d  /  %d"%[net.members.size(),net.MAX_PLAYERS],b+355,y+165,173,23,MINT,HEAD)
    var row=0
    for id in net.members:
        var py=y+180+row*29
        var you=id==net.me
        var noisy=net.voice.in_chat.has(id) or (you and net.voice.talking)
        rect(b,py,528,27,MID if you else NAVY,8)
        draw_circle(Vector2(b+19,py+14),5,MINT if noisy else (GOLD if id==1 else SKY))
        text(net.members[id],b+40,py+21,19,PAPER,Art.font_bold,277)
        var tag=tr2("ХОСТ","HOST") if id==1 else ""
        if you:tag+=tr2("   ВЫ","   YOU")
        if noisy:tag=tr2("ГОВОРИТ","TALKING")
        right(tag,b+318,py+20,194,17,MINT if noisy else GOLD,HEAD)
        row+=1
    if row<3:
        var hint_text=tr2("Пригласите друзей или начните соло.","Invite friends or play solo.") if off else tr2("Ожидаем друзей…","Waiting for friends…")
        center(hint_text,b,y+282,528,21,SKY)
        if net.hosting():
            center(net.room_code(),b,y+333,528,29,GOLD,HEAD)
            center(tr2("Интернет","Internet") if net.external_code()!="" else tr2("Локальная сеть","Local network"),b,y+369,528,20,SKY)
        elif off:
            center(tr2("«До полуночи»: +1000 LVL XP за победу","Till Midnight: +1000 LVL XP per win"),b,y+337,528,21,MINT)
    text(tr2("Оружие","Loadout"),b,y+439,23,PAPER,HEAD)
    right(tr2("Ур. %d","Lv. %d")%Prefs.level()+"   ·   %d LVL XP"%Prefs.cfg.lvl_xp,b+150,y+439,378,20,GOLD,HEAD)
    for i in Prefs.POPPERS.size():
        var item=Prefs.POPPERS[i]
        var locked=i!=0 and (net.protocol==10011 or Prefs.allowed_pop(i,Prefs.cfg.lvl_xp,Prefs.cfg.all_poppers and net.protocol>=10013)!=i)
        var left=b+i*179
        btn("popper_"+str(i),Prefs.pop_name(i),left,y+451,170,47,1 if Prefs.equipped(net.protocol)==i else (3 if locked else 0),20)
        var desc=tr2("Ур. %d · %d XP","Lv. %d · %d XP")%[item.level,item.xp] if locked else tr2(["Залп","Точный","Очередь"],["Burst","Precision","Rapid"])[i]+" · %d"%item.size
        if locked and net.protocol==10011:desc=tr2("Нет в Beta 11","Not in Beta 11")
        center(desc,left,y+524,170,16,SKY if locked else MINT,HEAD)
    if host:
        if off:
            btn("invite",tr2("Пригласить друзей","Invite friends"),b,y+550,260,58,2,22)
            btn("join",tr2("Подключиться","Join a game"),b+271,y+550,257,58,0,23)
        else:
            btn("invite",tr2("Коды и UPnP","Codes & UPnP"),b,y+550,256,58,2,23)
            btn("cancel_room",tr2("Закрыть комнату","Close room"),b+268,y+550,260,58,0,22)
    else:
        center(tr2("Хост выберет время и начнёт игру.","Host sets the time and starts the game."),b,y+587,528,22,MINT)
    line(Vector2(a,y+639),Vector2(x+1198,y+639),MID)
    btn("back",tr2("Назад","Back") if off else tr2("Выйти","Leave"),a,y+669,168,64,0)
    var voice_key=Prefs.keyname("voice")
    var label=tr2("Голосовой чат выключен","Voice chat disabled")
    if Prefs.cfg.voice_chat:label=tr2("Зажмите %s, чтобы говорить","Hold %s to talk")%voice_key
    btn("general",label,a+183,y+669,413,64,5,21)
    if host:btn("start",tr2("НАЧАТЬ","START") if not off else tr2("ИГРАТЬ СОЛО","PLAY SOLO"),b,y+669,528,64,1,26)
    else:
        rect(b,y+669,528,64,MID)
        center(tr2("Ожидаем старта…","Waiting for start…"),b,y+709,528,26,SKY,HEAD)

func gateway_label():
    match net.router.status:
        "off":return tr2("Интернет выключен","Internet disabled")
        "finding":return tr2("Поиск роутера…","Looking for gateway…")
        "closing":return tr2("Закрываем порт…","Closing port…")
        "open":return tr2("Порт открыт","Port mapped")
        "no_public":return tr2("Нет публичного IPv4. Используйте LAN.","No public IPv4. Use LAN.")
        "remove_error":return tr2("Роутер не подтвердил закрытие порта.","Gateway did not confirm removal.")
    return tr2("UPnP недоступен (%s). Сеть LAN работает.","UPnP failed (%s). LAN is still available.")%str(net.router.last_result)

func invite_page():
    var x=size.x*.5-524
    var y=size.y*.5-340
    var live=net.hosting()
    var a=x+48
    var b=x+664
    cover(x,y,1048,680,tr2("Пригласить друзей","Invite friends"),tr2("Хост","Host")+"   /   "+Prefs.cfg.nickname)
    if not live:
        text(tr2("1    Создайте комнату","1    Create a room"),a,y+170,29,GOLD,HEAD)
        text(tr2("Для игры в одной сети просто создайте комнату и отправьте код другу.","On the same network just create a room and share your code."),a,y+215,22,SKY,Art.font_bold,940)
        text(tr2("Порт UDP","UDP port"),a,y+287,24)
        field("port",a+205,y+247,182,56)
        text(tr2("Оставьте как есть, если порт свободен.","Leave the default unless the port is in use."),a+408,y+285,20,SKY,Art.font_bold,538)
        line(Vector2(a,y+336),Vector2(x+1000,y+336),MID)
        toggle("upnp",tr2("Открыть порт для игры через интернет (UPnP)","Open a port for internet play (UPnP)"),a,y+358,947,wants_upnp)
        text(tr2("Нужны публичный IPv4 и поддержка UPnP на роутере хоста.","The host needs a public IPv4 address and a router with UPnP enabled."),a,y+446,22,SKY,Art.font_bold,943)
        text(tr2("Игра попросит роутер закрыть порт при выходе из комнаты.","The game will ask the router to close the port when the room closes."),a,y+483,22,SKY,Art.font_bold,943)
        btn("create",tr2("СОЗДАТЬ КОМНАТУ","CREATE ROOM"),x+485,y+569,516,70,1,26)
    else:
        text(tr2("В одной сети","Same network"),a,y+160,29,PAPER,HEAD)
        text(net.local_code(),a,y+217,38,GOLD,HEAD,561)
        btn("copy",tr2("Скопировать код LAN","Copy LAN code"),b,y+166,332,58,1,21)
        text(net.ips[net.ip_index]+"   /   UDP "+str(net.port),a,y+263,21,SKY)
        if net.ips.size()>1:btn("address",tr2("Сменить сетевой адрес","Change network address"),b,y+237,332,45,0,19)
        line(Vector2(a,y+303),Vector2(x+1000,y+303),MID)
        text(tr2("Через интернет","Internet"),a,y+351,29,PAPER,HEAD)
        toggle("upnp","UPnP",b,y+318,325,net.router.requested,net.router.status!="closing")
        if net.external_code()!="":
            text(net.external_code(),a,y+406,38,MINT,HEAD,551)
            btn("internet",tr2("Скопировать код","Copy internet code"),b,y+375,332,58,2,21)
        text(gateway_label(),a,y+453 if net.external_code()!="" else y+413,22,MINT if net.router.status=="open" else SKY,Art.font_bold,936)
        if net.external_code()=="":
            text(tr2("Для UPnP у хоста должен быть публичный IPv4.","UPnP needs a public IPv4 address on the host."),a,y+454,21,SKY)
        text(tr2("Код содержит IP и порт. Делитесь только с друзьями.","The code contains your IP and port. Share it only with friends."),a,y+517,22,GOLD,Art.font_bold,944)
        text(tr2("Друг выбирает «Играть» → «Подключиться»","Your friend chooses Play → Join a game"),x+299,y+613,24,SKY,Art.font_bold,688,HORIZONTAL_ALIGNMENT_RIGHT)
    var title=tr2("В лобби","To lobby") if live and not net.live else tr2("Назад","Back")
    btn("back",title,a,y+569,221,70,1 if live else 0,24)

func join_page():
    var x=size.x*.5-542
    var y=size.y*.5-364
    var a=x+50
    var busy=net.joining()
    cover(x,y,1084,728,tr2("Подключиться","Join a game"),"LAN  /  "+tr2("Интернет","Internet"))
    text(tr2("Ваш ник","Nickname"),a,y+166,23,SKY)
    field("nick",a+158,y+130,403,54)
    edit.nick.editable=not busy
    text(tr2("Код друга","Friend code"),a,y+243,23,SKY)
    field("join",a+158,y+204,553,58)
    if busy:
        text(tr2("Подключаемся…","Connecting…"),a+735,y+243,23,MINT)
    else:
        btn("paste",tr2("Вставить","Paste"),a+723,y+204,129,58,0,20)
        btn("connect",tr2("Войти","Join"),a+864,y+204,121,58,1,22)
    line(Vector2(a,y+299),Vector2(x+1035,y+299),MID)
    text(tr2("Комнаты рядом","Nearby rooms"),a,y+355,28,PAPER,HEAD)
    if not busy:btn("discover",tr2("Обновить","Refresh"),a+775,y+316,210,48,0,22)
    if net.rooms.size()>4 and not busy:btn("next_lan",tr2("Ещё","More"),a+663,y+316,96,48,0,20)
    if net.rooms.is_empty():
        center(tr2("Поиск в локальной сети…","Searching LAN…") if net.search else tr2("Пока нет доступных комнат","No local rooms found"),a,y+458,984,25,SKY)
        center(tr2("Введите код, полученный от друга.","Enter the invite code your friend sent you."),a,y+501,984,21,SKY)
    else:
        for i in range(scroll_lan,mini(net.rooms.size(),scroll_lan+4)):
            var r=net.rooms[i]
            var yy=y+382+(i-scroll_lan)*55
            rect(a,yy,984,50,NAVY)
            text(r[1],a+22,yy+33,23,PAPER,Art.font_bold,342)
            text("%d / %d"%[r[2],r[5]],a+425,yy+33,21,MINT,HEAD)
            text(tr2("В игре","Playing") if r[3] else tr2("Лобби","Lobby"),a+590,yy+33,21,SKY)
            if not busy:btn("room_"+str(i),tr2("Войти","Join"),a+814,yy,170,50,2,21)
    btn("back",tr2("Отмена","Cancel") if busy else tr2("Назад","Back"),a,y+625,206,61)
    right(tr2("Совместимость: Beta 11–14 · Игра и NOOO Server","Compatible: Beta 11–14 · Game and NOOO Server"),a+236,y+663,743,21,SKY)

func clock_text():
    var mins=int(ceilf(game.time_left)) if game.round_mode==1 else int(fposmod(game.env.hour,24.)*60.)
    return "%02d:%02d"%[mins/60,mins%60]

func server_page():
    draw_rect(Rect2(Vector2.ZERO,size),INK)
    var x=size.x*.5-630
    var y=size.y*.5-380
    var a=x+48
    var b=x+684
    var online=net.hosting()
    var state=tr2("Остановлен","Stopped")
    if online:state=tr2("Идёт игра","Playing") if net.live else tr2("Ожидаем игроков","Waiting for players")
    if net.next_round_at:state=tr2("Новый раунд через %d с","Restart in %d s")%maxi(0,ceili((net.next_round_at-Time.get_ticks_msec())/1000.))
    cover(x,y,1260,760,"NOOO Server  ·  Beta 14",state)
    line(Vector2(b-37,y+130),Vector2(b-37,y+633),MID)
    if online:
        text("LAN   ·   "+net.ips[net.ip_index]+" : "+str(net.port),a,y+160,22,SKY,HEAD)
        text(net.local_code(),a,y+218,35,GOLD,HEAD)
        btn("copy",tr2("Копировать","Copy"),a+403,y+180,158,50,1,19)
        if net.ips.size()>1:btn("address",tr2("Сменить IP","Next IP"),a+402,y+125,158,42,0,18)
        toggle("upnp",tr2("Интернет через UPnP","Internet via UPnP"),a,y+267,560,net.router.requested,net.router.status!="closing")
        text(gateway_label(),a,y+350,20,SKY,Art.font_bold,562)
        if net.external_code()!="":
            text(net.external_code(),a,y+408,35,MINT,HEAD)
            btn("internet",tr2("Копировать","Copy"),a+403,y+370,158,50,2,19)
        text(tr2("Игроки  ·  %d / 7","Players  ·  %d / 7")%(net.members.size()-1),a,y+460,23,PAPER,HEAD)
        var n=0
        for id in net.members:
            if id==1:continue
            text(net.members[id]+"  ·  B"+str(net.peer_versions[id]-10000),a+(n%2)*284,y+498+36*(n/2),19,MINT if net.active.has(id) else SKY,Art.font_bold,276)
            n+=1
    else:
        text(tr2("Порт UDP","UDP port"),a,y+172,24,PAPER)
        field("port",a+209,y+132,188)
        text(tr2("При запуске создаётся новый код LAN.","Starting creates a new LAN code."),a,y+242,21,SKY)
        text(tr2("UPnP можно включить после запуска.","You can enable UPnP after starting."),a,y+278,21,SKY)
    var mode_name=tr2(Prefs.MODES,Prefs.MODES_EN)[net.room_mode]
    var level=tr2(["Лёгкая","Обычная","Сложная"],["Easy","Normal","Hard"])[net.difficulty]
    if not net.live:
        choice("kind",tr2("Режим","Mode"),b,y+131,526,mode_name)
        if net.police:choice("difficulty",tr2("Сложность","Difficulty"),b,y+195,526,level)
    else:
        text(mode_name,b,y+170,30,GOLD,HEAD)
        text(clock_text()+"   ·   "+(level if net.police else tr2("Без полиции","Police off")),b,y+229,24,SKY,HEAD)
    toggle("police",tr2("Полиция","Police"),b,y+263,526,net.police,not net.live)
    toggle("pvp","PvP",b,y+325,526,net.pvp,not net.live)
    toggle("day_cycle",tr2("Смена освещения","Day and night"),b,y+387,526,net.room_cycle,not net.live)
    if net.room_mode!=Prefs.MIDNIGHT:
        slider("hour",tr2("Время начала","Start hour"),b,y+455,526,net.room_hour,0,23,":00",1,not net.live)
    elif net.live:text(tr2("День %d  ·  %d / 120  ·  %d / 40","Day %d  ·  %d / 120  ·  %d / 40")%[game.day_number,game.popped,game.stored],b,y+494,24,MINT,HEAD)
    text(tr2("Первый игрок запускает раунд.","The first player starts a round."),b,y+555,21,SKY)
    text(tr2("Настройки доступны, пока комната пуста.","Edit settings while the room is empty."),b,y+589,21,SKY)
    text(tr2("Коды содержат IP и порт. Делитесь только с друзьями.","Codes contain IP and port. Share only with friends."),b,y+623,18,GOLD,Art.font_bold,526)
    line(Vector2(a,y+645),Vector2(x+1210,y+645),MID)
    btn("server_exit",tr2("Выход","Exit"),a,y+670,190,59)
    if net.live:btn("server_restart",tr2("Новый раунд","New round"),a+220,y+670,336,59,2)
    btn("server_stop" if online else "server_open",(tr2("Остановить сервер","Stop server") if online else tr2("Запустить сервер","Start server")),b,y+670,526,59,4 if online else 1)

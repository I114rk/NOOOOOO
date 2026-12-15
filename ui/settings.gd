extends "res://ui/lobby.gd"

func settings_page():
    var x=size.x*.5-659
    var y=size.y*.5-410
    var a=x+48
    var b=x+685
    var gen=page=="general"
    var w=582.
    var c=Prefs.cfg
    cover(x,y,1318,820,tr2("Настройки","Settings"))
    btn("general",tr2("Общие","General"),x+682,y+28,275,56,1 if gen else 0)
    btn("controls",tr2("Управление","Controls"),x+972,y+28,295,56,0 if gen else 1)
    if gen:
        line(Vector2(x+659,y+144),Vector2(x+659,y+700),MID)
        text(tr2("ИГРА И ГРАФИКА","GAME & GRAPHICS"),a,y+161,25,MINT,HEAD)
        choice("lang",tr2("Язык интерфейса","Language"),a,y+187,w,tr2("Русский","English"))
        choice("quality",tr2("Качество","Quality"),a,y+249,w,tr2(Prefs.QUALITY[c.quality],["Low","Medium","High","Ultra"][c.quality]))
        var s=Prefs.SIZES[c.resolution]
        choice("resolution",tr2("Разрешение","Resolution"),a,y+311,w,"%d × %d"%[s.x,s.y])
        toggle("full",tr2("Полный экран   F11","Fullscreen   F11"),a,y+369,302,c.full)
        toggle("vsync","VSync",a+350,y+369,231,c.vsync)
        slider("fov",tr2("Угол обзора","Field of view"),a,y+442,w,c.fov,58,102,"°")
        slider("bob",tr2("Покачивание камеры","Head bob"),a,y+526,w,c.bob,0,100,"%")
        toggle("fps","FPS   F3",a,y+613,214,c.fps)
        toggle("captions",tr2("Субтитры","Subtitles"),a+272,y+613,309,c.captions)
        toggle("hints",tr2("Подсказки","Hints"),a,y+666,214,c.hints)
        toggle("blood",tr2("Эффекты крови","Blood effects"),a+272,y+666,309,c.blood)
        text(tr2("ЗВУК И ГОЛОС","AUDIO & VOICE"),b,y+161,25,MINT,HEAD)
        slider("volume",tr2("Общая громкость","Master volume"),b,y+192,w,c.volume,0,100,"%")
        slider("music",tr2("Музыка","Music"),b,y+277,w,c.music,0,100,"%")
        slider("voices",tr2("Голоса горожан","Townspeople"),b,y+362,w,c.voices,0,100,"%")
        toggle("voice_chat",tr2("Голосовой чат  ·  держать %s","Voice chat  ·  hold %s")%Prefs.keyname("voice"),b,y+439,w,c.voice_chat)
        slider("receive",tr2("Громкость друзей","Friends volume"),b,y+509,273.,c.receive,0,100,"%")
        slider("gain",tr2("Усиление","Mic gain"),b+307,y+509,275.,c.gain,15,200,"%")
        var short_name=c.device.left(26)+("…" if c.device.length()>26 else "")
        choice("device",tr2("Микрофон","Microphone"),b,y+595,w,tr2("Системный","System default") if c.device=="Default" else short_name)
        var tip=tr2("Зажмите %s для проверки без передачи звука","Hold %s to test locally without transmitting")%Prefs.keyname("voice")
        var meter=MINT
        if not c.voice_chat:tip=tr2("Для проверки включите голосовой чат","Enable voice chat to check your microphone")
        elif net.voice.testing:
            tip=tr2("Проверка микрофона    /    только у вас","Microphone check    /    local only")
            if net.voice.max_peak<.003 and net.voice.low_time>1.3:
                tip=tr2("Нет сигнала. Проверьте устройство и разрешения.","No signal. Check the device and permissions.")
                meter=SALMON
            elif net.voice.peak>.94:meter=SALMON
        text(tip,b,y+679,20,meter if net.voice.testing else SKY,Art.font_bold,w)
        rect(b,y+696,w,8,MID,4)
        if net.voice.testing:rect(b,y+696,w*clampf(sqrt(net.voice.peak),0.,1.),8,meter,4)
    else:
        if Prefs.pad_active:slider("pad_sens",tr2("Чувствительность стика","Stick sensitivity"),a,y+131,w,c.pad_sens,5,100,"%")
        else:slider("sens",tr2("Чувствительность мыши","Mouse sensitivity"),a,y+131,w,c.sens,3,100,"%")
        toggle("invert",tr2("Инверсия по вертикали","Invert vertical mouse"),b,y+139,w,c.invert)
        var keys=Prefs.BINDINGS.keys()
        for i in keys.size():
            var key=keys[i]
            var left=a if i<11 else b
            var top=y+218+(i%11)*45
            text(tr2(KEYS_RU[i],KEYS_EN[i]),left,top+28,21,PAPER,Art.font_bold,339)
            if Prefs.pad_active:pad_icon(key,left+470,top+19)
            else:btn("rebind_"+key,Prefs.keyboard_name(key),left+348,top,232,39,0,21)
        btn("defaults",tr2("Сбросить управление","Reset controls"),b,y+668,w,40,5,21)
    line(Vector2(a,y+726),Vector2(x+1269,y+726),MID)
    btn("back",tr2("Готово","Done"),a,y+744,222,55,1)
    var help=tr2("Изменения сохраняются автоматически","Changes are saved automatically") if gen else tr2("Нажмите на клавишу и задайте новую.   1 — хлопушка    2 — кулаки","Select a binding and press the new key.   1 — popper    2 — fists")
    if Prefs.pad_active:help=tr2("Левый стик — движение и меню   /   Правый — обзор   /   %s — пауза","Left stick — move & navigate   /   Right stick — look   /   %s — pause")%Prefs.pad_name("pause_game")
    right(help,x+290,y+781,973,21,SKY)
    if rebinding!="":
        bounds.clear()
        shade(.86)
        var idx=Prefs.BINDINGS.keys().find(rebinding)
        center(tr2(KEYS_RU[idx],KEYS_EN[idx]),x+70,y+363,1178,48,GOLD,Art.font_title)
        center(tr2("Нажмите клавишу или кнопку мыши","Press a key or mouse button"),x+100,y+435,1118,29)
        center(tr2("Esc — отмена","Esc — cancel"),x+100,y+496,1118,23,SKY)

func perk_icon(i,x,y):
    draw_set_transform(Vector2(x,y),0.,Vector2.ONE*.43)
    x=0
    y=0
    draw_circle(Vector2(x,y),53,MID,true,-1,true)
    draw_arc(Vector2.ZERO,50,-2.7,-.6,24,MINT,4,true)
    match i:
        0:
            for j in 3:
                var a=x-32+j*20
                line(Vector2(a,y-18),Vector2(a+20,y),GOLD,6)
                line(Vector2(a+20,y),Vector2(a,y+18),GOLD,6)
        1:
            var points=PackedVector2Array([Vector2(x-8,y-32),Vector2(x+24,y-32),Vector2(x+6,y-5),Vector2(x+26,y-5),Vector2(x-14,y+35),Vector2(x-5,y+5),Vector2(x-25,y+5)])
            draw_colored_polygon(points,GOLD)
        2:
            line(Vector2(x,y+21),Vector2(x,y-24),GOLD,6)
            line(Vector2(x-24,y-1),Vector2(x,y-26),GOLD,6)
            line(Vector2(x,y-26),Vector2(x+24,y-1),GOLD,6)
            rect(x-26,y+26,52,5,GOLD,2)
        3:
            draw_arc(Vector2(x,y),26,-1.23,3.98,44,GOLD,6,true)
            line(Vector2(x+7,y-25),Vector2(x+5,y-7),GOLD,6)
            line(Vector2(x+7,y-25),Vector2(x-10,y-35),GOLD,6)
        4:
            var star=PackedVector2Array()
            for j in 16:star.append(Vector2.from_angle(j*PI/8.)*(39. if j%2==0 else 21.))
            draw_colored_polygon(star,SALMON)
            draw_circle(Vector2.ZERO,13,GOLD)
        5:
            rect(-12,-34,24,68,SALMON,4)
            rect(-34,-12,68,24,SALMON,4)
        6:
            draw_arc(Vector2(-3,19),35,PI,TAU-.47,25,MINT,6,true)
            draw_circle(Vector2(24,-9),13,GOLD,true,-1,true)
            line(Vector2(-35,28),Vector2(-12,28),PAPER,5)
        7:
            for s in [-1,1]:
                rect(16*s-14,-23,28,48,PAPER,4)
                for j in 3:rect(16*s-9,-14+j*11,18,4,MID,1)
            rect(-4,-21,8,52,GOLD,3)
    draw_set_transform(Vector2.ZERO)

func store_page():
    var x=size.x*.5-635
    var y=size.y*.5-350
    var nick=tr2("Утиный киоск","Duck shop")
    cover(x,y,1270,700,nick)
    duck(x+1048,y+59,24)
    text(str(Prefs.cfg.wallet),x+1085,y+73,35,GOLD,HEAD,118)
    var names=tr2(["Скорость","Выносливость","Прыжок","Ловкость","Сила","Здоровье","Бросок","Эрудит"],["Speed","Stamina","Jump","Dexterity","Power","Health","Throw","Scholar"])
    var stats=tr2(["Скорость бега","Время бега","Высота прыжка","Перезарядка","Урон","Запас HP","Сила броска","Опыт"],["Sprint speed","Sprint duration","Jump impulse","Reload speed","Damage","Max HP","Throw power","Experience"])
    for i in names.size():
        var a=x+43+(i%4)*299
        var top=y+118+(i/4)*222
        var n=Prefs.cfg.perks[i]
        rect(a,top,282,208,NAVY,21)
        perk_icon(i,a+36,top+35)
        center(names[i],a+63,top+44,207,24,PAPER,HEAD)
        var label=["+10,5%","+26%","+7,4%","+19%","+25%","+25","+20%","+25%"][i]
        center(stats[i]+"  "+label,a+12,top+80,258,20,SKY)
        for j in 3:rect(a+26+j*79,top+101,71,9,GOLD if n>j else MID,4)
        if n<3 and not game.menu_mode:
            var price=n+1
            var title=tr2("Купить за ","Buy for ")+str(price)
            btn("buy_"+str(i),title,a+22,top+128,238,60,1 if Prefs.cfg.wallet>=price else 0,23)
        else:
            rect(a+22,top+128,238,60,MID)
            center(tr2("В раунде","In game") if game.menu_mode else tr2("МАКСИМУМ","MAXED"),a+22,top+166,238,21,MINT,HEAD)
    btn("back",tr2("Назад","Back"),x+44,y+588,200,67)
    if game.menu_mode:
        right(tr2("В раунде можно купить еду за XP и восстановить HP.","In a round, spend XP on food to restore HP."),x+280,y+630,934,23,SKY)
    else:
        var me=game.units[net.me]
        center(tr2("XP раунда: ","Round XP: ")+str(me.xp),x+250,y+610,228,21,GOLD,HEAD)
        center("%d / %d HP"%[me.hp,me.max_hp],x+250,y+645,228,22,MINT,HEAD)
        for i in game.MEALS.size():
            var meal=game.MEALS[i]
            var food=tr2(["Пирожок","Обед"],["Pie","Lunch"])[i]
            btn("meal_"+str(i),"%s  +%d HP  ·  %d XP"%[food,meal.hp,meal.price],x+488+i*375,y+588,360,67,2 if me.xp>=meal.price and me.hp<me.max_hp else 0,21)

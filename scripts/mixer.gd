extends Node

const PHRASES=[
    "НЕЕЕЕЕТ!", "ААААААА!", "ДА НУ НАФИГ!", "Я ПРОСТО МИМО ПРОХОДИЛ!",
    "МУЖИК, ТЫ ЧЕГО?!", "СПАСИТЕ!", "Я ДОМОЙ!", "НУ ВСЁ, ПРИЕХАЛИ!",
    "Передайте маме, я в порядке!", "Я только за хлебом!", "Ой, держите меня!",
    "Кто это всё убирать будет?", "Там скидки на укроп.", "А мне вот нравится.",
    "Всё, с понедельника бегаю.", "Опять голуби.", "Доброго денёчка!",
    "Минуточку внимания!", "Объявляется тихий час.", "Ну, началось!", "Нет!", "А!",
    "Я же в тапочках!", "Моя остановка!", "Давайте по одному!",
    "Вот это я понимаю, праздник!", "Квас сегодня свежий.", "Слышали, что на площади было?",
    "А можно чуть потише?", "Я полетел!", "Ни фига себе!", "Уберите от меня эту штуку!"
]
const PANIC=[0,0,0,1,1,2,2,3,4,5,6,7,8,9,10,11,19,22,23,24,28,30,31]
const TALK=[12,13,14,15,16,17,18,26,27]
var cache={}
var music:AudioStreamPlayer
var breeze:AudioStreamPlayer
var menu:=true
var silent:=false
var pool=[]
var voice_pool=[]
var next_voice:int=0
var count:int=0
signal spoken(text,pos,who)

func clip(id:String) -> AudioStream:
    if not cache.has(id):
        cache[id]=load("res://audio/"+id+".ogg")
    return cache[id]

func _ready():
    process_mode=Node.PROCESS_MODE_ALWAYS
    silent=DisplayServer.get_name()=="headless"
    for b in ["Music","Voices","Town","UI"]:
        AudioServer.add_bus()
        AudioServer.set_bus_name(AudioServer.bus_count-1,b)
    var comp=AudioEffectCompressor.new()
    comp.threshold=-8
    comp.ratio=3.0
    AudioServer.add_bus_effect(0,comp)
    var limit=AudioEffectHardLimiter.new()
    limit.ceiling_db=-.8
    AudioServer.add_bus_effect(0,limit)
    for k in range(32):
        var a=AudioStreamPlayer3D.new()
        a.bus="Voices" if k<6 else "Town"
        a.max_distance=50. if k<6 else 62.
        a.unit_size=8.5 if k<6 else 5.2
        a.max_db=3.
        a.attenuation_filter_cutoff_hz=9000.
        a.process_mode=Node.PROCESS_MODE_PAUSABLE
        add_child(a)
        if k<6: voice_pool.append(a)
        else: pool.append(a)
    music=loop("theme","Music")
    breeze=loop("park","Town")
    breeze.volume_db=-15
    Prefs.changed.connect(mix)
    mix()

func loop(id,bus):
    var a=AudioStreamPlayer.new()
    var c=clip(id)
    c.loop=true
    a.stream=c
    a.bus=bus
    add_child(a)
    if not silent:a.play()
    return a

func finish():
    silent=true
    for a in get_children():
        if a is AudioStreamPlayer or a is AudioStreamPlayer3D:
            a.stop()
            a.stream=null
    cache.clear()

func mix():
    AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.00001,Prefs.cfg.volume*.01)))
    AudioServer.set_bus_volume_db(1,linear_to_db(maxf(.00001,Prefs.cfg.music*.01)))
    AudioServer.set_bus_volume_db(2,linear_to_db(maxf(.00001,Prefs.cfg.voices*.01)))
    music.volume_db=-6. if menu else -16.

func state(in_menu):
    menu=in_menu
    for a in pool+voice_pool:a.stop()
    next_voice=0
    mix()

func ui(id,db=-6.,pitch=1.):
    if silent or Prefs.cfg.volume<1:return
    var a=AudioStreamPlayer.new()
    a.stream=clip(id)
    a.pitch_scale=pitch
    a.volume_db=db
    a.bus="UI"
    add_child(a)
    a.finished.connect(a.queue_free)
    a.play()

func at(id:String,pos:Vector3,db=-4.,pitch=1.) -> void:
    if silent or Prefs.cfg.volume<1:return
    var ears=get_viewport().get_camera_3d()
    if ears and ears.global_position.distance_squared_to(pos)>3900:return
    var a=pool[count%pool.size()]
    count+=1
    a.stream=clip(id)
    a.pitch_scale=pitch
    a.volume_db=db
    a.global_position=pos
    a.play()

func say(who:int,pos:Vector3,line:int,urgent=false) -> bool:
    var now=Time.get_ticks_msec()
    var ears=get_viewport().get_camera_3d()
    if not ears or now<next_voice or line<0 or line>=PHRASES.size():return false
    var d=ears.global_position.distance_to(pos)
    if d>34 or (d>16 and line in TALK) or (menu and d>10):return false
    var playing=0
    var free=null
    for a in voice_pool:
        if a.playing:playing+=1
        else:free=a
    if not free or playing>= (3 if urgent else 2):return false
    next_voice=now+(380 if urgent else (2400 if menu else 760))
    var recorded=who%3!=1
    free.stream=clip("voices/%d_%02d"%[2 if recorded else (who/3)%2,line])
    free.global_position=pos
    free.volume_db=(-11. if menu else (0. if urgent else -3.2))
    free.pitch_scale=([.88,1.05,1.19,.96,1.11,.83,1.24][who%7])*randf_range(.96,1.05)
    if recorded:free.pitch_scale=[1.,.96,1.045,1.025,.98][who%5]
    if not menu and d<23: spoken.emit(PHRASES[line],pos,who)
    if not silent:free.play()
    return true

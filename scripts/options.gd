extends Node

const QUALITY = ["Низкая", "Средняя", "Высокая", "Ультра"]
const SIZES = [Vector2i(1024,576),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160)]
const MAPS = ["Переполох"]
const WIN_XP=1000
const POPPERS=[
    {"ru":"Дробаш","en":"Shotgun","level":1,"xp":0,"size":6,"interval":.72,"rays":13,"spread":1.,"pitch":1.},
    {"ru":"Пистолет","en":"Pistol","level":10,"xp":2000,"size":12,"interval":.32,"rays":1,"spread":.1,"pitch":1.42},
    {"ru":"Пулемёт","en":"Machine gun","level":20,"xp":6000,"size":36,"interval":.14,"rays":3,"spread":.48,"pitch":1.17}
]

func level():
    var xp=cfg.lvl_xp
    return 1+xp*9/2000 if xp<2000 else mini(20,10+(xp-2000)/400)

func allowed_pop(index,xp,unlocked):
    return index if index>=0 and index<POPPERS.size() and (unlocked or xp>=POPPERS[index].xp) else 0

func redeem(value:String):
    if value.strip_edges().sha256_text()!="ca6d5126ad950534f525fa588e0bf807950dd5db7968232366266f5cc636cbe0":return false
    cfg.all_poppers=true
    save()
    return true

func pop_name(index):
    return POPPERS[index][cfg.locale]
const BINDINGS = {
    "north":KEY_W,"south":KEY_S,"west":KEY_A,"east":KEY_D,
    "sprint":KEY_SHIFT,"jump":KEY_SPACE,"duck":KEY_CTRL,"blast":-1,"aim":-2,
    "reload":KEY_R,"interact":KEY_E,"inspect":KEY_F,"swap":KEY_X,"voice":KEY_V,
    "horn":KEY_H,"camera":KEY_C,"store":KEY_B,"atlas":KEY_M,
    "scores":KEY_TAB,"ping":KEY_Q,"respawn":KEY_T
}
const MIDNIGHT=2
const MODES = ["Прогулка","Три минуты","До полуночи"]
const MODES_EN = ["Free roam","Three minutes","Till midnight"]
const DIFFICULTY=[
    {"hours":6,"drive":9.,"run":5.4,"search":3.5,"reaction":2.2,"delay":1.35,"scan":.35},
    {"hours":4,"drive":10.4,"run":7.2,"search":6.,"reaction":1.35,"delay":.9,"scan":.12},
    {"hours":2,"drive":13.,"run":8.6,"search":10.,"reaction":.9,"delay":.7,"scan":.08}
]
const PAD_BUTTONS={
    "jump":JOY_BUTTON_A,"duck":JOY_BUTTON_B,"interact":JOY_BUTTON_X,"swap":JOY_BUTTON_Y,
    "sprint":JOY_BUTTON_LEFT_STICK,"inspect":JOY_BUTTON_RIGHT_STICK,
    "reload":JOY_BUTTON_LEFT_SHOULDER,"voice":JOY_BUTTON_RIGHT_SHOULDER,
    "ping":JOY_BUTTON_DPAD_UP,"store":JOY_BUTTON_DPAD_RIGHT,"scores":JOY_BUTTON_DPAD_DOWN,
    "respawn":JOY_BUTTON_DPAD_LEFT,"atlas":JOY_BUTTON_BACK,"pause_game":JOY_BUTTON_START,
    "horn":JOY_BUTTON_LEFT_STICK,"camera":JOY_BUTTON_Y
}
const PAD_AXES={
    "west":[JOY_AXIS_LEFT_X,-1.],"east":[JOY_AXIS_LEFT_X,1.],
    "north":[JOY_AXIS_LEFT_Y,-1.],"south":[JOY_AXIS_LEFT_Y,1.],
    "look_left":[JOY_AXIS_RIGHT_X,-1.],"look_right":[JOY_AXIS_RIGHT_X,1.],
    "look_up":[JOY_AXIS_RIGHT_Y,-1.],"look_down":[JOY_AXIS_RIGHT_Y,1.],
    "aim":[JOY_AXIS_TRIGGER_LEFT,1.],"blast":[JOY_AXIS_TRIGGER_RIGHT,1.]
}
const PAD_NAMES={
    "jump":"A","duck":"B","interact":"X","swap":"Y","camera":"Y",
    "sprint":"LS","horn":"LS","inspect":"RS","reload":"LB","voice":"RB",
    "ping":"↑","store":"→","scores":"↓","respawn":"←","atlas":"View","pause_game":"Start",
    "blast":"RT","aim":"LT","north":"LS ↑","south":"LS ↓","west":"LS ←","east":"LS →"
}
const PS_NAMES={"A":"×","B":"○","X":"□","Y":"△","LS":"L3","RS":"R3","LB":"L1","RB":"R1","LT":"L2","RT":"R2","View":"Share","Start":"Options"}
var pad_active=false
var pad_device=-1
var playstation=false
var cfg = {
    "quality": 2, "resolution": 1, "full": false, "vsync": true,
    "volume": 78, "music": 35, "voices": 92, "sens": 45, "fov": 76,
    "fps": false, "bob": 70, "captions": true, "invert": false,"pad_sens":48,
    "map":0, "mode":0, "hour":14, "day_cycle":true, "nickname":"Пельмень", "port":27842,
    "wallet":0, "total_xp":0, "lvl_xp":0, "popper":0, "all_poppers":false, "perks":[0,0,0,0], "locale":"ru", "bindings":{},
    "voice_chat":true, "receive":90, "gain":100, "device":"Default", "profile":0,
    "records":[0,0], "tour":[0,0], "hints":true, "blood":true, "police":true, "difficulty":1
}
var is_test := false
var server=OS.has_feature("nooo_server") or "--server" in OS.get_cmdline_user_args()
var settings_path="user://server.cfg" if server else "user://settings.cfg"

func equipped(protocol):
    if protocol==10011:return 0
    return allowed_pop(cfg.popper,cfg.lvl_xp,cfg.all_poppers and protocol>=10013)
var display_live := false
signal changed

func _ready():
    process_mode = Node.PROCESS_MODE_ALWAYS
    is_test = OS.get_cmdline_user_args().has("--qa")
    var c = ConfigFile.new()
    if server:
        cfg.nickname="NOOO Server"
        cfg.full=false
        cfg.resolution=1
        cfg.mode=MIDNIGHT
        Engine.max_fps=60
        get_window().title="NOOO Server · Beta 14"
        get_viewport().disable_3d=true
    if not is_test and c.load(settings_path)==OK:
        for key in cfg:
            var val = c.get_value("game",key,cfg[key])
            if typeof(val) == typeof(cfg[key]):
                cfg[key]=val
    for key in ["resolution","quality","volume","music","voices","sens","fov","bob","port","mode","map"]:
        cfg[key]=clampi(cfg[key],0,65535)
    cfg.resolution=clampi(cfg.resolution,0,SIZES.size()-1)
    cfg.quality=clampi(cfg.quality,0,3)
    cfg.map=0
    cfg.hour=clampi(int(cfg.hour),0,23)
    cfg.mode=clampi(cfg.mode,0,MODES.size()-1)
    cfg.difficulty=clampi(cfg.difficulty,0,DIFFICULTY.size()-1)
    cfg.lvl_xp=maxi(0,cfg.lvl_xp)
    cfg.popper=allowed_pop(cfg.popper,cfg.lvl_xp,cfg.all_poppers)
    cfg.port=clampi(cfg.port,1024,65535)
    cfg.fov=clampi(cfg.fov,58,102)
    cfg.sens=clampi(cfg.sens,3,100)
    cfg.pad_sens=clampi(cfg.pad_sens,5,100)
    reset_perks()
    for k in ["records","tour"]:
        if cfg[k].size()!=2: cfg[k]=[0,0]
    for k in ["volume","music","voices","bob"]:
        cfg[k]=clampi(cfg[k],0,100)
    cfg.receive=clampi(cfg.receive,0,100)
    cfg.gain=clampi(cfg.gain,15,200)
    if not cfg.locale in ["ru","en"]:cfg.locale="ru"
    for act in BINDINGS:
        assign(act,int(cfg.bindings.get(act,BINDINGS[act])))
    assign("pause_game",KEY_ESCAPE)
    assign("use_gun",KEY_1)
    assign("use_fist",KEY_2)
    for action in PAD_AXES:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
            bind_pad(action)
    Input.joy_connection_changed.connect(pad_connection)
    display_live=DisplayServer.get_name()!="headless" and not is_test
    apply_screen(false)

func assign(id,key):
    if not InputMap.has_action(id):InputMap.add_action(id)
    InputMap.action_erase_events(id)
    var ev
    if key<0:
        ev=InputEventMouseButton.new()
        ev.button_index=-key
    else:
        ev=InputEventKey.new()
        ev.physical_keycode=key
    InputMap.action_add_event(id,ev)
    bind_pad(id)

func bind_pad(id):
    var ev
    if PAD_BUTTONS.has(id):
        ev=InputEventJoypadButton.new()
        ev.button_index=PAD_BUTTONS[id]
    elif PAD_AXES.has(id):
        ev=InputEventJoypadMotion.new()
        ev.axis=PAD_AXES[id][0]
        ev.axis_value=PAD_AXES[id][1]
        InputMap.action_set_deadzone(id,.2)
    else:return
    ev.device=-1
    InputMap.action_add_event(id,ev)

func pad_connection(device,connected):
    if not connected and device==pad_device:
        pad_active=false
        pad_device=-1

func track_input(e):
    if (e is InputEventJoypadButton and e.pressed) or (e is InputEventJoypadMotion and absf(e.axis_value)>.24):
        if e.device!=pad_device:
            pad_device=e.device
            var label=Input.get_joy_name(pad_device).to_lower()
            playstation="playstation" in label or "dualshock" in label or "dualsense" in label or "ps4" in label or "ps5" in label
        pad_active=true
    elif (e is InputEventKey or e is InputEventMouseButton) and e.is_pressed() or e is InputEventMouseMotion and e.relative.length_squared()>4.:
        pad_active=false

func pad_look(dt):
    var stick=Input.get_vector("look_left","look_right","look_up","look_down",.18)
    return stick*(.38+.62*stick.length())*dt*(.65+cfg.pad_sens*.054)

func pad_name(id):
    var label=PAD_NAMES.get(id,"")
    return PS_NAMES.get(label,label) if playstation else label

func remap(id,key):
    if not BINDINGS.has(id) or key in [0,KEY_ESCAPE,KEY_1,KEY_2,KEY_F3,KEY_F11]:return false
    var before=cfg.bindings.get(id,BINDINGS[id])
    for a in BINDINGS:
        if a!=id and cfg.bindings.get(a,BINDINGS[a])==key:
            cfg.bindings[a]=before
            assign(a,before)
    cfg.bindings[id]=key
    assign(id,key)
    save()
    return true

func defaults():
    cfg.bindings.clear()
    for k in BINDINGS:assign(k,BINDINGS[k])
    save()

func loc(ru,en):
    return en if cfg.locale=="en" else ru

func keyname(id):
    if pad_active and PAD_NAMES.has(id):return pad_name(id)
    return keyboard_name(id)

func keyboard_name(id):
    var key=cfg.bindings.get(id,BINDINGS.get(id,KEY_ESCAPE))
    var names={-1:loc("ЛКМ","LMB"),-2:loc("ПКМ","RMB"),-3:loc("СКМ","MMB"),KEY_SPACE:loc("Пробел","Space"),KEY_SHIFT:"Shift",KEY_CTRL:"Ctrl",KEY_TAB:"Tab",KEY_ESCAPE:"Esc"}
    if names.has(key):return names[key]
    return "M"+str(-key) if key<0 else OS.get_keycode_string(key)

func save():
    if is_test:return
    var c=ConfigFile.new()
    for key in cfg:
        if key!="perks":c.set_value("game",key,cfg[key])
    c.save(settings_path)

func reset_perks():
    cfg.perks=[0,0,0,0,0,0,0,0]

func buy(i:int) -> bool:
    if i<0 or i>=cfg.perks.size():return false
    var price=cfg.perks[i]+1
    if price>3 or cfg.wallet<price:return false
    cfg.perks[i]+=1
    cfg.wallet-=price
    save()
    return true

func reward(duck_count,xp):
    cfg.wallet+=duck_count
    cfg.total_xp+=xp
    save()

func apply_screen(persist=true):
    if display_live:
        var w=get_window()
        var target:Vector2i=SIZES[cfg.resolution]
        if cfg.full:
            w.mode=Window.MODE_FULLSCREEN
        else:
            if w.mode!=Window.MODE_WINDOWED:
                w.mode=Window.MODE_WINDOWED
            if w.size!=target:
                w.size=target
                w.move_to_center()
        DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if cfg.vsync else DisplayServer.VSYNC_DISABLED)
    apply_quality()
    if persist:save()

func apply_quality():
    var vp=get_viewport()
    var q:int=cfg.quality
    vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if q<3 else Viewport.SCREEN_SPACE_AA_DISABLED
    vp.msaa_3d=Viewport.MSAA_2X if q==3 else Viewport.MSAA_DISABLED
    var scale3d=[.70,.86,1.,1.][q]
    if cfg.full and display_live:
        scale3d*=minf(1.,float(SIZES[cfg.resolution].y)/maxi(1,get_window().size.y))
    vp.scaling_3d_scale=clampf(scale3d,.35,1.)
    vp.mesh_lod_threshold=[3.,2.,1.2,.72][q]
    if DisplayServer.get_name()!="headless":
        RenderingServer.directional_shadow_atlas_set_size([1024,2048,3072,4096][q],true)
        RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW,RenderingServer.ENV_SSAO_QUALITY_LOW,RenderingServer.ENV_SSAO_QUALITY_MEDIUM,RenderingServer.ENV_SSAO_QUALITY_HIGH][q],q<3,.52,2,45,95)
    changed.emit()

func _input(e):
    if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F11:
        cfg.full=not cfg.full
        apply_screen()
        get_viewport().set_input_as_handled()

extends Node

const Invite=preload("res://scripts/invite.gd")
const Router=preload("res://scripts/router.gd")
const Voice=preload("res://scripts/talk.gd")
const BUILD=10014
const OLDEST=10011
const DISCOVERY=27843
const MAX_PLAYERS=8
const PREFIX="NEEEET_"
var protocol=BUILD
var peer_versions={}
var next_round_at=0
enum {OFF,HOST,JOINING,CLIENT}
var mode=OFF
var game
var net:ENetMultiplayerPeer
var router
var voice
var beacon:PacketPeerUDP
var search:PacketPeerUDP
var members={}
var slots={}
var active={}
var handshakes={}
var quota={}
var ips=[]
var rooms=[]
var ip_index=0
var me=1
var port=27842
var nonce=0
var epoch=0
var live=false
var locked=false
var room_hour=14.
var room_cycle=false
var room_mode=0
var pvp=false
var police=true
var difficulty=1
var own_pvp=false
var last_message=""
var attempt=0
var search_until=0
var joined_code=""
var sim=0.
var tick=0
var incoming_seq={}
var loopback=false
var last_request=0
var transport_time=0.
var last_status=""
signal changed
signal status(message)

func setup(g):
    game=g
    process_mode=Node.PROCESS_MODE_ALWAYS
    router=Router.new()
    add_child(router)
    router.changed.connect(router_changed)
    voice=Voice.new()
    add_child(voice)
    voice.setup(self)
    multiplayer.peer_connected.connect(on_peer)
    multiplayer.peer_disconnected.connect(on_leave)
    multiplayer.connected_to_server.connect(on_connect)
    multiplayer.connection_failed.connect(on_failure)
    multiplayer.server_disconnected.connect(on_lost)
    multiplayer.server_relay=false
    reset_solo()

func reset_solo():
    protocol=BUILD
    peer_versions.clear()
    next_round_at=0
    me=1
    members={1:clean(Prefs.cfg.nickname)}
    slots={1:0}
    if Prefs.server:slots[1]=-1
    active.clear()
    handshakes.clear()
    quota.clear()
    incoming_seq.clear()
    ips=["127.0.0.1"] if loopback else Invite.local_ips()
    ip_index=0
    port=Prefs.cfg.port
    room_hour=Prefs.cfg.hour
    room_cycle=Prefs.cfg.day_cycle
    room_mode=Prefs.cfg.mode
    pvp=own_pvp
    police=Prefs.cfg.police
    difficulty=Prefs.cfg.difficulty
    locked=false
    live=false
    sim=0.
    tick=0
    nonce=0

func clean(s):
    var name_str=str(s).strip_edges().left(16)
    var out=""
    for ch in name_str:
        if ch.unicode_at(0)>=32 and ch not in ["|","[","]","<",">"]:out+=ch
    return out.strip_edges() if not out.strip_edges().is_empty() else "Кря"

func unique_nick(s,id):
    var stem=clean(s)
    var nick=stem
    var others=[]
    for who in members:
        if who!=id:others.append(members[who].to_lower())
    var suffix=2
    while others.has(nick.to_lower()):
        nick=stem.left(13)+" "+str(suffix)
        suffix+=1
    return nick

func free_slot():
    var taken=slots.values()
    for i in MAX_PLAYERS:
        if not taken.has(i):return i
    return 0

func rename_local(s):
    var nick=clean(s)
    Prefs.cfg.nickname=nick
    Prefs.save()
    if mode==CLIENT:
        nickname.rpc_id(1,nick)
    else:
        members[me]=unique_nick(nick,me)
        update_room()

func connected_room():return mode==HOST or mode==CLIENT
func authority():return mode==HOST or mode==OFF
func hosting():return mode==HOST
func joining():return mode==JOINING
func peers():return active.keys()

func notify_refresh():
    changed.emit()

func show_note(msg):
    last_message=msg
    status.emit(msg)
    notify_refresh()

func local_code():
    if mode==HOST:return Invite.pack(ips[ip_index],port,nonce)
    return joined_code if mode==CLIENT else ""

func external_code():
    return Invite.pack(router.external,port,nonce) if mode==HOST and router.status=="open" else ""

func room_code():
    var outside=external_code()
    return outside if outside!="" else local_code()

func select_ip():
    ip_index=(ip_index+1)%maxi(1,ips.size())
    notify_refresh()

func apply_time(h,advance,kind=0):
    if not authority():return
    room_hour=float(h)
    room_cycle=advance
    room_mode=clampi(int(kind),0,Prefs.MODES.size()-1)
    Prefs.cfg.hour=int(h)
    Prefs.cfg.day_cycle=advance
    Prefs.cfg.mode=room_mode
    Prefs.save()
    game.env.set_time(room_hour,room_cycle)
    update_room()

func open_room(enable_router=false,test_local=false):
    if mode!=OFF:return false
    loopback=test_local or Prefs.is_test
    reset_solo()
    stop_browse()
    last_message=""
    if enable_router and (router.busy() or router.linked):
        show_note(Prefs.loc("Завершается прошлое подключение. Повторите ещё раз.","Previous mapping is closing. Try again."))
        return false
    net=ENetMultiplayerPeer.new()
    if loopback:net.set_bind_ip("127.0.0.1")
    if port==DISCOVERY:port+=1
    var e=net.create_server(port,MAX_PLAYERS-1,6)
    if e!=OK:
        net=null
        show_note(Prefs.loc("Порт занят или недоступен. Выберите другой.","Port unavailable. Choose a different port."))
        return false
    mode=HOST
    multiplayer.multiplayer_peer=net
    nonce=1+(Crypto.new().generate_random_bytes(4).decode_u32(0)%1048575)
    epoch=1
    locked=enable_router
    if not loopback:enable_beacon()
    if enable_router and not loopback:router.start(port)
    notify_refresh()
    return true

func enable_beacon():
    if mode!=HOST or beacon!=null:return
    beacon=PacketPeerUDP.new()
    if beacon.bind(DISCOVERY,"127.0.0.1" if loopback else "0.0.0.0")!=OK:
        beacon=null
        show_note(Prefs.loc("Поиск по LAN недоступен. Используйте код приглашения.","LAN search unavailable. Share the invite code."))

func open_gateway():
    if mode!=HOST or loopback:return
    if router.requested or router.linked:
        router.stop()
    else:
        locked=true
        router.start(port)
    notify_refresh()

func router_changed():
    if not router.linked and not router.requested and not router.busy():locked=false
    if Prefs.server and router.status=="open" and DisplayServer.get_name()=="headless":
        print("NOOO Server Internet: ",external_code())
    notify_refresh()

func close():
    stop_browse()
    voice.clear()
    if router.requested or router.linked:router.stop()
    if beacon:
        beacon.close()
        beacon=null
    mode=OFF
    live=false
    if net:
        net.close()
        multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
        net=null
    joined_code=""
    attempt=0
    reset_solo()
    notify_refresh()

func browse():
    if mode!=OFF:return
    stop_browse()
    rooms.clear()
    search=PacketPeerUDP.new()
    if search.bind(0,"127.0.0.1" if Prefs.is_test else "0.0.0.0")!=OK:
        search=null
        return
    if not Prefs.is_test:search.set_broadcast_enabled(true)
    var targets=["255.255.255.255"]
    for ip in ips:
        if Invite.internal(ip) and ip!="127.0.0.1":targets.append(ip.get_slice(".",0)+"."+ip.get_slice(".",1)+"."+ip.get_slice(".",2)+".255")
    if Prefs.is_test:targets=["127.0.0.1"]
    for addr in targets:
        search.set_dest_address(addr,DISCOVERY)
        for version in range(BUILD,OLDEST-1,-1):
            search.put_packet((PREFIX+str(version)+"?").to_ascii_buffer())
    search_until=Time.get_ticks_msec()+3400
    notify_refresh()

func stop_browse():
    if search:
        search.close()
        search=null
    search_until=0

func discovery(now):
    if beacon:
        for i in mini(6,beacon.get_available_packet_count()):
            var message=beacon.get_packet()
            var addr=beacon.get_packet_ip().trim_prefix("::ffff:")
            var reply=beacon.get_packet_port()
            if message.size()>22 or not Invite.internal(addr):continue
            var label=message.get_string_from_ascii().trim_suffix("?")
            var version=int(label.trim_prefix(PREFIX))
            if version<OLDEST or version>BUILD or message.get_string_from_ascii()!=PREFIX+str(version)+"?":continue
            if now-last_request<180:continue
            last_request=now
            var data="|".join([label,members[1],str(port),str(nonce),str(members.size()),str(int(live))])
            if Prefs.server and version==BUILD:data+="|server"
            beacon.set_dest_address(addr,reply)
            beacon.put_packet(data.to_utf8_buffer())
    if not search:return
    for i in mini(12,search.get_available_packet_count()):
        var message=search.get_packet()
        var addr=search.get_packet_ip().trim_prefix("::ffff:")
        if message.size()>150 or not Invite.internal(addr):continue
        var entries=message.get_string_from_utf8().split("|")
        if entries.size() not in [6,7] or rooms.size()>=8:continue
        var version=int(entries[0].trim_prefix(PREFIX))
        if version<OLDEST or version>BUILD or entries[0]!=PREFIX+str(version):continue
        var code=Invite.pack(addr,int(entries[2]),int(entries[3]))
        if code=="" or rooms.any(func(r):return r[0]==code):continue
        var dedicated=entries.size()==7 and entries[6]=="server"
        rooms.append([code,clean(entries[1]),clampi(int(entries[4]),1,MAX_PLAYERS)-int(dedicated),entries[5]=="1",version,MAX_PLAYERS-int(dedicated)])
        notify_refresh()
    if now>search_until:
        stop_browse()
        notify_refresh()

func join_room(code):
    if mode!=OFF:return false
    var dest=Invite.unpack(code,Prefs.cfg.port)
    if Prefs.is_test and not dest.is_empty() and dest.ip!="127.0.0.1":return false
    if dest.is_empty():
        show_note(Prefs.loc("Проверьте код приглашения или адрес.","Check the invite code or address."))
        return false
    stop_browse()
    last_message=""
    net=ENetMultiplayerPeer.new()
    var result=net.create_client(dest.ip,dest.port,6)
    if result!=OK:
        net=null
        show_note(Prefs.loc("Не удалось создать сетевое соединение.","Could not create connection."))
        return false
    joined_code=code
    protocol=BUILD
    for room in rooms:
        if room[0]==code:protocol=room[4]
    nonce=dest.nonce
    port=dest.port
    mode=JOINING
    attempt=Time.get_ticks_msec()
    multiplayer.multiplayer_peer=net
    notify_refresh()
    return true

func on_peer(id):
    if mode==HOST:handshakes[id]=Time.get_ticks_msec()

func on_leave(id):
    if mode!=HOST:return
    peer_versions.erase(id)
    handshakes.erase(id)
    active.erase(id)
    voice.forget(id)
    var stem=str(id,"/")
    for k in quota.keys():
        if k.begins_with(stem):quota.erase(k)
    if members.has(id):
        game.remove_member(id)
        members.erase(id)
        slots.erase(id)
        update_room()
        if Prefs.server and live and members.size()==1:lobby_again()

func on_connect():
    if mode==JOINING:
        me=multiplayer.get_unique_id()
        introduce.rpc_id(1,protocol,nonce,clean(Prefs.cfg.nickname))

func on_failure():
    if mode==JOINING:disconnected(Prefs.loc("Нет ответа от хоста. Проверьте код и сеть.","No reply from host. Check the code and network."))

func on_lost():
    if mode in [CLIENT,JOINING]:disconnected(Prefs.loc("Хост закрыл комнату или связь прервалась.","The host left or the connection was lost."))

func disconnected(why):
    var was=live
    close()
    game.connection_lost(was,why)
    show_note(why)

func throttle(id,op,ms):
    var key=str(id,"/",op)
    var now=Time.get_ticks_msec()
    if now-quota.get(key,-20000)<ms:return false
    quota[key]=now
    return true

@rpc("any_peer","call_remote","reliable",0)
func introduce(version:int,key:int,nick:String):
    var id=multiplayer.get_remote_sender_id()
    if mode!=HOST or not handshakes.has(id) or members.has(id):return
    var valid=key==nonce
    if not valid and not locked and key==0:
        var peer=net.get_peer(id)
        valid=peer!=null and Invite.internal(peer.get_remote_address().trim_prefix("::ffff:"))
    var supported=version>=OLDEST and version<=BUILD
    if not supported or not valid or nick.length()>32 or members.size()>=MAX_PLAYERS:
        rejected.rpc_id(id,1 if not supported else 2)
        handshakes[id]=Time.get_ticks_msec()-5600
        return
    handshakes.erase(id)
    peer_versions[id]=version
    members[id]=unique_nick(nick,id)
    slots[id]=free_slot()
    accept_room.rpc_id(id,members,slots,room_hour,room_cycle,room_mode,pvp,police,difficulty)
    update_room()
    if live:
        launch.rpc_id(id,epoch,game.env.hour,room_cycle,room_mode,game.time_left)
    elif Prefs.server:start_round()

@rpc("authority","call_remote","reliable",0)
func rejected(reason:int):
    if mode!=JOINING:return
    # Older hosts keep the pending connection briefly after a version mismatch.
    if reason==1 and protocol>OLDEST:
        protocol-=1
        introduce.rpc_id(1,protocol,nonce,clean(Prefs.cfg.nickname))
        return
    disconnected(Prefs.loc("Поддерживаются Beta 11–14.","Beta 11–14 supported.") if reason==1 else Prefs.loc("Код устарел или комната заполнена.","Code expired or lobby full."))

@rpc("authority","call_remote","reliable",0)
func accept_room(list:Dictionary,positions:Dictionary,h:float,day:bool,rules:int,duel:bool,cops:bool,level:int):
    if mode!=JOINING or not list.has(me):return
    pvp=duel
    police=cops
    difficulty=clampi(level,0,Prefs.DIFFICULTY.size()-1)
    mode=CLIENT
    attempt=0
    apply_roster(list,positions,h,day,rules)
    game.joined_lobby()

@rpc("any_peer","call_remote","reliable",0)
func nickname(s:String):
    var id=multiplayer.get_remote_sender_id()
    if mode!=HOST or not members.has(id) or not throttle(id,"name",500) or s.length()>24:return
    members[id]=unique_nick(s,id)
    update_room()

func update_room():
    if mode==HOST:
        for id in members:
            if id!=1:roster.rpc_id(id,members,slots,room_hour,room_cycle,room_mode,pvp,police,difficulty)
    if live:game.net_roster()
    notify_refresh()

@rpc("authority","call_remote","reliable",0)
func roster(list:Dictionary,positions:Dictionary,h:float,day:bool,rules:int,duel:bool,cops:bool,level:int):
    if mode==CLIENT:
        pvp=duel
        police=cops
        difficulty=clampi(level,0,Prefs.DIFFICULTY.size()-1)
        apply_roster(list,positions,h,day,rules)

func apply_roster(list,positions,h,day,rules):
    if list.size()>MAX_PLAYERS or not list.has(me) or not list.has(1):return
    for id in members:
        if not list.has(id):voice.forget(id)
    members=list
    slots=positions
    room_hour=h
    room_cycle=day
    room_mode=rules
    if live:game.net_roster()
    elif game.env:game.env.set_time(h,false)
    notify_refresh()

func start_round():
    if not authority():return
    next_round_at=0
    last_message=""
    if mode==OFF:
        members={1:clean(Prefs.cfg.nickname)}
        room_hour=Prefs.cfg.hour
        room_cycle=Prefs.cfg.day_cycle
        room_mode=Prefs.cfg.mode
    epoch+=1
    active.clear()
    live=true
    var start_hour=0. if room_mode==Prefs.MIDNIGHT else room_hour
    game.new_round(start_hour,room_cycle,room_mode,180.)
    if mode==HOST:
        for id in members:
            if id!=1:launch.rpc_id(id,epoch,start_hour,room_cycle,room_mode,180.)
    notify_refresh()

@rpc("authority","call_remote","reliable",0)
func launch(round_id:int,h:float,day:bool,rules:int,time:float):
    if mode!=CLIENT:return
    epoch=round_id
    live=true
    incoming_seq.clear()
    game.new_round(h,day,rules,time)
    match protocol:
        10011:prepared.rpc_id(1,epoch)
        10012:prepared.rpc_id(1,epoch,game.player.gun.variant_id,Prefs.cfg.lvl_xp)
        _:prepared.rpc_id(1,epoch,Prefs.cfg.popper,Prefs.cfg.lvl_xp,Prefs.cfg.all_poppers)
    notify_refresh()

@rpc("any_peer","call_remote","reliable",0)
func prepared(round_id:int,popper:int=0,xp:int=0,unlocked:bool=false):
    var id=multiplayer.get_remote_sender_id()
    if mode!=HOST or not live or epoch!=round_id or not members.has(id) or active.has(id):return
    active[id]=true
    distribute("loadout",[id,Prefs.allowed_pop(popper,xp,unlocked)])
    game.send_world(id)
    notify_refresh()

func lobby_again():
    if not authority():return
    next_round_at=0
    if mode==HOST:
        for id in members:
            if id!=1:reset_lobby.rpc_id(id)
    active.clear()
    live=false
    game.to_title(mode==HOST)
    notify_refresh()

@rpc("authority","call_remote","reliable",0)
func reset_lobby():
    if mode!=CLIENT:return
    live=false
    game.to_title(true)
    notify_refresh()

func request(kind:int,a=0,b=0,c=Vector3.ZERO,d=Vector3.ZERO):
    if not live:return
    if authority():game.authorize(me,kind,a,b,c,d)
    else:action.rpc_id(1,epoch,kind,a,b,c,d)

@rpc("any_peer","call_remote","reliable",0)
func action(round_id:int,kind:int,a:int,b:int,c:Vector3,d:Vector3):
    var id=multiplayer.get_remote_sender_id()
    if not live or mode!=HOST or not active.has(id) or round_id!=epoch:return
    if not c.is_finite() or not d.is_finite() or c.length_squared()>200000. or d.length_squared()>200000.:return
    if kind!=game.PERK and not throttle(id,"op"+str(clampi(kind,0,20)),80):return
    game.authorize(id,kind,a,b,c,d)

func distribute(event_id:String,payload:Array,include_host=true):
    if mode==HOST:
        for id in active:world_event.rpc_id(id,epoch,event_id,payload)
    if include_host:game.receive_event(event_id,payload)

func direct(id,event_id,payload):
    if id==me:game.receive_event(event_id,payload)
    elif mode==HOST and active.has(id):world_event.rpc_id(id,epoch,event_id,payload)

@rpc("authority","call_remote","reliable",0)
func world_event(round_id:int,event_id:String,payload:Array):
    if mode==CLIENT and live and round_id==epoch:game.receive_event(event_id,payload)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func motion(round_id:int,data:PackedFloat32Array):
    var id=multiplayer.get_remote_sender_id()
    if mode!=HOST or not live or epoch!=round_id or not active.has(id) or data.size()!=13:return
    for v in data:
        if not is_finite(v) or absf(v)>512:return
    if not throttle(id,"motion",10):return
    game.receive_pose(id,data,true)

@rpc("authority","call_remote","unreliable",2)
func stream(round_id:int,frame:int,packet:int,data:PackedFloat32Array):
    if mode!=CLIENT or not live or round_id!=epoch or data.size()>330:return
    if frame<=incoming_seq.get(packet,-1):return
    incoming_seq[packet]=frame
    game.accept_stream(packet,data)

func send_stream(packet,data):
    if mode==HOST and live:
        for id in active:stream.rpc_id(id,epoch,tick,packet,data)

func broadcast_voice(frame,buffer):
    if mode==CLIENT:voice_input.rpc_id(1,frame,buffer)
    if mode==HOST:
        for id in members:
            if id!=1:voice_feed.rpc_id(id,1,frame,buffer)

@rpc("any_peer","call_remote","unreliable",3)
func voice_input(frame:int,buffer:PackedByteArray):
    var id=multiplayer.get_remote_sender_id()
    if mode!=HOST or not members.has(id) or buffer.size()!=Voice.SAMPLES or not voice.check_sender(id):return
    if not Prefs.server:voice.hear(id,frame,buffer)
    for to in members:
        if to!=1 and to!=id:voice_feed.rpc_id(to,id,frame,buffer)

@rpc("authority","call_remote","unreliable",3)
func voice_feed(id:int,frame:int,buffer:PackedByteArray):
    if mode==CLIENT and members.has(id):voice.hear(id,frame,buffer)

func _process(dt):
    var now=Time.get_ticks_msec()
    if mode==JOINING and attempt>0 and now-attempt>8500:on_failure()
    discovery(now)
    if mode==HOST:
        if Prefs.server and live and game.finished:
            if not next_round_at:next_round_at=now+10000
            elif now>=next_round_at:start_round()
        for id in handshakes.keys():
            if now-handshakes[id]>6300:
                handshakes.erase(id)
                net.disconnect_peer(id)
    if not live or mode==OFF or not game.ready_world:return
    sim+=dt
    if sim<.042:return
    sim=fmod(sim,.042)
    tick+=1
    if mode==CLIENT:
        motion.rpc_id(1,epoch,game.pose_data())
    elif mode==HOST and not active.is_empty():game.send_tick(tick)

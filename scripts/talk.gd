extends Node
# Hold-to-talk only. Mono G.711-style logarithmic PCM, 40 ms per datagram.
# The bus is silent locally. No files or background voice history are kept.
const RATE=16000
const SAMPLES=640
var link
var mic:AudioStreamPlayer
var tap:AudioEffectCapture
var bus=-1
var source_hz=48000
var period=1920
var talking=false
var testing=false
var release_required=false
var low_time=0.
var max_peak=0.
var peak=0.
var previous=0.
var quiet=0.
var devices=PackedStringArray()
var in_chat={}
var speakers={}
var limiter={}
var sequences={}
var incoming=0
var outgoing=0
var seq=0
var last_warn=0
var decoding=PackedFloat32Array()

func setup(l):
    link=l
    process_mode=Node.PROCESS_MODE_ALWAYS
    for byte in range(256):
        var v=(pow(256.,float(byte&127)/127.)-1.)/255.
        decoding.append(-v if (byte&128)>0 else v)
    refresh_devices()
    AudioServer.add_bus()
    bus=AudioServer.bus_count-1
    AudioServer.set_bus_name(bus,"VoiceIn")
    AudioServer.set_bus_mute(bus,true)
    tap=AudioEffectCapture.new()
    tap.buffer_length=.28
    AudioServer.add_bus_effect(bus,tap,0)
    mic=AudioStreamPlayer.new()
    mic.stream=AudioStreamMicrophone.new()
    mic.bus="VoiceIn"
    add_child(mic)
    source_hz=int(AudioServer.get_mix_rate())
    period=roundi(float(source_hz)*SAMPLES/RATE)

func refresh_devices():
    if DisplayServer.get_name()!="headless" and not Prefs.is_test:
        devices=AudioServer.get_input_device_list()
    if not devices.has("Default"):devices.insert(0,"Default")
    if not devices.has(Prefs.cfg.device):Prefs.cfg.device="Default"

func allowed():
    if not link or not Prefs.cfg.voice_chat:return false
    if DisplayServer.get_name()=="headless" or Prefs.is_test:return false
    var focus=get_viewport().gui_get_focus_owner()
    if focus is LineEdit or focus is TextEdit:return false
    if not link.game or link.game.quitting or not link.game.ui or not get_window().has_focus():return false
    var page=link.game.ui.panel.page
    if page=="general":return true
    return link.connected_room() and page in ["lobby","invite","game","result"] and not link.game.paused

func start_mic():
    if talking or not allowed():return
    if Prefs.cfg.device in devices and AudioServer.input_device!=Prefs.cfg.device:
        AudioServer.input_device=Prefs.cfg.device
    tap.clear_buffer()
    previous=0.
    quiet=0.
    peak=0.
    max_peak=0.
    low_time=0.
    testing=link.game.ui.panel.page=="general"
    source_hz=int(AudioServer.get_mix_rate())
    period=roundi(float(source_hz)*SAMPLES/RATE)
    mic.play()
    talking=true
    link.notify_refresh()

func stop_mic():
    if not talking:return
    talking=false
    release_required=Input.is_action_pressed("voice")
    testing=false
    mic.stop()
    tap.clear_buffer()
    peak=0.
    if link:link.notify_refresh()

func _process(dt):
    if not link:return
    if talking and testing!=(link.game.ui.panel.page=="general"):stop_mic()
    if not Input.is_action_pressed("voice"):release_required=false
    var down=not release_required and Input.is_action_pressed("voice") and allowed()
    if down and not talking:start_mic()
    if not down and talking:stop_mic()
    if talking:
        peak*=exp(-dt*11.)
        var packets=0
        while tap.get_frames_available()>=period and packets<5:
            var chunk=tap.get_buffer(period)
            if chunk.size()!=period:break
            var data=compress(chunk)
            packets+=1
            if not testing and (peak>.006 or quiet<.28):
                seq+=1
                outgoing+=1
                link.broadcast_voice(seq,data)
        max_peak=maxf(peak,max_peak)
        low_time+=dt
        quiet=quiet+dt if peak<.003 else 0.
    var now=Time.get_ticks_msec()
    for id in speakers.keys():
        var state=speakers[id]
        if now-state[1]>530:
            state[0].stop()
            state[0].queue_free()
            speakers.erase(id)
            in_chat.erase(id)
            link.notify_refresh()
        elif not Sound.silent:
            state[0].volume_db=linear_to_db(maxf(.00001,Prefs.cfg.receive*.011))

func compress(chunk:PackedVector2Array) -> PackedByteArray:
    var data=PackedByteArray()
    data.resize(SAMPLES)
    if chunk.is_empty():return data
    var ratio=float(chunk.size())/SAMPLES
    var gain=Prefs.cfg.gain*.016
    for i in SAMPLES:
        var begin=int(i*ratio)
        var end=mini(chunk.size(),maxi(begin+1,int((i+1)*ratio)))
        var level=0.
        for j in range(begin,end):level+=chunk[j].x+chunk[j].y
        level=clampf(level*gain*.5/maxi(1,end-begin),-1.,1.)
        previous=lerpf(previous,level,.82)
        peak=maxf(peak,absf(previous))
        var mag=roundi(127.*log(1.+255.*absf(previous))/5.54517744448)
        data[i]=mag|(128 if previous<0. else 0)
    return data

func check_sender(id):
    var now=Time.get_ticks_msec()
    var rate=limiter.get(id,[now,0])
    if now-rate[0]>=1000:rate=[now,0]
    rate[1]+=1
    limiter[id]=rate
    return rate[1]<=39

func expand(buffer:PackedByteArray):
    var out=PackedVector2Array()
    out.resize(buffer.size())
    for i in buffer.size():out[i]=Vector2.ONE*decoding[buffer[i]]
    return out

func hear(id,frame,buffer):
    if not Prefs.cfg.voice_chat or buffer.size()!=SAMPLES or id==link.me:return
    if frame<=sequences.get(id,-1):return
    sequences[id]=frame
    incoming+=1
    in_chat[id]=true
    var now=Time.get_ticks_msec()
    var pcm=expand(buffer)
    if not speakers.has(id):
        var player=AudioStreamPlayer.new()
        var stream=AudioStreamGenerator.new()
        stream.mix_rate=RATE
        stream.buffer_length=.32
        player.stream=stream
        player.bus="UI"
        add_child(player)
        if not Sound.silent:player.play()
        speakers[id]=[player,now]
        if not Sound.silent:
            var silence=PackedVector2Array()
            silence.resize(960)
            player.get_stream_playback().push_buffer(silence)
        link.notify_refresh()
    var a=speakers[id][0]
    speakers[id][1]=now
    if not Sound.silent and a.playing:
        a.volume_db=linear_to_db(maxf(.00001,Prefs.cfg.receive*.011))
        var pb=a.get_stream_playback()
        if pb and pb.can_push_buffer(SAMPLES):pb.push_buffer(pcm)

func forget(id):
    if speakers.has(id):
        speakers[id][0].stop()
        speakers[id][0].queue_free()
        speakers.erase(id)
    in_chat.erase(id)
    sequences.erase(id)
    limiter.erase(id)

func clear():
    stop_mic()
    for v in speakers.values():
        v[0].stop()
        v[0].queue_free()
    speakers.clear()
    in_chat.clear()
    sequences.clear()
    limiter.clear()

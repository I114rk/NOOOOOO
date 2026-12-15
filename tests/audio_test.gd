extends Node

var me=1
var frames_in=0
var bad=[]
var old_silent=false
var voice
var report=0

func notify_refresh():
    report+=1

func test(condition,title):
    if not condition:bad.append(title)

func _ready():
    if not Prefs.is_test:
        get_tree().quit(1)
        return
    old_silent=Sound.silent
    Sound.silent=false
    voice=preload("res://scripts/talk.gd").new()
    add_child(voice)
    voice.setup(self)
    var recording=AudioStreamWAV.new()
    var rate=voice.source_hz
    recording.format=AudioStreamWAV.FORMAT_16_BITS
    recording.mix_rate=rate
    recording.stereo=false
    var buffer=PackedByteArray()
    buffer.resize(rate*2)
    for i in rate:
        var t=i/float(rate)
        var sample=sin(t*TAU*360.)*.18+sin(t*TAU*1051.)*.06
        buffer.encode_s16(i*2,roundi(sample*32767.))
    recording.data=buffer
    var source=AudioStreamPlayer.new()
    add_child(source)
    source.stream=recording
    source.bus="VoiceIn"
    voice.tap.clear_buffer()
    source.play()
    var processed=0
    var raw_max=0.
    var played=false
    var input_error=0.
    var power=0.
    var timeout=Time.get_ticks_msec()+2000
    while Time.get_ticks_msec()<timeout and processed<23:
        await get_tree().process_frame
        while voice.tap.get_frames_available()>=voice.period:
            var chunk=voice.tap.get_buffer(voice.period)
            var speech=voice.compress(chunk)
            var decoded=voice.expand(speech)
            var rms=0.
            for j in decoded.size():
                var p=chunk[mini(chunk.size()-1,roundi(j*chunk.size()/640.))].x*1.6
                rms+=decoded[j].x*decoded[j].x
                power+=p*p
                input_error+=pow(decoded[j].x-p,2)
            raw_max=maxf(raw_max,sqrt(rms/640.))
            frames_in+=speech.size()
            processed+=1
            voice.hear(2,processed,speech)
            voice.hear(2,processed,speech)
            if voice.speakers.has(2) and voice.speakers[2][0].playing:played=true
    var ratio=sqrt(input_error/maxf(.0001,power))
    print("AUDIO generated stream rate=",rate," chunks=",processed," rms=",raw_max," bytes=",frames_in," rel_error=",ratio," player=",played)
    test(processed>=20 and raw_max>.08 and raw_max<.55,"mic bus")
    test(played and voice.incoming==processed and ratio<.16,"loop voice and ignore duplicates")
    test(voice.outgoing==0 and not voice.talking and not voice.mic.playing,"no device capture")
    test(AudioServer.is_bus_mute(voice.bus),"no monitor echo")
    test(voice.in_chat.has(2),"live icon")
    voice.hear(2,processed+1,PackedByteArray([0]))
    test(voice.incoming==processed,"reject short frame")
    await get_tree().create_timer(.69).timeout
    test(voice.speakers.is_empty() and voice.in_chat.is_empty(),"idle clear")
    for lang in ["ru","en"]:
        for n in 64:
            var clip=Sound.clip("voices/%s_%d_%02d"%[lang,n/32,n%32])
            test(clip!=null and clip.get_length()>.19,"voice clip "+lang+str(n))
    voice.clear()
    source.stop()
    Sound.finish()
    print("AUDIO ",("PASS" if bad.is_empty() else "FAIL")," ",bad)
    get_tree().quit(0 if bad.is_empty() else 1)

extends RefCounted

static func track(lib,id,length,keys):
    var anim=Animation.new()
    anim.length=length
    for v in keys:
        var idx=anim.add_track(Animation.TYPE_VALUE)
        anim.track_set_path(idx,NodePath(".:"+v))
        anim.track_set_interpolation_type(idx,Animation.INTERPOLATION_LINEAR)
        for key in keys[v]:
            anim.track_insert_key(idx,key[0],key[1])
    lib.add_animation(id,anim)

static func build(player):
    var lib=AnimationLibrary.new()
    track(lib,"Pop",.72,{
        "kick":[[0,0.],[.049,1.],[.129,.74],[.21,.23],[.304,-.14],[.41,.03],[.61,0.]],
        "slide_travel":[[0,0.],[.17,0.],[.26,.78],[.31,1.],[.391,1.],[.46,.17],[.53,0.]],
        "tilt":[[0,0.],[.13,.14],[.31,.86],[.51,.64],[.61,.12],[.72,0.]]})
    track(lib,"Peek",2.3,{
        "examine":[[0,0.],[.16,.27],[.39,.93],[.51,1.],[.99,.89],[1.27,.79],[1.78,.93],[2.,.66],[2.28,0.]],
        "other_side":[[0,0.],[.76,0.],[1.01,.07],[1.34,.9],[1.61,1.],[1.9,.88],[2.13,.21],[2.3,0.]]})
    track(lib,"Fill",.45,{
        "insert":[[0,0.],[.095,.56],[.19,1.],[.286,.8],[.37,.28],[.45,0.]]})
    player.add_animation_library("",lib)
    player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

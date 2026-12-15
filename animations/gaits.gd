extends RefCounted

# Four synchronised looping curves. Blending changes both the length of a step
# and the lift at the knee, without re-starting the cycle.
static func attach(rig:Node) -> AnimationTree:
    var player=AnimationPlayer.new()
    player.name="AnimationPlayer"
    rig.add_child(player)
    var lib=AnimationLibrary.new()
    var space=AnimationNodeBlendSpace1D.new()
    space.min_space=0.
    space.max_space=2.
    space.sync=true
    for i in range(3):
        var anim=Animation.new()
        var id=["Wait","Walk","Flee"][i]
        anim.length=1.
        anim.loop_mode=Animation.LOOP_LINEAR
        for property in ["stride","knee_l","knee_r","hop"]:
            var tr=anim.add_track(Animation.TYPE_VALUE)
            anim.track_set_path(tr,NodePath(".:"+property))
            for k in range(25):
                var u=k/24.
                var phase=u*TAU
                var v=0.
                match property:
                    "stride":v=sin(phase)*[.0,.48,1.11][i]
                    "knee_l":v=pow(maxf(0.,cos(phase)),1.6)*[0.,.61,1.18][i]
                    "knee_r":v=pow(maxf(0.,-cos(phase)),1.6)*[0.,.61,1.18][i]
                    "hop":v=sin(phase)*.008 if i==0 else absf(sin(phase))*[0.,.054,.129][i]
                anim.track_insert_key(tr,u,v)
        lib.add_animation(id,anim)
        var a=AnimationNodeAnimation.new()
        a.animation=id
        space.add_blend_point(a,float(i),-1,id)
    player.add_animation_library("",lib)
    var tree=AnimationTree.new()
    tree.name="AnimationTree"
    tree.tree_root=space
    tree.anim_player=NodePath("../AnimationPlayer")
    tree.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    rig.add_child(tree)
    tree.active=true
    return tree

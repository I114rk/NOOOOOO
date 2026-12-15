extends Node
var live=false
var menu_mode=true
var quitting=false
var paused=false
var link
func _ready():
    for path in ["painter","menu","lobby","settings","hud","interface"]:
        var ui_script=load("res://ui/"+path+".gd")
        if not ui_script or not ui_script.can_instantiate():
            get_tree().quit(1)
            return
    for path in ["invite","router","talk","session","player","hands","players","rules","main","citizen","ride","splashes","fx","checks"]:
        var sc=load("res://scripts/"+path+".gd")
        if not sc or not sc.can_instantiate():
            get_tree().quit(1)
            return
    link=load("res://scripts/session.gd").new()
    add_child(link)
    link.setup(self)
    var invite=load("res://scripts/invite.gd")
    for address in ["127.0.0.1","192.168.1.42","203.0.113.255"]:
        var code=invite.pack(address,65535,970128)
        var r=invite.unpack(code)
        print(address," ",code," ",r)
        assert(r.ip==address and r.port==65535 and r.nonce==970128)
        assert(invite.unpack(code.left(-1)+"!").is_empty())
    print("listen local ",link.open_room(false,true))
    link.close()
    Sound.finish()
    get_tree().quit()

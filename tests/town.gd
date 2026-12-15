extends Node3D
var env
var fx
var city
func _ready():
    for scr in ["prop","blocks","streets","landmarks","city","player"]:
        var s=load("res://scripts/"+scr+".gd")
        if not s.can_instantiate():
            get_tree().quit(1)
            return
    env=load("res://scripts/daylight.gd").new()
    add_child(env)
    fx=load("res://scripts/fx.gd").new()
    add_child(fx)
    city=load("res://scenes/City.tscn").instantiate()
    add_child(city)
    city.build(self,0)
    var cam=Camera3D.new()
    add_child(cam)
    cam.position=city.menu_cam
    cam.look_at(city.menu_look)
    cam.fov=city.menu_fov
    for n in 14:await get_tree().physics_frame
    print("nav pos ",city.nav_pos(Vector3(2,0,9)))
    if DisplayServer.get_name()!="headless":
        await RenderingServer.frame_post_draw
        get_viewport().get_texture().get_image().save_png("user://town.png")
    Sound.finish()
    await get_tree().create_timer(.2).timeout
    get_tree().quit()

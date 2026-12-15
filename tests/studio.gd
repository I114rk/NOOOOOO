extends Node3D
func _ready():
    var sky=WorldEnvironment.new()
    var e=Environment.new()
    sky.environment=e
    e.background_mode=Environment.BG_COLOR
    e.background_color=Color("78c7e9")
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color=Color("daeaff")
    e.ambient_light_energy=.81
    add_child(sky)
    var sun=DirectionalLight3D.new()
    sun.rotation=Vector3(-.84,.5,0)
    sun.light_energy=1.6
    sun.shadow_enabled=true
    add_child(sun)
    var cam=Camera3D.new()
    cam.position=Vector3(0,1.52,4.2)
    cam.fov=52
    add_child(cam)
    cam.look_at(Vector3(0,1.14,0))
    Art.box(self,Vector3(30,.15,30),Vector3(0,-.076,0),Art.surface("cddfdf"))
    var lib=Art.mesh("faces")
    Art.mesh("wardrobe")
    print("Mesh library ",Art.geo.keys())
    var i=0
    for part in ["sedan","duck","bench","chair","soda"]:
        var m=Art.model(part,self,Vector3((i-2)*1.57,0,-.7),"e86345")
        if part=="sedan": m.rotation.y=1.2
        if part=="bench":m.rotation.y=2.9
        if part=="chair":m.position.y=.445
        if part=="duck":m.scale=Vector3.ONE*2.7
        i+=1
    for z in range(10):await get_tree().process_frame
    if DisplayServer.get_name()!="headless":
        await RenderingServer.frame_post_draw
        get_viewport().get_texture().get_image().save_png("user://studio.png")
    if "--people" in OS.get_cmdline_user_args():await people(cam)
    if "--gun" in OS.get_cmdline_user_args():await gun(cam)
    Sound.finish()
    await get_tree().create_timer(.25).timeout
    get_tree().quit()

func people(cam):
    var floor_body=StaticBody3D.new()
    add_child(floor_body)
    Art.box_col(floor_body,Vector3(40,.15,40),Vector3(0,-.076,0))
    var actors=[]
    cam.position.z+=6.
    for i in range(6):
        var rig=load("res://scripts/cast.gd").new()
        add_child(rig)
        rig.position=Vector3((i-2.5)*1.13,0,6)
        rig.rotation.y=PI+(.09 if i%2 else -.2)
        rig.create(i)
        actors.append(rig)
    for z in range(140):
        await get_tree().physics_frame
        for i in range(6):actors[i].animate(1./60.,4.8 if i>2 else .3,i>2,false,1 if i==1 else 0,i==1)
        if z==29:
            actors[3].launch(Vector3(.8,5.,-2.5))
            print("BONE ID ",actors[3].bones[0].get_bone_id()," ",actors[3].bones[3].get_bone_id())
        if z in [25,41,57,99,129]:
            var a=actors[3]
            print(z," hip ",a.hip_world()," stride ",a.stride," simulated ",a.flail)
            if DisplayServer.get_name()!="headless":
                await RenderingServer.frame_post_draw
                get_viewport().get_texture().get_image().save_png("user://people%d.png"%z)
        if z==109: actors[3].recover()

func gun(cam):
    cam.fov=76.
    cam.near=.023
    var obj=load("res://scenes/Shotgun.tscn").instantiate()
    cam.add_child(obj)
    for z in range(281):
        if z==5:assert(obj.fire())
        if z==92:obj.reload()
        if z==126:obj.peek()
        obj.physics(1./60.)
        obj.pose(1./60.,0.,0.,z>=48 and z<86,0.)
        if z in [3,8,24,80,103,158,218,280]:
            print("GUN frame ",z," ammo ",obj.ammo," slide ",obj.slide_travel," peek ",obj.examine)
            if DisplayServer.get_name()!="headless":
                await RenderingServer.frame_post_draw
                get_viewport().get_texture().get_image().save_png("user://gun%d.png"%z)
        if z%3==0:await get_tree().process_frame
    assert(obj.ammo==6)
    assert(not obj.inspect)

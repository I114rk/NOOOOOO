extends RigidBody3D

var idx=-1
var kind=""
var initial:Transform3D
var age=0.
var last_loud=0.
var held_by=0
var immunity=0.
var game
var net_target:Transform3D
var receive=false
var settled=false
var net_ticks=0
var touched=0.
var last_owner=0
var pre_velocity=Vector3.ZERO
var active=true
var armed=false
var synchronizing=false
var net_stamp=0.
const LABELS={"parcel":"коробку","chair":"стул","drum":"бочку","bin":"урну","ball":"мяч"}

func create(g,k,id,pt,rot,paint,remote):
    game=g
    name="Prop_%03d"%id
    idx=id
    kind=k
    receive=remote
    collision_layer=2
    collision_mask=1|2|4|8|16|64
    mass={"parcel":2.1,"chair":3.4,"drum":6.2,"bin":4.3,"ball":.62}[k]
    var mat=PhysicsMaterial.new()
    mat.bounce=.79 if k=="ball" else (.36 if k=="drum" else .19)
    mat.friction=.74
    physics_material_override=mat
    angular_damp=.36 if k=="ball" else .64
    var h={"parcel":.352,"drum":.471,"chair":.45,"bin":.397,"ball":.234}[k]
    Art.model(k,self,Vector3.ZERO,paint)
    match k:
        "parcel":Art.box_col(self,Vector3(.71,.70,.70))
        "chair":
            Art.box_col(self,Vector3(.49,.073,.48),Vector3(0,.026,0))
            Art.box_col(self,Vector3(.47,.44,.066),Vector3(0,.276,-.232))
            for x in [-.20,.20]:
                for z in [-.193,.193]:
                    Art.box_col(self,Vector3(.058,.446,.058),Vector3(x,-.22,z))
        "ball":
            var s=SphereShape3D.new()
            s.radius=.23
            Art.collision(self,s)
        _:
            var s=CylinderShape3D.new()
            s.height=2.*(h-.005)
            s.radius=.328 if k=="drum" else .28
            Art.collision(self,s)
    position=pt+Vector3.UP*h
    rotation.y=rot
    initial=transform
    net_target=initial
    continuous_cd=true
    if remote:
        freeze=true
        freeze_mode=RigidBody3D.FREEZE_MODE_KINEMATIC
    else:
        contact_monitor=true
        max_contacts_reported=4
        body_entered.connect(bump)
        sleeping=true

func bump(other):
    if armed and not receive and not held_by:
        armed=false
        game.call_deferred("burst",idx,position,last_owner,game.link.epoch)
        return
    if age<.35 or held_by!=0:return
    var s=pre_velocity.length()
    if s<2.8:return
    if age>last_loud+.21:
        last_loud=age
        Sound.at("bounce" if kind=="ball" else ("metal" if kind in ["bin","drum"] else "card"),global_position,clampf(-18.+s*1.14,-17.,-3.),randf_range(.8,1.15))
    if s>4.8 and other.has_meta("pane") and game:
        game.call_deferred("smash",other.get_meta("pane"),global_position,pre_velocity.normalized(),last_owner)
    if s>5.6 and other.has_meta("npc") and game and touched>.0:
        game.call_deferred("bonk",other.get_meta("npc"),pre_velocity.normalized(),last_owner,"Рикошет!")

func toss(dir,power,owner_id):
    if receive or not active:return
    held_by=0
    freeze=false
    sleeping=false
    touched=3.0
    last_owner=owner_id
    collision_mask=1|2|4|16|64
    immunity=.32
    linear_velocity=dir*power+Vector3.UP*minf(4.,power*.26)
    angular_velocity=Vector3(randf_range(-6.,6.),5.,randf_range(-9.,9.))

func stream(target):
    if not active:return
    net_target=target
    if position.distance_squared_to(target.origin)>18.:
        transform=target
    synchronizing=true

func spent():
    reset()
    active=false
    visible=false
    freeze=true
    collision_layer=0
    collision_mask=0

func reset():
    active=true
    visible=true
    collision_layer=2
    immunity=0.
    armed=false
    transform=initial
    linear_velocity=Vector3.ZERO
    angular_velocity=Vector3.ZERO
    sleeping=true
    touched=0.
    held_by=0
    freeze=receive
    net_target=initial
    synchronizing=false
    collision_mask=1|2|4|8|16|64

func network_mode(is_client):
    receive=is_client
    freeze_mode=RigidBody3D.FREEZE_MODE_KINEMATIC if is_client else RigidBody3D.FREEZE_MODE_STATIC
    freeze=is_client
    reset()

func _physics_process(dt):
    if not active:return
    age+=dt
    if receive:
        if synchronizing:
            transform=transform.interpolate_with(net_target,1.-exp(-dt*20.))
            if transform.origin.distance_squared_to(net_target.origin)<.00001 and absf(transform.basis.get_rotation_quaternion().dot(net_target.basis.get_rotation_quaternion()))>.9998:
                transform=net_target
                synchronizing=false
        return
    pre_velocity=linear_velocity
    touched=maxf(0.,touched-dt)
    if immunity>0.:
        immunity-=dt
        if immunity<=0.:collision_mask=1|2|4|8|16|64
    if held_by!=0 and game:
        var tr=game.hand_target(held_by)
        if tr!=null and global_position.distance_to(tr)<6.:
            var accel:Vector3=(tr-global_position)*14.
            linear_velocity=linear_velocity.lerp(accel.limit_length(19.),1.-exp(-dt*17.))
            angular_velocity=angular_velocity.lerp(Vector3(0,1.,0),.15)
            sleeping=false
        else:game.drop(held_by)
    if position.y< -4. or position.length()>350.:reset()

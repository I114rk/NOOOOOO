extends RigidBody3D

# Supports are fixed until a car shears the mount. The original batched meshes
# stay in their MultiMeshes; only slots belonging to moving bodies are updated.
const TYPES={
    "lamp":[78.,6.5],
    "sign":[19.,3.4],
    "rail":[32.,4.5],
    "panel":[53.,5.6],
    "billboard":[96.,7.5],
    "edge":[48.,5.4],
}
var idx:int
var kind:String
var initial:Transform3D
var broken=false
var slots=[]
var lamp_index=-1
var flags=false
var target:Transform3D
var last:Transform3D
var dirty=0
var replica=false
var striking_car
var landed=false

func setup(index,type,tr,size):
    idx=index
    kind=type
    name="Fixture_%d"%index
    initial=tr
    mass=TYPES[kind][0]
    freeze=true
    collision_layer=1
    collision_mask=0
    continuous_cd=true
    angular_damp=.76
    linear_damp=.32
    var mat=PhysicsMaterial.new()
    mat.friction=.73
    mat.bounce=.14
    physics_material_override=mat
    transform=initial
    Art.box_col(self,size)
    set_physics_process(false)

func bind_part(mesh,index,tr,bulb):
    slots.append([mesh,index,initial.affine_inverse()*tr,bulb])

func draw_parts():
    for slot in slots:
        var tr=transform*slot[2]
        if broken and slot[3]:tr.origin.y=-100.
        slot[0].set_instance_transform(slot[1],tr)
    last=transform

func threshold():
    return TYPES[kind][1]

func detach(remote):
    if broken:return
    broken=true
    replica=remote
    target=transform
    collision_layer=2
    collision_mask=3 if not remote else 0
    freeze_mode=FREEZE_MODE_KINEMATIC if remote else FREEZE_MODE_STATIC
    freeze=remote
    dirty=8
    get_parent().fallen[idx]=self
    if lamp_index>=0:get_parent().set_fixture_light(self,false)
    draw_parts()
    set_physics_process(true)

func strike(direction,speed,point,car):
    var shove=direction
    if kind=="edge":
        # A panel caught against the concrete perimeter kicks back into town.
        shove=direction.bounce(initial.basis.z)
        striking_car=car
        add_collision_exception_with(car)
    var force=clampf(speed*(.59-mass*.0026),1.8,12.)
    sleeping=false
    linear_velocity=shove*force+Vector3.UP*minf(2.2,speed*.08)
    var lever=Vector3(point.x-position.x,0,point.z-position.z)
    var twist=clampf(lever.cross(shove).y,-1.,1.)
    angular_velocity=Vector3.UP.cross(shove)*(1.7+force*.23)+Vector3.UP*twist*3.2
    landed=false
    max_contacts_reported=3
    contact_monitor=true
    if not body_entered.is_connected(on_contact):body_entered.connect(on_contact)

func on_contact(other):
    if landed or not broken or not other is StaticBody3D:return
    if absf(basis.y.y)>.78 or linear_velocity.length_squared()<1.:return
    landed=true
    Sound.at("metal",position,-9.,clampf(1.45-mass*.007,.78,1.3))
    get_parent().fx.spray(position,Vector3.UP,"puff",8,.45)

func stream(tr):
    target=tr
    set_physics_process(true)

func _physics_process(dt):
    if replica:
        transform=transform.interpolate_with(target,1.-exp(-dt*22.))
        if transform.is_equal_approx(target):
            transform=target
            set_physics_process(false)
    elif striking_car and position.distance_squared_to(striking_car.position)>25.:
        remove_collision_exception_with(striking_car)
        striking_car=null
    if transform!=last:draw_parts()

func restore():
    freeze=true
    freeze_mode=FREEZE_MODE_STATIC
    collision_layer=1
    collision_mask=0
    linear_velocity=Vector3.ZERO
    angular_velocity=Vector3.ZERO
    transform=initial
    broken=false
    if striking_car:
        remove_collision_exception_with(striking_car)
        striking_car=null
    contact_monitor=false
    max_contacts_reported=0
    dirty=0
    if lamp_index>=0:get_parent().set_fixture_light(self,true)
    draw_parts()
    set_physics_process(false)

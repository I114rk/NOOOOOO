extends Node3D
# Cast members share a skeleton layout and a material. Each has one skinned mesh.
const Gaits=preload("res://animations/gaits.gd")
const BONES=["Pelvis","Body","Head","ArmL","ForeL","ArmR","ForeR","LegL","ShinL","LegR","ShinR","Eyes","Brow","Lips"]
const PARENTS=[-1,0,1,1,3,1,5,0,7,0,9,2,2,2]
const REST=[
    Vector3(0,.84,0),Vector3(0,.06,0),Vector3(0,.55,-.015),
    Vector3(.289,.432,0),Vector3(0,-.28,0),Vector3(-.289,.432,0),Vector3(0,-.28,0),
    Vector3(.128,-.02,0),Vector3(0,-.36,0),Vector3(-.128,-.02,0),Vector3(0,-.36,0),
    Vector3(0,.30,-.212),Vector3(0,.393,-.19),Vector3(0,.098,-.239)]
const SKIN=["f7b478","ffd0a1","cc784c","ef936d","ffba87","a36345","f5b293","f8ce9e"]
const HAIR=["423138","c24f26","f0b547","36273b","958779","643122","e8d1b3","5e3654"]
const JACKETS=["ef4738","18ac99","fb9646","a34993","3967bf","4c9463","f3cd4e","e36092","27546c","eee0d5","7641bf","e77b34"]
const PANTS=["29344b","4c5961","66534d","353252","2a5266","314170","502f39"]
const ACCENT=["ffd836","ef5346","ffeecd","4acbbc","195481","f3a332","84d466"]
const HAIRCUTS=["crop","bun","hard","cap","curl","bob","bald","wool"]
const CLOTHES=["hood","vest","dung","stripes","tie"]
const PHYS_MASS=[4.,5.,2.8,1.3,1.1,1.3,1.1,1.8,1.4,1.8,1.4]
var sk:Skeleton3D
var actor:MeshInstance3D
var tree:AnimationTree
var sim:PhysicalBoneSimulator3D
var bones:Array[PhysicalBone3D]=[]
var avatar=0
var tall=1.
var wide=1.
var clock=0.
var pan=0.
var seated=0.
var pace=0.
var greeting=0.
var flail=false
var is_guest=false
var stride=0.
var knee_l=0.
var knee_r=0.
var hop=0.
var held:Node3D
var empty_hands=false
var recoil=0.
var seat_pose=Vector4.ZERO
var variant=0
var crosses:BoneAttachment3D

func cross_eyes(on):
    if on and not crosses:
        crosses=BoneAttachment3D.new()
        sk.add_child(crosses)
        crosses.bone_name="Head"
        for side in [-1,1]:
            for angle in [-PI/4.,PI/4.]:
                var mark=MeshInstance3D.new()
                var bar=BoxMesh.new()
                bar.size=Vector3(.158,.035,.024)*tall
                mark.mesh=bar
                mark.material_override=Art.surface("161324")
                mark.layers=2
                crosses.add_child(mark)
                mark.position=Vector3(side*.1,.30,-.321)*tall
                mark.rotation.z=angle
    if crosses:crosses.visible=on
    sk.set_bone_pose_scale(11,Vector3.ONE*(.001 if on else 1.))

func create(number:int,guest=false):
    avatar=number
    is_guest=guest
    tall=[1.,.98,.93,1.026,.96,1.055,.928][number%7]
    wide=[1.,1.16,.94,1.19,.96,.91,1.05,1.08,1.0][number%9]
    clock=.887*number
    sk=Skeleton3D.new()
    sk.name="Skeleton3D"
    add_child(sk)
    for i in BONES.size():
        sk.add_bone(BONES[i])
        if i>0: sk.set_bone_parent(i,PARENTS[i])
        sk.set_bone_rest(i,Transform3D(Basis.IDENTITY,REST[i]*Vector3(wide,tall,tall)))
    sk.reset_bone_poses()
    actor=MeshInstance3D.new()
    actor.layers=2
    actor.name="Горожанин"
    actor.mesh=build_mesh(number)
    actor.material_override=Art.ENAMEL
    actor.skin=sk.create_skin_from_rest_transforms()
    actor.skeleton=NodePath("..")
    actor.extra_cull_margin=2.
    sk.add_child(actor)
    actor.set_instance_shader_parameter("skin_tone",Color(SKIN[(number*3+number/7)%SKIN.size()]))
    actor.set_instance_shader_parameter("jacket",Color(JACKETS[(number*5+number/5)%JACKETS.size()]))
    actor.set_instance_shader_parameter("accent",Color(ACCENT[(number*3+3)%ACCENT.size()]))
    actor.set_instance_shader_parameter("hair",Color(HAIR[(number*5+number/3)%HAIR.size()]))
    actor.set_instance_shader_parameter("trousers",Color(PANTS[(number*5)%PANTS.size()]))
    tree=Gaits.attach(self)
    tree.advance(fmod(clock,1.))
    if guest:
        held=Node3D.new()
        add_child(held)
        for id in ["popper","bell","slide"]:Art.model(id,held)
        held.position=Vector3(.158,1.25,-.4)

func style_pop(index):
    Art.pop_style(held,index)

func build_mesh(number:int) -> Mesh:
    if Art.variants.has(number):return Art.variants[number]
    if not Art.geo.has("face"):Art.mesh("faces")
    if not Art.geo.has("hips"):Art.mesh("wardrobe")
    var hats=HAIRCUTS[number%8]
    var clothes="dung" if hats=="hard" else CLOTHES[(number*3+number/8)%CLOTHES.size()]
    var chunks=[["hips"],["body",clothes],["face",hats],["arm"],["fore","watch"],["arm"],["fore"],["leg"],["shin"],["leg"],["shin"],["eyes"],["brow"],["lips"]]
    if number%6==2:chunks[2].append("shades")
    elif number%5==1:chunks[2].append("spec")
    if number%5==0 or (number%8==6):chunks[2].append("stache")
    var verts=PackedVector3Array()
    var colors=PackedColorArray()
    var normals=PackedVector3Array()
    var uvs=PackedVector2Array()
    var joints=PackedInt32Array()
    var weights=PackedFloat32Array()
    var indices=PackedInt32Array()
    var base=0
    for i in chunks.size():
        var origin=sk.get_bone_global_rest(i).origin
        for key in chunks[i]:
            var a=Art.geo[key].surface_get_arrays(0)
            var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
            var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
            var sc=Vector3(wide,tall,tall) if i<2 or i in [7,8,9,10] else Vector3.ONE*tall
            if i==2 or i>=11:sc.x=lerpf(tall,wide,.42)
            v=Transform3D(Basis.from_scale(sc),origin)*v
            for j in ix.size():ix[j]+=base
            verts.append_array(v)
            normals.append_array(a[Mesh.ARRAY_NORMAL])
            colors.append_array(a[Mesh.ARRAY_COLOR])
            uvs.append_array(a[Mesh.ARRAY_TEX_UV])
            indices.append_array(ix)
            joints.resize((base+v.size())*4)
            weights.resize((base+v.size())*4)
            for k in range(base,base+v.size()):
                joints[k*4]=i
                weights[k*4]=1.
            base+=v.size()
    var arrays=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=verts
    arrays[Mesh.ARRAY_NORMAL]=normals
    arrays[Mesh.ARRAY_TEX_UV]=uvs
    arrays[Mesh.ARRAY_COLOR]=colors
    arrays[Mesh.ARRAY_INDEX]=indices
    arrays[Mesh.ARRAY_BONES]=joints
    arrays[Mesh.ARRAY_WEIGHTS]=weights
    var m=ArrayMesh.new()
    m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    Art.variants[number]=m
    return m

func rot(i,x,y=0.,z=0.):
    sk.set_bone_pose_rotation(i,Quaternion.from_euler(Vector3(x,y,z)))

func animate(dt:float,speed:float,fear:bool,sit:bool,gesture:int,mouth:bool,look:float=0.,bent=false):
    if flail:return
    var k=1.-exp(-dt*13.)
    pace=lerpf(pace,clampf(speed*.46,0.,2.),k)
    pan=lerpf(pan,1. if fear else 0.,k)
    seated=lerpf(seated,1. if sit else 0.,k)
    greeting=lerpf(greeting,float(gesture),k)
    clock+=dt
    tree.set("parameters/blend_position",pace)
    tree.advance(dt*(.72+minf(1.9,speed*.273)))
    var s=sin(clock*3.1)
    var gesture_a=sin(clock*8.4)
    var low=.36 if bent else 0.
    sk.set_bone_pose_position(0,Vector3(.012*s,REST[0].y*tall+hop-.252*seated-low,0))
    rot(0,0.,-.115*stride,cos(clock*3.4)*.025)
    rot(1,-.052*pace-.23*pan+.05*s-.5*low,.18*stride,-.057*stride)
    rot(2,.035*s+.141*pan+look,.22*sin(clock*(1.9+pan))+pan*.29*s,.028*s+pan*.099*gesture_a)
    var lift=.38+.21*pan
    var sweep=sin(clock*14.)*.49*pan
    var ask=minf(1.,greeting)
    if is_guest:
        recoil=move_toward(recoil,0.,dt*5.)
        var loading=seat_pose.x
        var reach=seat_pose.y
        var examine=seat_pose.z
        var turn=examine-2.*seat_pose.w
        rot(3,1.14+.24*loading+.21*examine,.33+.17*turn,-.19-.18*loading)
        rot(4,.98+.21*loading+.16*examine,.2+.17*turn,0.)
        rot(5,1.25-.58*loading+.48*reach+.12*examine,-.3+.23*turn,.27+.22*loading)
        rot(6,.7+.32*loading+.27*reach+.16*examine,-.12+.19*turn)
        held.position=Vector3(.158-.085*loading-.1*examine,1.19+hop*.67-low+.09*loading+.12*examine,-.42+recoil*.089-.065*examine)
        held.rotation=Vector3(look+.17*recoil+.18*loading+.12*examine,.26*loading+.73*turn,-.78*loading-.4*turn)
        held.visible=not empty_hands
        if empty_hands:
            rot(3,.86+recoil,.23,.15)
            rot(4,1.56-1.42*recoil,.058,.0)
            rot(5,.84,-.23,-.15)
            rot(6,1.52,-.08,.0)
    else:
        rot(3,lerpf(-stride*.8,1.31*pan,pan)+ask*.49,0.,.144+pan*(1.48+sweep)+.05*s+.49*ask)
        rot(4,lift+.28*pan,.08,pan*.9+sweep*.49+ask*(.7+gesture_a*.32))
        rot(5,lerpf(stride*.8,1.08*pan,pan)+ask*.96,0.,-.144-pan*(1.54-sweep)-.04*s-.36*ask)
        rot(6,lift+.24*pan,0.,-pan*.79+sweep*.49-.4*ask)
    rot(7,stride+seated*1.52+low*2.+knee_l*.54,0.,.053)
    rot(9,-stride+seated*1.52+low*2.+knee_r*.54,0.,-.053)
    rot(8,-knee_l-seated*1.46-low*3.6)
    rot(10,-knee_r-seated*1.46-low*3.6)
    var blink=clampf((absf(fmod(clock,3.83)-2.84)-.02)*20.,.084,1.)
    sk.set_bone_pose_scale(11,Vector3(1.+pan*.09,blink*(.92+pan*.21),1.))
    sk.set_bone_pose_position(12,Vector3(0,.389+.047*pan+.017*s,-.193)*tall)
    var opening=maxf(pan*(.84+.19*sin(clock*17.)),.57+.29*sin(clock*23.) if mouth else .145+(avatar%4)*.032)
    sk.set_bone_pose_scale(13,Vector3(1.04-.26*pan,opening,1.))
    rot(13,0,0.,.05*s if fear else -.1+.05*(avatar%5))

func make_physics():
    sim=PhysicalBoneSimulator3D.new()
    sim.name="PhysicalBoneSimulator3D"
    sk.add_child(sim)
    for i in range(11):
        var pb=PhysicalBone3D.new()
        pb.name="Rag_"+BONES[i]
        sim.add_child(pb)
        pb.set("bone_name",BONES[i])
        var shape=CapsuleShape3D.new()
        shape.radius=[.164,.181,.235,.085,.078,.085,.078,.094,.084,.094,.084][i]*tall
        shape.height=[.35,.49,.535,.314,.345,.314,.345,.403,.409,.403,.409][i]*tall
        var mid=[.033,.255,.237,-.136,-.144,-.136,-.144,-.18,-.21,-.18,-.21][i]*tall
        pb.body_offset=Transform3D(Basis.IDENTITY,Vector3(0,mid,0))
        pb.joint_offset=Transform3D(Basis.IDENTITY,Vector3(0,-mid,0))
        if i>0:
            pb.joint_type=PhysicalBone3D.JOINT_TYPE_PIN
        pb.mass=PHYS_MASS[i]
        pb.gravity_scale=.91
        pb.angular_damp=.76
        pb.linear_damp=.18
        pb.bounce=.32
        pb.friction=.72
        pb.collision_layer=16
        pb.collision_mask=3
        Art.collision(pb,shape)
        bones.append(pb)
    sim.physical_bones_stop_simulation()

func launch(push:Vector3):
    if not sim:make_physics()
    if not flail:
        flail=true
        actor.extra_cull_margin=35
        sim.physical_bones_start_simulation()
    var spin=(Vector3(push.z,0,-push.x).normalized()*5.+Vector3(.5,2.,0.))
    for i in bones.size():
        var b=bones[i]
        b.linear_velocity=push+spin.cross(sk.get_bone_global_rest(i).origin-Vector3.UP)
        b.angular_velocity=spin+Vector3(1 if i%2 else -1,0,2)

func hip_world() -> Vector3:
    if flail and bones.size()>0:return bones[0].global_position
    return global_position+Vector3.UP*.85

func recover():
    if not flail:return
    sim.physical_bones_stop_simulation()
    actor.extra_cull_margin=2.
    flail=false
    sk.reset_bone_poses()
    pan=.9
    seated=0.
    animate(.06,1.,true,false,0,false)

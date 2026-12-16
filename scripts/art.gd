extends Node

const ENAMEL=preload("res://materials/enamel.tres")
const DISPLAY=preload("res://ui/RussoOne.ttf")
const TEXT=preload("res://ui/GolosText.ttf")
const WIDE=preload("res://ui/Unbounded.ttf")
var geo={}
var variants={}
var styles={}
var first_person:ShaderMaterial
var font_bold:FontVariation
var font_title:FontVariation

func _ready():
    first_person=ENAMEL.duplicate()
    first_person.set_shader_parameter("near_layer",true)
    font_bold=FontVariation.new()
    font_bold.base_font=TEXT
    font_bold.variation_opentype={0x77676874:735}
    font_title=FontVariation.new()
    font_title.base_font=WIDE
    font_title.variation_opentype={0x77676874:900}

func mesh(id:String) -> Mesh:
    if not geo.has(id):
        var root=load("res://models/"+id+".glb").instantiate()
        for part in root.find_children("*","MeshInstance3D",true,false):
            geo[str(part.name)]=part.mesh
        if root is MeshInstance3D: geo[id]=root.mesh
        root.free()
    return geo.get(id)

func model(id:String,parent:Node,pos=Vector3.ZERO,paint="",hud=false) -> MeshInstance3D:
    var m=MeshInstance3D.new()
    m.mesh=mesh(id)
    m.layers=2
    m.name=id
    m.material_override=first_person if hud else ENAMEL
    if paint!="": m.set_instance_shader_parameter("paint",Color(paint))
    if hud:
        m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        m.extra_cull_margin=4.
    m.position=pos
    parent.add_child(m)
    return m

func pop_style(root,index,hud=false):
    root.scale=[Vector3.ONE,Vector3(.82,.88,.57),Vector3(1.12,1.,1.08)][index]
    var old=root.get_node_or_null("Confetti")
    if old:
        root.remove_child(old)
        old.queue_free()
    if index==0:return
    var trim=Node3D.new()
    trim.name="Confetti"
    root.add_child(trim)
    if index==1:
        box(trim,Vector3(.129,.05,.38),Vector3(0,.085,-.166),surface("21ccbe",.3,.24),hud)
        for i in 3:
            box(trim,Vector3(.133,.055,.028),Vector3(0,.085,-.05-.053*i),surface("ffdd66"),hud)
    else:
        for side in [-1,1]:
            var drum=solid(trim,round_mesh(.137,.29),Vector3(.112*side,-.01,-.28),surface("804de0",.33,.21),hud)
            drum.scale.x=.65
            for i in 6:
                var p=Vector3(.197*side,cos(i*PI/3.)*.063,-.28+sin(i*PI/3.)*.063)
                solid(trim,round_mesh(.021,.042),p,surface("ffdc48",.3,.1,.3),hud)

func surface(color,rough=.72,metal=0.,glow=0.) -> StandardMaterial3D:
    var key=str(color,"_",rough,"_",metal,"_",glow)
    if not styles.has(key):
        var mat=StandardMaterial3D.new()
        mat.albedo_color=Color(color)
        mat.roughness=rough
        mat.metallic=metal
        if glow>0:
            mat.emission_enabled=true
            mat.emission=Color(color)
            mat.emission_energy_multiplier=glow
        styles[key]=mat
    return styles[key]

func solid(parent:Node,form:Mesh,pos:Vector3,mat:Material,hud=false) -> MeshInstance3D:
    var n=MeshInstance3D.new()
    n.mesh=form
    n.material_override=mat
    n.position=pos
    if hud:
        n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if mat is StandardMaterial3D:
            var fg=ShaderMaterial.new()
            fg.shader=preload("res://shaders/foreground.gdshader")
            fg.set_shader_parameter("ink",mat.albedo_color)
            fg.set_shader_parameter("metal",mat.metallic)
            fg.set_shader_parameter("rough",mat.roughness)
            fg.set_shader_parameter("light",mat.emission_energy_multiplier if mat.emission_enabled else 0.)
            n.material_override=fg
    parent.add_child(n)
    return n

func box(parent:Node,dims:Vector3,pos:Vector3,mat:Material,hud=false) -> MeshInstance3D:
    var shape=BoxMesh.new()
    shape.size=dims
    return solid(parent,shape,pos,mat,hud)

func round_mesh(r=1.0,h=2.0) -> SphereMesh:
    var sphere=SphereMesh.new()
    sphere.radial_segments=12
    sphere.rings=7
    sphere.radius=r
    sphere.height=h
    return sphere

func collision(body,form,pos=Vector3.ZERO,rot=Vector3.ZERO) -> CollisionShape3D:
    var col=CollisionShape3D.new()
    col.position=pos
    col.rotation=rot
    col.shape=form
    body.add_child(col)
    return col

func box_col(body,dims,pos=Vector3.ZERO,rot=Vector3.ZERO):
    var shape=BoxShape3D.new()
    shape.size=dims
    return collision(body,shape,pos,rot)

func label3(parent,txt,pos,height,col="ffffff",rot=0.,lit=false) -> Label3D:
    var lab=Label3D.new()
    lab.text=txt
    lab.font=DISPLAY
    lab.font_size=72
    lab.outline_size=0
    lab.pixel_size=height/55.
    lab.modulate=Color(col)
    lab.double_sided=false
    lab.shaded=lit
    lab.position=pos
    lab.rotation.y=rot
    lab.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    lab.visibility_range_end=108.
    parent.add_child(lab)
    return lab

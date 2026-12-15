extends Node3D
# Builder for a city block. All dimensions below are in metres. Only the large
# collision surfaces go into the walkable map. Small accents share MultiMeshes.
const Prop=preload("res://scripts/prop.gd")
const Ride=preload("res://scripts/ride.gd")
const Fixture=preload("res://scripts/fixture.gd")
var fixtures=[]
var fallen={}
var building_fixture
var flag_layers=[]
var building_flags=false

func mount(kind,center,dims,yaw=0.):
    var tr=anchor*Transform3D(Basis(Vector3.UP,yaw),center)
    var body=Fixture.new()
    body.setup(fixtures.size(),kind,tr,dims)
    add_child(body)
    fixtures.append(body)
    building_fixture=body
    if kind!="edge":obstacle(tr.origin,dims,heading+yaw,.065)
    return body

func set_fixture_light(body,on):
    var pos=body.initial*Vector3(0,2.24,1.21)
    env.lamps[body.lamp_index]=pos if on else null
    env.cached_pos=Vector3.ONE*500.
    if body.flags:
        for layer in flag_layers:layer.visible=on

const STONE="d8c6ae"
const BLUE="34587a"
const RAIL="244551"
const MILK="f9eed1"
const YELLOW="fdb231"
const ICE="86c9ce"
const GREEN="329c79"
const RED="ed5040"
const MINT="14b59e"
const DARK="243342"
const WHITE="f8f6e8"
const TREE=["75b742","57a653","85c94a","4ba370","aecf4b","438953"]
const PAINT=["ec5039","ffbd37","f2e7c8","12a997","4389c4","846eab","7cad8a"]
var game
var env
var fx
var zone=0
var seed_rng=RandomNumberGenerator.new()
var limit=126.
var lod=1.
var nav:NavigationRegion3D
var navmesh:NavigationMesh
var geo_source=NavigationMeshSourceGeometryData3D.new()
var blocks={}
var batches={}
var batch_mesh={}
var batch_mat={}
var mats={}
var forms={}
var anchor=Transform3D.IDENTITY
var heading=0.
var props=[]
var panes=[]
var seats=[]
var interactions=[]
var treasures=[]
var beacons=[]
var lanes=[]
var locals=[]
var shelters=[]
var trees=[]
var cars=[]
var spawns=[]
var spawn_yaw=0.
var city_flags=[]
var clock_hands=[]
var pickups=[]
var bounce_pads=[]
var districts=[]
var ramp_tests=[]
var obstacles=[]
var hazard_areas=[]
var menu_cam=Vector3(-2.50,1.46,7.37)
var menu_look=Vector3(-1.92,1.43,-3.)
var menu_fov=55.0
var peeks=[]
var centers=[]
var foliage=[]
var billboard_sets={}
var static_count=0
var ground_level=.046
var is_replica=false
var lamp_mats=[]
var used_light
var water
var reflection
var record=false

func init_map(g,z,client):
    zone=z
    game=g
    env=g.env
    fx=g.fx
    is_replica=client
    limit=126. if zone==0 else 89.
    seed_rng.seed=90192+z*377
    var slab=BoxMesh.new()
    slab.size=Vector3.ONE
    forms["box"]=slab
    for sides in [6,10,16,36]:
        var form=CylinderMesh.new()
        form.top_radius=.5
        form.bottom_radius=.5
        form.height=1.
        form.radial_segments=sides
        form.rings=1
        forms["cyl"+str(sides)]=form
    var con=CylinderMesh.new()
    con.top_radius=0.
    con.bottom_radius=.5
    con.height=1.
    con.radial_segments=9
    con.rings=3
    forms["cone"]=con
    var bush=SphereMesh.new()
    bush.radius=.5
    bush.height=1.
    bush.radial_segments=8
    bush.rings=4
    forms["bush"]=bush
    var stalk=PrismMesh.new()
    stalk.size=Vector3.ONE
    forms["blade"]=stalk
    for mat in ["leaves","grass"]:
        var f=ShaderMaterial.new()
        f.shader=preload("res://shaders/leaves.gdshader")
        f.set_shader_parameter("wind",.028 if mat=="leaves" else .23)
        mats[mat]=f
    water=ShaderMaterial.new()
    water.shader=preload("res://shaders/pool.gdshader")
    water.set_shader_parameter("waves",preload("res://textures/fleck.png"))
    mats["water"]=water
    nav=$NavigationRegion3D
    navmesh=NavigationMesh.new()
    navmesh.cell_size=.25
    navmesh.cell_height=.25
    navmesh.agent_radius=.50
    navmesh.agent_height=2.
    navmesh.agent_max_climb=.25
    navmesh.region_min_size=1.
    navmesh.region_merge_size=5.
    navmesh.edge_max_length=8.
    navmesh.edge_max_error=1.0
    navmesh.vertices_per_polygon=6
    navmesh.detail_sample_distance=1.5
    navmesh.detail_sample_max_error=.25
    navmesh.filter_ledge_spans=false
    var a=limit-.62
    var floor_pts=PackedVector3Array([Vector3(-a,0,-a),Vector3(a,0,-a),Vector3(a,0,a),Vector3(-a,0,-a),Vector3(a,0,a),Vector3(-a,0,a)])
    geo_source.add_faces(floor_pts,Transform3D.IDENTITY)
    solid(Vector3(0,-.477,0),Vector3(limit*2,1.,limit*2),0,false)
    block(Vector3(0,-.076,0),Vector3(limit*2,.15,limit*2),"8fcb6d",false,"lawn")

func make_mat(id):
    if mats.has(id):return mats[id]
    var m=StandardMaterial3D.new()
    m.vertex_color_use_as_albedo=true
    m.roughness=.81
    if id in ["walk","paving","panel","brick","lawn","road"]:
        m.albedo_texture=load("res://textures/%s.png"%id)
        m.uv1_scale=Vector3.ONE/{"walk":5.5,"paving":3.5,"brick":2.5,"panel":6.2,"lawn":4.3,"road":4.9}[id]
        m.uv1_triplanar=true
        m.uv1_world_triplanar=true
        m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        if id in ["walk","paving","brick","panel"]:
            m.normal_enabled=true
            m.normal_texture=load("res://textures/%s_normal.png"%id)
            m.normal_scale=.57
    if id in ["pane","lit","roof"]:
        m.metallic=.46
        m.roughness=.21
    if id=="lit":
        m.emission_enabled=true
        m.emission=Color("f5b560")
        m.emission_operator=BaseMaterial3D.EMISSION_OP_ADD
        m.emission_energy_multiplier=.02
        env.glow_materials.append(m)
    if id=="chrome":
        m.metallic=.59
        m.roughness=.38
    if id=="bulb":
        m.emission_enabled=true
        m.emission=Color("ffe2aa")
        env.glow_materials.append(m)
    if id=="line":m.roughness=.88
    if id.begins_with("poster"):
        m.albedo_texture=load("res://textures/%s.png"%id)
        m.roughness=.67
    mats[id]=m
    return m

func place(p=Vector3.ZERO,angle=0.):
    anchor=Transform3D(Basis(Vector3.UP,angle),p)
    heading=angle

func pt(p):
    return anchor*p

func around(p,r=0.):
    return Transform3D(Basis(Vector3.UP,r),p)

func randf2(lo,hi):return seed_rng.randf_range(lo,hi)
func choose(list):return list[seed_rng.randi_range(0,list.size()-1)]

func marker(title,pos,icon=0):
    beacons.append([title,Vector3(pos.x,.16,pos.z),icon])

func obstacle(p,d,angle,extra=.0):
    var corners=PackedVector3Array()
    var tr=Transform3D(Basis(Vector3.UP,angle),Vector3(p.x,0.,p.z))
    for k in [Vector3(-1,0,-1),Vector3(1,0,-1),Vector3(1,0,1),Vector3(-1,0,1)]:
        corners.push_back(tr*(k*(d*.5+Vector3.ONE*extra)))
    geo_source.add_projected_obstruction(corners,-.36,3.8,true)
    if maxf(d.x,d.z)>2.0:
        obstacles.append([p,d,angle])

func block_collider(pos):
    var key=Vector2i(floori(pos.x/20.),floori(pos.z/20.))
    if not blocks.has(key):
        var n=StaticBody3D.new()
        n.name="Sector_%d_%d"%[key.x,key.y]
        add_child(n)
        blocks[key]=n
    return blocks[key]

func solid(p,d,yaw=0.,obstruct=true,extra=.065):
    var center=pt(p)
    var a=heading+yaw
    var c=Art.box_col(block_collider(center),d,center,Vector3(0,a,0))
    if obstruct and center.y-d.y*.5<1.9 and center.y+d.y*.5>.19:
        obstacle(center,d,a,extra)
    return c

func batch(form,tr,col,mat="plain",detail=0):
    if not forms.has(form):forms[form]=Art.mesh(form)
    var p=tr.origin
    var cell=43. if detail<2 else 29.
    var key=str(form,"/",mat,"/",detail,"/",floori(p.x/cell),"/",floori(p.z/cell))
    if building_flags:key+="/flags"
    var group=batches.get(key)
    if group==null:
        group=[[],[],detail,mat,[]]
        batches[key]=group
        batch_mesh[key]=forms[form]
        batch_mat[key]=make_mat(mat)
    if building_fixture:group[4].append([building_fixture,group[0].size()])
    group[0].append(tr)
    group[1].append(Color(col).srgb_to_linear())
    static_count+=1

func item(form,p,d,col,mat="plain",rot=Vector3.ZERO,detail=0):
    batch(form,anchor*Transform3D(Basis.from_euler(rot).scaled_local(d),p),col,mat,detail)

func block(p,d,col,collision=false,mat="plain",angle=0.,detail=0):
    item("box",p,d,col,mat,Vector3(0,angle,0),detail)
    if collision:solid(p,d,angle)

func tube(p,r,h,col,mat="plain",sides=10,detail=0):
    item("cyl"+str(sides),p,Vector3(2*r,h,2*r),col,mat,Vector3.ZERO,detail)

func rod(a,b,w,col,mat="plain",detail=1):
    var delta=b-a
    if delta.length()<.001:return
    var basis=Basis(Quaternion(Vector3.UP,delta.normalized()))
    batch("cyl6",anchor*Transform3D(basis.scaled_local(Vector3(w,delta.length(),w)),(a+b)*.5),col,mat,detail)

func flat(p,w,d,col,material="walk",y=.012,rot=0.):
    block(Vector3(p.x,y-.04,p.z),Vector3(w,.08,d),col,false,material,rot)

func finish():
    place()
    for key in batches:
        var group=batches[key]
        var mesh=MultiMesh.new()
        mesh.transform_format=MultiMesh.TRANSFORM_3D
        mesh.use_colors=true
        mesh.mesh=batch_mesh[key]
        mesh.instance_count=group[0].size()
        for i in mesh.instance_count:
            mesh.set_instance_transform(i,group[0][i])
            mesh.set_instance_color(i,group[1][i])
        for part in group[4]:
            part[0].bind_part(mesh,part[1],group[0][part[1]],group[3]=="bulb")
        var layer=MultiMeshInstance3D.new()
        if key.ends_with("/flags"):flag_layers.append(layer)
        layer.multimesh=mesh
        layer.material_override=batch_mat[key]
        layer.name="Grid"+str(get_child_count())
        var detail=group[2]
        var tag=group[3]
        if tag in ["line","grass","water","walk","road","paving","lawn","pane","lit"] or detail==3:
            layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if detail>0:
            layer.visibility_range_end=[0.,126.,72.,36.][detail]
            layer.visibility_range_end_margin=3.
            if detail>=2:foliage.append([layer,layer.visibility_range_end])
        add_child(layer)
    if not is_replica:
        NavigationServer3D.bake_from_source_geometry_data(navmesh,geo_source)
        nav.navigation_mesh=navmesh
    print("MAP ",zone," / objects ",static_count," batches ",batches.size()," sectors ",blocks.size()," nav ",navmesh.get_polygon_count()," props ",props.size()," glass ",panes.size()," ducks ",treasures.size())
    batches.clear()
    batch_mat.clear()
    batch_mesh.clear()
    geo_source.clear()
    Prefs.changed.connect(tune)
    tune()

func tune():
    for a in foliage:
        a[0].visibility_range_end=a[1]*[.63,.88,1.,1.22][Prefs.cfg.quality]
    if fx and fx.dust:fx.dust.visible=Prefs.cfg.quality>0

func nav_pos(p:Vector3) -> Vector3:
    var rid=nav.get_navigation_map()
    if not rid.is_valid() or NavigationServer3D.map_get_iteration_id(rid)==0 or is_replica:return p
    if not can_route():return p
    var next=NavigationServer3D.map_get_closest_point(rid,p)
    return Vector3(next.x,.04,next.z)

func can_route():
    var rid=nav.get_navigation_map()
    if is_replica or not rid.is_valid() or NavigationServer3D.map_get_iteration_id(rid)<1:return false
    return NavigationServer3D.map_get_closest_point_owner(rid,Vector3.ZERO).is_valid()

func words(txt,p,height,c=WHITE,angle=0.,lit=false):
    if building_fixture:
        return Art.label3(building_fixture,txt,building_fixture.to_local(pt(p)),height,c,heading+angle-building_fixture.rotation.y,lit)
    return Art.label3(self,txt,pt(p),height,c,heading+angle,lit)

func shop_sign(txt,p,w,h,bg=RED,fg=WHITE,angle=0.):
    var n=Basis(Vector3.UP,angle)*Vector3(0,0,1)
    block(p,Vector3(w,h,.245),bg,false,"plain",angle)
    block(p+Vector3(0,.5*h+.036,0),Vector3(w+.18,.115,.38),MILK,false,"plain",angle)
    var size=minf(.64*h,w/(.99*maxi(1,txt.length())))
    return words(txt,p+n*.141,size,fg,angle)

func posters(p,w,k,yaw=0.):
    block(p,Vector3(w+.16,w*.5+.16,.23),DARK,false,"plain",yaw)
    var n=Basis(Vector3.UP,yaw)*Vector3(0,0,1)
    block(p+n*.136,Vector3(w,w*.5,.04),WHITE,false,"poster%d"%k,yaw)

func asset(k,p,rot=0.,color="",scale3=Vector3.ONE):
    var n=Art.model(k,self,pt(p),color)
    n.rotation.y=heading+rot
    n.scale=scale3
    if k!="duck":n.visibility_range_end=115.
    return n

func prop(k,p,yaw=0.,col=""):
    var b=Prop.new()
    b.create(game,k,props.size(),pt(p),heading+yaw,col if col!="" else choose(PAINT),is_replica)
    props.append(b)
    add_child(b)
    return b

func poi(kind,p,title,dist=2.65,info=null):
    interactions.append([kind,pt(p),title,dist,info])
    return interactions.size()-1

func vending(p,rot=0.,paint=RED):
    asset("soda",p,rot,paint)
    solid(p+Vector3(0,1.025,0),Vector3(1.13,2.05,.82),rot)
    var n=Basis(Vector3.UP,rot)*Vector3.BACK
    words("ГАЗВОДА",p+Vector3(0,1.71,0)+n*.421,.115,DARK,rot)
    words("3 коп.",p+Vector3(.0,1.52,0)+n*.421,.079,RED,rot)
    poi("soda",p+Vector3(0,1.13,0)+n*.49,"Выпить газировки",2.32)

func car(p,yaw=0.,color="",bus=false):
    var paint=color if color!="" else choose(PAINT)
    var obj=Ride.new()
    obj.setup(game,cars.size(),pt(p),heading+yaw,paint,bus)
    cars.append(obj)
    add_child(obj)
    obstacle(pt(p),Vector3(1.89,1.,4.32),heading+yaw,.11)
    obj.mark=poi("car",p+Vector3(0,1.,0),"Угнать авто",3.47,obj.idx)
    var direction=Basis(Vector3.UP,yaw)*Vector3(1.68,0,0)
    shelters.append(pt(p+direction))
    shelters.append(pt(p-direction))

func bench(p,yaw=0.):
    asset("bench",p,yaw)
    solid(p+Vector3(0,.335,0),Vector3(2.07,.62,.56),yaw)
    solid(p+Basis(Vector3.UP,yaw)*Vector3(0,.73,-.325),Vector3(2.06,.5,.122),yaw,false)
    var sit=pt(p+Basis(Vector3.UP,yaw)*Vector3(0,.019,.082))
    var forward=Basis(Vector3.UP,heading+yaw)*Vector3.BACK
    seats.append([sit,heading+yaw+PI,forward,sit+forward*1.04])
    poi("bench",p+Vector3(0,.83,0),"Посидеть",2.64,seats.size()-1)

func secret(p):
    var obj=asset("duck",p,0.,"",Vector3.ONE*.61)
    obj.set_instance_shader_parameter("shimmer",.46)
    var ring=TorusMesh.new()
    ring.outer_radius=.364
    ring.inner_radius=.331
    ring.rings=20
    ring.ring_segments=6
    var rim=Art.solid(obj,ring,Vector3(0,.019,0),Art.surface("ffc22e",.32,.2,.96))
    rim.scale=Vector3.ONE*1.72
    obj.visibility_range_end=80.
    treasures.append([obj,pt(p),false])
    poi("duck",p+Vector3.UP*.32,"Подобрать утку",2.26,treasures.size()-1)

func pane(p,d):
    var body=StaticBody3D.new()
    body.set_meta("pane",panes.size())
    body.collision_layer=64
    body.collision_mask=0
    body.position=pt(p)
    body.rotation.y=heading
    var mat=Art.surface("76cee4",.14,.28).duplicate()
    mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.albedo_color=Color(.42,.82,.94,.33)
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    Art.box(body,d,Vector3.ZERO,mat)
    var shape=Art.box_col(body,d)
    panes.append([body,shape,0.])
    add_child(body)
    obstacle(body.position,d,heading,.12)

func set_broken(i,broken):
    if i<0 or i>=panes.size():return
    var a=panes[i]
    a[0].visible=not broken
    a[1].set_deferred("disabled",broken)
    a[2]=30. if broken else 0.

func set_taken(i,taken):
    if i<0 or i>=treasures.size():return
    treasures[i][0].visible=not taken
    treasures[i][2]=taken

func decorate(dt,t):
    for i in treasures.size():
        var a=treasures[i]
        if a[2]:continue
        var n=a[0]
        n.position.y=a[1].y+.158+.109*sin(2.54*t+i*.88)
        n.rotation.y=t*1.46+i
    for a in clock_hands:
        a[0].rotation.z=-TAU*env.hour/a[1]
    if not is_replica:
        for i in panes.size():
            if panes[i][2]>.0:
                panes[i][2]-=dt
                if panes[i][2]<=0.:
                    if game.pane_clear(panes[i][0].position):game.restore_pane(i)
                    else:panes[i][2]=1.

func reset_state():
    for body in fallen.values():body.restore()
    fallen.clear()
    for auto in cars:auto.reset()
    for b in props:b.reset()
    for i in panes.size():set_broken(i,false)
    for i in treasures.size():set_taken(i,false)

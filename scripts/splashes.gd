extends Node3D
# Local visual effects. Each player can independently switch all of these off.
# One bounded MultiMesh for airborne drops and reusable projected marks.
const LIMIT=320
const MAX_MARKS=56
const STAINS=["91152a","a61023","981427","ab1826","8c1222"]
var patterns=[]
var marks=[]
var drops=[]
var queued=[]
var tracks=[]
var next=0
var active_count=0
var emitted=0
var source=RandomNumberGenerator.new()
var mesh:MultiMesh
var mist:MultiMesh
var puffs=[]
var enabled=true

func _ready():
    source.seed=651188
    enabled=Prefs.cfg.blood
    for i in 5:patterns.append(pattern(i))
    var bead=SphereMesh.new()
    bead.radius=1.
    bead.height=2.
    bead.radial_segments=7
    bead.rings=3
    mesh=MultiMesh.new()
    mesh.transform_format=MultiMesh.TRANSFORM_3D
    mesh.use_colors=true
    mesh.mesh=bead
    mesh.instance_count=LIMIT
    mesh.visible_instance_count=0
    var m=StandardMaterial3D.new()
    m.vertex_color_use_as_albedo=true
    m.roughness=.27
    m.rim_enabled=true
    m.rim=.24
    var root=MultiMeshInstance3D.new()
    root.multimesh=mesh
    root.material_override=m
    root.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.layers=2
    add_child(root)
    var veil=Image.create(64,64,false,Image.FORMAT_RGBA8)
    for i in 64:
        for j in 64:
            var uv=Vector2(i-31.5,j-31.5)/32.
            var softness=pow(1.-smoothstep(.0,.99,uv.length()),1.31)
            var fleck=.84+.16*sin(uv.x*17.+sin(uv.y*8.)*3.)*cos(uv.y*22.)
            veil.set_pixel(i,j,Color(1,1,1,softness*fleck*source.randf_range(.66,1.)))
    veil.generate_mipmaps()
    var fog=StandardMaterial3D.new()
    fog.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    fog.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    fog.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
    fog.billboard_keep_scale=true
    fog.vertex_color_use_as_albedo=true
    fog.albedo_texture=ImageTexture.create_from_image(veil)
    var sprite=QuadMesh.new()
    sprite.size=Vector2.ONE
    mist=MultiMesh.new()
    mist.transform_format=MultiMesh.TRANSFORM_3D
    mist.use_colors=true
    mist.mesh=sprite
    mist.instance_count=56
    mist.visible_instance_count=0
    var cloud=MultiMeshInstance3D.new()
    cloud.multimesh=mist
    cloud.material_override=fog
    cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    cloud.layers=2
    add_child(cloud)

func ellipse(im,mid,r,dir,c):
    var dim=im.get_width()
    var ca=cos(dir)
    var sa=sin(dir)
    var reach=maxf(r.x,r.y)+1.2
    for j in range(maxi(0,floori(mid.y-reach)),mini(dim,ceili(mid.y+reach))):
        for i in range(maxi(0,floori(mid.x-reach)),mini(dim,ceili(mid.x+reach))):
            var x=i-mid.x
            var y=j-mid.y
            var u=(x*ca+y*sa)/r.x
            var v=(y*ca-x*sa)/r.y
            var t=u*u+v*v
            if t>1.16:continue
            var opacity=1.-smoothstep(.76,1.11,t)
            var pixel=im.get_pixel(i,j)
            if pixel.a>opacity and opacity<.9:continue
            var shade=clampf(.96+.093*v+.12*cos(u*3.),.76,1.12)
            im.set_pixel(i,j,Color(c.r*shade,c.g*shade,c.b*shade,maxf(opacity,pixel.a)))

func pattern(idx):
    var im=Image.create(192,192,false,Image.FORMAT_RGBA8)
    var c=Color(STAINS[idx])
    im.fill(Color(c.r,c.g,c.b,0.))
    var mid=Vector2(96,90)
    var sx=source.randf_range(21.,33.)
    ellipse(im,mid,Vector2(sx,31),0.,c)
    for i in 14:
        var a=source.randf_range(0.,TAU)
        var vec=Vector2.from_angle(a)
        var dist=source.randf_range(15.,29.)
        var width=source.randf_range(6.,17.)
        ellipse(im,mid+vec*dist,Vector2(source.randf_range(14.,25.),width),a,c)
    for i in 15:
        var a=source.randf_range(0.,TAU)
        var vec=Vector2.from_angle(a)
        var dist=source.randf_range(38.,64.)
        ellipse(im,mid+vec*(dist-12.),Vector2(17.,source.randf_range(1.7,4.4)),a,c)
        ellipse(im,mid+vec*dist,Vector2(5.,4.7),a,c)
    for i in 48:
        var a=source.randf_range(0.,TAU)
        var rad=source.randf_range(1.17,4.38)
        ellipse(im,mid+Vector2.from_angle(a)*source.randf_range(44.,84.),Vector2(rad*1.35,rad),a,c)
    im.generate_mipmaps()
    return ImageTexture.create_from_image(im)

func set_visible_effects(on):
    enabled=on
    if not on:clear()

func clear():
    for m in marks:
        m[0].visible=false
        m[1]=0.
    tracks.clear()
    drops.clear()
    queued.clear()
    puffs.clear()
    mist.visible_instance_count=0
    mesh.visible_instance_count=0
    active_count=0
    next=0

func paint(at,normal,width,long_axis,heading,delay=0.):
    if not enabled or not at.is_finite() or normal.length_squared()<.8:return
    var along=heading.slide(normal)
    if along.length_squared()<.001:along=Vector3.RIGHT.slide(normal)
    if along.length_squared()<.001:along=Vector3.BACK.slide(normal)
    along=along.normalized().rotated(normal,source.randf_range(-.42,.42))
    var basis=Basis(normal.cross(along).normalized(),normal,along)
    var tr=Transform3D(basis,at)
    var size3=Vector3(width,.242,long_axis)
    var stamp=source.randi()%patterns.size()
    if delay>0.:
        if queued.size()<36:queued.append([delay,tr,size3,stamp])
        return
    stamp_at(tr,size3,stamp)

func stamp_at(tr,size3,stamp):
    var limit=[20,32,48,MAX_MARKS][Prefs.cfg.quality]
    var id=next%limit
    next+=1
    if id>=marks.size():
        id=marks.size()
        var mark=Decal.new()
        mark.cull_mask=1
        mark.normal_fade=.43
        mark.upper_fade=.21
        mark.lower_fade=.21
        mark.distance_fade_enabled=true
        mark.distance_fade_begin=42.
        mark.distance_fade_length=19.
        add_child(mark)
        marks.append([mark,0.])
    var entry=marks[id]
    var node=entry[0]
    node.texture_albedo=patterns[stamp]
    node.albedo_mix=.986
    node.transform=tr
    node.size=size3
    node.visible=true
    entry[1]=source.randf_range(13.5,20.5)
    active_count=mini(active_count+1,marks.size())

func trace(from,to):
    var q=PhysicsRayQueryParameters3D.create(from,to,1)
    var hit=get_world_3d().direct_space_state.intersect_ray(q)
    if not hit or not hit.collider is StaticBody3D:return {}
    return hit

func impact(at,heading,actor,soft=false):
    if not enabled or not is_inside_tree() or not at.is_finite():return
    var camera=get_viewport().get_camera_3d()
    if camera and camera.global_position.distance_squared_to(at)>4096.:return
    emitted+=1
    var dir=heading.normalized()
    if dir.length_squared()<.8:dir=Vector3.BACK
    var intensity=.73 if soft else 1.
    var n=roundi([19.,30.,43.,55.][Prefs.cfg.quality]*intensity)
    var v0=dir.slide(Vector3.UP).normalized()
    var floor_hit=trace(at,at-Vector3.UP*4.3)
    var ground=floor_hit.position.y if floor_hit else at.y-3.5
    for i in range(n):
        var cloud=Vector3(source.randf_range(-1.,1.),source.randf_range(-.39,1.12),source.randf_range(-1.,1.))
        var dv=dir*source.randf_range(-1.75,4.75)+cloud*source.randf_range(.8,3.54)+Vector3.UP*.48
        if drops.size()>=LIMIT:drops.pop_front()
        var color=Color("c61321").lerp(Color("700817"),source.randf()).srgb_to_linear()
        drops.append([at+cloud*.16,dv*intensity,source.randf_range(.011,.036)*intensity,source.randf_range(.32,.68),color,ground])
        if i<9:
            if puffs.size()>=mist.instance_count:puffs.pop_front()
            puffs.append([at+cloud*.11,dv*.51,0.,source.randf_range(.19,.37),source.randf_range(.52,.92)*intensity])
    if floor_hit:
        var spot=trace(at+v0*.43,at+v0*.43-Vector3.UP*3.86)
        if spot:paint(spot.position,spot.normal,.81*intensity,1.25*intensity,v0,.24)
    var wall=trace(at-dir*.091,at+dir*4.21)
    if wall and wall.normal.y<.69:
        paint(wall.position,wall.normal,1.03*intensity,1.4*intensity,Vector3.DOWN,.044)
    if actor and tracks.size()<14:tracks.append([actor,.0,.20,0,intensity,v0])

func _physics_process(dt):
    if not enabled or (drops.is_empty() and queued.is_empty() and active_count==0 and tracks.is_empty() and puffs.is_empty()):return
    for i in range(tracks.size()-1,-1,-1):
        var row=tracks[i]
        row[1]+=dt
        if not is_instance_valid(row[0]) or not row[0].rig.flail or row[1]>2.5:
            tracks.remove_at(i)
            continue
        if row[1]<row[2]:continue
        row[2]=row[1]+.19
        var hip=row[0].rig.hip_world()
        if not hip.is_finite():continue
        var hit=trace(hip+Vector3.UP*.16,hip-Vector3.UP*(2.92 if row[3]==0 else .58))
        if not hit:continue
        var k=row[4]*(.43 if row[3]==0 else 1.18)
        paint(hit.position,hit.normal,k,k*1.26,row[5])
        row[3]+=1
        if row[3]>=2:tracks.remove_at(i)
    for i in range(queued.size()-1,-1,-1):
        var q=queued[i]
        q[0]-=dt
        if q[0]<=0.:
            stamp_at(q[1],q[2],q[3])
            queued.remove_at(i)
    active_count=0
    for row in marks:
        if row[1]<=0.:continue
        row[1]-=dt
        if row[1]<=0.:
            row[0].visible=false
            continue
        active_count+=1
        if row[1]<3.2:row[0].albedo_mix=.986*smoothstep(0.,3.2,row[1])
    var vapour=0
    for i in range(puffs.size()-1,-1,-1):
        var cloud=puffs[i]
        cloud[2]+=dt
        var t=cloud[2]/cloud[3]
        if t>=1.:
            puffs.remove_at(i)
            continue
        cloud[0]+=cloud[1]*dt
        cloud[1]*=exp(-dt*2.6)
        var radius=cloud[4]*(.53+sqrt(t))
        var tint=Color("a00e1b").srgb_to_linear()
        tint.a=(1.-smoothstep(0.,1.,t))*.82
        mist.set_instance_transform(vapour,Transform3D(Basis.from_scale(Vector3.ONE*radius),cloud[0]))
        mist.set_instance_color(vapour,tint)
        vapour+=1
    mist.visible_instance_count=vapour
    var count=0
    for i in range(drops.size()-1,-1,-1):
        var d=drops[i]
        d[3]-=dt
        d[1].y-=dt*12.7
        d[0]+=d[1]*dt
        if d[3]<=0. or d[0].y<d[5]:
            drops.remove_at(i)
            continue
        var r=d[2]*smoothstep(0.,.16,d[3])
        var stretch=clampf(d[1].length()*.68,1.17,4.1)
        var basis=Basis(Quaternion(Vector3.UP,d[1].normalized())).scaled_local(Vector3(r,r*stretch,r))
        mesh.set_instance_transform(count,Transform3D(basis,d[0]))
        mesh.set_instance_color(count,d[4])
        count+=1
    mesh.visible_instance_count=count

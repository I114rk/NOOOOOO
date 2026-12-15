extends "res://scripts/streets.gd"

func plaza():
    place()
    var extent=39.4 if zone==0 else 26.4
    flat(Vector3.ZERO,extent,extent,"ebdbc2","paving",.028)
    var border=extent*.5-.72
    for side in [-1,1]:
        flat(Vector3(side*border,0,0),1.26,extent,STONE,"walk",.034)
        flat(Vector3(0,0,side*border),extent,1.26,STONE,"walk",.034)
    for i in [3.05,4.61]:
        var ring=TorusMesh.new()
        ring.outer_radius=i+.092
        ring.inner_radius=i-.092
        ring.rings=60
        ring.ring_segments=6
        var line=Art.solid(self,ring,Vector3(-1.11,.037,-.88),Art.surface("ce8149"))
        line.scale.y=.079
    # The playable title tableau. Keep all five shapes visible from the dolly.
    car(Vector3(-4.33,.034,-.204),1.24,"ef5743")
    asset("duck",Vector3(-1.29,.21,-.37),.19,"",Vector3.ONE*3.43)
    asset("plinth",Vector3(-1.29,.021,-.37),-.12)
    words("АДМИРАЛ КРЯК",Vector3(-1.29,.201,-.37)+Basis(Vector3.UP,-.12)*Vector3(0,0,1.617),.093,"fff2b7",-.12)
    solid(Vector3(-1.29,1.02,-.37),Vector3(2.07,1.87,2.38))
    solid(Vector3(-1.29,2.21,.13),Vector3(1.48,1.55,1.57),0.,false)
    poi("duck_boss",Vector3(-1.29,1.58,1.07),"Дать пять утке",3.3)
    bench(Vector3(.794,.038,.34),-.053)
    prop("chair",Vector3(2.26,.051,.834),-.23,RED)
    vending(Vector3(3.55,.032,-.01),-.17,RED)
    for i in [-1,1]:
        var p=Vector3(i*8.46,.0,-3.87)
        park_tree(p,1.12)
        park_tree(Vector3(i*9.796,.0,5.25),.87)
        bench(Vector3(i*8.21,.033,3.),-i*PI*.5)
        flowers(Vector3(i*10.91,0,.834),1.52,5.67,28)
        var post=lamp(Vector3(i*7.37,0,-6.91),-.3*i)
        post.flags=true
        prop("bin",Vector3(i*6.57,.034,1.94))
    flagline(Vector3(-7.37,4.54,-6.91),Vector3(7.37,4.54,-6.91),25)
    if zone==0:
        for i in [-1,1]:
            for j in [-1,1]:
                var spot=Vector3(i*15.46,0,j*15.28)
                flowers(spot,5.62,5.57,47)
                tree(spot,.92)
                bench(spot+Vector3(0,.039,-j*3.35),PI if j>0 else 0.)
                lamp(spot+Vector3(-i*3.28,0,-j*2.85))
            for z in [-10.,0.,10.]:
                park_tree(Vector3(17.*i,0,z),.98)
        flat(Vector3(0,0,10.36),11.,1.66,"f6edde","walk",.039)
        bandstand(Vector3(-10.24,0,-13.68))
        fountain(Vector3(7.56,0,-12.37),3.49)
        mount("billboard",Vector3(-13.94,1.68,-7.2),Vector3(4.33,3.26,.24),.51)
        posters(Vector3(-13.94,2.11,-7.2),4.21,0,.51)
        var support=Vector3(-13.94,0,-7.2)
        for i in [-1,1]:
            tube(support+Basis(Vector3.UP,.51)*Vector3(i*1.65,.58,0),.089,1.16,DARK)
        building_fixture=null
        for i in range(3):prop("parcel",Vector3(4.+(i%2)*.82,.044+(i/2)*.76,6.),.1*i)
        prop("ball",Vector3(-3.89,.081,6.7))
        prop("drum",Vector3(5.5,.053,6.73),0.,MINT)
        prop("chair",Vector3(-7.02,.051,9.46),-.46,YELLOW)
    marker("Площадь Утки",Vector3.ZERO,0)
    poi("pose",Vector3(-3.7,1.,2.86),"Сфотографировать утку",1.82)

func fountain(p,r):
    place(p)
    tube(Vector3(0,.178,0),r+.54,.343,STONE,"plain",36)
    tube(Vector3(0,.368,0),r,.55,ICE,"plain",36)
    tube(Vector3(0,.684,0),r-.19,.096,"ffffff","water",36)
    for i in range(24):
        var a=i*TAU/24.
        block(Vector3(sin(a)*r,.613,cos(a)*r),Vector3(r*.275,.304,.483),MILK,false,"plain",a)
    var col=CylinderShape3D.new()
    col.radius=r+.14
    col.height=.712
    Art.collision(block_collider(p),col,p+Vector3(0,.36,0))
    obstacle(p,Vector3(2*r,.8,2*r),0,.29)
    tube(Vector3(0,1.17,0),.584,1.02,STONE,"plain",16)
    tube(Vector3(0,1.71,0),1.38,.28,ICE,"plain",36)
    solid(Vector3(0,1.,0),Vector3(1.67,1.69,1.67))
    for j in 4:fx.plume(pt(Vector3(cos(j*PI*.5)*1.1,1.76,sin(j*PI*.5)*1.1)),"water")
    asset("duck",Vector3(0,1.87,0),.61,"",Vector3.ONE*1.37)
    poi("spring",Vector3(0,1.9,0),"Фонтан эмоций",2.84)
    place()

func bandstand(p):
    place(p)
    tube(Vector3(0,.296,0),3.42,.51,STONE,"plain",10)
    tube(Vector3(0,.581,0),3.58,.11,MILK,"plain",10)
    var shape=CylinderShape3D.new()
    shape.radius=3.45
    shape.height=.636
    Art.collision(block_collider(p),shape,p+Vector3(0,.318,0))
    obstacle(p,Vector3(6.87,1.,6.87),0.)
    for i in 8:
        var a=TAU*i/8.
        var pos=Vector3(sin(a)*3.11,2.12,cos(a)*3.11)
        tube(pos,.097,3.6,GREEN)
        solid(pos,Vector3(.2,3.6,.2))
    item("cone",Vector3(0,5.06,0),Vector3(8.44,2.37,8.44),GREEN)
    tube(Vector3(0,3.94,0),4.25,.25,MILK)
    for side in [-1,1]:
        var s=Vector3(side*1.8,1.4,-1.23)
        block(s,Vector3(1.,1.52,1.),DARK,true)
        for y in [-.27,.36]:item("cyl16",s+Vector3(0,y,.517),Vector3(.61,.14,.61),RAIL,"chrome",Vector3(PI/2.,0,0))
    block(Vector3(0,1.111,-.97),Vector3(2.18,.92,1.26),MINT,true)
    shop_sign("РАДИО КРЯ",Vector3(0,1.12,-.276),2.12,.62,DARK)
    poi("radio",Vector3(0,1.41,-.09),"Включить дискотеку",3.4)
    place()

func playground(p):
    place(p)
    flat(Vector3.ZERO,23.,15.4,"f0bf74","paving",.028)
    for i in [-1,1]:
        for j in [-1,1]:
            var a=Vector3(i*1.43,1.76,j*1.43)
            tube(a,.129,3.52,BLUE)
            solid(a,Vector3(.29,3.51,.29))
        block(Vector3(i*1.44,2.27,0),Vector3(.22,.91,2.88),YELLOW,true)
    block(Vector3(0,1.68,0),Vector3(3.16,.22,3.16),RED,true)
    item("cone",Vector3(0,4.06,0),Vector3(5.62,1.78,5.62),RED)
    steps(Vector3(0,.03,4.75),3.21,1.51,1.76)
    item("box",Vector3(0,.902,-3.39),Vector3(1.73,.136,4.182),MINT,"chrome",Vector3(-.411,0,0))
    Art.box_col(block_collider(pt(Vector3.ZERO)),Vector3(1.73,.132,4.182),pt(Vector3(0,.904,-3.39)),Vector3(-.411,heading,0))
    obstacle(pt(Vector3(0,0,-2.14)),Vector3(3.,.5,6.4),heading,.22)
    secret(Vector3(0,1.845,.14))
    for i in [-1,1]:
        var x=-6.93+i*2.59
        for j in [-1,1]:
            rod(Vector3(x,.03,1.6*j),Vector3(x,3.68,0),.13,RED)
        solid(Vector3(x,1.76,0),Vector3(.27,3.48,2.1))
        var k=-6.93+i*1.27
        for j in [-1,1]:
            rod(Vector3(k+.486*j,.57,0),Vector3(k+.486*j,3.61,0),.038,RAIL)
        block(Vector3(k,.56,0),Vector3(1.06,.139,.55),ICE,true)
    rod(Vector3(-9.71,3.61,0),Vector3(-4.13,3.61,0),.184,BLUE)
    var pad=Vector3(6.58,0,.21)
    tube(pad+Vector3(0,.19,0),2.26,.41,RED,"plain",16)
    tube(pad+Vector3(0,.391,0),2.12,.133,DARK,"plain",16)
    tube(pad+Vector3(0,.462,0),.62,.043,YELLOW,"plain",16)
    bounce_pads.append(pt(pad))
    obstacle(pt(pad),Vector3(4.2,1.,4.2),heading,0.)
    for j in 2:
        bench(Vector3(j*12-6,.036,6.29),PI)
    prop("ball",Vector3(4.35,.052,4.71))
    place()

func football(p):
    place(p)
    var w=32.
    var d=37.
    for i in range(10):
        flat(Vector3(0,0,i*d/10.-.45*d),w,d/10.,"62b676" if i%2 else "70c07e","lawn",.027)
    flat(Vector3.ZERO,w,.129,WHITE,"line",.047)
    for i in [-1,1]:
        flat(Vector3(i*w*.5,0,0),.132,d,WHITE,"line",.045)
        flat(Vector3(0,0,i*d*.5),w,.134,WHITE,"line",.045)
        flat(Vector3(0,0,i*(d*.5-5.56)),14.56,.123,WHITE,"line",.045)
        for s in [-1,1]:
            flat(Vector3(s*7.26,0,i*(d*.5-2.78)),.134,5.55,WHITE,"line",.045)
            var a=Vector3(s*3.6,0,i*d*.5)
            rod(a,a+Vector3.UP*2.72,.167,WHITE)
            solid(a+Vector3.UP*1.36,Vector3(.167,2.72,.167))
            rod(a+Vector3.UP*2.72,a+Vector3(0,.1,i*1.69),.096,MILK)
        var z=i*d*.5
        rod(Vector3(-3.69,2.69,z),Vector3(3.69,2.69,z),.167,WHITE)
        solid(Vector3(0,2.69,z),Vector3(7.33,.19,.19))
        for k in range(16):
            var x=-3.52+.47*k
            rod(Vector3(x,2.65,z),Vector3(x,.11,z+i*1.68),.024,WHITE,"plain",2)
        for k in range(6):
            rod(Vector3(-3.5,2.61-k*.46,z+i*k*.29),Vector3(3.5,2.61-k*.46,z+i*k*.29),.023,WHITE,"plain",2)
        barrier(Vector3(i*17.24,0,-19.),Vector3(i*17.24,0,19.),2.45,true)
        prop("ball",Vector3(i*1.11,.052,-i*7.71))
    for i in 32:
        var a=i*TAU/32.
        block(Vector3(sin(a)*4.48,.054,cos(a)*4.48),Vector3(.91,.03,.143),WHITE,false,"line",a)
    prop("ball",Vector3(.0,.049,0.))
    bench(Vector3(18.37,.04,-3.),PI/2.)
    bench(Vector3(18.37,.04,3.),PI/2.)
    prop("bin",Vector3(18.41,.03,5.22))
    marker("Стадион",p,3)
    centers.append(p)
    for i in [-1,1]:
        lamp(Vector3(i*18.7,0,i*17.2),-i*PI/2.)
    place()

func construction(p):
    place(p)
    flat(Vector3.ZERO,37.,38.,"dfbe85","panel",.026)
    for i in [0,1,2]:
        for x in [-11.,-2.,7.]:
            for z in [-11.,-3.,5.]:
                var a=Vector3(x,1.85+3.68*i,z)
                block(a,Vector3(.79,3.7,.79),STONE,true,"panel")
                for k in [-1,1]:
                    tube(a+Vector3(k*.21,2.1,0),.038,1.42,"885338","chrome",6,2)
        block(Vector3(-2.,3.59+3.68*i,-3.),Vector3(19.25,.204,17.74),"c0b9a2",true,"panel")
        block(Vector3(-2.,3.39+3.68*i,-3.),Vector3(19.25,.311,17.74),"b9a999")
        block(Vector3(3.,2.4+3.68*i,-10.93),Vector3(7.31,2.42,.25),"df8b60",true,"brick")
    exterior_steps(15.15,17.6,11.05)
    for i in 3:
        var x=-7.42+i*1.56
        prop("drum",Vector3(x,11.07,1.61),.3,PAINT[i])
    secret(Vector3(-8.1,11.07,-8.6))
    for i in 7:prop("parcel",Vector3(-8.91+(i%3)*.743,.035+(i/3)*.745,10.1))
    for i in 3:prop("drum",Vector3(1.33+i*.82,.04,12.57),0.,RED)
    barrier(Vector3(-18.,0,-18.),Vector3(-18.,0,18.),2.15,false,"5f9394")
    barrier(Vector3(-18.,0,18.),Vector3(-3.,0,18.),2.15,false,"5f9394",2)
    barrier(Vector3(-18.,0,-18.),Vector3(18.,0,-18.),2.15,false,"5f9394")
    barrier(Vector3(18.,0,-18.),Vector3(18.,0,8.),2.15,false,"5f9394")
    mount("billboard",Vector3(1.,.89,17.99),Vector3(5.41,1.68,.24))
    shop_sign("СТРОЙКА ВЕКА",Vector3(1.,1.28,17.99),5.41,.87,"e89d19",DARK)
    for s in [-1,1]:tube(Vector3(1+s*2.26,.679,18.),.06,1.4,RAIL)
    building_fixture=null
    place()
    crane(p+Vector3(14.25,0,-10.55),-.58)

func crane(p,angle):
    place(p,angle)
    block(Vector3(0,.61,0),Vector3(4.11,1.22,4.11),STONE,true)
    solid(Vector3(0,10.,0),Vector3(2.43,20.,2.43))
    for x in [-1,1]:
        for z in [-1,1]:
            block(Vector3(x,10.9,z),Vector3(.241,21.8,.241),YELLOW)
            for i in 8:
                rod(Vector3(x,i*2.52+1,z),Vector3(-x,(i+1)*2.52+1,z),.138,YELLOW)
                rod(Vector3(x,i*2.52+1,z),Vector3(x,(i+1)*2.52+1,-z),.138,YELLOW)
    block(Vector3(0,21.44,0),Vector3(4.,1.16,4.),YELLOW)
    block(Vector3(.51,23.,0),Vector3(2.33,2.52,2.81),BLUE)
    block(Vector3(.51,24.3,0),Vector3(2.62,.34,3.),YELLOW)
    for y in [22.38,23.91]:
        block(Vector3(-7.43,y,0),Vector3(29.76,.231,1.32),YELLOW)
    block(Vector3(5.58,21.75,0),Vector3(3.6,2.66,2.73),STONE)
    for j in range(19):
        for s in [-1,1]:
            var x=-22.25+j*1.58
            rod(Vector3(x,22.4,.51*s),Vector3(x+1.58,23.96,.51*s),.125,YELLOW)
    rod(Vector3(-18.31,22.38,0),Vector3(-18.31,15.46,0),.067,DARK)
    block(Vector3(-18.31,14.95,0),Vector3(1.32,1.21,.772),RED)
    place()

func factory(p,yaw=0.):
    place(p,yaw)
    flat(Vector3.ZERO,37.,28.3,"aba6a0","panel",.023)
    block(Vector3(-2.,4.81,-2.71),Vector3(28.1,9.62,14.2),"de9160",true,"brick")
    for i in 9:
        var x=-14.+i*3.
        block(Vector3(x,6.84,4.48),Vector3(2.46,3.22,.169),BLUE,false,"pane")
        for h in range(3):
            block(Vector3(x,5.47+h*1.32,4.59),Vector3(2.52,.083,.086),STONE,false,"plain",0,1)
        block(Vector3(x,6.93,4.61),Vector3(.111,2.81,.099),STONE,false,"plain",0,1)
        block(Vector3(x,.38,4.59),Vector3(2.98,.76,.411),DARK)
        if i%3==0:
            block(Vector3(x,1.94,4.72),Vector3(2.92,3.88,.261),RAIL)
            for j in range(7):
                block(Vector3(x,.312+j*.51,4.882),Vector3(2.772,.36,.19),BLUE,false,"plain",0,1)
    block(Vector3(-2.,9.67,-2.71),Vector3(28.62,.48,14.72),STONE)
    shop_sign("ЗАВОД ХЛОПУШЕК",Vector3(-2.,10.89,3.82),19.71,2.14,RED)
    for i in range(2):
        var pos=Vector3(5.-7.*i,0,-6.4)
        for j in range(7):
            tube(pos+Vector3(0,10.+j*3.14,0),1.461-j*.081,3.17,RED if j%2==0 else MILK,"plain",16)
        fx.plume(pt(pos+Vector3(0,30.77,0)),"steam")
    for i in range(4):
        var at=Vector3(-4.+i*1.077,.041,8.46)
        prop("drum",at,.0,choose(PAINT))
    for i in 3:
        tube(Vector3(15.,3.33,-7.64+i*6.56),2.32,6.66,"739fa6","chrome",16)
        for j in 3:tube(Vector3(15.,1.62+2.17*j,-7.64+i*6.56),2.43,.22,STONE,"plain",16,1)
        solid(Vector3(15.,3.3,-7.64+i*6.56),Vector3(4.4,6.61,4.4))
    secret(Vector3(13.45,.05,-11.57))
    place()

func station(p,yaw):
    place(p,yaw)
    asset("stop",Vector3.ZERO)
    solid(Vector3(0,1.38,-.82),Vector3(4.34,2.77,.168))
    solid(Vector3(0,.26,-.39),Vector3(3.07,.502,.49))
    for k in [-1,1]:solid(Vector3(2.13*k,1.37,0),Vector3(.136,2.73,1.66))
    solid(Vector3(0,2.71,0),Vector3(4.72,.164,2.14))
    words("ОСТ.   ПЛОЩАДЬ  УТКИ",Vector3(0,2.64,1.18),.198,WHITE)
    prop("bin",Vector3(2.97,.048,.01))
    prop("parcel",Vector3(-2.87,.048,-.13))
    place()

func park(p):
    place(p)
    flat(Vector3.ZERO,39.,5.59,"ded0a7","paving",.021)
    flat(Vector3.ZERO,5.59,39.,"ded0a7","paving",.024)
    for i in [-1,1]:
        for j in [-1,1]:
            for x in [5,10,15]:
                for z in [6,12,17]:
                    if x==10 and z==12:continue
                    tree(Vector3((x+randf2(-1.,1.))*i,0,(z+randf2(-1.,1.))*j),randf2(.79,1.27),seed_rng.randi_range(0,2))
            flowers(Vector3(i*10,0,j*11),3.72,3.65,33)
            bench(Vector3(i*7.27,.027,j*2.81),PI if j>0 else 0.)
            lamp(Vector3(i*3.25,.0,j*10.42),-i*1.57)
            prop("bin",Vector3(i*9.21,.06,j*2.92))
    for i in [-1,1]:
        var a=Vector3(i*3.63,2.52,-17.91)
        block(a,Vector3(.61,5.,.66),MILK,true)
        block(a+Vector3(0,-2.,0),Vector3(1.04,1.024,1.01),STONE,true)
    shop_sign("ПАРК   МИРА",Vector3(0,4.52,-17.96),8.84,1.4,GREEN,MILK,PI)
    secret(Vector3(-13.83,.07,10.31))
    place()
    fountain(p,2.41)
    marker("Парк Мира",p,2)

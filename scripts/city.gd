extends "res://scripts/landmarks.gd"

func build(g,id,client=false):
    init_map(g,id,client)
    common()
    downtown()
    boundary()
    finish()

func road_centers():
    var slot=[28.,84.] if zone==0 else [22.,65.]
    return [-slot[1],-slot[0],slot[0],slot[1]]

func common():
    var roads=road_centers()
    for x in roads:
        avenue(0,x,-limit,limit)
        avenue(1,x,-limit,limit)
    for x in roads:
        for z in roads:crossing(x,z)
    plaza()
    spawns=[Vector3(-1.16,.114,11.76),Vector3(1.33,.114,11.67),Vector3(-3.75,.114,10.11),Vector3(3.75,.114,10.97),Vector3(-2.51,.114,14.02),Vector3(.2,.114,14.1),Vector3(2.81,.114,14.2),Vector3(4.27,.114,14.2)]
    locals=[Vector3(-1.41,.03,6.43),Vector3(2.06,.04,4.16),Vector3(4.01,.04,3.8),Vector3(-6.14,.04,3.17),Vector3(6.51,.04,-3.45),Vector3(-3.5,.04,-4.88),Vector3(.35,.04,-6.7),Vector3(-4.,.04,-8.7)]
    for p in [Vector3(0,0,9),Vector3(-6.,0,-5),Vector3(7,0,-1),Vector3(4,0,-8),Vector3(-6,0,10)]:lanes.append(p)

func downtown():
    market(Vector3(-2.,0,-50.),0.,true)
    marker("Супермаркет",Vector3(0,0,-50),1)
    parking(Vector3(0,0,-68.),10)
    flat_house(Vector3(-55.,0,-57.),10,5,0.,"e79161",12,true)
    flat_house(Vector3(-55.,0,-102.),11,7,0.,"51a69e",14)
    flat_house(Vector3(-103.,0,-54.),10,8,PI/2.,"da704e",16)
    flat_house(Vector3(0.,0,-106.),11,9,0.,"d9af49",5)
    flat_house(Vector3(55.,0,-104.),10,6,0.,"789fba",3)
    flat_house(Vector3(-57.,0,10.89),9,7,PI,"8ab877",8)
    market(Vector3(-54.,0,-10.),0.,false)
    marker("Продукты",Vector3(-54,0,-10),1)
    flat_house(Vector3(55.,0,-10.88),10,5,0.,"58a59f",2,true)
    playground(Vector3(55.,0,9.3))
    marker("Двор",Vector3(55,0,9),2)
    flat_house(Vector3(106.,0,0.),10,8,-PI/2.,"eb7b5f",1)
    flat_house(Vector3(-106.,0,0.),10,6,PI/2.,"dfa349",10)
    flat_house(Vector3(1.,0,107.),11,8,PI,"d77356",24)
    flat_house(Vector3(-54.,0,105.),10,5,PI,"6789a3",22)
    flat_house(Vector3(56.,0,108.),10,7,PI,"6b9b80",26)
    parking(Vector3(-55.,0,-43.1),9)
    parking(Vector3(-57.,0,-70.3),7)
    parking(Vector3(106.,0,-52.),9,PI/2.)
    parking(Vector3(-107.,0,54.),9,PI/2.)
    marker("Парковка",Vector3(-55,0,-43),1)
    park(Vector3(0,0,55.8))
    garages(Vector3(56.,0,41.),8)
    garages(Vector3(56.,0,69.),8,PI,5)
    marker("Гаражи",Vector3(56,0,55),3)
    garages(Vector3(107.,0,55.),8,-PI/2.,3)
    factory(Vector3(105.,0,-107.),0.)
    factory(Vector3(105.,0,106.),PI)
    marker("Промзона",Vector3(105.,0,-107.),4)
    construction(Vector3(56.,0,-56.))
    marker("Стройка",Vector3(56.,0,-56.),4)
    football(Vector3(-56.,0,55.8))
    station(Vector3(-3.84,0,-20.71),PI)
    station(Vector3(-20.87,0,6.51),-PI/2.)
    station(Vector3(20.64,0,5.1),PI/2.)
    marker("Остановка",Vector3(-3,0,-21),1)
    for i in [-1,1]:
        car(Vector3(i*30.7,.054,-2.*i),PI if i<0 else 0.,"",i==1)
        car(Vector3(8.*i,.054,-30.7),PI/2.,YELLOW if i==1 else BLUE)
        car(Vector3(-26.1,.054,12.*i),PI,choose(PAINT))
        for k in [-109.,-64.,-44.,-12.,10.,46.,69.,99.]:
            for l in [28.,84.]:
                lamp(Vector3((l-6.1)*i,0,k),i*1.57)
                lamp(Vector3(k,0,(l+6.32)*i),PI if i>0 else 0.)
        for k in [-16.,-11.,-7.,11.,16.]:
            tree(Vector3(20.11*i,0,k),randf2(.79,1.14),1)
        for k in [-17.,-13.,12.,16.]:
            tree(Vector3(k,0,20.33*i),randf2(.91,1.32),seed_rng.randi_range(0,1))
        for z in [-17.,-12.,-7.,-2.,3.,8.,13.,17.]:
            tree(Vector3(93.7*i,0,z),randf2(.88,1.23),1)
        for z in [-72.,-57.,-41.,-16.,-3.,12.,41.,54.,71.]:
            tree(Vector3(121.61*i,0,z),1.2,2)
    for z in [-68.,-54.,-38.,-13.,4.,14.,42.,53.,67.]:
        for x in [-35.26,35.42]:
            if absf(z)<18. or absf(z)>37.:
                tree(Vector3(x,0,z),.89,1)
    for i in range(24):
        tree(Vector3(-113.+(i%6)*3.1,0,-118.+(i/6)*6.81),randf2(.73,1.27),i%3)
        tree(Vector3(-114.+(i%6)*3.,0,97.+(i/6)*6.61),randf2(.91,1.22),2)
    secret(Vector3(-103.,.03,105.))
    for p in [Vector3(10,0,9),Vector3(-6,0,-17),Vector3(4,0,-23),Vector3(3,0,-40),Vector3(1,0,-47),Vector3(-31,0,1),Vector3(-53,0,-2),Vector3(-49,0,-37),Vector3(-58,0,-55),Vector3(21,0,7),Vector3(30,0,-9),Vector3(39,0,-15),Vector3(48,0,4),Vector3(53,0,2),Vector3(-13,0,33),Vector3(1,0,42),Vector3(-9,0,56),Vector3(16,0,48),Vector3(-54,0,52),Vector3(-61,0,61),Vector3(55,0,57),Vector3(49,0,49),Vector3(55,0,-44),Vector3(94,0,-96),Vector3(-100,0,1),Vector3(-5,0,-69)]:
        locals.append(p)
        lanes.append(p)
    for i in range(210):
        var x=randf2(-120.,120.)
        var z=randf2(-120.,120.)
        if minf(absf(absf(x)-28),absf(absf(x)-84))<9. or minf(absf(absf(z)-28),absf(absf(z)-84))<9.:continue
        if absf(x)<88. and absf(z)<88.:continue
        for k in 6:tuft(Vector3(x+randf2(-.8,.8),0,z+randf2(-1.,1.)),1.)

func in_bounds(pos,margin=0.):
    return maxf(absf(pos.x),absf(pos.z))<=limit-.25-margin

func perimeter_fence(start,end):
    var sections=ceili((end-start)/3.6)
    var width=(end-start)/sections
    for i in sections:
        var x=start+width*(i+.5)
        block(Vector3(x,.24,0),Vector3(width,.48,.5),STONE,false,"panel")
        var p=Vector3(x,0,.61)
        mount("edge",p+Vector3.UP*.97,Vector3(width-.05,1.84,.22))
        block(p+Vector3.UP*.95,Vector3(width,1.62,.17),"427b78" if i%2 else "508780")
        block(p+Vector3.UP*1.76,Vector3(width,.1,.25),RAIL)
        block(p+Vector3(-width*.5,.955,0),Vector3(.19,1.91,.37),MILK)
        for j in 5:
            block(p+Vector3((j-2)*width/5.,.95,.1),Vector3(.055,1.54,.06),"66a097",false,"plain",0.,1)
        building_fixture=null

func road_closure(x):
    # Local +Z points into town. Extend the road visually behind the barricade.
    flat(Vector3(x,0,-5.),11.44,10.,"767887","road",.011)
    for i in 12:
        var center=x+(i-5.5)*1.4
        var color=RED if i%2 else WHITE
        block(Vector3(center,.23,0),Vector3(1.39,.45,.5),color)
        block(Vector3(center,.69,0),Vector3(1.35,.49,.32),color)
        block(Vector3(center,.73,.17),Vector3(.79,.12,.04),MILK if i%2 else YELLOW)
        if i%3==0:
            tube(Vector3(center,.99,0),.115,.12,DARK)
            tube(Vector3(center,1.13,0),.085,.18,YELLOW,"bulb")
    for side in [-1,1]:
        tube(Vector3(x+side*1.93,1.48,0),.069,1.25,RAIL)
    block(Vector3(x,2.,0),Vector3(5.14,1.04,.16),MILK)
    block(Vector3(x,2.,.09),Vector3(4.99,.9,.045),RED)
    words("РЕМОНТ ДОРОГИ",Vector3(x,2.,.13),.35,WHITE)

func boundary():
    place()
    # Continuous ground under the skyline when viewed from the new rooftops.
    flat(Vector3.ZERO,limit*6.,limit*6.,"83b565","lawn",-.12)
    for side in 4:
        var angle=side*PI*.5
        place(Vector3.FORWARD.rotated(Vector3.UP,angle)*limit,angle)
        # Overlap the corners and cover jumps from the tallest roof.
        solid(Vector3(0,32.,-.75),Vector3(limit*2.+4.,72.,2.),0.,false)
        flat(Vector3(0,0,-10.),limit*2.+28.,8.,"767887","road",-.01+side*.002)
        flat(Vector3(0,0,-15.),limit*2.+32.,2.,"e2ddd0","walk",.018+side*.002)
        var start=-limit
        for x in road_centers():
            perimeter_fence(start,x-8.4)
            road_closure(x)
            start=x+8.4
        perimeter_fence(start,limit)
    place()
    for i in [-1,1]:
        for j in range(13):
            var x=limit*(j/6.-1.)
            var h=randf2(11.,33.)
            var c=choose(["9cb1bf","b9c9c4","aaafbf","d1bdb7"])
            block(Vector3(x,h*.5-1.,i*(limit+24.)),Vector3(16.,h,16.),c,false,"panel")
            block(Vector3(i*(limit+24.),h*.5-1.,x),Vector3(16.,h,16.),c,false,"panel")
            for y in range(4):
                block(Vector3(x,3.+h*.17*y,i*(limit+15.99)),Vector3(14.,1.5,.2),BLUE)
                block(Vector3(i*(limit+15.99),3.+h*.17*y,x),Vector3(.2,1.5,14.),BLUE)
        for k in range(23):
            var x=limit*(k/11.-1.)
            if road_centers().any(func(road):return absf(x-road)<9.):continue
            tree(Vector3(x,0,i*(limit+4.)),randf2(1.17,1.56),k%3)
            tree(Vector3(i*(limit+4.),0,x),randf2(1.17,1.56),k%3)
    place()

extends "res://scripts/blocks.gd"

func avenue(axis,coord,start,end):
    var long=end-start
    place(Vector3(coord,0,(start+end)*.5) if axis==0 else Vector3((start+end)*.5,0,coord),axis*PI*.5)
    var y=.012+axis*.005
    flat(Vector3.ZERO,11.44,long,"767887","road",y)
    for i in [-1,1]:
        flat(Vector3(i*7.02,0,0),2.56,long,"e2ddd0","walk",y+.0035)
        for k in range(ceili(long/3.)):
            var z=-long*.5+k*3.+1.5
            var point=pt(Vector3(0,0,z))
            var cross=absf(point.z if axis==0 else point.x)
            var slots=[28.,84.] if zone==0 else [22.,65.]
            if minf(absf(cross-slots[0]),absf(cross-slots[1]))<7.87:
                continue
            block(Vector3(i*5.73,.039,z),Vector3(.21,.144,2.964),MILK if k%4 else "cac5b4",false,"plain",0,1)
            if k%2==1 and i==1:
                block(Vector3(0,y+.004,z),Vector3(.143,.009,3.55),"fff4d7",false,"line",0.,1)
            if k%4!=3:
                block(Vector3(i*5.26,y+.004,z),Vector3(.092,.01,2.986),"eee8d8",false,"line",0.,1)
    place()

func crossing(x,z):
    place(Vector3(x,0,z))
    flat(Vector3.ZERO,16.76,11.48,"767887","road",.025)
    flat(Vector3.ZERO,11.48,16.76,"767887","road",.026)
    for side in [-1,1]:
        for i in range(-5,6):
            var c=WHITE if i%2==0 else "ffcf4c"
            block(Vector3(i*.935,.034,side*7.53),Vector3(.59,.01,2.32),c,false,"line",0.,1)
            block(Vector3(side*7.53,.034,i*.935),Vector3(2.32,.01,.59),c,false,"line",0.,1)
        var p=Vector3(side*6.37,0,side*6.21)
        var ang=0. if side==1 else PI
        var sign_body=mount("sign",p+Vector3.UP*1.55,Vector3(.22,3.,.22),ang)
        Art.box_col(sign_body,Vector3(.94,.94,.13),Vector3.UP*1.1)
        tube(p+Vector3(0,1.52,0),.059,3.05,"728494","chrome")
        block(p+Vector3(0,2.65,0),Vector3(.94,.94,.068),YELLOW,false,"line",ang,1)
        block(p+Vector3(0,2.65,.042*side),Vector3(.78,.78,.04),"2461ac",false,"line",ang,1)
        words("▲",p+Vector3(0,2.62,.074*side),.51,WHITE,ang)
        words("↟",p+Vector3(0,2.58,.086*side),.28,DARK,ang)
        tube(p+Vector3(0,.27,0),.154,.54,RAIL,"plain",10,1)
        building_fixture=null
    place()

func lamp(p,ang=0.):
    var pole=mount("lamp",p+Vector3.UP*2.28,Vector3(.26,4.46,.26),ang)
    Art.box_col(pole,Vector3(.34,.24,1.46),Vector3(0,2.64,.85))
    Art.model("streetlight",pole,Vector3.DOWN*2.28).visibility_range_end=115.
    pole.lamp_index=env.lamps.size()
    env.lamps.append(pt(p+Basis(Vector3.UP,ang)*Vector3(0,4.52,1.21)))
    item("box",p+Basis(Vector3.UP,ang)*Vector3(0,4.811,1.24),Vector3(.261,.051,.63),MILK,"bulb",Vector3(0,ang,0),1)
    building_fixture=null
    return pole

func flagline(start,end,count=16):
    building_flags=true
    var prev=start
    var delta=end-start
    var yaw=atan2(-delta.z,delta.x)
    for i in range(count):
        var t=(i+1.)/count
        var next=start.lerp(end,t)-Vector3(0,sin(t*PI)*.88,0)
        rod(prev,next,.024,DARK,"plain",1)
        var mid=(prev+next)*.5
        item("blade",mid-Vector3.UP*.285,Vector3(minf(.51,delta.length()/count*.72),.58,.016),[RED,YELLOW,ICE,WHITE,MINT][i%5],"plain",Vector3(.22,yaw,PI),1)
        prev=next
    building_flags=false

func barrier(start,end,height=1.5,chain=false,c="42735f",poster=-1):
    var delta=end-start
    var length=delta.length()
    var yaw=atan2(-delta.z,delta.x)
    var n=ceili(length/2.5)
    var width=length/n
    var axis=delta.normalized()
    for i in n:
        var p=start.lerp(end,(i+.5)/n)
        mount("rail" if chain else "panel",p+Vector3.UP*(height*.5+.03),Vector3(width-.04,height-.04,.16),yaw)
        for j in [height-.09,.21]:
            block(p+Vector3.UP*j,Vector3(width,.073,.065),c,false,"plain",yaw,1)
        tube(p-axis*(width*.5-.07)+Vector3.UP*height*.51,.085,height*1.04,c,"plain",6,1)
        if i==n-1:tube(p+axis*(width*.5-.07)+Vector3.UP*height*.51,.085,height*1.04,c,"plain",6,1)
        if chain:
            var count=ceili(width/.41)
            for j in count:
                var a=p+axis*width*((j+.5)/count-.5)
                block(a+Vector3.UP*height*.5,Vector3(.038,height*.94,.041),c,false,"plain",yaw,2)
        else:
            block(p+Vector3.UP*height*.5,Vector3(width-.068,height-.14,.13),c,false,"panel",yaw)
            block(p+Vector3.UP*(height-.07),Vector3(width,.18,.23),STONE,false,"plain",yaw,1)
            if poster>=0 and i==n/2:posters(p+Vector3(0,height*.55,.18),width-.3,poster,yaw)
        building_fixture=null

func tree(p,size=1.,type=0):
    var trunk_h=3.73*size
    var trunk=Vector3(0,trunk_h,0)
    var upper=Vector3(randf2(-.45,.45),trunk_h,randf2(-.37,.37))
    var bark="e8d9bf" if type==1 else "805441"
    rod(p,p+upper,.42*size,bark,"plain",0)
    solid(p+Vector3(0,trunk_h*.47,0),Vector3(.42*size,trunk_h,.42*size))
    trees.append(pt(p))
    if type==2:
        for i in 4:
            item("cone",p+Vector3(0,(2.43+i*1.32)*size,0),Vector3(4.81-i*.68,4.55-i*.39,4.81-i*.68)*size,["316859","387b5b","418960","56a86b"][i],"leaves",Vector3(0,i*1.5,0))
        return
    if type==1:
        for i in range(6):
            var f=(i+.45)/7.
            var spot=p+upper*f
            item("cyl6",spot,Vector3(.43*size,randf2(.048,.146),.431*size),DARK,"plain",Vector3(.03,0.,.1),2)
    var tint=choose(TREE)
    var h=1.34 if type==1 else 1.
    for i in range(5):
        var arc=i*2.39
        var off=Vector3(cos(arc),0,sin(arc))*size*(1.145 if i<4 else .18)
        var tip=p+upper+off+Vector3(0,size*(.37+(i%3)*.51 if i<4 else h*1.94),0)
        if i<3:rod(p+upper*.62,tip,.183*size,bark,"plain",1)
        var tint2=Color(tint).lightened(.068*i) if i<3 else Color(choose(TREE))
        item("bush",tip,Vector3(randf2(2.53,3.55),randf2(2.86,3.8)*h,randf2(2.58,3.42))*size,tint2,"leaves",Vector3(.13,arc,.11))
    for j in 3:
        var d=Vector3(randf2(-1.,1.),0,randf2(-1.,1.))
        tuft(p+d*.76,1.)

func tuft(p,scale1):
    for i in 3:
        var height=randf2(.13,.41)*scale1
        item("blade",p+Vector3(randf2(-.09,.09),height*.52,randf2(-.09,.09)),Vector3(.083,height,.046),choose(TREE),"grass",Vector3(randf2(-.66,.66),i*1.71,randf2(-.64,.64)),3)

func flowers(p,w,depth,n=20):
    flat(p,w,depth,"688451","lawn",.055)
    for j in range(n):
        var pos=p+Vector3(randf2(-.47,.47)*w,0,randf2(-.47,.47)*depth)
        var scale1=randf2(.46,.93)
        item("bush",pos+Vector3(0,.14,0),Vector3(.78,.66,.66)*scale1,choose(TREE),"leaves",Vector3.ZERO,2)
        item("bush",pos+Vector3(0,.43*scale1+.079,0),Vector3(.197,.13,.177),choose([YELLOW,RED,WHITE,"ed75a1"]),"plain",Vector3.ZERO,2)

func park_tree(p,size=1.):
    tube(p+Vector3(0,.059,0),1.46,.167,STONE,"plain",16,1)
    tube(p+Vector3(0,.14,0),1.31,.056,"6d9845","lawn",16,1)
    tree(p,size,seed_rng.randi_range(0,1))
    for i in range(4):
        item("bush",p+Vector3(cos(1.57*i)*.74,.23,sin(1.57*i)*.74),Vector3(.92,.56,.98),choose(TREE),"leaves",Vector3.ZERO,2)

func parking(p,rows=6,direction=0.):
    place(p,direction)
    flat(Vector3.ZERO,rows*3.13+3.1,10.8,"85828a","road",.018)
    for i in range(rows+1):
        var x=(i-rows*.5)*3.11
        block(Vector3(x,.031,0),Vector3(.12,.019,5.91),WHITE,false,"line",0,1)
        if i<rows and i%4!=2:car(Vector3(x+1.6,.03,randf2(-.4,.4)),randf2(-.06,.06)+(PI if i%2 else 0.),"",i%4==3)
    var signp=Vector3(rows*1.56+.51,0.,3.04)
    var sign_body=mount("sign",signp+Vector3.UP*1.57,Vector3(.18,3.04,.18))
    Art.box_col(sign_body,Vector3(1.,1.14,.28),Vector3.UP*1.08)
    tube(signp+Vector3(0,1.56,0),.064,3.09,RAIL)
    shop_sign("P",signp+Vector3(0,2.65,0),1.,1.14,"2164a5")
    building_fixture=null
    place()

func steps(base,span,width,height,dir=0.,handrail=true):
    var old=anchor
    var old_angle=heading
    place(pt(base),heading+dir)
    # A continuous ramp carries actors and the visible treads retain a crisp silhouette.
    var n=ceili(height/.196)
    for i in range(n):
        var z=-(i+.5)*span/n
        var y=(i+.5)*height/n
        block(Vector3(0,y-.095,z),Vector3(width,.18,span/n+.01),STONE,false)
        block(Vector3(0,y-.04,z+span/n*.46),Vector3(width+.03,.09,.04),WHITE,false,"plain",0.,1)
    var middle=Vector3(0,height*.5-.089,-span*.5)
    var d=Vector3(width,.19,sqrt(span*span+height*height))
    var incline=atan2(height,span)
    item("box",middle,d,RAIL,"plain",Vector3(incline,0,0))
    var wp=pt(middle)
    Art.box_col(block_collider(wp),d,wp,Vector3(incline,heading,0))
    if base.y<1.9:obstacle(wp,Vector3(width,1,span),heading,.11)
    if not building_stairs or ramp_sample:
        ramp_tests.append([pt(Vector3(0,.1,.86)),pt(Vector3(0,height+.1,-span-.35)),heading])
    if handrail:
        for i in [-1,1]:
            var a=Vector3(i*width*.497,.95,0)
            var b=a+Vector3(0,height,-span)
            rod(a,b,.071,MINT)
            rod(a-Vector3.UP*.51,b-Vector3.UP*.51,.054,RAIL)
            var count=ceili(span/1.26)
            for k in range(count+1):
                var point=a.lerp(b,k/float(count))
                rod(point-Vector3.UP*1.,point,.065,RAIL)
            var edge=pt(middle+Vector3(i*width*.51,.54,0))
            Art.box_col(block_collider(edge),Vector3(.062,1.15,d.z),edge,Vector3(incline,heading,0))
    anchor=old
    heading=old_angle

func exterior_steps(w,depth,h):
    var x=w*.5+1.38
    var y=0.
    var count=ceili(h/4.2)
    var inc=h/count
    var span=inc*1.71
    for i in range(count):
        var lane=x+(i%2)*2.65
        var reverse=i%2==1
        var z=-span*.5 if reverse else span*.5
        steps(Vector3(lane,y,z),span,2.34,inc,PI if reverse else 0.,false)
        var begin=Vector3(lane+(-1.16 if not reverse else 1.16),y+1.,z)
        var end=Vector3(begin.x,y+inc+1.,-z)
        rod(begin,end,.088,RAIL)
        for k in 6:
            var tip=begin.lerp(end,k/5.)
            rod(tip-Vector3.UP,tip,.061,RAIL)
        var b=-z+(-1.15 if not reverse else 1.15)
        var land=Vector3(x+1.31,y+inc-.108,b)
        block(land,Vector3(5.1,.204,2.32),STONE,true)
        var ln=b+(-1.06 if not reverse else 1.06)
        rod(Vector3(x-1.11,y+inc+1,ln),Vector3(x+3.74,y+inc+1,ln),.093,RAIL)
        for side in [-1.12,3.77]:
            rod(Vector3(x+side,.19,ln),Vector3(x+side,y+inc+1.,ln),.148,RAIL)
        y+=inc
    var last=-1 if count%2 else 1
    block(Vector3(x-1.22,h-.108,last*(span*.5+1.11)),Vector3(.83,.204,2.31),STONE,true)
    words("↑ НА КРЫШУ",Vector3(x,1.05,span*.5+.76),.22,WHITE)
    block(Vector3(x,1.06,span*.5+.702),Vector3(2.32,.54,.08),MINT)
    # The first tread is approached through the middle of the landing.
    return Vector3(x,h,last*(span*.5+1.11))

func roof_items(w,d,h):
    for i in range(3):
        var p=Vector3(-w*.27+i*3.8,h+.47,-d*.19)
        block(p,Vector3(2.73,.94,1.47),"9badaf",true,"panel")
        for j in 4:
            block(p+Vector3(0,-.24+.16*j,.752),Vector3(2.28,.071,.061),DARK,false,"plain",0.,1)
    tube(Vector3(-w*.3,h+2.6,2.),.069,5.2,RAIL)
    for i in [3.6,4.5,5.]:
        rod(Vector3(-w*.3-1.,h+i,2.),Vector3(-w*.3+1.,h+i,2.),.059,RAIL)
    block(Vector3(w*.47,h+.48,-d*.36),Vector3(1.46,.96,1.41),STONE,true,"panel")
var building_stairs=false
var ramp_sample=false

func stairwell(x,h,levels,tint):
    # Alternate flights on two lanes with a full-width landing at each turn.
    block(Vector3(x,h*.5,-6.49),Vector3(5.,h,.42),MILK,true,"panel")
    block(Vector3(x,(h+2.6)*.5,6.49),Vector3(5.,h-2.6,.42),MILK,true,"panel")
    for side in [-1,1]:
        block(Vector3(x+side*1.77,1.3,6.49),Vector3(1.46,2.6,.42),tint,true)
    block(Vector3(x,.015,0),Vector3(5.,.04,12.6),STONE,true)
    building_stairs=true
    for i in levels:
        var s=1 if i%2==0 else -1
        var rise=3.1 if i<levels-1 else h-i*3.1
        var y=i*3.1
        var lane=x-1.19*s
        steps(Vector3(lane,y,s*3.2),6.4,2.26,rise,0. if s==1 else PI,false)
        var start=Vector3(x-.085*s,y+.97,3.2*s)
        var end=start+Vector3(0,rise,-6.4*s)
        rod(start,end,.083,RAIL)
        for j in 6:
            var post=start.lerp(end,j*.2)
            rod(post,post-Vector3.UP,.055,RAIL)
        block(Vector3(x,y+rise-.09,-s*4.94),Vector3(5.,.18,3.48),STONE,true)
        if i==levels-1:
            block(Vector3(x,h-.09,s*4.94),Vector3(5.,.18,3.48),STONE,true)
            block(Vector3(x+1.25*s,h-.09,0),Vector3(2.5,.18,6.4),STONE,true)
        else:
            var door=Vector3(x,y+rise+1.12,-s*6.24)
            block(door,Vector3(1.45,2.24,.08),tint)
            block(door+Vector3(.47,0,.08*s),Vector3(.18,.09,.11),RAIL)
            words(str(i+2),door+Vector3(0,.42,s*.067),.31,WHITE,0. if s==1 else PI)
            block(door+Vector3(0,1.45,s*.15),Vector3(.68,.13,.24),WHITE,false,"bulb")
    building_stairs=false

func flat_house(p,n,levels,angle,tint,idx,roof=false,arch=true):
    place(p,angle)
    var w=n*3.4
    var d=13.4
    var h=levels*3.1+.44
    var wall=choose(["eadabf","e3daca","e9d8c6","d5c7bd","ecd9bd"])
    var gap=4.18
    var portal=3.12
    var center=(n-3)*1.7
    var inside=center-2.5
    var outside=w*.5-center-2.5
    for side in [-1,1]:
        ramp_sample=idx==12 and side==-1
        stairwell(side*center,h,levels,tint)
        block(Vector3(side*(w-outside)*.5,h*.5,0),Vector3(outside,h,d),wall,true,"panel")
        block(Vector3(side*(w-outside)*.5,.53,0),Vector3(outside,1.02,d+.18),tint,false,"brick")
    if arch:
        for i in [-1,1]:
            var x=i*(inside+gap*.5)*.5
            block(Vector3(x,portal*.5,0),Vector3(inside-gap*.5,portal,d),wall,true,"panel")
            block(Vector3(x,.53,0),Vector3(inside-gap*.5,1.02,d+.18),tint,false,"brick")
        flat(Vector3.ZERO,gap,d+4.22,"e9d5bd","walk",.034)
        block(Vector3(0,portal-.103,0),Vector3(1.1,.19,1.6),WHITE,false,"bulb")
        env.lamps.append(pt(Vector3(0,2.77,0)))
    else:
        block(Vector3(0,portal*.5,0),Vector3(inside*2,portal,d),wall,true,"panel")
    block(Vector3(0,(h+portal)*.5,0),Vector3(inside*2,h-portal,d),wall,true,"panel")
    for s in [-1,1]:
        block(Vector3(0,h-.196,s*6.7),Vector3(w+.43,.39,.35),DARK)
        block(Vector3(0,h-.061,s*6.7),Vector3(w+.57,.126,.51),STONE)
    for side in [-1,1]:
        var z=side*(d*.5+.057)
        var front=side==1
        block(Vector3(0,h-.52,z),Vector3(w,.53,.2),tint)
        for floor_index in levels:
            var y=1.84+floor_index*3.1
            if floor_index>0:
                block(Vector3(0,y-1.6,z),Vector3(w,.088,.115),"a59d97",false,"plain",0,1)
            for col in n:
                var x=(col-(n-1)*.5)*3.4
                if floor_index==0 and arch and absf(x)<3.:continue
                var balcony=col%4==1 or col%4==2
                if front and floor_index==0 and col in [1,n-2]:
                    entry(Vector3(x,.026,z),idx,tint)
                    continue
                var pp=Vector3(x,y,z)
                var light=seed_rng.randi_range(0,9)<3
                var glass=choose(["3c5971","7294a7","557792","446681","78a0b0","42637d"])
                if balcony: block(pp,Vector3(3.396,3.09,.065),tint)
                block(pp+Vector3(0,0,side*.051),Vector3(2.06,1.84,.113),MILK)
                block(pp+Vector3(0,0,side*.129),Vector3(1.865,1.655,.061),glass,false,"lit" if light else "pane")
                block(pp+Vector3(-.237,0,side*.175),Vector3(.087,1.663,.076),WHITE,false,"plain",0.,1)
                block(pp+Vector3(0,.465,side*.181),Vector3(1.9,.072,.077),MILK,false,"plain",0.,2)
                block(pp+Vector3(0,-.897,side*.18),Vector3(2.27,.1,.361),STONE,false,"plain",0.,1)
                if balcony and floor_index>0:
                    var tone=choose([MILK,STONE,tint,wall])
                    block(pp+Vector3(0,-1.288,side*.681),Vector3(3.05,.17,1.29),WHITE,false,"plain")
                    block(pp+Vector3(0,-.84,side*1.262),Vector3(3.,.885,.117),tone)
                    block(pp+Vector3(0,-.35,side*1.26),Vector3(3.085,.106,.133),RAIL,false,"plain",0.,1)
                    for a in [-1,1]:
                        block(pp+Vector3(a*1.458,-.8,side*.627),Vector3(.1,.99,1.26),tone,false,"plain",0.,1)
                    if front and (col+floor_index)%4==2:
                        for k in 3:
                            block(pp+Vector3((k-1)*.633,.3,side*.54),Vector3(.54,.91-k*.09,.065),[WHITE,RED,"49a3bc"][k],false,"plain",0.,2)
                elif front and floor_index>0 and seed_rng.randf()<.33:
                    var ac=pp+Vector3(1.191,-.72,.38)
                    block(ac,Vector3(.81,.57,.53),"e6e1d2",false,"plain",0.,1)
                    item("cyl10",ac+Vector3(-.072,0,.289),Vector3(.41,.053,.41),"8a938c","plain",Vector3(PI/2.,0,0),2)
                    for k in range(4):
                        block(ac+Vector3(.244,k*.105-.161,.284),Vector3(.159,.033,.06),DARK,false,"plain",0.,2)
        for j in range(1,n):
            var px=(j-n*.5)*3.4
            if arch and absf(px)<2.5:continue
            block(Vector3(px,h*.48,z),Vector3(.059,h*.962,.116),"aaa69e",false,"plain",0.,1)
        if front:
            shop_sign("ЛИПОВАЯ   "+str(idx),Vector3(-w*.5+2.18,3.24,z+.2),3.49,.72,BLUE)
            var drain=Vector3(w*.5-.39,h*.5,z+.19)
            tube(drain,.108,h-.42,"7f928e","chrome",10,1)
    for side in [-1,1]:
        var edge=Vector3(side*(w*.5+.09),h*.51,0)
        block(edge,Vector3(.189,h*.877,3.33),tint)
        block(edge+Vector3(0,0,2.16),Vector3(.197,h*.877,.529),MILK)
        words(str(idx),edge+Vector3(side*.132,h*.14,0),1.72,WHITE,side*PI/2.)
    if roof:
        exterior_steps(w,d,h)
        roof_items(w,d,h)
        secret(Vector3(-w*.24,h+.06,d*.262))
    else:
        for k in 3:
            block(Vector3(-w*.31+7.86*k,h+.6,0),Vector3(3.34,1.22,2.371),STONE,false,"panel")
            block(Vector3(-w*.31+7.86*k,h+1.24,0),Vector3(3.47,.19,2.48),RAIL)
    if arch:lanes.append(pt(Vector3.ZERO))
    place()

func entry(p,number,tint):
    block(p+Vector3(0,2.41,.197),Vector3(2.32,.34,.311),RAIL)
    for side in [-1,1]:
        block(p+Vector3(side*1.075,1.14,.197),Vector3(.17,2.28,.31),RAIL)
    block(p+Vector3(-1.04,1.12,-.91),Vector3(.09,2.24,1.83),tint)
    block(p+Vector3(.92,1.22,.41),Vector3(.21,.41,.13),DARK,false,"chrome",0.,1)
    block(p+Vector3(.92,1.31,.49),Vector3(.13,.07,.03),MINT,false,"bulb")
    block(p+Vector3(0,2.64,.971),Vector3(3.29,.19,2.26),STONE,true)
    for s in [-1,1]:
        rod(p+Vector3(s*1.433,.1,1.787),p+Vector3(s*1.433,2.56,1.787),.103,RAIL)
    block(p+Vector3(0,.003,1.29),Vector3(3.025,.025,2.26),STONE)
    words("ПОДЪЕЗД "+str((number%4)+1),p+Vector3(0,2.416,.434),.147,WHITE)
    poi("entry",p+Vector3(.92,1.22,.51),"Позвонить в домофон",2.5)

func aisle(p,count,col):
    var long=count*.55
    block(p+Vector3(0,.84,0),Vector3(.85,1.68,long),col,true)
    for level in 4:
        var y=level*.449+.2
        block(p+Vector3(0,y,0),Vector3(1.26,.097,long+.15),MILK,false,"plain",0,1)
        for k in range(count):
            var z=(k-(count-1)*.5)*.546
            for side in [-1,1]:
                var h=randf2(.21,.36)
                var a=p+Vector3(.49*side,y+.046+h*.5,z)
                var c=choose([RED,ICE,WHITE,GREEN,"ffa047","c981b1","eac436"])
                block(a,Vector3(.239,h,.457),c,false,"plain",0,2)
                block(a+Vector3(.123*side,.026,0),Vector3(.026,.092,.331),WHITE,false,"plain",0,3)
    block(p+Vector3(0,1.88,0),Vector3(1.19,.25,long+.1),col,false,"plain",0,2)

func market(p,angle,big=true):
    place(p,angle)
    var w=26. if big else 15.
    var d=17. if big else 10.4
    var h=5.24 if big else 4.46
    var col=RED if big else GREEN
    var sub=YELLOW if big else "8ed64f"
    var title="ПЯТЬ КОПЕЕК" if big else "ПРОДУКТЫ"
    flat(Vector3.ZERO,w,d,"f1e8d7","walk",.047)
    block(Vector3(0,h*.5,-d*.5),Vector3(w,h,.45),MILK,true,"brick")
    for s in [-1,1]:
        block(Vector3(s*w*.5,h*.5,0),Vector3(.46,h,d),MILK,true,"brick")
        var count=4 if big else 2
        var span=(w*.5-2.)/count
        for i in count:
            var x=s*(2.+span*(i+.5))
            block(Vector3(x,.376,d*.5),Vector3(span,.721,.425),STONE,true,"brick")
            block(Vector3(x-i*0.,3.176,d*.5),Vector3(span,.191,.233),col,true)
            block(Vector3(x-s*span*.5,1.631,d*.5),Vector3(.183,3.23,.29),RAIL,true)
            pane(Vector3(x,1.912,d*.5),Vector3(span-.147,2.319,.072))
            block(Vector3(x,2.36,d*.5+.055),Vector3(span,.06,.077),MILK,false,"plain",0,1)
        block(Vector3(s*1.91,1.691,d*.5),Vector3(.272,3.38,.483),col,true)
    block(Vector3(0,(h+3.1)*.5,d*.5),Vector3(w+.36,h-3.1,.428),col,true)
    block(Vector3(0,h-.16,0),Vector3(w+.87,.322,d+.61),"bcbbb5",true,"panel")
    block(Vector3(0,h-.39,0),Vector3(w+1.1,.38,d+.81),col,false)
    block(Vector3(0,h-.672,0),Vector3(w+.81,.212,d+.79),sub)
    shop_sign(title,Vector3(0,h-.22,d*.5+.534),w*.797,1.91 if big else 1.41,col,WHITE)
    shop_sign("ВХОД  •  24 Ч",Vector3(0,3.31,d*.5+.81),4.,.521,RAIL)
    block(Vector3(0,3.029,d*.5+.91),Vector3(5.55,.14,1.96),"ffcd50",true)
    for i in range(-1,2):
        var x=i*w*.275
        block(Vector3(x,3.22,-d*.32),Vector3(4.23,.64,.19),col)
        words(["ОВОЩИ","КРУПЫ","КВАС"][i+1],Vector3(x,3.216,-d*.32+.126),.388,WHITE)
        block(Vector3(x,h-.41,-.49),Vector3(.66,.16,d*.66),WHITE,false,"bulb")
        env.lamps.append(pt(Vector3(x,3.37,0)))
    var cols=[-8.67,-4.32,0.,4.32,8.67] if big else [-4.47,.03,4.47]
    for x in cols:
        aisle(Vector3(x,0,-1.52 if big else -1.34),14 if big else 7,choose(["42846c","698797","ce6241"]))
    for s in [-1,1]:
        var till=Vector3(s*3.66,0,d*.5-1.761)
        block(till+Vector3(0,.55,0),Vector3(3.12,1.094,1.12),col,true)
        block(till+Vector3(0,1.12,0),Vector3(3.19,.126,1.18),RAIL)
        block(till+Vector3(s*.77,1.45,.09),Vector3(.69,.49,.42),STONE,true)
        block(till+Vector3(s*.77,1.47,.319),Vector3(.54,.32,.052),DARK)
        words("0,00 ₽",till+Vector3(s*.77,1.47,.349),.119,"adf281")
        prop("chair",till+Vector3(s*1.2,.06,-1.16),randf2(-.37,.37),col)
    prop("parcel",Vector3(w*.5-1.,.06,2.77),.15)
    prop("parcel",Vector3(-w*.5+1.29,.06,-d*.5+1.18),-.16)
    if big:secret(Vector3(w*.5-1.23,.087,-d*.5+1.25))
    for j in range(2):
        posters(Vector3((1 if j else -1)*(w*.5+.29),2.71,0.),5.21,1+j,PI/2.*(1 if j else -1))
    vending(Vector3(-w*.31,.049,d*.5+.91),0.,RED)
    lanes.append(pt(Vector3(0,0,d*.5-1.76)))
    lanes.append(pt(Vector3(1.89,0,-d*.5+.9)))
    exterior_steps(w+.09,d,h)
    roof_items(w,d,h)
    if not big:secret(Vector3(w*.285,h+.01,d*.217))
    place()

func garages(p,n,yaw=0.,open_id=1):
    place(p,yaw)
    for i in range(n):
        var x=(i-(n-1)*.5)*4.52
        var c=choose(["438779","575d67","9f4840","5b7791","718c7a","c48556"])
        var z=3.35
        var opened=i==open_id
        for side in [-1,1]:
            block(Vector3(x+side*2.174,1.53,0),Vector3(.182,3.06,6.76),STONE,true,"brick")
        block(Vector3(x,1.46,-3.22),Vector3(4.4,2.92,.261),c,true)
        block(Vector3(x,3.1,0),Vector3(4.536,.206,7.23),DARK,true)
        block(Vector3(x,3.24,0),Vector3(4.49,.113,7.18),"7e8a88")
        if not opened:
            block(Vector3(x,1.5,z),Vector3(4.19,3.,.183),c,true)
            for k in [-1,1]:
                var xx=x+k*1.06
                block(Vector3(xx,1.5,z+.138),Vector3(1.994,2.84,.12),Color(c).lightened(.068))
                for j in [.56,2.56]:
                    block(Vector3(xx,j,z+.201),Vector3(1.881,.102,.069),c,false,"plain",0,2)
                block(Vector3(x+k*.159,1.4,z+.264),Vector3(.119,.27,.12),RAIL,false,"plain",0,2)
            words("%02d"%(i+14),Vector3(x+1.42,2.13,z+.232),.372,MILK)
        else:
            flat(Vector3(x,0,0),4.37,6.77,STONE,"panel",.037)
            prop("drum",Vector3(x+1.31,.04,.47),0.,RED)
            prop("parcel",Vector3(x-1.31,.04,-1.131))
            prop("parcel",Vector3(x-1.22,.78,-1.108),.18)
            prop("chair",Vector3(x-1.32,.04,.24),.32,"d28831")
            secret(Vector3(x+1.26,.132,-2.36))
            block(Vector3(x,2.937,.34),Vector3(1.12,.15,.4),MILK,false,"bulb")
    place()

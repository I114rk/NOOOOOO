extends Control
const INK=Color("102339")
const NAVY=Color("132c47")
const MID=Color("1e3d59")
const SKY=Color("bbd0dc")
const GOLD=Color("ffcc3b")
const PAPER=Color("fff5df")
const MINT=Color("46e7c7")
const SALMON=Color("ff6450")
const ICE=Color("eff9fc")
const HEAD=preload("res://ui/RussoOne.ttf")
const BADGE=preload("res://ui/icon.png")
var game
var net
var bounds=[]
var slides={}
var hover=""
var dragging=""
var page="load"
var prev="title"
var returning="title"
var age=0.
var now=0.
var banner=""
var note_until=0.
var edit={}
var mobile=false
var rebinding=""
var palette={}
var lang_ru=true
var tips=0
var cursor=Vector2.ZERO
var key_focus=""
var nav_index=-1
var tooltip=""
var editing_port=false
var held_from=false
var info_bar=0.
var fade=0.
var seen_menu=false
var route=""
var credits=false

func tr2(ru,en):return Prefs.loc(ru,en)
func style(color,r=14):
    var id=str(color.to_rgba32(),"_",r)
    if palette.has(id):return palette[id]
    var box=StyleBoxFlat.new()
    box.bg_color=color
    box.set_corner_radius_all(r)
    if palette.size()<224:palette[id]=box
    return box

func rect(x,y,w,h,c,r=14):
    if w<.2 or h<.2:return
    draw_style_box(style(c,r),Rect2(x,y,w,h))

func line(a,b,c,width=2.):draw_line(a,b,c,width,true)

func text(s,x,y,sz=24,c=PAPER,f=null,w=-1,align=HORIZONTAL_ALIGNMENT_LEFT,edge=0):
    if f==null:f=Art.font_bold
    var word=str(s)
    var actual=int(sz)
    if w>0:
        var length=f.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x
        if length>w:actual=maxi(10,int(actual*w/length*.985))
    if edge>0:draw_string_outline(f,Vector2(x,y),word,align,w,actual,edge,INK)
    draw_string(f,Vector2(x,y),word,align,w,actual,c)

func center(s,x,y,w,sz=24,c=PAPER,f=null,edge=0):
    text(s,x,y,sz,c,f,w,HORIZONTAL_ALIGNMENT_CENTER,edge)

func right(s,x,y,w,sz=24,c=PAPER,f=null,edge=0):
    text(s,x,y,sz,c,f,w,HORIZONTAL_ALIGNMENT_RIGHT,edge)

func arrow(x,y,c,flip=1,scale1=1.):
    var mid=Vector2(x,y)
    line(mid-Vector2(12*flip,0)*scale1,mid+Vector2(12*flip,0)*scale1,c,4*scale1)
    for i in [-1,1]:
        line(mid+Vector2(1,i*11)*Vector2(flip,1)*scale1,mid+Vector2(flip*12.3,0)*scale1,c,4*scale1)

func duck(x,y,r):
    draw_set_transform(Vector2(x,y),.0,Vector2.ONE*r/24.)
    draw_circle(Vector2(7,-7),12,GOLD)
    rect(-15,-1,30,17,GOLD,8)
    draw_colored_polygon(PackedVector2Array([Vector2(-13,10),Vector2(-23,-4),Vector2(-4,1)]),GOLD)
    rect(13,-6,10,5,SALMON,2)
    draw_circle(Vector2(10,-10),2.6,INK)
    line(Vector2(-9,6),Vector2(2,7),Color("efa12e"),3.)
    draw_set_transform(Vector2.ZERO)

func map_pin(p,color,sz=12.):
    draw_circle(p,sz,color,true,-1,true)
    draw_colored_polygon(PackedVector2Array([p+Vector2(-.83,.56)*sz,p+Vector2(.83,.56)*sz,p+Vector2(0,1.67)*sz]),color)
    draw_circle(p,sz*.37,INK)

func hot(id,x,y,w,h):
    bounds.append([Rect2(x,y,w,h),id])
    return hover==id or key_focus==id

func btn(id,title,x,y,w,h=58,mode=0,sz=24):
    var over=hot(id,x,y,w,h)
    var c=[MID,GOLD,MINT,Color("263a51"),SALMON,Color("112339")][mode]
    var dark=over or mode in [1,2,4]
    if over:c=GOLD.lightened(.23) if mode==1 else MINT
    var off=-2 if over else 0
    if mode in [1,2]:rect(x,y+5,w,h,Color("071526"),15)
    rect(x,y+off,w,h,c,15)
    center(title,x+11,y+h*.5+sz*.337+off,w-22,sz,INK if dark else PAPER,HEAD if mode in [1,2] else Art.font_bold)
    return over

func menu_item(id,title,xx,yy,main=false):
    var h=74 if main else 62
    var w=401
    var over=hot(id,xx,yy,w,h)
    var off=8 if over else 0
    var c=GOLD if main else (MINT if over else Color("15334ee8"))
    var ink=INK if over or main else PAPER
    rect(xx+2+off,yy+5,w,h,Color("08182bd9"),15)
    rect(xx+off,yy,w,h,c,15)
    if main or over:arrow(xx+w-41+off,yy+h*.5,ink,1,1.06)
    text(title,xx+27+off,yy+h*.5+11,33 if main else 28,ink,HEAD,w-80)

func note(msg):
    banner=msg
    note_until=now+4.4

func shade(a=.64):
    draw_rect(Rect2(Vector2.ZERO,size),Color(.018,.048,.105,a))

func left_shade():
    var width=845.
    draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(width,0),Vector2(width,size.y),Vector2(0,size.y)]),
        PackedColorArray([Color(.018,.045,.099,.99),Color(.012,.036,.089,0.),Color(.018,.045,.099,0.),Color(.012,.036,.089,.99)]))
    draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(714,0),Vector2(571,size.y),Vector2(0,size.y)]),
        PackedColorArray([Color(.018,.045,.099,.62),Color(.018,.045,.099,0.),Color(.018,.045,.099,0.),Color(.018,.045,.099,.67)]))

func cover(x,y,w,h,title,aside=""):
    shade()
    rect(x+4,y+11,w,h,Color("071522c2"),32)
    rect(x,y,w,h,INK,32)
    text(title,x+43,y+75,46,PAPER,Art.font_title,w-380)
    if aside!="":right(aside,x+w-430,y+70,384,24,MINT,Art.font_bold)
    line(Vector2(x+42,y+107),Vector2(x+w-42,y+107),MID,2)

func slider(id,title,x,y,w,value,lo,hi,unit="",step=1,enabled=true):
    var active=hot(id,x,y,w,67) if enabled else false
    var c=MINT if active or dragging==id else GOLD
    text(title,x,y+21,22,PAPER if enabled else SKY,Art.font_bold,w-110)
    right(str(int(value))+unit,x+w-108,y+21,108,22,c,HEAD)
    rect(x,y+44,w,8,MID,4)
    var f=clampf(float(value-lo)/(hi-lo),0.,1.)
    rect(x,y+44,w*f,8,c,4)
    draw_circle(Vector2(x+w*f,y+48),10 if active else 8.5,c,true,-1,true)
    if enabled:slides[id]=[x,w,lo,hi,step]

func toggle(id,title,x,y,w,on,enabled=true):
    var active=hot(id,x,y,w,48) if enabled else false
    text(title,x,y+32,23,MINT if active else PAPER,Art.font_bold,w-91)
    rect(x+w-67,y+7,67,34,MINT if on else MID,17)
    draw_circle(Vector2(x+w- (18 if on else 49),y+24),12.4,INK if on else SKY,true,-1,true)

func choice(id,title,x,y,w,val):
    text(title,x,y+30,22,PAPER,Art.font_bold,w*.46)
    var a=x+w*.463
    btn(id+"-", "‹",a,y,w*.077,45,0,33)
    center(val,a+w*.088,y+30,w*.365,21,GOLD,HEAD)
    btn(id+"+", "›",x+w*.922,y,w*.078,45,0,33)

func make_entry(id,placeholder,limit):
    var box=LineEdit.new()
    box.name="Input_"+id
    box.placeholder_text=placeholder
    box.max_length=limit
    box.add_theme_font_override("font",Art.font_bold)
    box.add_theme_font_size_override("font_size",25)
    box.add_theme_color_override("font_color",PAPER)
    box.add_theme_color_override("caret_color",GOLD)
    for state in ["normal","focus","read_only"]:
        var bg=StyleBoxFlat.new()
        bg.bg_color=MID
        bg.content_margin_left=18
        bg.content_margin_right=14
        bg.set_corner_radius_all(13)
        if state=="focus":
            bg.set_border_width_all(2)
            bg.border_color=MINT
        box.add_theme_stylebox_override(state,bg)
    box.clear_button_enabled=true
    box.visible=false
    box.select_all_on_focus=true
    box.text_submitted.connect(submit.bind(id))
    add_child(box)
    edit[id]=box

func submit(_s,id):
    edit[id].release_focus()
    if id=="nick":commit_nick()
    if id=="join":call("click","connect")
    if id=="port":commit_port()

func commit_nick():
    if not edit.has("nick"):return
    var s=net.clean(edit.nick.text)
    if s!=Prefs.cfg.nickname or net.members.get(net.me,"")!=s:net.rename_local(s)
    edit.nick.text=s
    edit.nick.release_focus()

func commit_port():
    var val=int(edit.port.text)
    if val<1024 or val>65535 or val==net.DISCOVERY:
        note(tr2("Выберите порт от 1024 до 65535, кроме 27843","Use a port between 1024 and 65535 except 27843"))
        edit.port.text=str(Prefs.cfg.port)
        return false
    Prefs.cfg.port=val
    Prefs.save()
    return true

func field(id,x,y,w,h=57):
    var a=edit[id]
    a.position=Vector2(x,y)
    a.size=Vector2(w,h)
    a.visible=true

func hide_entries():
    for a in edit.values():
        a.release_focus()
        a.visible=false

func set_hover(id):
    if hover==id:return
    hover=id
    if id!="" and not slides.has(id) and dragging=="":Sound.ui("hover",-27.,1.16)
    Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if id!="" else Input.CURSOR_ARROW)

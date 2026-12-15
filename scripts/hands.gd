extends Node3D
var fists=[]
var sleeves=[]
var timer=0.
var lead=1
var hit=false
var guard=0.
var t=0.
var equip=1.
var flourish=0.
var flourish_t=0.

func _ready():
    for side in [-1,1]:
        var hand=Art.model("fist",self,Vector3.ZERO,"",true)
        fists.append(hand)
        var sleeve=Art.model("sleeve",self,Vector3.ZERO,"",true)
        sleeves.append(sleeve)
        hand.scale=Vector3(1.,1.,1.)
    pose(.01,0.,0.,false,0.)

func draw_hands():
    timer=0.
    equip=1.
    guard=0.
    flourish_t=0.
    visible=true

func check():
    if timer<=0.:flourish_t=1.36

func step(dt,attack):
    timer=maxf(0.,timer-dt)
    flourish_t=maxf(0.,flourish_t-dt)
    if timer<=0. and attack:
        timer=.398
        lead=1-lead
        flourish_t=0.
        hit=false
        Sound.ui("jump",-5.,1.62)
    if timer>0. and timer<.291 and not hit:
        hit=true
        return true
    return false

func pose(dt,speed,cycle,ads,hidden):
    t+=dt
    guard=lerpf(guard,1. if ads else 0.,1.-exp(-dt*13.4))
    equip=lerpf(equip,0.,1.-exp(-dt*13.7))
    var swing=clampf(speed*.123,0.,1.)
    var q=1.-timer/.398
    var u=smoothstep(.03,.31,q)*(1.-smoothstep(.38,.982,q))
    var f=sin(flourish_t/1.36*PI)
    for i in 2:
        var side=i*2-1
        var n=fists[i]
        var punch=u if i==lead else 0.
        var lower=hidden*.42+equip*.39
        var origin=Vector3(.231*side,-.167,-.354)
        origin+=Vector3(-.091*side,.091,.022)*guard
        origin+=Vector3(-.213*side,.157,-.443)*punch
        origin+=Vector3(.012*sin(cycle)*swing,.017*swing*sin(cycle*2.+side)+.009*sin(t*3+i)-lower,.031*side*cos(cycle)*swing)
        origin+=Vector3(-.077*side,.056,-.066)*f
        n.position=origin
        n.rotation=Vector3(.59-.52*punch+.17*guard,side*(.446-.24*punch),side*(.23-.96*punch)+f*1.77)
        var s=sleeves[i]
        s.position=origin+n.basis.z*.082-Vector3.UP*.021
        var segment=s.position-Vector3(side*.493,-.616,.033)
        s.basis=Basis(Quaternion(Vector3.UP,segment.normalized())).scaled_local(Vector3(.93,segment.length()/.51,.93))

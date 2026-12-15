extends Node

class FakeGateway extends RefCounted:
    var ip="203.0.113.8"
    var delay=0
    var add_result=0
    var discover_result=0
    var remove_result=0
    var valid=true
    var calls=[]
    func discover(t,ttl,filter):
        if delay:OS.delay_msec(delay)
        calls.append(["discover",t,ttl,filter])
        return discover_result
    func get_gateway():return self
    func is_valid_gateway():return valid
    func query_external_address():return ip
    func add_port_mapping(p,dest,name,protocol,seconds):
        calls.append(["add",p,dest,name,protocol,seconds])
        return add_result
    func delete_port_mapping(p,protocol):
        calls.append(["remove",p,protocol])
        return remove_result

var failures=0
var router
var mock
var count=0

func expect(ok,label):
    count+=1
    if not ok:
        print("FAILED ",label," status ",router.status," calls ",mock.calls)
        failures+=1

func settle():
    var deadline=Time.get_ticks_msec()+3000
    await get_tree().process_frame
    while router.busy() and Time.get_ticks_msec()<=deadline:await get_tree().process_frame
    expect(not router.busy(),"worker idle")

func _ready():
    if not Prefs.is_test:
        get_tree().quit(1)
        return
    router=preload("res://scripts/router.gd").new()
    add_child(router)
    mock=FakeGateway.new()
    router.fake_gateway=mock
    var port=29770
    expect(router.start(port),"start")
    await settle()
    expect(router.linked and router.status=="open" and router.external==mock.ip,"public route")
    expect(mock.calls.back()==["add",port,port,"NEEEET","UDP",1800],"UDP lease and destination")
    expect(not router.start(port),"no duplicate")
    router.renewal=0
    await get_tree().process_frame
    await settle()
    expect(mock.calls.size()==3 and mock.calls.back()[0]=="add","lease renewed")
    router.stop()
    await settle()
    expect(mock.calls.back()==["remove",port,"UDP"],"mapping removed")
    expect(router.status=="off" and not router.linked and router.external=="","no code after close")
    for bad in ["","192.168.10.1","172.23.1.1","100.88.2.19","127.0.0.1","fd00::1","10.254.0.5","169.254.201.1"]:
        mock.ip=bad
        mock.calls=[]
        router.start(port)
        await settle()
        expect(router.status=="no_public" and not router.linked and mock.calls.size()==1,"private "+bad)
    mock.ip="203.0.113.8"
    mock.calls=[]
    mock.discover_result=UPNP.UPNP_RESULT_NO_GATEWAY
    router.start(port)
    await settle()
    expect(router.status=="error" and mock.calls.size()==1,"router missing")
    mock.discover_result=0
    mock.add_result=UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MAPPING
    router.start(port)
    await settle()
    expect(not router.linked and not router.requested and mock.calls.size()==3,"another mapping")
    mock.add_result=0
    mock.delay=75
    router.start(port)
    router.stop()
    await settle()
    expect(not router.linked and router.status=="off" and mock.calls.back()[0]=="remove","close during discover")
    mock.delay=0
    mock.remove_result=UPNP.UPNP_RESULT_UNKNOWN_ERROR
    router.start(port)
    await settle()
    router.stop()
    await settle()
    expect(router.status=="remove_error" and router.external=="","unconfirmed close")
    print("GATEWAY SIMULATION ",count," assertions, ",failures," failures")
    Sound.finish()
    get_tree().quit(failures)

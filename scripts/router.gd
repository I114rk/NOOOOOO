extends Node

# Use a worker because discovery and gateway SOAP requests block. A finite lease
# limits the lifetime of the mapping even if the program is terminated.
const Invite=preload("res://scripts/invite.gd")
const LEASE=1800
var worker:Thread
var gateway
var port=0
var requested=false
var linked=false
var external=""
var action=""
var status="off"
var expires=0
var renewal=0
var last_result=0
var pending_remove=false
var fake_gateway=null
signal changed

func start(p:int):
    if Prefs.is_test and fake_gateway==null:return false
    if busy() or linked or requested:return false
    requested=true
    port=p
    status="finding"
    gateway=fake_gateway if fake_gateway!=null else UPNP.new()
    run("add")
    return true

func busy():return worker!=null

func run(task):
    action=task
    worker=Thread.new()
    var err=worker.start(blocking.bind(gateway,port,task))
    if err!=OK:
        worker=null
        status="error"
        requested=false
        last_result=err
    changed.emit()

func blocking(g,p,task):
    if task=="remove":
        return [g.delete_port_mapping(p,"UDP"),"",false]
    if task=="add":
        var e=g.discover(2100,2,"InternetGatewayDevice")
        if e!=UPNP.UPNP_RESULT_SUCCESS:return [e,"",false]
        var d=g.get_gateway()
        if not d or not d.is_valid_gateway():return [UPNP.UPNP_RESULT_NO_GATEWAY,"",false]
    var addr=g.query_external_address()
    if not Invite.public_ip(addr):return [-101,addr,false]
    var result=g.add_port_mapping(p,p,"NEEEET","UDP",LEASE)
    return [result,addr,result==UPNP.UPNP_RESULT_SUCCESS]

func stop():
    requested=false
    external=""
    if busy():
        pending_remove=true
        status="closing"
    elif linked:
        status="closing"
        run("remove")
    else:
        status="off"
        gateway=null
    changed.emit()

func collect():
    var result=worker.wait_to_finish()
    worker=null
    if not result is Array:
        status="error"
        last_result=-102
        requested=false
        changed.emit()
        return
    last_result=int(result[0])
    if action=="remove":
        pending_remove=false
        linked=false
        status="off" if last_result==0 else "remove_error"
        external=""
        gateway=null
    elif result[2]:
        linked=true
        status="open"
        external=result[1]
        expires=Time.get_ticks_msec()+LEASE*1000
        renewal=Time.get_ticks_msec()+LEASE*500
        if not requested or pending_remove:
            pending_remove=false
            stop()
    else:
        if not requested or pending_remove:
            status="off"
            pending_remove=false
            if linked:stop()
        else:
            status="no_public" if last_result==-101 else "error"
            if linked:
                renewal=Time.get_ticks_msec()+45000
            else:
                requested=false
                external=""
    changed.emit()

func _process(_dt):
    if busy():
        if not worker.is_alive():collect()
    elif requested and linked and Time.get_ticks_msec()>renewal:run("renew")

func _exit_tree():
    requested=false
    pending_remove=true
    if worker:
        var result=worker.wait_to_finish()
        worker=null
        if action=="remove":linked=false
        elif result is Array and result.size()==3 and result[2]:linked=true
    if linked and gateway:
        gateway.delete_port_mapping(port,"UDP")
        linked=false

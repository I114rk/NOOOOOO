extends RefCounted

# A base32 invitation consists of IPv4 + port, a room nonce and a check symbol.
# It is an address shortcut. It is not encryption or a relay.
const ABC="0123456789ABCDEFGHJKMNPQRSTVWXYZ"

static func valid_ip(ip:String) -> bool:
    if ip.count(".")!=3 or not ip.is_valid_ip_address():return false
    var a=ip.split(".")
    for p in a:
        if p.length()<1 or p.length()>3 or not p.is_valid_int() or int(p)<0 or int(p)>255:return false
    return int(a[0])>0 and int(a[0])<224 and ip!="255.255.255.255"

static func internal(ip:String):
    if not valid_ip(ip):return false
    var parts=ip.split(".")
    var a=int(parts[0])
    var b=int(parts[1])
    return a in [10,127] or (a==192 and b==168) or (a==172 and b>=16 and b<=31) or (a==169 and b==254)

static func public_ip(ip:String):
    if not valid_ip(ip) or internal(ip):return false
    var parts=ip.split(".")
    return not (int(parts[0])==100 and int(parts[1])>=64 and int(parts[1])<=127)

static func local_ips():
    var a=[]
    for ip in IP.get_local_addresses():
        if not valid_ip(ip) or ip.begins_with("127.") or ip.begins_with("169.254."):continue
        if ip.begins_with("192.168."):a.push_front(ip)
        else:a.append(ip)
    if a.is_empty():a.append("127.0.0.1")
    return a

static func encode(num:int,n:int):
    var out=""
    for i in n:
        out=ABC[num&31]+out
        num>>=5
    return out

static func decode(s:String):
    var v:int=0
    for ch in s:
        var digit=ABC.find(ch)
        if digit<0:return -1
        v=(v<<5)|digit
    return v

static func check(s:String):
    var c=23
    for ch in s:
        c=(c*17+ABC.find(ch))%32
    return ABC[c]

static func pack(ip:String,port:int,nonce:int):
    if not valid_ip(ip) or port<1024 or port>65535:return ""
    var num:int=0
    for part in ip.split("."):num=(num<<8)+int(part)
    var s=encode((num<<16)+port,10)+encode(nonce,4)
    s+=check(s)
    return s.left(5)+"-"+s.substr(5,5)+"-"+s.right(5)

static func unpack(raw:String,default_port=27842) -> Dictionary:
    var s=raw.strip_edges().to_upper()
    if s.contains("."):
        var parts=s.split(":")
        if parts.size()>2 or not valid_ip(parts[0]):return {}
        if parts.size()>1 and not parts[1].is_valid_int():return {}
        var p=int(parts[1]) if parts.size()==2 else default_port
        if p<1024 or p>65535:return {}
        return {"ip":parts[0],"port":p,"nonce":0}
    s=s.replace(" ","").replace("-","").replace("O","0").replace("I","1").replace("L","1")
    if s.length()!=15 or check(s.left(14))!=s[-1]:return {}
    var num=decode(s.left(10))
    var nonce=decode(s.substr(10,4))
    if num<0 or nonce<0 or num>>48!=0:return {}
    var port=num&65535
    var ip="%d.%d.%d.%d"%[(num>>40)&255,(num>>32)&255,(num>>24)&255,(num>>16)&255]
    if not valid_ip(ip) or port<1024:return {}
    return {"ip":ip,"port":port,"nonce":nonce}

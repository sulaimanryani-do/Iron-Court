extends RefCounted
## One guest identity per room, even if both services answer or a socket reconnects.
const Link=preload("res://relay.gd")
const ALPHABET="ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const SIZE=8
var key=""
var owner=false
var peer_id=""
var paths=[]
var selected=-1
var via={}
var ready_since=-1.0
var first_ready=-1.0
var outage_since=0.0
var failed=false
var inbox=[]
var online=false
var attempts=0
var recovery_count=0

static func new_key():
	var raw=Crypto.new().generate_random_bytes(SIZE)
	var s=""
	for octet in raw:s+=ALPHABET[octet&31]
	return s
static func clean(text):
	var s=text.strip_edges().to_upper()
	for ch in ["-"," ","\t","\r","\n","–","‑","\u200e","\u200f"]:s=s.replace(ch,"")
	if s.length()!=SIZE:return ""
	for ch in s:
		if not ALPHABET.contains(ch):return ""
	return s
static func pretty(s):
	return s.left(4)+"-"+s.right(4)
func open_room(secret,host):
	key=secret
	owner=host
	peer_id="host" if owner else Crypto.new().generate_random_bytes(9).hex_encode()
	for idx in Link.ENDPOINTS.size():
		paths.append({"socket":null,"start":0.0,"retry":0.0,"errors":0,"hello":0.0,"sequence":0,"seen":{}})
		connect_path(idx,0.0)
func connect_path(idx,age):
	var path=paths[idx]
	var sock=Link.new()
	sock.sequence=path.sequence
	sock.seen=path.seen
	path.socket=sock
	path.start=age
	path.hello=0.0
	if sock.open_room(key,owner,idx,peer_id)!=OK:sock.failed=true
func ready(idx):
	return idx>=0 and idx<paths.size() and paths[idx].socket!=null and paths[idx].socket.phase==3 and not paths[idx].socket.failed
func retire(idx,age):
	var p=paths[idx]
	if p.socket:
		p.sequence=p.socket.sequence
		p.socket.close()
		p.socket=null
	p.errors=mini(5,p.errors+1)
	p.retry=age+minf(12.0,0.7*pow(2,p.errors-1))
	if idx==selected:seek()
func seek():
	if selected>=0:recovery_count+=1
	selected=-1
	for p in paths:p.hello=0.0
func poll(age):
	inbox.clear()
	online=false
	for i in paths.size():
		var p=paths[i]
		if not p.socket and age>=p.retry:connect_path(i,age)
		if not p.socket:continue
		if not p.socket.failed:p.socket.poll(age-p.start)
		if p.socket.failed:
			retire(i,age)
			continue
		if not ready(i):continue
		p.errors=0
		online=true
		for mail in p.socket.inbox:inbox.append([mail[0],mail[1],i])
		p.socket.inbox.clear()
	if online:
		if first_ready<0:first_ready=age
		if ready_since<0:ready_since=age
		outage_since=age
	else:
		ready_since=-1.0
		if age-outage_since>28:failed=true
func request_seat(age,hello):
	for i in paths.size():
		if ready(i) and age>=paths[i].hello:
			paths[i].hello=age+1.25
			attempts+=1
			send_on(i,"host",hello)
func send_on(idx,dst,body):
	if ready(idx):paths[idx].socket.publish(dst,body)
func publish_redundant(dst,body):
	# Only for messages with an application-level sequence number.
	for idx in paths.size():send_on(idx,dst,body)
func publish(dst,body):
	if not owner:
		send_on(selected,"host",body)
	elif dst=="*":
		# Send once per active route, independent of the number of players on it.
		var used=via.values()
		for idx in paths.size():
			if idx in used:send_on(idx,dst,body)
	else:send_on(via.get(dst,-1),dst,body)
func close():
	for p in paths:
		if p.socket:p.socket.close()
	paths.clear()
	via.clear()
	inbox.clear()

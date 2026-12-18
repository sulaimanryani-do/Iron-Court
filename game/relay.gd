extends RefCounted
## MQTT 3.1.1 over TLS WebSockets, clean session, QoS 0, no retained traffic.
## The invitation is a random bearer key. All participants must be trusted.
const ENDPOINTS=["wss://broker.emqx.io:8084/mqtt","wss://broker.hivemq.com:8884/mqtt"]
const HASH=HashingContext.HASH_SHA256
var w=WebSocketPeer.new()
var rng=Crypto.new()
var mine=""
var read_channel=""
var write_channel=""
var cipher_key
var sign_key
var buffer=PackedByteArray()
var sequence=0
var seen={}
var phase=0
var due=0.0
var pong_due=0.0
var failed=false
var inbox=[]
func set_keys(key):
	cipher_key=("enc"+key).sha256_buffer()
	sign_key=("mac"+key).sha256_buffer()
func open_room(key,owner,service=0,peer_id=""):
	mine="host" if owner else (peer_id if peer_id else rng.generate_random_bytes(9).hex_encode())
	var route="ironcourt/v10/"+("room"+key).sha256_text().left(40)
	read_channel=route+("/up" if owner else "/down")
	write_channel=route+("/down" if owner else "/up")
	set_keys(key)
	w.max_queued_packets=192
	w.inbound_buffer_size=262144
	w.outbound_buffer_size=131072
	w.supported_protocols=PackedStringArray(["mqtt"])
	return w.connect_to_url(ENDPOINTS[service])
func send_frame(type_id,data):
	if w.get_ready_state()!=WebSocketPeer.STATE_OPEN:return
	var pkt=PackedByteArray([type_id])
	var length=data.size()
	while true:
		var b=length&127
		length=length>>7
		pkt.append(b|128 if length else b)
		if not length:break
	pkt.append_array(data)
	if w.send(pkt)!=OK:failed=true
func field(s):
	var b=s.to_utf8_buffer()
	return PackedByteArray([b.size()>>8,b.size()&255])+b
func seal(body):
	var msg=JSON.stringify(body).to_utf8_buffer()
	var pad=16-msg.size()%16
	for j in pad:msg.append(pad)
	var iv=rng.generate_random_bytes(16)
	var aes=AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT,cipher_key,iv)
	var data=iv+aes.update(msg)
	aes.finish()
	return data+rng.hmac_digest(HASH,sign_key,data)
func unpack(raw):
	if raw.size()<64 or raw.size()>6144 or raw.size()%16!=0:return []
	var body=raw.slice(0,raw.size()-32)
	if not rng.constant_time_compare(rng.hmac_digest(HASH,sign_key,body),raw.slice(raw.size()-32)):return []
	var aes=AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT,cipher_key,body.slice(0,16))
	var buf=aes.update(body.slice(16))
	aes.finish()
	if buf[-1]<1 or buf[-1]>16:return []
	var env=JSON.parse_string(buf.slice(0,buf.size()-buf[-1]).get_string_from_utf8())
	if env is not Array or env.size()!=4 or env[0] is not String or env[1] is not String or typeof(env[2])!=TYPE_FLOAT or env[3] is not Array:return []
	if (mine=="host")!=(env[0]!="host") or env[1] not in [mine,"*"]:return []
	if env[0].length()>20 or (seen.size()>24 and not seen.has(env[0])) or env[2]<=seen.get(env[0],0):return []
	if env[3].is_empty() or env[3][0] is not String:return []
	seen[env[0]]=env[2]
	return [env[0],env[3]]
func publish(dst,p):
	if phase!=3 or w.get_current_outbound_buffered_amount()>54000:return
	sequence+=1
	send_frame(48,field(write_channel)+seal([mine,dst,sequence,p]))
func handle(header,payload):
	if phase==1 and header==32 and payload.size()==2 and payload[1]==0:
		phase=2
		send_frame(130,PackedByteArray([0,1])+field(read_channel)+PackedByteArray([0]))
	elif phase==2 and header==144 and payload.size()==3 and payload[2]==0:
		phase=3
	elif phase==3 and header==48:
		var head=field(read_channel)
		if payload.slice(0,head.size())!=head:return
		var item=unpack(payload.slice(head.size()))
		if item:inbox.append(item)
	elif header==208:pong_due=0.0
	elif header!=49:failed=true
func parse():
	while buffer.size()>=2:
		var size=0
		var k=1
		while true:
			if k>3:
				failed=true
				return
			if k>=buffer.size():return
			var b=buffer[k]
			size+=(b&127)<<((k-1)*7)
			k+=1
			if b<128:break
		if size>8192:
			failed=true
			return
		if buffer.size()<k+size:return
		handle(buffer[0],buffer.slice(k,k+size))
		buffer=buffer.slice(k+size)
func poll(age):
	w.poll()
	var status=w.get_ready_state()
	if status in [WebSocketPeer.STATE_CLOSED,WebSocketPeer.STATE_CLOSING] or (phase!=3 and age>10) or (pong_due>0 and age>pong_due):
		failed=true
		return
	if status!=WebSocketPeer.STATE_OPEN:return
	if phase==0:
		phase=1
		w.set_no_delay(true)
		send_frame(16,field("MQTT")+PackedByteArray([4,2,0,20])+field("IC"+rng.generate_random_bytes(10).hex_encode()))
		due=age+6
	if age>=due:
		due=age+6
		if pong_due==0:pong_due=age+9
		send_frame(192,PackedByteArray())
	for n in mini(128,w.get_available_packet_count()):
		buffer.append_array(w.get_packet())
		parse()
		if failed:break
func close():
	if w.get_ready_state()==WebSocketPeer.STATE_OPEN:
		send_frame(224,PackedByteArray())
		w.poll()
		w.close()
		w.poll()

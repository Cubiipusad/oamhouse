extends Node
## Short synthesized device and movement sounds. No imported recordings.
const RATE=24000
var channels=[]
var bank={}
var index=0
var muted=false
var volume=.42
var machines=.56
var attention=1.
var motor_level=0.
var last={}
var elapsed=0.
var fade=.16
const TRIM={"click":-2.5,"open":-.7,"step":.0,"carpet":.0,"verify":-3.1,"deny":-2.1,"lift":-4.5}
const COOLDOWN={"open":.225,"step":.07,"carpet":.07,"click":.071,"lift":.49,"verify":.15,"deny":.14}
func gain():
	return 0. if muted else volume*volume*.88*attention

func _process(dt):
	elapsed+=dt
	var parent=get_parent()
	attention=lerpf(attention,1. if not ("focused" in parent) or parent.focused!=false or DisplayServer.get_name()=="headless" else .0,minf(1.,dt*5.))
	fade=lerpf(fade,gain(),1.-exp(-dt*21.))
	for channel in channels:
		if channel.playing:
			channel.volume_db=channel.get_meta("volume_db",-9.0)+linear_to_db(maxf(.0001,fade))

var motor:AudioStreamPlayer
var fans:AudioStreamPlayer
var air_level=0.0
var rng=RandomNumberGenerator.new()

func _ready():
	rng.seed=5242
	for k in 8:
		var n=AudioStreamPlayer.new()
		add_child(n)
		channels.append(n)
	for id in ["step","carpet","open","verify","lift","click","deny","hum","sweep"]:
		bank[id]=_wave(id)
	motor=AudioStreamPlayer.new()
	add_child(motor)
	motor.stream=bank.hum
	motor.volume_db=-79
	motor.play()
	fans=AudioStreamPlayer.new()
	add_child(fans)
	fans.stream=_wave("racks")
	fans.volume_db=-79
	fans.play()

func atmosphere(dt,site,p):
	var level=0.0
	var rate=1.0
	if p.y< -6:
		var q=site.parts.data.to_local(p)
		var depth=(1.0-smoothstep(5.81,9.41,q.z))*smoothstep(-9.6,-6.8,q.z)
		var inside=1.-smoothstep(7.71,8.44,absf(q.x))
		var near=clampf(absf(q.x)*.5,.0,1.)
		level=inside*depth*(.65+.35*near)
		var plant=site.parts.plant.to_local(p)
		if absf(plant.x)<11.27 and plant.z> -13.4:
			level=.658*(1.0-smoothstep(8.474,12.741,plant.z))*smoothstep(-13.4,-9.,plant.z)
			rate=.786
	air_level=lerpf(air_level,0. if muted else level,minf(1.,dt*3.771))
	fans.pitch_scale=lerpf(fans.pitch_scale,rate,minf(1.,dt*2.13))
	fans.volume_db=linear_to_db(maxf(.0001,air_level*fade*machines*.814))

func play(id,pitch=1.0,vol=-9.0):
	if muted or volume<=0:return
	if elapsed-last.get(id,-10.)<COOLDOWN.get(id,.08):return
	last[id]=elapsed
	var n=channels[index]
	for i in channels.size():
		if not n.playing:break
		index=(index+1)%channels.size()
		n=channels[index]
	if n.playing:return
	n.stream=bank[id]
	n.pitch_scale=pitch
	var db=vol+TRIM.get(id,.0)
	n.set_meta("volume_db",db)
	n.volume_db=db+linear_to_db(maxf(.0001,fade))
	n.play()
	index=(index+1)%channels.size()

func motion(amount,dt):
	motor_level=lerpf(motor_level,clampf(amount,0.,1.),1.-exp(-dt*6.))
	motor.volume_db=linear_to_db(maxf(.0001,motor_level*fade*machines*.226))
	motor.pitch_scale=.731+motor_level*.532

func _wave(id):
	var dur={"step":.244,"carpet":.22,"open":.788,"verify":.643,"lift":1.242,"click":.096,"deny":.319,"hum":1.0,"racks":3.0,"sweep":2.58}[id]
	var total=roundi(RATE*dur)
	var bytes=PackedByteArray()
	bytes.resize(total*2)
	var low=0.0
	var deep=0.0
	for j in total:
		var t=j/float(RATE)
		var phase=t*TAU
		var noise=rng.randf_range(-1,1)
		low=lerpf(low,noise,.25)
		deep=lerpf(deep,low,.1)
		var val=0.0
		match id:
			"step","carpet":
				val=(deep*.993+sin(phase*(94-167*t))*.218)*exp(-27*t)+low*.191*exp(-94*absf(t-.046))
				if id=="carpet":val=deep*.87*exp(-23*t)
			"open":val=(deep*.377+low*.038+sin(phase*(138+57*t))*.026)*pow(sin(PI*t/dur),.64)+deep*.182*exp(-43*absf(t-.665))
			"sweep":
				var curve=pow(sin(PI*t/dur),1.65)
				val=curve*(.241*deep+.107*low+.042*sin(phase*(138.+33.*t)))
			"verify":val=sin(phase*(491+45*t))*.154*exp(-7.88*t)
			"deny":val=sin(phase*(263-36*t))*.152*exp(-9.6*t)
			"lift":val=(sin(phase*523)+sin(phase*1048)*.113+sin(phase*525)*.34)*.152*exp(-3.8*t)
			"click":val=(sin(phase*(451-512*t))*.113+low*.16)*exp(-57*t)
			"hum":val=sin(phase*49)*.171+sin(phase*101)*.074+sin(phase*211)*.021
			"racks":
				var drone=.113*sin(phase*52)+.045*cos(phase*104)+.022*sin(phase*156)
				var rotor=.032*sin(phase*171.3333333)+.022*cos(phase*173)+.003*sin(phase*680)
				val=drone+rotor+(.027*noise+.167*low+.229*deep)*(.777+.091*sin(phase*.6666667))
		if id not in ["hum","racks"]:
			var onset=.029 if id in ["verify","lift","deny"] else (.006 if id=="click" else .012)
			val*=smoothstep(0.,onset,t)*smoothstep(0.,minf(.074,dur*.278),dur-t)
		bytes.encode_s16(2*j,roundi(clampf(val,-1,1)*32767))
	var sample=AudioStreamWAV.new()
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate=RATE
	sample.data=bytes
	if id in ["hum","racks"]:
		sample.loop_mode=AudioStreamWAV.LOOP_FORWARD
		sample.loop_end=total
	return sample

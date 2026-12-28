extends RefCounted
## The folded suits share pivot names and a rest-space pattern. Local tailoring
## only selects geometry and material channels. Movement never rebakes a mesh.

const FABRIC=preload("res://rooms/wardrobe_fold.gdshader")
const CRYSTALS=[
	preload("res://art/identity/gem_0.res"),
	preload("res://art/identity/gem_1.res"),
	preload("res://art/identity/gem_2.res")
]
const FRAME=0
const CUT=1
const EYES=2
const CLOTH=3
const FACINGS=4
const LEGS=5
const FINISH=6
const OPTIONS=[
	["Fine","Regular","Broad"],
	["Spire","Prism","Kite"],
	["Soft","Bright"],
	["Pearl","Oat","Sage","Dove","Ink","Wine"],
	["Pearl","Peacock","Garnet","Moss","Cobalt","Onyx"],
	["Shell","Graphite","Coffee","Navy"],
	["Honey","Rose","Silver"]
]
const HUES=[
	[], [], [],
	["f8ecdb","ddc7aa","a1b2a4","c3cfd5","354757","7f3846"],
	["f2dfc4","216164","8f313f","526446","365d80","322c34"],
	["ecddc7","474345","453934","273446"],
	["f6b85b","e3a387","d0dbdf"]
]
const LIGHTS=["ffd587","ffccc0","ebfaff"]
const DEFAULTS=[[0,0,1,0,0,0,0],[1,1,1,0,1,1,0],[2,2,1,0,2,2,0]]
var wearer
var jewel:MeshInstance3D
var pattern=0
var settings=[]
var phase=0.
var extent=1.
var stature=1.

static func validate(index:int,values):
	var result=DEFAULTS[index].duplicate()
	if values is Array and values.size()==OPTIONS.size():
		for i in values.size():
			if values[i] is int and values[i]>=0 and values[i]<OPTIONS[i].size():
				result[i]=values[i]
	return result

func prepare(host):
	wearer=host
	if not jewel:
		jewel=MeshInstance3D.new()
		jewel.name="Crystal"
		jewel.skeleton=NodePath("..")
		jewel.extra_cull_margin=.811
		wearer.rig.add_child(jewel)
	jewel.visible=true
	jewel.layers=wearer.layers
	jewel.skin=wearer.figure.skin
	jewel.material_override=wearer.material
	pattern=wearer.selection-4
	phase=0.
	dress(DEFAULTS[pattern])

func dress(values):
	settings=validate(pattern,values)
	var m=wearer.material
	jewel.mesh=CRYSTALS[settings[CUT]]
	var frame=settings[FRAME]
	extent=[.923,1.,1.097][frame]
	stature=[1.,1.023,.958][pattern]*[1.009,1.,.997][frame]
	m.set_shader_parameter("local_suit",wearer.layers==(1<<17))
	m.set_shader_parameter("silk",Color(HUES[CLOTH][settings[CLOTH]]))
	m.set_shader_parameter("insert",Color(HUES[FACINGS][settings[FACINGS]]))
	m.set_shader_parameter("trousers",Color(HUES[LEGS][settings[LEGS]]))
	m.set_shader_parameter("sole",Color("292321" if pattern==1 else ("e2d5bd" if pattern==2 else "bc996e")))
	m.set_shader_parameter("metal",Color(HUES[FINISH][settings[FINISH]]))
	m.set_shader_parameter("light_tint",Color(LIGHTS[settings[FINISH]]))
	# The former clear/glints slot maps saved looks to soft/bright. All cuts keep both eyes.
	m.set_shader_parameter("eyes",1.84 if not settings[EYES] else 3.45)

func set_rotation(key,rotation:Basis):
	wearer.rig.set_bone_pose_rotation(wearer.bone[key],rotation.get_rotation_quaternion())

func animate(dt,motion):
	var a=wearer
	var seat=a.sit
	var t=a.clock
	var hello=a.attentive
	var floaty=sin(t*2.09)+.186*sin(t*.971)
	var gait=clampf(a.amount*1.27,0.,1.)*(1.-seat)*(1.-a.spring)
	var pace=Vector2(motion.x,motion.z).length()
	if not a.viewing and seat<.01 and a.spring<.01:phase=fposmod(phase+dt*minf(pace,7.11)*2.292,TAU)
	var beat=sin(phase)
	var sway=sin(t*.82)+.216*sin(t*1.88)
	var roll=.012*sin(t*.913)+.007*floaty
	var turn_wave=sin(10.1*t)*hello
	var dress=a.material
	dress.set_shader_parameter("active",hello)
	dress.set_shader_parameter("sitting",seat)
	var width=lerpf(extent,minf(extent,.869 if pattern==2 else .941),seat)
	var h=lerpf(stature,1.,seat)
	a._size("Root",Vector3(width,h,1.))
	var hip_y=lerpf(.878-.073*gait*gait-.018*gait*beat*beat+.0022*floaty,.551,seat)
	hip_y-=.037*a.spring
	a._move("Pelvis",Vector3(.008*sway+.021*gait*cos(phase),hip_y-.89,.111*seat))
	a._rot("Ribs",-.044-.106*a.forward-.072*a.spring-.073*seat+.019*floaty,
		-.046*sway+.136*gait*beat,roll-.101*a.lateral+.028*turn_wave)
	a._move("Jewel",Vector3(.0025*sway,.0034*floaty+.0061*hello,.0014*cos(t)))
	a._rot("Jewel",clampf(a.lean,-1.08,1.)*.214+.027*floaty+.069*turn_wave,
		a.glance+.134*sway-.122*a.lateral-.138*gait*beat,.027*floaty+.047*hello)
	var centre=Vector2(a.lateral,a.forward)
	if centre.length_squared()>.0001:centre=centre.normalized()*gait
	for side in [-1.,1.]:
		var id=str(int(side))
		var f=side*beat
		var lift=maxf(0.,cos(phase)*side)
		var forward=lerpf(.053*side*(1.-gait)+.324*f*centre.y,.427-.025*side,seat)
		var dx=lerpf(.017*side+(.085*f*centre.x if side*f*centre.x>0. else .036*f*centre.x),.038*side,seat)
		dx-=.008*sway+.021*gait*cos(phase)
		# Two-link inverse kinematics keep the heel close to the ground
		# throughout the support phase. Both boots settle on the floor when seated.
		var heel=.081+.138*lift*gait+.086*a.spring*(1.-side*.32)
		var down=hip_y-heel
		var d=sqrt(down*down+dx*dx)
		var leg=clampf(sqrt(d*d+forward*forward),.029,.80997)
		var alpha=atan2(forward,d)+acos(clampf((.41*.41+leg*leg-.4*.4)/(.82*leg),-1.,1.))
		var bend=-acos(clampf((leg*leg-.41*.41-.4*.4)/(.328),-1.,1.))
		set_rotation("Thigh"+id,Basis(Vector3.BACK,atan2(dx,down))*Basis(Vector3.RIGHT,alpha))
		a._rot("Shin"+id,bend)
		a._rot("Sole"+id,-alpha-bend-.238*lift*gait-.179*a.spring,-side*(.067+.091*seat),-atan2(dx,down))
		# Long sleeves and hands have separate pivots. A raised hand
		# turns palm out, opens its digits and travels in a small arc.
		var greeting=hello if side>0. else 0.
		var lift_hand=turn_wave if side>0. else 0.
		var arm_swing=-f*centre.y*.469
		var swing=lerpf(-.098+arm_swing-.084*gait+.016*sway*side,
			.162-.009*side,seat)
		var drape=[.094,.071,.037][pattern]*(1.-seat)*(1.-greeting)
		var open=.051+.088*a.spring+.046*gait-.113*seat+drape
		a._rot("Bicep"+id,lerpf(swing,.351,greeting),
			-side*.037,side*(open+.231*greeting-.134*greeting*seat))
		a._rot("Forearm"+id,lerpf(.395+.338*gait+.162*a.spring+.537*seat,
			2.067+.046*lift_hand,greeting),-.112*side*seat,side*(-.041-.231*seat+.022*greeting))
		a._rot("Palm"+id,.018*floaty-.203*seat+.286*greeting,-side*.084-side*.553*greeting,
			side*(-.065-.054*seat)+.324*lift_hand)
		a._rot("Fingers"+id,-.015+.057*greeting,0.,side*(-.129+.206*greeting))
		# Folds gather behind the waist at rest on a chair. The two panels
		# lag in opposite directions on each step without changing their hem.
		a._size("Apron"+id,Vector3(1.-.25*seat,1.-.583*seat,1.-.353*seat))
		a._move("Apron"+id,Vector3(-side*.028*seat,.062*seat,-.024*seat))
		a._size("Train"+id,Vector3(1.-.466*seat,1.-.672*seat,1.-.566*seat))
		a._move("Train"+id,Vector3(-side*.047*seat,.018*seat,-.092*seat))
		a._rot("Train"+id,-.052-.238*gait-.213*a.spring+.038*gait*f-.091*seat,
			-.159*centre.x,side*(.028+.037*gait+.008*floaty-.063*seat))
		a._rot("Tail"+id,.038*sin(t*2.35+side*.581)-.109*a.spring-.156*f*gait,
			.227*centre.x+.023*floaty,side*(.048*gait+.011*sway))

extends "res://rooms/halls_facets.gd"
## Shared keynote materials and the working rooms behind the proscenium.
const P = preload("res://rooms/halls_routes.gd")
const WING := 30.53
const STAGE := P.STAGE
const LED_R := 64.23
const SPAN := .282
const LED_Y := 7.462
const LED_H := 12.113
const LED_Z := LED_R-44.457
const R := P.RADIUS
const DECK := P.DECK
const HIGH := P.UPPER
const RAIL := P.RAIL
const LEFT_RIGHT := [-1.0,1.0]

var warm_carpet: Material
var band: Material
var pale_oak: Material
var ceiling: Material
var shell: Material
var dark: Material
var sill: Material
var edge_lamp: Material
var screen: ShaderMaterial
var live: ShaderMaterial
var exit_green: Material
var running: StandardMaterial3D
var runway: StandardMaterial3D

func _backstage_portal(g,s:float):
	var x:=.761*s
	var label:="Green room" if s>0 else "Dressing room"
	# 2.48 m clear opening in the masking wall accommodates a wardrobe rack.
	for hand:float in LEFT_RIGHT:
		var end:float=hand*10.469 if hand!=s else s*9.171
		var edge:float=x+hand*1.24
		var len:=absf(end-edge)
		var x_mid:float=(end+edge)*.5
		for item in [[9.286,-.198,18.572,.491,acoustic],[.613,.103,1.226,.146,flint],[1.25,.098,.076,.171,pewter],[1.278,.176,.036,.035,pearl_light]]:
			g.box(Vector3(x_mid,item[0],item[1]),Vector3(len,item[2],item[3]),item[4],0,item[4]==acoustic)
		g.box(Vector3(edge,1.699,-.183),Vector3(.126,3.398,.745),champagne,0,true)
		g.box(Vector3(edge-hand*.043,1.667,.194),Vector3(.028,3.333,.037),lumens)
	g.box(Vector3(x,10.968,-.198),Vector3(2.48,15.21,.491),acoustic,0,true)
	g.box(Vector3(x,3.392,-.183),Vector3(2.61,.125,.747),pewter)
	g.box(Vector3(x,3.793,.119),Vector3(3.296,.675,.15),band)
	g.box(Vector3(x,3.469,.191),Vector3(3.265,.048,.076),honey)
	g.letters(Vector3(x,3.785,.2),label,.153,2.982,shadow,0,.155)
	g.letters(Vector3(x,3.676,-.505),"Stage",.12,2.335,shadow,PI,.124)


func _wing_controls(b,s:float):
	# Cue desk, relay, talkback and two playback banks. The user interface
	# binds to this precise stand position on each side of the stage.
	var g=b.group(Vector3(s*25.216,STAGE,-43.26))
	g.box(Vector3(0,2.303,0),Vector3(5.076,4.606,.236),band,0,true)
	g.box(Vector3(0,2.003,.121),Vector3(3.767,2.597,.094),pearl,0,false,.047)
	g.letters(Vector3(0,2.762,.174),"Stage left" if s>0 else "Stage right",.226,3.17,shadow,0,.157)
	g.box(Vector3(0,1.682,.226),Vector3(2.432,1.402,.153),dark,0,false,.057)
	g.quad(Vector3(0,1.682,.31),2.34,1.31625,live)
	for q:float in LEFT_RIGHT:
		var p:=Vector3(q*1.536,1.648,.199)
		g.box(p,Vector3(.288,1.246,.099),pewter,0,false,.045)
		for j in 16:
			g.box(p+Vector3(0,(j-7.5)*.065,.052),Vector3(.187,.012,.021),louver)
		g.box(Vector3(q*2.086,2.196,.186),Vector3(.241,4.397,.135),pewter)
		g.box(Vector3(q*2.086,2.196,.262),Vector3(.077,4.278,.054),lumens)
		g.box(Vector3(q*1.344,.45,.393),Vector3(.727,.906,.644),pewter,0,true,.056)
		for j in 3:
			g.box(Vector3(q*1.344,.23+j*.217,.704),Vector3(.655,.201,.106),pearl,0,false,.027)
			g.box(Vector3(q*1.344,.268+j*.217,.76),Vector3(.397,.021,.056),bronze)
	g.box(Vector3(0,.88,.522),Vector3(3.442,.114,.861),pearl,0,true,.057)
	g.box(Vector3(0,.866,.942),Vector3(3.112,.024,.026),champagne)
	for q:float in LEFT_RIGHT:
		var f=g.group(Vector3(q*.988,.942,.617))
		f.box(Vector3.ZERO,Vector3(.967,.062,.526),louver,0,false,.027)
		for i in 8:
			var x:float=(i-3.5)*.103
			f.box(Vector3(x,.031,.057),Vector3(.013,.011,.233),shadow)
			f.box(Vector3(x,.049,.081+.065*sin(i*3.833)),Vector3(.056,.026,.032),pewter,0,false,.006)
			for j in 3:
				f.box(Vector3(x,.038,-.207+.052*j),Vector3(.079,.011,.032),honey if i==3 or (j==0 and i%3==1) else pearl)
	_status(g,Vector3(0,1.021,.55),.725,.292,.471)
	_microphone(g,Vector3(-s*.417,.934,.445),s*.33,true)
	g.box(Vector3(0,4.172,.338),Vector3(4.989,.667,.445),porcelain)
	g.box(Vector3(0,3.847,.484),Vector3(4.392,.043,.048),pearl_light)


func _wing_arch(b,s:float):
	var wall=b.group(Vector3(s*22.395,STAGE,-38.4),s*HALF)
	# X across this elevation points along -Z on the left wing.
	for bounds in [[-37.082,-32.352],[-40.852,-39.731]]:
		var g=wall.group(Vector3(-s*((bounds[0]+bounds[1])*.5+38.4),0,0))
		var span:float=bounds[1]-bounds[0]
		g.box(Vector3(0,2.264,-.033),Vector3(span,4.528,.346),band,0,true)
		g.box(Vector3(0,.127,.159),Vector3(span,.254,.061),pewter)
		g.box(Vector3(0,.271,.173),Vector3(span,.044,.043),champagne)
		if span>2.:
			for j in 11:
				g.box(Vector3((j-5)*.387,1.751,.147),Vector3(.113,2.882,.055),pearl,0,false,.023)
			g.box(Vector3(0,.977,.273),Vector3(span-.315,.114,.486),pearl,0,true,.041)
			g.box(Vector3(0,1.092,.318),Vector3(span-.563,.103,.429),pewter)
			for i in range(-1,2):
				g.box(Vector3(1.234*i,.508,.243),Vector3(1.183,.828,.34),pearl,0,true,.046)
				g.box(Vector3(1.234*i,.76,.429),Vector3(.736,.036,.067),bronze)
				_tablet(g,Vector3(1.234*i,1.146,.316),0.)
	# A continuous reveal around each opening, aligned with the overhead.
	for section in [[-31.196,2.311],[-38.406,2.649],[-41.979,2.249]]:
		var g=wall.group(Vector3(-s*(section[0]+38.4),0,0))
		var w:float=section[1]
		g.box(Vector3(0,3.912,-.044),Vector3(w,1.29,.323),band,0,false)
		g.box(Vector3(0,3.299,.05),Vector3(w+.122,.117,.421),pewter)
		g.box(Vector3(0,3.258,.176),Vector3(w,.051,.058),pearl_light)
		for q:float in LEFT_RIGHT:
			g.box(Vector3(q*w*.5,1.636,.031),Vector3(.109,3.272,.409),pewter,0,true)
			g.box(Vector3(q*(w*.5-.05),1.649,.193),Vector3(.027,3.13,.031),honey)
		var title:String="Apron" if section[0]> -34. else ("Stage" if section[0]> -40. else "Crossover")
		g.letters(Vector3(0,3.811,.125),title,.157,w-.322,shadow,0,.116)
	# Lit return facing the player arriving through the side legs.
	var end=b.group(Vector3(s*25.117,STAGE,-30.024),PI)
	end.box(Vector3(0,2.233,.011),Vector3(5.394,4.512,.173),band,0,true)
	end.box(Vector3(0,1.956,.101),Vector3(3.977,2.515,.069),pearl,0,false,.034)
	end.letters(Vector3(0,2.222,.143),"On stage",.168,3.162,shadow,0,.151)
	end.letters(Vector3(0,1.755,.143),"Stand by",.121,2.663,bronze,0,.156)
	for q:float in LEFT_RIGHT:
		end.box(Vector3(q*2.198,2.109,.117),Vector3(.081,4.201,.066),champagne)
		end.box(Vector3(q*2.195,2.109,.148),Vector3(.031,4.185,.038),lumens)


func _case(case_b,h:float):
	# Hinges, corner protectors, recessed handles and rubber tyres.
	case_b.box(Vector3(0,h*.5+.141,0),Vector3(1.497,h,.87),dark,0,true,.045)
	for z:float in [-.341,.341]:
		for side:float in LEFT_RIGHT:
			case_b.cyl(Vector3(side*.603,.123,z),.058,.15,nickel,false,12)
			case_b.ball(Vector3(side*.611,.074,z),Vector3(.157,.162,.085),louver)
	for y:float in [.184,h+.111,h-.174]:
		case_b.box(Vector3(0,y,0),Vector3(1.5,.043,.88),pewter)
	for side:float in LEFT_RIGHT:
		case_b.box(Vector3(.713*side,h*.5+.129,0),Vector3(.076,h,.878),pewter)
		case_b.box(Vector3(.439*side,h-.167,.448),Vector3(.103,.134,.023),nickel)
	case_b.box(Vector3(0,h*.45,.448),Vector3(.296,.163,.028),pewter)
	case_b.box(Vector3(0,h*.45,.461),Vector3(.247,.127,.019),shadow)
	case_b.box(Vector3(0,h*.45,.488),Vector3(.217,.038,.031),nickel)

func _crew_monitor(b,w:float,cue:String):
	b.box(Vector3(0,1.926,.118),Vector3(w+.104,w*.5625+.093,.148),dark,0,true,.042)
	b.quad(Vector3(0,1.925,.196),w,w*.5625,live)
	b.box(Vector3(0,1.905-w*.28125,.199),Vector3(w,.026,.024),pewter)
	b.letters(Vector3(0,2.191+w*.28125,.046),cue,.117,w,bronze,0,.157)
	b.box(Vector3(0,.431,.284),Vector3(w,.844,.53),band,0,true,.046)
	for i in 3:
		b.box(Vector3((i-1)*w*.324,.484,.56),Vector3(w*.324-.016,.684,.082),pearl)
	b.box(Vector3(0,.883,.313),Vector3(w+.108,.087,.639),pewter,0,false,.032)
	_microphone(b,Vector3(-w*.304,.926,.382),0.,true)
	_status(b,Vector3(w*.261,1.015,.408),.485,.24,.541)


func _bench(b,width:float):
	var n:=maxi(1,roundi(width/.917))
	var span:float=width/n
	b.box(Vector3(0,.074,0),Vector3(width-.174,.127,.687),pewter,0,true,.053)
	b.box(Vector3(0,.212,0),Vector3(width,.189,.906),mink,0,true,.091)
	b.box(Vector3(0,.335,-.086),Vector3(width,.144,.701),biscuit,0,true,.07)
	for i in n:
		var c:float=(i-(n-1)*.5)*span
		_formed(b,Vector3(c,.293,.083),Vector2(span-.013,span-.057),.159,.779,.013,.0,cashmere)
		_formed(b,Vector3(c,.349,-.249),Vector2(span-.005,span-.056),.591,.256,.049,.09,cashmere)
	for s:float in LEFT_RIGHT:
		_formed(b,Vector3(s*(width-.069)*.5,.242,.004),Vector2(.144,.113),.341,.837,.0,.0,biscuit)


func _hospitality(b):
	for x:float in [-4.697,-1.071]:
		_bench(b.group(Vector3(x,0,-2.214)),3.521)
		_race(b,Vector3(x,.046,-1.047),1.144,.362,.071,pewter)
		_race(b,Vector3(x,.237,-1.047),.988,.262,.391,champagne)
		_race(b,Vector3(x,.444,-1.047),1.756,.724,.083,pale_oak,true)
		_race(b,Vector3(x,.493,-1.047),1.732,.697,.022,pearl)
		_folio(b,Vector3(x+.367,.507,-1.023),.189)
	# Return counter and insulated urns opposite the dressing rooms.
	var c=b.group(Vector3(5.314,0,-2.339))
	c.box(Vector3(0,.5,0),Vector3(4.047,.961,.691),pearl,0,true,.055)
	c.box(Vector3(0,1.026,.011),Vector3(4.177,.09,.788),limestone,0,false,.033)
	c.box(Vector3(0,.903,.351),Vector3(3.982,.031,.02),honey)
	for q in 6:
		var x:float=(q-2.5)*.664
		c.box(Vector3(x,.481,.347),Vector3(.648,.735,.051),band)
		c.box(Vector3(x,.769,.388),Vector3(.196,.032,.028),champagne)
	c.box(Vector3(-1.127,1.375,-.023),Vector3(.966,.613,.461),nickel,0,false,.057)
	c.box(Vector3(-1.127,1.368,.18),Vector3(.844,.476,.119),shadow)
	for q:float in [-1.309,-.963]:
		c.cyl(Vector3(q,1.501,.258),.032,.103,pewter)
		c.cyl(Vector3(q,1.651,.243),.027,.043,honey)
		c.cyl(Vector3(q,1.242,.269),.057,.092,pearl)
	for i in 2:
		var x:float=-.093+i*.405
		c.cyl(Vector3(x,1.308,-.005),.127,.47,pewter)
		c.cyl(Vector3(x,1.559,-.005),.142,.046,shadow)
		c.cyl(Vector3(x,1.595,-.005),.048,.022,champagne)
		c.box(Vector3(x,1.388,.128),Vector3(.081,.062,.117),nickel)
	c.box(Vector3(1.33,1.081,0),Vector3(1.04,.022,.622),bronze)
	for i in 5:
		for j in 3:
			var p:=Vector3(.922+i*.199,1.092,.194*(j-1))
			c.cyl(p+Vector3.UP*.009,.082,.017,pearl,false,16)
			c.cyl(p+Vector3.UP*.084,.056,.115,pearl,false,16)
			c.cyl(p+Vector3.UP*.142,.047,.003,mink,false,16)
	_crew_monitor(b.group(Vector3(-.57,0,2.599),PI),3.604,"Stage left")
	_bench(b.group(Vector3(5.271,0,2.087),PI),3.262)
	b.art(Vector3(-3.124,1.937,-2.545),4.241,1.416,0,4)
	b.art(Vector3(5.484,1.922,2.359),2.344,1.453,PI,3)
	b.plant(Vector3(7.557,.022,-1.856),1.51)
	b.plant(Vector3(-7.206,.022,-1.741),1.683)


func _wardrobe(b):
	# A row of individual makeup stations. Each one has a lockable drawer,
	# a task light, an angled side mirror and an upholstered rotating stool.
	var mirror=tint(b,"chrome","b7c8cb",.31)
	var lamps=_lamp(b.root,"ffeed7",1.16)
	for i in 4:
		var x:float=(i-1.5)*2.237
		var g=b.group(Vector3(x,0,-2.615))
		g.box(Vector3(0,1.702,.081),Vector3(2.227,1.859,.149),band)
		g.box(Vector3(0,1.662,.164),Vector3(1.53,1.476,.052),champagne,0,false,.026)
		g.box(Vector3(0,1.662,.196),Vector3(1.475,1.427,.023),mirror,0,false,.019)
		g.box(Vector3(0,.693,.351),Vector3(2.208,.228,.666),band,0,true,.034)
		g.box(Vector3(0,.82,.351),Vector3(2.227,.064,.715),pearl,0,false,.026)
		g.box(Vector3(.755,.362,.341),Vector3(.586,.708,.606),pewter,0,true,.027)
		for j in 4:
			g.box(Vector3(.757,.164+j*.193,.664),Vector3(.517,.164,.075),pearl)
			g.box(Vector3(.757,.178+j*.193,.72),Vector3(.197,.022,.041),nickel)
		for s:float in LEFT_RIGHT:
			g.box(Vector3(s*.885,1.655,.1),Vector3(.152,1.55,.169),pewter,0,false,.059)
			for j in 7:
				g.ball(Vector3(.884*s,1.032+j*.207,.167),Vector3(.1,.1,.124),lamps)
		g.cyl(Vector3(-.123,.051,1.1),.239,.068,nickel,false,28)
		g.cyl(Vector3(-.123,.278,1.1),.051,.423,champagne,false,18)
		g.cyl(Vector3(-.123,.444,1.1),.217,.075,nickel,false,28)
		g.cyl(Vector3(-.123,.507,1.1),.242,.116,mink,true,40)
		for j in 5:
			var height:float=.089+.039*(j%3)
			g.cyl(Vector3(.378+j*.085,.859+.5*height,.407),.033,height,pewter if j%2 else bronze,false,10)
		_practical(b,Vector3(x,2.451,-1.31),.566,2.179)
	var closet=b.group(Vector3(3.046,0,2.229),PI)
	closet.box(Vector3(0,1.305,-.378),Vector3(6.336,2.61,.062),band)
	for x:float in [-3.148,0.,3.148]:
		closet.box(Vector3(x,1.304,0),Vector3(.084,2.604,.699),nickel,0,true)
	closet.box(Vector3(0,2.57,0),Vector3(6.371,.121,.74),pearl)
	closet.box(Vector3(0,2.497,.189),Vector3(6.219,.048,.073),lumens)
	closet.box(Vector3(0,.188,0),Vector3(6.296,.34,.71),band,0,true)
	closet.box(Vector3(0,2.157,0),Vector3(6.259,.045,.053),nickel)
	for i in 31:
		var x:float=(i-15.43)*.189
		if absf(x)<.124:continue
		var g=closet.group(Vector3(x,0,0),HALF)
		g.cyl(Vector3(0,2.068,0),.013,.184,nickel,false,8)
		var m=[flint,mink,biscuit,cashmere,flint,dark,pearl,mink][i%8]
		_formed(g,Vector3(0,.517+.081*sin(i*.948),0),Vector2(.632,.532),1.041,.139,.0,.0,m,.213,12)
		_formed(g,Vector3(0,1.463,0),Vector2(.572,.448),.419,.154,.0,.0,m,.47,12)
		_formed(g,Vector3(0,1.826,0),Vector2(.441,.204),.181,.129,.0,.0,m,.57,12)
		_formed(g,Vector3(0,1.923,0),Vector2(.215,.144),.097,.136,.0,.0,m,.4,12)
	_crew_monitor(b.group(Vector3(-5.923,0,2.601),PI),2.842,"Stage right")

func _practical(b,p:Vector3,energy:float,r:float):
	var light=b.light(p,Color("ffebd0"),energy,r)
	light.set_meta("crew",true)
	light.light_specular=.146


func _company_bays(b,s:float):
	# Outer edge of the raised stage opens onto independent support rooms.
	# Both keep a full-width central aisle behind the wing.
	var g=b.group(Vector3(s*30.924,STAGE,-40.64),-s*HALF)
	g.box(Vector3(0,-.141,-.146),Vector3(17.73,.282,5.511),sill,0,true)
	g.box(Vector3(0,.003,0),Vector3(17.274,.012,5.563),warm_carpet)
	g.box(Vector3(0,2.124,-2.787),Vector3(17.762,4.249,.193),limestone,0,true)
	g.box(Vector3(0,4.127,0),Vector3(17.774,.253,5.617),ceiling)
	for side:float in LEFT_RIGHT:
		var end=g.group(Vector3(side*8.635,0,0),-side*HALF)
		end.box(Vector3(0,2.127,-.071),Vector3(5.618,4.261,.241),band,0,true)
		end.box(Vector3(0,2.198,.069),Vector3(4.739,3.076,.164),biscuit)
		end.box(Vector3(0,.357,.156),Vector3(4.749,.72,.443),pearl,0,true,.035)
		end.box(Vector3(0,.754,.166),Vector3(4.826,.06,.491),nickel)
		end.box(Vector3(0,.805,.336),Vector3(4.735,.047,.112),honey)
		# Accented vertical joints lie inside the return of the cornice.
		for i in 13:
			end.box(Vector3((i-6)*.359,2.212,.155),Vector3(.016,2.851,.044),pewter)
		for item in [[.088,.176,.104,nickel],[3.565,.714,.394,band],[3.15,.067,.419,pewter],[3.111,.038,.361,honey]]:
			g.box(Vector3(0,item[0],side*(2.711-.5*item[2])),Vector3(17.347,item[1],item[2]),item[3])
		if side<0:
			for x:float in [-7.878,-5.073,-2.268,.537,3.342,6.147]:
				g.box(Vector3(x,1.584,-2.642),Vector3(.012,3.124,.103),bronze)
		g.box(Vector3(0,3.903,1.988*side),Vector3(17.525,.248,.551),pearl)
		g.box(Vector3(0,3.783,2.117*side),Vector3(17.452,.036,.072),lumens)
	for j in 6:
		var x:float=(j-2.5)*2.862
		g.box(Vector3(x,3.937,0),Vector3(.293,.162,3.551),pearl)
		g.box(Vector3(x,3.839,0),Vector3(.156,.037,3.435),lumens)
		_practical(g,Vector3(x,3.227,0),2.242,4.933)
	if s>0:_hospitality(g)
	else:_wardrobe(g)


func _crossover(b):
	var c=b.group(Vector3(0,STAGE,-47.333))
	c.box(Vector3(0,.001,0),Vector3(55.533,.02,4.683),warm_carpet)
	c.box(Vector3(0,2.013,-2.451),Vector3(55.563,4.039,.193),limestone,0,true)
	c.box(Vector3(0,3.988,.076),Vector3(55.582,.213,4.915),ceiling)
	c.box(Vector3(0,3.761,2.437),Vector3(55.563,.563,.182),pewter)
	c.box(Vector3(0,3.518,2.363),Vector3(55.563,.041,.071),lumens)
	for item in [[.133,.266,.097,nickel],[.287,.021,.088,honey],[2.831,.288,.132,flint],[2.712,.031,.029,pearl_light],[3.517,.727,.279,band],[3.102,.137,.324,pearl]]:
		c.box(Vector3(0,item[0],-2.356+.5*item[2]),Vector3(55.472,item[1],item[2]),item[3])
	for i in range(-8,9):
		var x:float=i*3.192
		c.box(Vector3(x,3.794,0),Vector3(.312,.178,4.836),pearl)
		c.box(Vector3(x,3.687,0),Vector3(.189,.034,4.479),lumens)
		c.box(Vector3(x+1.581,1.506,-2.322),Vector3(.032,2.392,.081),pewter)
		if i%2==0:_practical(c,Vector3(x,3.28,.228),2.188,6.487)
	for side:float in LEFT_RIGHT:
		for i in 4:
			var d=c.group(Vector3(side*(7.988+i*3.192),0,-2.199))
			d.box(Vector3(0,1.428,0),Vector3(2.91,2.379,.335),pewter,0,true,.035)
			for k in 4:
				var x:float=(k-1.5)*.711
				d.box(Vector3(x,1.433,.21),Vector3(.671,2.169,.111),flint if k<2 else pearl,0,false,.023)
				d.box(Vector3(x,1.954,.273),Vector3(.436,.313,.031),dark)
				d.quad(Vector3(x,1.954,.292),.409,.279,console_face)
				d.box(Vector3(x-.201,1.213,.31),Vector3(.026,.374,.066),champagne)
				for l in 9:
					d.box(Vector3(x,.449+.03*l,.264),Vector3(.458,.016,.03),pewter)
			d.letters(Vector3(.014,2.925,.017),"Dimmer   /   %02d"%(1+i if side<0 else 5+i),.111,2.674,pearl_light,0,.159)
		var sign:="Green room    >" if side>0 else "<    Dressing room"
		c.letters(Vector3(side*3.981,2.271,-2.34),sign,.151,3.992,bronze,0,.125)
		c.letters(Vector3(side*3.981,1.951,-2.34),"Stage left" if side>0 else "Stage right",.117,2.211,shadow,0,.124)
		c.box(Vector3(side*3.897,1.698,-2.299),Vector3(3.783,.048,.131),champagne)
	_crew_monitor(c.group(Vector3(0,0,-2.258)),2.739,"Crossover")

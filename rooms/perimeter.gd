extends "res://rooms/elevation.gd"
## North and west daylit façades. Clerestories, occupied upper floors and
## the bays below them each have their own sill and cornice line.
func build(b):
	start(b)
	_north()
	_west()
	_east()
	_great_hall()

func _north():
	var lower=[
		[-68.5,2.201,4.131,2.673],[-62.5,2.201,4.131,2.673],
		[-51.,2.273,6.592,2.589]]
	var l1=[[-68.5,8.77,4.537,2.768],[-30.02,9.008,3.446,1.994],[-19.98,9.008,3.446,1.994]]
	var left=wall("N",-19.286,-71.739,-26.218,-.066,5.988,lower,2.439,.34)
	wall("N",-19.286,-71.739,-14.089,5.988,11.834,l1,2.427,.34)
	# The eastern office bay is set back from the edge of the classroom
	# beneath it, creating a planted terrace on top of the classroom.
	wall("N",-19.286,25.959,71.739,-.066,5.988,[[29.98,2.488,3.446,1.994],[40.02,2.488,3.446,1.994]],2.456)
	wall("N",-13.278,25.946,39.34,5.003,11.705,
		[[31.175,8.849,3.101,2.562],[36.825,8.849,3.101,2.562]],2.35)
	wall("W",39.363,-19.561,-13.258,5.192,11.591)
	wall("E",25.875,-19.36,-13.257,5.177,11.594)
	var east=wall("N",-19.286,39.303,71.739,5.988,11.789,
		[[42.24,8.863,3.777,2.632],[62.26,8.863,3.777,2.632],[68.355,8.79,4.44,2.639]],2.471,.34)
	for j in range(5):
		pier(east,55.521-(46.715+j*3.228),6.187,11.49,.51,.419,false)
	for i in range(3):
		blades(east,55.521-(48.329+i*3.228),8.814,2.136,4.134,7,-1.)
	# Only three whole bays end before the bookshop return. A fourth set
	# of louvers here would project through the course room's cinema door.
	var pitch=(43.2-26.733)/3.
	for i in 3:
		var x=-48.9785+43.2-i*pitch
		if i>0:pier(left,x,.457,5.722,.422,.42,false)
		blades(left,x-pitch*.5,2.988,3.741,2.988,11,.731,stone)
	for signum in [-1,1]:
		var a=-72. if signum<0 else 25.955
		var c=-26.357 if signum<0 else 71.984
		band("N",-19.286,a,c,5.964,false,1.043)
		var root=face("N",-19.286)
		for x in ([-71.35,-59.18,-43.2,-34.618,-26.733] if signum<0 else [26.544,35.,43.27,51.65,59.14,71.385]):
			pier(root,-x,.49,5.761,.55,.456)
	# West and east electronics wings terminate in a chamfered return
	# and share the same height datum as the entrance crown.
	wall("N",-19.286,-71.739,-58.246,11.834,17.127,
		[[-68.0235,14.2065,3.789,2.469,"single"],[-61.5425,14.2065,3.225,2.469,"single"]],2.65,.34)
	wall("N",-19.286,47.276,71.739,11.789,17.127,
		[[50.5185,14.2065,3.703,2.469,"single"],[54.8035,14.2065,4.047,2.469,"single"],[67.5265,14.2065,4.273,2.469,"single"]],2.065,.34)
	for ends in [[-72.,-58.192],[47.012,71.983]]:
		band("N",-19.286,ends[0],ends[1],11.664)
		band("N",-19.286,ends[0],ends[1],16.89,true,1.321)
	var high=face("N",-19.286)
	blades(high,-61.03,14.265,6.597,3.791,17,-1.)
	# The smaller west and east projections below the two apartment wings.
	var shop=wall("N",-35.794,-26.362,-14.082,-.051,4.987,[],2.016)
	wall("W",-26.252,-35.927,-23.551,-.051,4.99,[],2.07)
	wall("W",-26.252,-23.62,-19.225,-.051,4.99,[[-21.31,2.2865,2.752,2.469,"single"]],0.,.312)
	band("N",-35.794,-26.89,-14.022,4.816,false,1.11)
	band("W",-26.252,-36.29,-19.335,4.816)
	for j in [-1.,1.]:
		pier(shop,j*5.551,.415,4.643,.541,.473)
		blades(shop,j*4.228,2.311,1.71,3.025,6,j,stone)
	shop.letters(v(0,2.672,.441),"Bookshop",.239,5.631,"sign",0,.269)
	shop.letters(v(0,2.129,.439),"Library court",.114,4.455,"sign",0,.26)
	wall("N",-22.454,14.063,25.911,-.035,5.054,[[17.889,2.28,5.57,2.77]],2.391)
	wall("E",25.909,-22.593,-19.279,-.03,5.053)
	wall("N",-22.454,14.063,25.911,5.054,11.604,[],2.369)
	wall("E",25.909,-22.593,-19.251,5.054,11.604)
	for y in [4.854,11.479]:
		band("N",-22.454,14.09,26.41,y)
		band("E",25.909,-22.92,-19.26,y)
	blades(face("N",-22.454),-20.29,8.277,9.46,4.576,23,1.,stone)
	# Bring the underside of the Watch wing all the way back to Office II.
	# From the window the unlined gap exposed the boardroom carpet above.
	soffit(25.901,-19.277,39.462,-13.252,11.369)
	band("N",-19.306,25.93,39.398,11.549,false,.316)
	# The gallery beneath the north office suite.
	_apse()
	_bridges()
	# Leave an aperture for the World Table cupola. Its opening straddles
	# the seam between the central block and the projecting northern bay.
	preload("res://rooms/office_skylight.gd").roof(self)
	cap(13.82,-11.72,23.66,3.275,16.921)
	cap(23.66,-19.419,71.875,3.275,16.921)
	var crown=base.group(v(18.74,16.869,-16.64))
	crown.arc(U*.553,4.76,5.043,1.165,0.,TAU,stone)
	crown.arc(U*1.131,4.76,5.137,.177,0.,TAU,pearl)
	for i in 18:
		var a=i*PI/36.
		var c=(i+1.)*PI/36.
		var start=1.22+sin(a)*2.243
		var finish=1.22+sin(c)*2.243
		crown.arc(U*((start+finish)*.5),maxf(.001,4.848*cos(c)-.074),4.891*cos(a),finish-start+.024,0.,TAU,"chrome")
	cap(-58.091,-31.39,-28.,-19.38,16.923)
	cap(28.155,-31.14,47.083,-19.38,16.93)
	cap(13.82,-24.679,23.66,-21.56,16.938)
	cap(23.66,-24.679,26.98,-19.378,16.938)
	cap(-10.686,-26.277,10.69,-24.673,16.933)
	cap(-26.45,-35.846,-14.087,-19.306,4.766)

func _apse():
	# Reuse the real stepped and curved lobby transoms from the opposite
	# side. The outward-facing lamination supplies sky reflections only.
	var g=face("N",-36.661)
	for s in [-1.,1.]:
		var side=face("W" if s<0 else "E",s*14.106)
		if s<0:
			wall("W",-14.106,-36.986,-19.368,5.019,11.665,[],2.492)
			wall("W",-14.106,-36.986,-35.735,-.053,5.08)
		else:
			wall("E",14.106,-36.986,-22.477,-.053,11.665,[],2.469)
		for x in [8.456,13.936]:
			pier(g,s*x,.123,11.512,.979,.736)
		band("W" if s<0 else "E",s*14.106,-37.574,-24.62,11.394,true)
		for j in 5:
			var p=(-35.638+2.584*j)*-s
			pier(side,p,5.094 if s<0 else .343,11.169,.348,.513,false)
	for y in [.531,10.731,11.366]:band("N",-36.787,-14.711,14.711,y,y>11.,1.134)
	for cut in [[0.,16.121,9],[11.205,4.521,3],[-11.205,4.521,3]]:
		var q=g.group(X*cut[0])
		q.quad(v(0.,5.518,.39),cut[1]-.022,9.414,film)
		for j in range(1,cut[2]):
			var x=(float(j)/cut[2]-.5)*cut[1]
			q.box(v(x,5.511,.414),v(.083,9.66,.249),graphite)
			q.box(v(x,5.511,.539),v(.033,9.647,.021),brass)
		for y in [3.431,6.412,8.912]:q.box(v(0,y,.412),v(cut[1],.067,.134),graphite)
	for s in [-1.,1.]:
		var pos=10.719*s
		var a=-26.847 if s<0 else 10.644
		var b=-10.644 if s<0 else 26.847
		var window=[-16.24,14.173,3.249,2.484] if s<0 else [15.422,14.491,5.094,2.279]
		var suite=wall("N",-24.601,a,b,11.438,17.107,[window],2.461)
		wall("W" if s<0 else "E",26.851*s,-24.819,-19.385,11.462,17.122)
		band("N",-24.601,a-.24,b+.24,11.646)
		band("N",-24.601,a-.24,b+.24,16.906,true)
		soffit(-26.915 if s<0 else 14.781,-24.65,-14.865 if s<0 else 26.922,-19.506,11.387)
		for k in [-1.,1.]:
			pier(suite,k*7.491,11.832,16.708,.392,.464,false)
		blades(suite,-4.474*s,14.237,4.512,3.783,11,-s,stone)
		wall("W" if s<0 else "E",pos,-26.215,-24.652,11.621,17.142)
	var office=wall("N",-26.167,-10.788,10.788,11.605,17.135,[[7.861,14.158,3.961,2.341]],2.386)
	band("N",-26.167,-11.199,11.199,16.915,true)
	band("N",-26.167,-11.199,11.199,11.781)
	for x in [-3.977,4.042,10.151]:pier(office,x,11.937,16.715,.477,.374)
	blades(office,7.01,14.319,4.756,3.78,13,-1.,stone)
	office.logo(v(0,14.328,.442),1.95)
	for s in [-1.,1.]:
		for j in range(-4,5):office.box(v(2.553*s,14.325+.207*j,.487),v(2.053,.078,.128),pearl)

func _bridges():
	for s in [-1.,1.]:
		var a=-58.103 if s<0 else 28.123
		var b=-27.871 if s<0 else 47.22
		var z=-31.36 if s<0 else -31.127
		var cuts=[[-43.,14.213,4.091,2.264]] if s<0 else [[30.809,14.215,3.584,3.15],[44.441,14.215,3.584,3.15]]
		var wing=wall("N",z,a,b,11.485,17.148,cuts,2.601)
		wall("W",a,z-.134,-19.325,11.482,17.156,[],3.041)
		wall("E",b,z-.134,-19.325,11.482,17.156,[],3.041)
		band("N",z,a-.392,b+.392,11.533)
		band("N",z,a-.392,b+.392,16.896,true,1.413)
		for axis in [a,b]:
			var side="W" if axis==a else "E"
			band(side,axis,z-.501,-19.208,16.896,true,1.254)
			band(side,axis,z-.502,-19.219,11.533)
		var q=soffit(a,z,b,-19.279,11.369)
		for j in (5 if s<0 else 4):
			var frac=float(j)/(4. if s<0 else 3.)
			var x=lerpf(a+.861,b-.861,frac)
			column(x,z+1.131,11.378,.43)
			q.spot(v(x-(a+b)*.5,-.669,-3.281),v(x-(a+b)*.5,-9.942,-4.771),WARM,6.17,11.917,24.)
			if (s<0 and j!=2) or (s>0 and j in [1,2]):pier(wing,(a+b)*.5-x,11.749,16.704,.442,.51,false)
		if s>0:blades(wing,0.,14.239,4.738,3.541,13,-1.)
		else:
			for k in [-1,1]:blades(wing,k*7.667,14.171,4.417,3.732,11,k,stone)

func _west():
	# Glazing is measured from the intermediate landings, clear of the
	# flights and the lower guard. The basement has a solid retaining wall.
	var slots=[]
	for s in [-1.,1.]:
		for floor in [3.26,9.22]:
			slots.append([s*2.139,floor+2.522,1.576,3.652,"single"])
	var end=wall("W",-88.128,-3.573,3.573,0.,17.096,slots,2.407)
	for z in [-1.044,1.044]:pier(end,z,.486,16.819,.298,.461)
	for j in range(-5,6):
		end.box(v(0,8.652+.128*j,.448),v(1.703,.054,.134),pearl)
	end.letters(v(0,7.873,.434),"West stair",.104,1.583,"sign",0,.182)
	blades(end,0.,2.147,5.964,3.236,23,1.,stone)
	blades(end,0.,15.137,5.964,2.514,23,-1.,stone)
	band("W",-88.128,-3.989,3.989,16.926,true)
	for s in [-1.,1.]:
		var dir="S" if s>0 else "N"
		var q=wall(dir,s*3.561,-88.179,-71.67,.0,17.182,[],2.326)
		for x in range(-2,3):pier(q,x*3.772,.454,16.761,.429,.599,x%2==0)
		for j in range(-2,2):
			blades(q,(j+.5)*3.772,8.054,2.639,13.637,8,s,stone)
		band(dir,s*3.561,-88.649,-71.567,16.897,true)
		for h in [5.86,11.642]:band(dir,s*3.561,-88.178,-71.699,h,false,.51)
	cap(-88.179,-3.576,-71.635,3.571,16.906)
	var north=wall("W",-71.703,-19.41,-3.585,-.026,17.091,
		[[-11.17,8.731,3.537,2.552],[-13.509,14.2065,6.15,2.469,"single"]],2.31,.32)
	var windows=[]
	for i in range(-2,3):
		var z=16.12+i*4.88
		windows.append([z,2.207,3.727,3.187])
		windows.append([z,8.727,3.727,2.91])
	for i in 6:windows.append([6.12+i*4.,18.785,2.58,1.91,"single"])
	var south=wall("W",-71.703,3.571,29.21,-.057,21.041,windows,2.418,.27)
	for a in [[-19.629,-3.571,16.897],[3.561,29.545,20.912]]:
		for y in [5.873,11.613,a[2]]:band("W",-71.703,a[0],a[1],y,y==a[2],1.13)
	for j in range(-2,3):
		var z=16.12+j*4.88
		if j>-2:pier(south,z-2.44-16.3905,.471,11.422,.489,.633)
		blades(south,z-16.3905,14.383,3.661,3.354,9,1.,stone)
	band("W",-71.703,3.629,29.5,16.939)
	# Keep the last brise-soleil inside its façade bay. Its previous half
	# pitch ran through the letter G on the inner face of the stair tower.
	for i in range(-1,2):
		if i!=1:pier(north,(i+.5)*5.275,.478,5.711,.476,.624)
		blades(north,i*5.275,3.174,3.574,3.756,9,-1.,stone)
	# Paired double-height landings at the two gallery ends.
	wall("S",29.107,-71.782,-67.388,-.067,11.578,
		[[-69.5,2.217,2.868,2.845],[-69.5,8.737,2.868,2.845]],0.,.21)
	# No outer skin along the common wall behind the private passage.
	wall("S",29.11,-71.759,-59.13,11.572,16.542,[],2.338)
	var wing=wall("S",29.11,-71.759,-42.238,16.542,21.114,
		[[-68.61,18.19,2.46,3.1,"single"],[-45.39,18.19,2.46,3.1,"single"]],2.338,.189)
	for x in [-9.338,9.338]:
		pier(wing,x,17.111,20.711,.655,.591)
		blades(wing,x*.69,18.909,3.884,2.576,11,signf(x),stone)
	band("S",29.11,-72.178,-42.236,20.937,true)
	band("S",29.11,-72.178,-42.236,11.654)
	# Set the chamber back from the front of the raised retreat. The north
	# wall rises above the ordinary Watch height at the promenade.
	wall("N",3.132,-71.699,-42.332,16.919,21.052,[],2.889)
	wall("E",-42.331,3.133,29.177,16.901,21.041,[],2.794)
	band("E",-42.331,3.0,29.45,20.937,true)
	band("N",3.132,-72.168,-42.091,20.937,true)
	cap(-71.768,3.204,-42.288,29.174,20.943)
	# The old ceremonial room's three-panel screens are real south-facing
	# windows below the new, structurally independent loggia.
	wall("S",29.089,-67.407,-42.72,-.076,11.61,
		[[-62.6345,4.58,8.731,7.852,"single"],[-47.3655,4.58,8.731,7.852,"single"]])
	band("S",29.089,-67.441,-42.709,9.809,false,.763)
	for s in [-1,1]:
		for j in [1,2]:
			base.box(v(-55+s*(3.269+j*2.91033),4.583,29.317),v(.052,7.89,.169),graphite)
	wall("E",-42.958,21.28,29.234,-.027,6.323,[],2.739)
	# Return the cladding around W07 and its case store without covering
	# either of the two high ceremonial windows.
	var retreat=wall("S",43.469,-59.174,-42.371,11.472,17.059,[],2.421)
	wall("W",-59.117,38.976,43.466,11.441,17.113,[],2.327)
	wall("E",-42.337,34.031,43.487,11.448,17.117,[],2.386)
	wall("W",-67.066,29.479,39.06,11.48,17.109,[],2.45)
	wall("S",39.038,-67.082,-59.05,11.484,17.109,[],2.546)
	var bays=[["S",43.469,-59.553,-42.155],["E",-42.337,34.031,43.901],["W",-59.117,39.089,43.836],["W",-67.066,29.375,39.471],["S",39.038,-67.504,-59.141]]
	for side in bays:
		for y in [11.552,16.891]:band(side[0],side[1],side[2],side[3],y,y>15.,1.118)
	for j in range(-1,2):
		pier(retreat,j*5.526,11.781,16.696,.568,.652)
		for side in [-1.,1.]:blades(retreat,j*5.526+side*1.436,14.219,1.771,3.091,6,side,stone)
	cap(-59.12,29.13,-42.286,43.518,16.936)
	cap(-67.092,29.38,-59.10,39.075,16.936)
	soffit(-59.261,29.151,-42.261,43.623,11.366)
	soffit(-67.219,29.359,-59.261,39.267,11.361)
	for x in [-58.369,-50.766,-43.268]:column(x,42.35,11.371,.527)
	for x in [-66.171,-59.838]:column(x,37.951,11.372,.454)
	for x in [-58.29,-43.388]:column(x,31.661,11.372,.477)

func _east():
	wall("E",71.652,-19.445,-10.297,0.,4.99,[],2.593)
	var q=wall("E",71.652,-19.445,-8.756,4.99,17.125,
		[[-15.88,8.84,3.713,2.617],[-11.259,8.841,4.07,2.617],[-13.491,14.2065,6.15,2.469,"single"]],2.124,.252)
	wall("E",71.652,-8.756,3.329,4.898,17.124,[],2.448)
	for y in [5.611,11.647,16.883]:band("E",71.652,-19.899,3.202,y,y>16.)
	# The wardrobe projects a single storey, with an open setback overhead.
	wall("N",-10.312,71.584,82.666,.0,4.922,[],2.181)
	wall("E",82.659,-10.396,-3.21,.0,4.931,[],2.083)
	wall("N",-3.185,82.548,85.114,.0,4.9)
	wall("E",85.077,-3.382,3.18,.0,4.921,[],2.194)
	for i in [["N",-10.312,71.75,83.017],["E",82.659,-10.839,-3.271],["N",-3.185,82.986,85.219],["E",85.077,-3.538,3.117]]:
		band(i[0],i[1],i[2],i[3],4.846,true)
	cap(71.86,-10.38,82.699,3.31,4.824)
	cap(82.683,-3.255,85.19,3.182,4.841)
	blades(q,.082,2.876,6.749,3.563,18,-1.,stone)
	blades(face("E",71.652),2.624,11.382,7.348,9.413,21,1.)
	for z in [-18.841,-8.711,1.989]:pier(face("E",71.652),-z,5.773,16.633,.524,.625)

func _great_hall():
	# The black-box theatre needs no false windows. Faceted acoustic ribs,
	# bronze fins and amber recesses give every elevation depth at night.
	for row in [["N",3.057,85.101,112.181,0.],["N",3.061,71.824,85.101,4.921],
			["N",3.049,43.722,71.824,17.127],["W",43.941,34.209,103.347,.0],
			["E",112.032,3.064,103.365,.0],["S",103.351,43.888,112.108,.0]]:
		var dir=row[0]
		var axis=row[1]
		var a=row[2]
		var b=row[3]
		var foot=row[4]
		var g=wall(dir,axis,a,b,foot,35.293,[],3.051)
		var w=b-a
		var n=maxi(2,roundi(w/7.16))
		var bay=w/n
		for j in n:
			var x=(j+.5-n*.5)*bay
			var q=g.group(v(x,0,.436))
			if foot<5.:
				if foot<1.:
					q.box(v(0,3.039,.104),v(bay-.5,4.945,.226),pearl,0,false,.069)
					for k in range(-3,4):
						q.box(v(0,1.46+k*.153,.237),v(bay-.52,.038,.057),stone)
					q.box(v(0,5.143,.259),v(bay-1.097,.026,.053),EDGE)
				for k in [-1,1]:
					var tilt=k*.108
					var p=v(k*bay*.236,11.294,.281)
					q.box(p,v(bay*.471,10.207,.363),stone,tilt,false,.036)
					q.box(p+v(k*bay*.226,0,.071),v(.059,10.016,.281),brass,tilt)
				q.box(v(0,11.418,.632),v(.155,9.378,.123),graphite)
				q.box(v(0,11.418,.701),v(.057,8.459,.029),EDGE)
			for k in range(5):
				var angle=.207+.224*sin((k+j*5)*.286)
				var t=q.group(v((k-2)*bay*.171,25.886,.603),angle)
				t.box(Vector3.ZERO,v(bay*.118,15.684,.824),stone,0,false,.061)
				t.box(v(-bay*.057,.0,.398),v(.067,15.424,.111),brass)
			if j+1<n:pier(g,x+bay*.5,maxf(foot+.1,.533),34.781,.683,.819,j%2==0)
		for y in [5.899,16.911,34.987]:
			if y>foot:band(dir,axis,a-.376,b+.376,y,y>34.,1.786 if y>34. else 1.109)
		for j in range(0,n,2):
			if foot>.5:continue
			q_lamp(g,(j+.5-n*.5)*bay)
	cap(43.911,3.163,112.122,103.395,35.022)
	# West cheek above the gallery connection, entirely behind the foyer.
	wall("W",43.904,3.138,34.235,17.124,35.047,[],3.166)
	band("W",43.904,3.044,34.215,34.987,true)
	for i in 4:blades(face("W",43.914),6.992+i*7.752,25.852,6.144,14.813,9,-1.,stone)

func q_lamp(g,x):
	g.box(v(x,5.284,.716),v(.674,.103,.298),graphite)
	g.box(v(x,5.231,.733),v(.575,.021,.195),"glow")
	g.spot(v(x,5.032,1.061),v(x,.066,.509),WARM,4.331,7.61,42.)

extends RefCounted
## Actual common ground beyond the north-facing glass. A raised terrace sits
## over the double height room, with two lower roof gardens over the wings.
const G=preload("res://rooms/garden.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WARM=Color(1.,.869,.649)
var nursery=G.new()
var lawn:ShaderMaterial
var water:ShaderMaterial

func build(b):
	lawn=nursery._material("lawn")
	water=nursery._material("water")
	b.box(Vector3(0,-.216,-77.7),Vector3(205,.399,132),lawn)
	# Wrap the boundaries well behind the closer trees.
	preload("res://rooms/range.gd").plant(b,-67.,-1.)
	for j in range(-11,12):
		var p=Vector3(8.654*j,-.18,-65.-4.38*cos(j*3.284))
		var h=14.7+3.622*sin(j*2.468)
		nursery._foliage(b,"thicket",p,Vector3(14.12,h,12.102),j*2.071)
	for x in [-82.,82.]:
		for i in 6:
			nursery._foliage(b,"thicket",Vector3(x,-.11,-21.941-i*8.24),Vector3(15.,12.4+sin(i*1.51)*2.74,13.61),i*2.3)
	# The north water garden extends the centreline of the fountain.
	b.box(Vector3(0,.023,-38.746),Vector3(146,.079,2.94),"stone")
	b.box(Vector3(0,.079,-40.092),Vector3(145.7,.072,.331),"ivory")
	b.box(Vector3(0,.034,-47.005),Vector3(4.496,.157,14.563),"stone")
	b.box(Vector3(0,.128,-47.005),Vector3(4.121,.043,14.236),water)
	for s in [-1,1]:
		b.box(Vector3(s*3.767,.021,-47.12),Vector3(2.954,.088,14.243),"stone")
		b.box(Vector3(s*2.247,.14,-47.09),Vector3(.145,.123,14.335),"ivory")
		for i in 6:
			var pt=Vector3(s*2.311,.169,-40.685-2.55*i)
			b.cyl(pt+Y*.267,.054,.539,"bronze",false,14)
			b.cyl(pt+Y*.566,.061,.138,"glow",false,14)
		for k in range(8):
			var p=Vector3(s*(6.566+8.232*k),-.021,-44.298-1.3*cos(k*2.99))
			nursery.tree(b,p,8.94+sin(k*1.7)*1.82,2 if k%2==0 else 0)
			nursery.tree(b,Vector3(p.x+s*3.47,-.01,-54.-sin(k)*2.),10.+cos(k*2.1)*3.62,1 if k%3==0 else 0)
			nursery._foliage(b,"hedge",p+Z*2.24,Vector3(6.881,.854,1.03),0)
			if k<3:
				var q=Vector3(6.7*s,.102,-40.999-4.622*k)
				_bollard(b,q-X*.646*s)
				nursery._foliage(b,"cypress",q,Vector3(4.363,4.762,4.249),.14*k)
			for i in 4:
				var q=Vector3(s*(4.764+2.016*i+8.232*k),0.,-40.915)
				nursery._foliage(b, "azalea" if k%2==0 else "snowbell",q,Vector3(1.274,.749,1.113),k*1.73+i)
		# Open parterres seen through reading room, classroom and tea windows.
		for k in range(6):
			var p=Vector3(s*(19.308+7.794*k),-.02,-31.148+cos(k*2.478)*1.913)
			if s<0 and k<2:continue
			nursery.tree(b,p,7.144+cos(k*2.12)*1.452,2 if k%3==0 else 1)
			var a=Vector3(p.x,0.,-27.638)
			nursery._foliage(b,"hedge",a,Vector3(6.291,.948,1.073),0.)
			for j in 6:
				nursery._foliage(b,"snowbell" if j%2==0 else "azalea",a+Vector3((j-2.5)*1.02,0,.768),Vector3(1.17,.634,1.24),j*1.612)
			if k in [0,2,4]:_bollard(b,a+Vector3(-3.145,0.,1.368))
			if k>0:
				nursery._foliage(b,"cypress",Vector3(p.x+3.55,0,-24.34),Vector3(5.86,4.55+.361*k,5.941),k*2.11)
		b.box(Vector3(45.72 if s>0 else -51.67,.011,-25.294),Vector3(62.164 if s>0 else 50.264,.06,1.561),"stone")
		# Under the upper-storey projections, the underside, parapet, and
		# neighbouring side elevations meet along the actual room boundaries.
		b.box(Vector3(s*14.164,8.04,-29.865),Vector3(.093,6.78,14.406),"stone")
		b.box(Vector3(s*14.32,11.124,-29.84),Vector3(.246,.381,14.328),"ivory")
		for k in 6:
			var p=Vector3(s*14.307,8.034,-23.426-2.632*k)
			b.box(p,Vector3(.238,6.741,.156),"bronze")
			b.box(p+X*.122*s,Vector3(.044,6.597,.051),"goldlight")
	# The roof of the atrium is visible from the WEARD suite. The gallery
	# below is fully enclosed, so planting can line the actual roof edge.
	_roof(b,Vector3(0.,11.629,-31.796),28.504,11.187)
	_roof(b,Vector3(-20.312,4.949,-29.914),11.995,12.541)
	_roof(b,Vector3(35.,4.982,-16.237),16.033,6.336)
	# Soffit details on overhanging levels facing the planted courts.
	for row in [[-43.,-25.342,30.,11.572,11.931],[18.741,-21.895,16.041,11.631,5.331],[-18.741,-21.895,16.041,11.631,5.331]]:
		var p=Vector3(row[0],row[3],row[1])
		b.box(p,Vector3(row[2],.196,row[4]),"stone")
		b.box(p-Z*(row[4]*.5),Vector3(row[2],.137,.132),"chrome")
		b.box(p-Z*(row[4]*.5-.179)-Y*.107,Vector3(row[2]-.15,.031,.083),"goldlight")

	# Where upper floors cantilever over a lower window, close the
	# adjoining gables as well as the underside of the floor.
	for s in [-1.,1.]:
		b.box(Vector3(s*26.842,14.195,-21.942),Vector3(.162,5.212,5.421),"stone")
		b.box(Vector3(s*26.909,14.193,-24.536),Vector3(.137,5.152,.166),"bronze")
		var x=-43.+s*15.061
		b.box(Vector3(x,14.13,-25.347),Vector3(.179,5.329,12.042),"stone")
		b.box(Vector3(x,14.141,-31.391),Vector3(.144,5.342,.118),"bronze")
		var wall=Vector3(-43.+s*8.496,14.168,-31.475)
		b.box(wall,Vector3(12.893,5.42,.178),"stone")
	for row in [[12.192,1.765],[16.126,1.593]]:
		b.box(Vector3(-43.,row[0],-31.478),Vector3(4.114,row[1],.179),"stone")
	# Folded supports follow the division between the classrooms.
	for x in [-57.18,-42.913,-34.732,-28.991,26.347]:
		var z=-28.537 if x<0 else -23.821
		if x<0 and x> -36:continue
		b.box(Vector3(x,5.771,z),Vector3(.54,11.582,.861),"stone",0,false,.059)
		b.box(Vector3(x,5.769,z-.417),Vector3(.071,11.533,.093),"brass")

func _bollard(b,p):
	b.cyl(p+Y*.371,.068,.752,"bronze",false,16)
	b.cyl(p+Y*.808,.077,.153,"glow",false,16)
	b.cyl(p+Y*.905,.082,.041,"brass",false,16)
	b.light(p+Y*.949,WARM,2.252,5.84)

func _roof(b,p,w:float,d:float):
	var g=b.group(p)
	g.box(-Y*.088,Vector3(w,.196,d),"stone")
	g.box(Y*.013,Vector3(w-.341,.02,d-.325),"#aeab9f")
	var edge=Z*(-d*.5+.07)
	g.box(edge+Y*.231,Vector3(w,.507,.177),"stone")
	g.box(edge+Y*.493,Vector3(w+.111,.061,.246),"ivory",0,false,.018)
	g.box(edge+Y*.186+Z*.612,Vector3(w-.414,.353,.981),"#716957")
	g.box(edge+Y*.219+Z*1.126,Vector3(w-.227,.407,.082),"stone")
	for i in floori(w):
		var a=edge+Vector3(i+.5-floori(w)*.5,.367,.672)
		nursery._foliage(g,"grass" if i%3==0 else "snowbell",a,Vector3(1.074,.438+.108*sin(i),1.087),i*2.071)
	for s in [-1,1]:
		g.box(Vector3((w*.5-.044)*s,.123,0),Vector3(.184,.269,d),"stone")

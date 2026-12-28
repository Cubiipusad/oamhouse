extends "res://rooms/wing.gd"
## Clerks' returns. The south windows and the long sides of the record desks
## leave one continuous aisle between both doors to the Council chamber.
const INDEX=["Minutes","Motions","Resolutions","Register"]
const DESK=[-7.49,-2.18,2.68,7.903]

func furnish(b,_id):
	# Council is rotated in the plan. Its local -Z openings are at world
	# 19.88 and 42.12. The right return takes up 17cm of the second jamb.
	var cuts=[[-10.78,1.395,3.35],[11.375,1.211,3.35]]
	shell(b,"tile",{"N":cuts},{"S":[[-7.543,4.447,2.272,2.692],[-2.286,4.484,2.272,2.692],
		[2.837,4.421,2.272,2.692],[7.981,4.338,2.272,2.692]]})
	for aperture in cuts:
		bridge(b,aperture[0],-2.254,aperture[1],.511,0.,3.35)
		b.downlight(v(aperture[0],4.595,-1.196),.086)
	# A luminous suspended frieze above the raised writing rail echoes
	# the lower oval over the seven presiding chairs.
	_canopy(b,.251,0,19.917,2.351,4.168)
	for i in 4:
		var x=DESK[i]
		_record_bay(b,x,i)
		if i==0 or i==3:_session_ledges(b,x,i)
		else:_discussion(b,x,i)
	for x in [-4.968,.247,5.419]:
		var g=b.group(v(x,0,1.982),PI)
		pier(g,0,.125)
		g.box(v(0,.411,.636),v(.569,.761,.746),"stone",0,true,.086)
		g.box(v(0,.803,.636),v(.616,.071,.783),"ivory",0,false,.031)
		g.box(v(0,.736,.636),v(.592,.036,.756),"brass",0,false,.017)
		g.lamp(v(0,.844,.568))
		b.downlight(v(x,4.158,.459),.085)
	for s in SIDES:
		var g=b.group(v(s*12.056,0,.17),-s*HALF)
		g.art(v(0,1.967,.029),2.168,1.693,0.,3 if s<0 else 5)
		g.downlight(v(0,4.59,.794),.071)
		g.spot(v(0,4.49,.794),v(0,1.792,.089),MILK,1.433,4.931,32.)
	light_grid(b,23.743,b.d,6,1,Vector3.ZERO,1.545)


func _record_bay(b,x,i):
	var g=b.group(v(x,0,-1.937))
	# Pull-out cases with inset label windows and catalogue rails.
	_cred(g,v(0,0,.359),4.334,0.,"stone","tile")
	g.box(v(0,1.777,.112),v(4.321,1.862,.223),"bronze",0,false,.016)
	for col in 6:
		for row in 4:
			var p=v((col-2.5)*.709,.976+(row+.33)*.447,.238)
			g.box(p,v(.689,.424,.107),"ivory",0,false,.016)
			g.box(p+v(0,.049,.067),v(.232,.091,.027),"brass",0,false,.012)
			g.box(p+v(0,.049,.084),v(.211,.063,.012),"plaster")
			g.box(p+v(0,.048,.092),v(.128,.013,.006),"bronze")
			g.box(p+v(0,-.074,.089),v(.193,.023,.067),"bronze",0,false,.009)
	for side in SIDES:
		g.box(v(2.159*side,2.051,.294),v(.113,2.373,.52),"ivory",0,false,.031)
		g.box(v(2.159*side,2.051,.563),v(.027,2.382,.022),"brass")
	g.box(v(0,2.961,.227),v(4.387,.512,.417),"stone",0,false,.034)
	g.letters(v(0,2.958,.449),INDEX[i],.137,3.771,"sign",0.,.136)
	g.box(v(0,2.701,.376),v(4.263,.041,.154),"bronze")
	g.box(v(0,2.666,.398),v(4.204,.031,.052),HONEY)
	_folio(g,v(-1.414,.868,.516),i)
	_open_volume(g,v(.664,.862,.524),i)
	for s in SIDES:
		g.downlight(v(s*1.199,4.158,1.503),.076)
		g.spot(v(s*1.198,4.057,1.495),v(s*.951,1.942,.336),MILK,1.281,4.891,33.)


func _open_volume(b,p,i):
	# Individually pitched leaves and a cloth hinge, kept small enough
	# to stay on the usable depth in front of the cases.
	var g=b.group(p,(.026*i)-.05)
	g.box(v(0,.019,0),v(.441,.034,.283),GRASS if i%2==0 else "leather",0,false,.009)
	for s in SIDES:
		var q=g.group(v(.105*s,.052,.0))
		q.rotation.z=-.064*s
		q.xf=g.xf*q.transform
		q.box(Vector3.ZERO,v(.204,.035,.268),"ivory",0,false,.009)
		for j in 8:
			var width=.119 if j==0 else (.078 if j==7 else .159)
			q.box(v((width-.159)*.5,.019,-.094+.027*j),v(width,.002,.005),CLOUD)
	g.box(v(0,.071,.022),v(.011,.003,.216),"brass")


func _discussion(b,x,i):
	var g=b.group(v(x,0,1.312),PI)
	g.sofa(Vector3.ZERO,2.781,0.,"ivory")
	for s in SIDES:
		_low_table(g,v(s*1.741,0,.243),.312)
		if s>0:_folio(g,v(s*1.741,.449,.243),i)
		else:_cup(g,v(s*1.741,.449,.243))
	g.downlight(v(0,4.154,.537),.087)


func _session_ledges(b,x,i):
	var g=b.group(v(x,0,1.493),PI)
	g.desk(Vector3.ZERO,3.982,.751,0.,"ivory")
	for s in SIDES:
		_paper(g,v(.855*s,.761,.105),.012*s,LAKE)
		g.chair(v(s*.855,0,.804),PI,"ivory")
		g.lamp(v(s*1.68,.761,-.053))
		g.downlight(v(s*.855,4.154,.741),.068)
		g.spot(v(s*.855,4.052,.739),v(s*.844,.761,.173),MILK,1.226,4.137,33.)
	_open_volume(g,v(0,.761,-.061),i)

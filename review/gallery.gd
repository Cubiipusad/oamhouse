extends SceneTree
## Produce the current-view photo walk from the fully assembled campus and its live shaders.
const Campus=preload("res://campus.gd")
var site
var cam
var entries=[
["00 Entrance","",0,1.665,25.35,0,2.47,18],
["01 Reception","",0,1.663,7.045,0,2.46,-0.57],
["02 Atrium","",0,1.68,-15.179,0,3.663,-35],
["03 Gallery","",4.072,8.166,-13.49,-0.93,3.86,-29.08],
["04 Library","library",0,1.67,7.485,0,1.987,-4.25],
["05 Bookshop","bookshop",0,1.69,5.6,0.11,1.641,-2.795],
["06 Ceremonial Hall","ceremony",0,1.708,10.6,0,2.16,-4,10.26,66],
["07 Keynote Hall","keynote",0,3.575,15.56,0,3.7,-16,10.26,56],
["08 World Table","atlas",0,1.67,6.15,0,2.44,-1],
["09 World Table detail","atlas",-3.77,1.67,3.8,0,1.1,0.1],
["10 Office reception","office",0,1.67,10.95,0,1.62,5.45],
["11 Private office","office",0,1.67,3.98,0,1.88,-7],
["12 Sitting room","apartment",-2.31,1.672,6.82,0.693,1.49,-1],
["13 Bedroom","apartment",0.69,1.67,-3.2,-2.91,1.18,-5.98],
["14 Boardroom","board",-2.89,1.67,5.11,1.48,1.6,-4.3],
["15 Members lounge","lounge",0,1.67,4.2,0,1.72,-6],
["16 Treasury","treasury",0,1.67,12,-5,1.73,8],
["17 Member funding","treasury",-3.28,1.67,2.55,-7,1.45,2.55],
["18 Private temple","sanctum",0,1.69,7.21,0,1.76,-4.2,10.26,64],
["19 Council","council",0,1.679,3.114,0,2.438,-7.3,10.26,67],
["20 Assembly","assembly",0,1.67,10,0,3,0,10.26,70],
["21 Press briefing","press"],
["22 Reading room","study"],
["23 Public classroom","class"],
["24 Seminar room I","class1",1.58,1.63,4.42,0,1.61,-4.12],
["25 Seminar room II","class2",0,1.68,3.95,0,1.62,-5.54],
["26 Staff briefing","training"],
["27 Public affairs","relations"],
["28 Meeting room I","meeting1"],
["29 Meeting room II","meeting2",3.5,1.67,3.21,0,1.42,-1.57],
["30 Office I","office1"],
["31 Office II","office2"],
["32 West waiting salon","waiting1"],
["33 East waiting salon","waiting2"],
["34 East wing","",9.119,1.674,0.442,32.38,2.111,-0.16],
["35 Data centre","data"],
["36 File archive","files"],
["37 Plant and power","plant"],
["38 Storage","storage"],
["39 Garden Line","",0,-9.157,4.162,0,-9.027,13.711],
["40 Gardens","gardens",0,1.661,-2.783,0.13,1.79,-23.05],
["41 Pavilion","gardens",5.23,1.671,-20.7,-1.783,1.541,-34.409],
["42 Garden at night","gardens",-2.081,1.685,-10.581,1.435,1.81,-28.731,21.65],
["43 Atrium at night","",3.705,1.648,-17.545,-1.093,2.453,-32.503,21.67],
["44 Clearance","",-0.385,1.668,15.709,0.134,2.08,10.36,10.27,56],
["45 Lift","",14.471,1.67,3.94,15.324,1.694,7.439],
["46 Sculpture","",2,1.7,-27,-1,2.3,-34],
["47 Kitchen","apartment",-1.8,1.74,1.4,-6.93,1.33,4.52],
["48 Carriage","",-2.57,-9.145,12.571,3.685,-9.241,12.996],
["49 Arrival court","",0,1.68,45.82,0,4.61,27],
["50 Reflecting pools","",-12.29,1.672,48.994,1,4.654,27.711],
["51 Driving desk","",2.439,-9.147,12.772,4.449,-9.534,12.764],
["52 Gallery stair","",10.8,8.15,-16.72,-5.34,4.48,-27.779],
["53 Media studio","relations",-3.27,1.67,-3.42,-9,1.54,-3.5],
["54 Production","relations",3.7,1.67,-3.3,9,1.49,-3.35],
["55 Marketing","relations",-2.94,1.67,2.22,-9,1.45,2.32],
["56 Tea bar","lounge",0,1.67,8.18,6,1.51,8.18],
["57 Private dining","lounge",5.9,1.67,-7.66,6.3,1.4,-13],
["58 Finance director","treasury",0,1.67,-7.8,0,1.56,-13],
["59 Executive library","office",-7.9,1.67,-4.6,-7.9,1.83,-9.9],
["60 The Watch","",2.68,13.581,0,35,14.13,-0.91],
["61 Temple dais","sanctum",-1.41,1.68,-1.397,0,1.51,-6,10.26,58],
["62 The auditorium","keynote",-4.23,2.6,-14.9,0,4,16,10.26,64],
["63 Ceremonial font","ceremony",3.47,1.72,6.91,4.665,1.063,5.143,10.26,58],
["64 The lectern","training",1.55,1.67,-3.21,0,1.36,-5.55],
["65 House restaurant","lounge",0,1.67,0.8,7,1.45,-1.8],
["66 Reading club","lounge",-5.44,1.67,8.62,-10.3,1.31,6.7],
["67 Assembly table","assembly",-3.44,1.57,4.64,0,2,-1.48,10.26,66],
["68 West pergola","gardens",-13.66,1.67,-4.85,-14.06,1.53,-16.2,15.46],
["69 Garden walk","gardens",14.06,1.68,-21.1,1.34,2.07,-23.8,17.34],
["70 West wing","",-5.726,1.625,0.85,-15.732,1.974,0.3],
["71 Principal desk","office",6.2,1.67,-1,0,1.73,-6.8],
["72 Private access","",0,13.59,2.03,0,13.956,-4],
["73 Private gallery","",13.621,13.583,1.436,0,13.953,-1.11],
["74 Communications reception","relations",-0.5,1.67,11.88,5.3,1.56,7.1],
["75 Restaurant kitchen","lounge",-5.9,1.67,-7.86,-6,1.45,-13],
["76 Ceremonial balcony","ceremony",0,5.89,11.36,0,3,-6,10.26,69]
]
func _initialize():
	call_deferred("run")
func run():
	site=Campus.new()
	root.add_child(site)
	current_scene=site
	site.assemble()
	cam=Camera3D.new()
	root.add_child(cam)
	cam.near=.053
	cam.fov=68.2
	for j in entries.size():
		var item=entries[j]
		if OS.get_cmdline_user_args().size()>0 and not OS.get_cmdline_user_args().has(str(j)):continue
		var xf=Transform3D.IDENTITY if item[1]=="" else site.parts[item[1]].transform
		if item.size()<=2:item.append_array([.047,1.686,site.parts[item[1]].d*.5-.428,0,1.617,-3.071])
		var p=xf*Vector3(item[2],item[3],item[4])
		var at=xf*Vector3(item[5],item[6],item[7])
		cam.fov=item[9] if item.size()>9 else 68.2
		cam.position=p
		cam.look_at(at)
		site.clock_hour=item[8] if item.size()>8 else 10.26
		site.cull(p-Vector3.UP*1.65)
		site.update_environment(1.0,p-Vector3.UP*1.65)
		for door in site.doors:door.update(1.0,p-Vector3.UP*1.65,true)
		if j==0:site.scan(.01,p-Vector3.UP*1.65)
		if j==44:
			site.check_phase="scan"
			site.scan(.5,p-Vector3.UP*1.65)
		for k in (17 if j<3 else 6):await process_frame
		root.get_texture().get_image().save_png("res://Current views/"+item[0]+".png")
		print("Photographed ",item[0])
	site.queue_free()
	cam.queue_free()
	await process_frame
	await process_frame
	quit()

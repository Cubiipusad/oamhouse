extends "res://door.gd"
## Short-travel acoustic pocket pair. The public threshold has a stone face
## toward the course desk and the same upholstered finish as the cinema inside.
## The main door controller still owns E, occupancy, closing and sound.
var booth=false
var front=true

func fit(site,room,at:Vector3,yaw:float,clear:float,tall:float,is_booth:bool):
	site.add_child(self)
	booth=is_booth
	area=room.name
	title="Projection booth" if booth else "Course library"
	name="Door "+title
	transform=room.transform*Transform3D(Basis(Vector3.UP,yaw),at)
	mode="manual"
	manual=true
	width=clear
	height=tall
	var strip=Build.new()
	add_child(strip)
	strip.init(width,.09,height)
	status=strip.mat("green").duplicate()
	var bronze=strip.mat("bronze").duplicate()
	bronze.albedo_color=Color("907452")
	var inner=strip.textile("685e57")
	var outer=inner if booth else strip.mat("ivory")
	for side in [-1.,1.]:
		var panel=Build.new()
		add_child(panel)
		var half=width*.5
		panel.init(half,.11,height)
		panel.box(Vector3(0,tall*.5,0),Vector3(half-.005,tall-.009,.07),bronze,0,true,.009)
		for face in [-1.,1.]:
			var finish=outer if face<0 else inner
			panel.box(Vector3(0,tall*.5,face*.039),Vector3(half-.05,tall-.083,.016),finish,0,false,.006)
			panel.box(Vector3(0,.146,face*.051),Vector3(half-.058,.109,.013),bronze)
			for i in 3:
				panel.box(Vector3(0,.238+i*.038,face*.05),Vector3(half-.071,.008,.011),bronze)
			var stile=side*(half*.5-.102)
			panel.box(Vector3(stile,tall*.5,face*.054),Vector3(.038,tall-.115,.016),bronze)
			panel.box(Vector3(stile,tall*.5,face*.064),Vector3(.009,tall-.172,.009),"!f1d29e")
			# Recessed pulls retract flush into both return walls.
			var handle=-side*(half*.5-.097)
			panel.box(Vector3(handle,1.141,.053*face),Vector3(.087,.398,.019),bronze,0,false,.009)
			panel.box(Vector3(handle,1.141,.064*face),Vector3(.061,.355,.006),"ink",0,false,.003)
			panel.box(Vector3(handle-side*.022,1.141,.071*face),Vector3(.012,.315,.015),"chrome",0,false,.004)
		panel.finish()
		panel.anchor_materials()
		wings.append(panel)
		# Use the surface plane, not the door centreline, for each reader.
		var fascia=strip.group(Vector3(-side*(half+.229),1.256,side*(.152 if booth else .259)),0 if side>0 else PI)
		fascia.box(Vector3.ZERO,Vector3(.124,.247,.045),bronze,0,false,.014)
		fascia.box(Vector3(0,0,.023),Vector3(.115,.235,.027),"ink",0,false,.01)
		fascia.box(Vector3(0,.077,.039),Vector3(.074,.009,.008),status)
		fascia.box(Vector3(0,-.017,.04),Vector3(.049,.037,.008),"chrome")
	strip.finish()
	move(.0)
	site.doors.append(self)
	return self

func distance(p:Vector3):
	var local=to_local(p)
	front=local.z>=.0
	# Don't offer a toggle to a seated visitor, or through the return wall.
	if absf(local.x)>.5*width+.54:return maxf(2.42,super.distance(p))
	return super.distance(p)

func hint(watch):
	if not booth and not front and not finish_closing:
		return "E    "+("Close" if target else "Open")+"    /    Member cinema"
	return super.hint(watch)

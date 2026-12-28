extends SceneTree
const Filing=preload("res://filing.gd")
var db=Filing.new()
var checks=0
var fails=0
func check(ok,step):
	checks+=1
	if not ok:
		print("FAIL ",step)
		fails+=1

func _initialize():
	var path="user://trial-"+str(Time.get_ticks_usec())
	db.open(path)
	var owner=Filing.context("owner","Director","Director","General","class")
	var editor=Filing.context("abc","Mary","Staff","Public Affairs","class")
	var outside=Filing.context("xyz","Bill","Staff","Learning","class")
	var office=Filing.context("xyz","Bill","Staff","Learning","relations")
	var guest=Filing.context("gf","Guest","Visitor","General","reception")
	var member=Filing.context("mj","Tina","Member","General","reception")
	var finance=Filing.context("ts","William","Staff","Treasury","relations")
	var watch=Filing.context("ac","Clerk","Watch","Operations","files")
	var centre=Filing.context("ac","Clerk","Watch","Operations","data")
	var msg={"op":"file","title":"Contact sheet","body":"New leaflet","access":"Department"}
	check(not db.perform(guest,msg).ok,"guest cannot file")
	check(not db.perform(member,msg).ok,"member cannot share")
	var r=db.perform(editor,msg)
	check(r.ok and r.record.department=="Public Affairs" and r.record.revision==1,"write a shared file")
	if not r.ok:print(r);quit(1);return
	var q={"op":"get","ref":r.record.ref}
	for user in [owner,editor,office,centre]:check(db.perform(user,q).ok,user.name+" access at "+user.room)
	for user in [guest,member,outside,watch]:
		check(not db.perform(user,q).ok,"read denied at "+user.room)
		check(db.perform(user,{"op":"find","query":"leaflet"}).total==0,"search omits denied file")
	check(not db.perform(office,{"op":"file","title":"No","body":"Bad","ref":q.ref,"revision":1}).ok,"onsite readers cannot edit")
	check(not db.perform(editor,{"op":"file","title":"Older","body":"Previous","revision":0,"ref":q.ref}).ok,"revision conflict")
	var form={"op":"submit","title":"Print leaflets","body":"Printing 500 copies","amount":"44.15","kind":"Spending request"}
	var sent=db.perform(editor,form).record
	check(sent.state=="Submitted" and sent.amount=="44.15","submitted")
	check(not db.perform(editor,{"op":"approve","ref":sent.ref,"revision":1}).ok,"no self approval")
	check(db.perform(finance,{"op":"find","tab":"Inbox"}).total==1,"finance inbox")
	check(not db.perform(guest,{"op":"get","ref":sent.ref}).ok,"decision restricted")
	var returned=db.perform(finance,{"op":"return","ref":sent.ref,"revision":1,"reason":"Include quote"})
	check(returned.record.state=="Returned","return for changes")
	form.ref=sent.ref
	form.revision=2
	form.body+=" at £0.0883 each"
	check(db.perform(editor,form).record.revision==3,"revised")
	check(not db.perform(finance,{"op":"approve","ref":sent.ref,"revision":1}).ok,"stale approval denied")
	check(db.perform(finance,{"op":"approve","ref":sent.ref,"revision":3}).record.state=="Approved","approve current revision")
	var req=db.perform(guest,{"op":"submit","kind":"Enquiry","title":"Course","body":"When?","department":"Learning"})
	check(req.ok and db.perform(outside,{"op":"resolve","ref":req.record.ref,"revision":1,"reason":"Tomorrow"}).ok,"enquiry reply")
	check(db.perform(guest,{"op":"get","ref":req.record.ref}).record.reason=="Tomorrow","enquiry returned")
	check(not db.perform(guest,{"op":"get","ref":"../../file"}).ok,"path strings treated as missing")
	var readback=Filing.new()
	readback.open(path)
	check(readback.perform(owner,{"op":"get","ref":sent.ref}).record.state=="Approved","decision persisted")
	check(readback.perform(editor,{"op":"get","ref":sent.ref,"version":1}).record.body=="Printing 500 copies","original revision retained")
	check(readback.perform(owner,{"op":"archive","ref":sent.ref,"revision":4}).ok,"archive")
	check(readback.perform(owner,{"op":"restore","ref":sent.ref,"revision":5}).record.state=="Approved","restore approval")
	var broken=FileAccess.open(path+"/Current/"+sent.ref+".json",FileAccess.WRITE)
	broken.store_string("incomplete")
	broken.close()
	var recovered=Filing.new()
	recovered.open(path)
	check(recovered.recovered==1 and recovered.perform(editor,{"op":"get","ref":sent.ref}).record.state=="Archived","backup restored")
	print("Filing room | ",checks," checks | ",fails," failures")
	quit(1 if fails else 0)

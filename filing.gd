extends RefCounted
## Host-side filing room. Only per-reader views leave this object. No client
## paths, file names, scripts or user-supplied markup are ever resolved.
const KINDS=["Document","Presentation","Spending request","Enquiry"]
const ACCESS=["Personal","Department","House","Public"]
const DEPARTMENTS=preload("res://visitors.gd").DEPARTMENTS
const CURRENCIES=["GBP","EUR","USD","AUD","CAD","NZD","CHF","JPY","INR"]
const ROOMS={
	"relations":"Public Affairs","press":"Public Affairs","readyroom":"Public Affairs",
	"treasury":"Treasury","reception":"Membership","information":"Membership","waiting1":"Membership",
	"waiting2":"Membership","visiting":"Membership","library":"Learning","class1":"Learning",
	"class2":"Learning","training":"Learning","class":"Learning","cinema":"Learning",
	"coursepacks":"Learning","operations":"Operations","guard":"Operations","plant":"Operations",
	"estates":"Operations","staffhub":"Operations","international":"Watch","council":"Watch",
	"board":"Watch","office":"Watch","atlas":"Watch","oio":"OIO"
}
const BODY_LIMIT=7200
const MAX_RECORDS=3000
const PAGE=7
const FILTERS=["all","drafts","showable","published","presentations","requests","enquiries","decisions","pending","returned","shared"]
const REVISIONS=16
const MISSING="Record unavailable here. Check your role or visit the filing department."
const PATH="user://House records"
var index={}
var _next=1
var _path=""
var _blocked={}
var recovered=0
var unavailable=0

func open(path=PATH):
	_path=path
	if _path=="":return
	for part in ["Current","Previous","Daily"]:
		if DirAccess.make_dir_recursive_absolute(_path+"/"+part)!=OK:
			unavailable+=1
			return
	var refs={}
	for part in ["Current","Previous","Daily"]:
		for file in DirAccess.get_files_at(_path+"/"+part):
			if not file.ends_with(".json"):continue
			var ref=file.get_basename()
			if ref.length()==9 and ref.begins_with("OAM-") and ref.right(5).is_valid_int():
				refs[ref]=true
				_next=maxi(_next,int(ref.right(5))+1)
	for ref in refs:
		for part in ["Current","Previous","Daily"]:
			var saved=_load(_filename(part,ref))
			if not _valid(saved,ref):continue
			index[ref]=saved
			if part!="Current":
				recovered+=1
				_blocked[ref]=true
			break
		if not index.has(ref):unavailable+=1

func _filename(part,ref):
	return _path+"/"+part+"/"+ref+".json"

func _load(path):
	if not FileAccess.file_exists(path):return null
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>2097152:return null
	var reader=JSON.new()
	var value=reader.data if reader.parse(f.get_as_text())==OK else null
	f.close()
	return value

static func _valid(doc,ref):
	if not doc is Dictionary or not doc.get("history") is Array or not doc.get("events") is Array:return false
	if doc.history.size()>REVISIONS or doc.events.size()>80:return false
	for v in [doc]+doc.history:
		if not v is Dictionary or v.get("ref")!=ref or not v.get("kind") in KINDS:return false
		if not v.get("department") in DEPARTMENTS or not v.get("access") in ACCESS:return false
		for key in ["title","body","owner","name","amount","currency","state","by","reason"]:
			if not v.get(key) is String:return false
		for key in ["revision","changed"]:
			if not typeof(v.get(key)) in [TYPE_INT,TYPE_FLOAT]:return false
	for event in doc.events:
		if not event is String:return false
	return true

func _persist(doc):
	if _path=="":return true
	var current=_filename("Current",doc.ref)
	var previous=_filename("Previous",doc.ref)
	var daily=_filename("Daily",doc.ref)
	var tmp=current+".pending"
	var output=FileAccess.open(tmp,FileAccess.WRITE)
	if not output:return false
	output.store_string(JSON.stringify(doc))
	output.flush()
	var success=output.get_error()==OK
	output.close()
	if not success or not _valid(_load(tmp),doc.ref):return false
	# Keep the last confirmed version until its successor is readable.
	# Never overwrite the recovery copy with a damaged live file.
	if FileAccess.file_exists(current) and not _blocked.has(doc.ref):
		if DirAccess.copy_absolute(current,previous+".new")!=OK:return false
		if DirAccess.rename_absolute(previous+".new",previous)!=OK:return false
	if DirAccess.rename_absolute(tmp,current)!=OK:return false
	_blocked.erase(doc.ref)
	if not FileAccess.file_exists(previous):
		if DirAccess.copy_absolute(current,previous)!=OK:unavailable+=1
	if not FileAccess.file_exists(daily) or Time.get_unix_time_from_system()-FileAccess.get_modified_time(daily)>=86400.:
		if DirAccess.copy_absolute(current,daily+".new")!=OK or DirAccess.rename_absolute(daily+".new",daily)!=OK:unavailable+=1
	return true

static func context(owner:String,label:String,job:String,dept:String,room:String):
	return {"owner":owner,"name":label,"role":job,"dept":dept,"room":room,
		"admin":job=="Director","centre":job in ["Watch","Director"] and room=="data",
		"staff":job in ["Staff","Watch","Director"],"official":job in ["Watch","Director"]}

static func review_dept(doc):
	return "Treasury" if doc.kind=="Spending request" else doc.department

static func reviewer(doc,who):
	return who.admin or (who.staff and who.dept==review_dept(doc) and who.owner!=doc.owner)

static func allowed(doc,who):
	if not who.owner:return false
	if who.admin or who.centre or who.owner==doc.owner:return true
	if doc.state in ["Submitted","Returned","Declined","Approved","Resolved"] and reviewer(doc,who):return true
	if doc.state!="Filed":return false
	match doc.access:
		"Department":
			# An external staff member may consult a department file at its
			# own desks. Its contents do not follow them to other rooms.
			return who.staff and (who.dept==doc.department or ROOMS.get(who.room,"")==doc.department)
		"House":return who.role!="Visitor"
		"Public":return true
	return false

static func editable(doc,who):
	if not allowed(doc,who) or doc.state in ["Submitted","Archived"]:return false
	if who.owner==doc.owner or who.admin:return true
	return doc.kind in ["Document","Presentation"] and doc.state=="Filed" and doc.access=="Department" and who.staff and doc.department==who.dept

static func _summary(doc,who):
	return {"ref":doc.ref,"title":doc.title,"name":doc.name,"own":who.owner==doc.owner,
		"kind":doc.kind,"revision":int(doc.revision),"department":doc.department,"access":doc.access,
		"state":doc.state,"changed":int(doc.changed),"by":doc.by}

func view(doc,who):
	if not allowed(doc,who):return fail(MISSING)
	var item=_summary(doc,who)
	for key in ["body","amount","currency","reason"]:item[key]=doc[key]
	item.editable=editable(doc,who)
	item.decide=doc.state=="Submitted" and reviewer(doc,who)
	item.manage=who.admin or who.owner==doc.owner
	item.can_show=doc.state=="Filed" and doc.access in ["House","Public"] and who.staff
	item.history=[]
	item.events=[]
	if item.manage or item.decide or who.centre:
		for earlier in doc.history:
			item.history.append({"revision":int(earlier.revision),"by":earlier.by,"changed":int(earlier.changed),"state":earlier.state})
		item.events=doc.events.slice(maxi(0,doc.events.size()-12))
	return {"ok":true,"record":item}

static func fail(message):
	return {"ok":false,"error":message}

func _find(who,msg):
	var list=[]
	var q=msg.get("query","")
	var tab=msg.get("tab","Find")
	if not q is String or q.length()>100 or not tab in ["Inbox","Find","My work","Archive","Present","Department","Public"]:return fail("Check your search.")
	var focus=msg.get("filter","all")
	if not focus in FILTERS:return fail("Check your filter.")
	q=q.strip_edges().to_lower()
	for doc in index.values():
		if not allowed(doc,who):continue
		if tab=="Archive":
			if doc.state!="Archived":continue
		elif doc.state=="Archived":continue
		if tab=="Inbox" and not ((doc.state=="Submitted" and reviewer(doc,who)) or (doc.owner==who.owner and doc.state in ["Returned","Approved","Declined","Resolved"])):continue
		if tab=="My work" and doc.owner!=who.owner:continue
		if tab=="Public" and not (doc.state=="Filed" and doc.access=="Public"):continue
		if tab=="Present" and (not doc.state=="Filed" or not doc.access in ["Public","House"]):continue
		if tab=="Department" and doc.department!=ROOMS.get(who.room,who.dept):continue
		# Contextual filters only reduce the reader's authorised results.
		match focus:
			"drafts":
				if doc.state!="Draft":continue
			"published":
				if doc.state!="Filed" or not doc.access in ["House","Public"]:continue
			"showable":
				if doc.kind!="Presentation" or doc.state!="Filed" or doc.access not in ["House","Public"]:continue
			"presentations":
				if doc.kind!="Presentation":continue
			"requests":
				if doc.kind!="Spending request":continue
			"enquiries":
				if doc.kind!="Enquiry":continue
			"decisions":
				if doc.state not in ["Approved","Declined","Returned","Resolved"]:continue
			"pending":
				if doc.state!="Submitted" or not reviewer(doc,who):continue
			"returned":
				if doc.state!="Returned":continue
			"shared":
				if doc.state!="Filed" or doc.access!="Department":continue
		if q!="" and not q in (" ".join([doc.ref,doc.title,doc.kind,doc.department,doc.name,doc.body,doc.state,Time.get_date_string_from_unix_time(int(doc.changed))])).to_lower():continue
		var item=_summary(doc,who)
		if doc.kind=="Spending request" and reviewer(doc,who):item.sum=doc.currency+" "+doc.amount
		list.append(item)
	list.sort_custom(func(a,b):return a.changed>b.changed if a.changed!=b.changed else a.ref>b.ref)
	var offset=clampi(int(msg.get("offset",0)),0,maxi(0,list.size()-1))
	return {"ok":true,"list":list.slice(offset,offset+PAGE),"total":list.size(),"offset":offset}

static func _field(data,key,limit):
	var value=data.get(key,"")
	return value if value is String and value.length()<=limit else null

func _write(who,msg,doc):
	var kind=msg.get("kind","Document")
	if not kind in KINDS or (doc and doc.kind!=kind):return fail("Choose a document type.")
	if who.role=="Visitor" and kind!="Enquiry":return fail("Visitors can send enquiries. Ask the host for a member card to write documents.")
	if kind=="Spending request" and not who.staff:return fail("Staff access is required for requests.")
	var title=_field(msg,"title",88)
	var body=_field(msg,"body",BODY_LIMIT)
	var amount=_field(msg,"amount",16)
	var currency=msg.get("currency","GBP")
	var access=msg.get("access","Personal")
	if title==null or body==null or amount==null or not currency in CURRENCIES or not access in ACCESS:return fail("Check the title, currency or document length.")
	var purpose=msg.op
	var is_form=kind in ["Spending request","Enquiry"]
	if (purpose=="submit" and not is_form) or (purpose=="file" and is_form):return fail("Choose the correct action for this document.")
	if is_form:access="Personal"
	if access!="Personal" and not who.staff:return fail("Only staff can share documents.")
	if access=="Public" and not who.official:return fail("Watch or Director permission is needed to publish.")
	if purpose!="save" and (title.strip_edges()=="" or body.strip_edges()==""):return fail("Enter a title and some text first.")
	if purpose=="submit" and kind=="Spending request":
		amount=amount.strip_edges()
		var digits=amount.split(".")
		if digits.size()>2 or digits[0].is_empty() or not digits[0].is_valid_int() or (digits.size()==2 and (digits[1].is_empty() or digits[1].length()>2)) or amount.to_float()<=0.:return fail("Enter a positive amount, for example 25.50.")
		for c in amount:
			if c not in "0123456789.":return fail("Enter an amount without symbols.")
	if doc.is_empty():
		if index.size()>=MAX_RECORDS:return fail("The filing room is full.")
		var dept=msg.get("department",who.dept)
		if not dept in DEPARTMENTS or (kind!="Enquiry" and not who.admin and dept!=who.dept):return fail("Choose an available department.")
		doc.merge({"ref":"OAM-%05d"%_next,"kind":kind,"name":who.name,"owner":who.owner,"department":dept,"state":"Draft","revision":0,"history":[],"events":[]})
	elif not editable(doc,who):return fail("This revision is read-only.")
	elif not who.admin and doc.owner!=who.owner:
		if purpose=="save" or doc.access!=access:return fail("Use File revision to share an update. Only the author can change its audience.")
	if doc.state=="Draft" and (kind=="Enquiry" or who.admin):
		var requested=msg.get("department",doc.department)
		if requested not in DEPARTMENTS:return fail("Choose an available department.")
		doc.department=requested
	doc.title=title.strip_edges() if not title.strip_edges().is_empty() else "Untitled"
	doc.body=body
	doc.amount=amount
	doc.currency=currency
	doc.access=access
	doc.reason=""
	doc.state={"save":"Draft","file":"Filed","submit":"Submitted"}[purpose]
	return {}

func perform(who,msg):
	if not who.owner or not msg is Dictionary or not msg.get("op") is String:return fail("Sign in again.")
	for key in ["offset","revision","version"]:
		if msg.has(key) and (typeof(msg[key]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(msg[key])) or absf(msg[key])>100000000):return fail("Invalid revision.")
	if msg.op=="find":return _find(who,msg)
	var ref=msg.get("ref","")
	if not ref is String or ref.length()>12:return fail(MISSING)
	var original=index.get(ref,{})
	if ref!="" and (not original or not allowed(original,who)):return fail(MISSING)
	if msg.op=="get":
		if not original:return fail(MISSING)
		var v=int(msg.get("version",0))
		if v==0 or v==original.revision:return view(original,who)
		if who.admin or who.centre or original.owner==who.owner or (original.state=="Submitted" and reviewer(original,who)):
			for prior in original.history:
				if prior.revision==v and (who.admin or who.centre or original.owner==who.owner or prior.state!="Draft"):
					var copy=prior.duplicate()
					copy.history=[]
					copy.events=[]
					var item=view(copy,who)
					if not item.ok:return item
					item.record.editable=false
					item.record.manage=false
					item.record.decide=false
					item.record.can_show=false
					item.record.past=true
					return item
		return fail("Earlier version unavailable.")
	var doc=original.duplicate(true)
	if original and int(msg.get("revision",0))!=int(original.revision):
		return {"ok":false,"conflict":true,"error":"A newer revision exists. Save a separate copy or reload."}
	match msg.op:
		"save","file","submit":
			var error=_write(who,msg,doc)
			if error:return error
		"approve","return","decline","resolve":
			if not original or doc.state!="Submitted" or not reviewer(doc,who):return fail("Review access required.")
			if (msg.op=="resolve")!=(doc.kind=="Enquiry") and msg.op!="return":return fail("Check the type of request.")
			var why=_field(msg,"reason",300)
			if why==null or (msg.op in ["return","decline","resolve"] and why.strip_edges()==""):return fail("Please add a reason or reply.")
			doc.reason=why.strip_edges()
			doc.state={"approve":"Approved","decline":"Declined","return":"Returned","resolve":"Resolved"}[msg.op]
		"archive","restore":
			if not original or not (who.admin or doc.owner==who.owner) or doc.state=="Submitted":return fail("This record cannot be archived.")
			if msg.op=="archive" and doc.state!="Archived":
				doc.previous=doc.state
				doc.state="Archived"
			elif msg.op=="restore" and doc.state=="Archived":doc.state=doc.get("previous","Draft")
			else:return fail("Check the current status.")
		_:return fail("Unknown filing action.")
	var now=int(Time.get_unix_time_from_system())
	# Consecutive autosaves coalesce. Keep filed, submitted and decided
	# revisions so the record still shows exactly what was approved.
	if original and (msg.op!="save" or original.state!="Draft" or now-int(original.changed)>180):
		var snapshot=original.duplicate()
		snapshot.erase("history")
		snapshot.erase("events")
		doc.history.push_front(snapshot)
		if doc.history.size()>REVISIONS:doc.history.pop_back()
	doc.revision=int(doc.revision)+1
	doc.by=who.name
	doc.changed=now
	if not original or msg.op!="save":
		doc.events.append("%s UTC   ·   v%d   ·   %s   ·   %s"%[Time.get_datetime_string_from_unix_time(now,true).left(16),doc.revision,doc.state,who.name])
		if doc.events.size()>80:doc.events.pop_front()
	if not _persist(doc):return fail("Could not save on the host. Your editor is still open.")
	if not original:_next+=1
	index[doc.ref]=doc
	var result=view(doc,who)
	result.changed=true
	return result

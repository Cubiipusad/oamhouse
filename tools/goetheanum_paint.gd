extends SceneTree
## Study for the two painted cupolas. Original colour washes in a circular
## projection. The east is at the top and the organ is at the bottom.
## godot --headless --script tools/goetheanum_paint.gd
var rng=RandomNumberGenerator.new()
var body=""
var out_dir=""

func _initialize():
	if OS.get_cmdline_user_args().size():out_dir=OS.get_cmdline_user_args()[0]
	var status=0
	for stage in [false,true]:
		rng.seed=1917 if stage else 1914
		body=""
		if stage:_small()
		else:_large()
		var size=1184 if stage else 1488
		var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="-500 -500 1000 1000">'%[size,size]
		svg+=body+'</svg>'
		var img=Image.new()
		var err=img.load_svg_from_string(svg)
		if err:
			push_error("Painted study failed to rasterize.")
			quit(err)
			return
		img.convert(Image.FORMAT_RGB8)
		var title="goetheanum_minor" if stage else "goetheanum_major"
		if out_dir!="":
			var small=img.duplicate()
			small.resize(870,870,Image.INTERPOLATE_LANCZOS)
			small.save_png(out_dir.path_join(title+".png"))
		img.generate_mipmaps()
		var paint=ImageTexture.create_from_image(img)
		paint.resource_name="Stage cupola" if stage else "Auditorium cupola"
		status+=ResourceSaver.save(paint,"res://art/"+title+".res",ResourceSaver.FLAG_COMPRESS)
	print(error_string(status))
	quit(status)

func _begin(x,y,sx=1.,sy=1.,a=0.):
	body+='<g transform="translate(%s %s) rotate(%s) scale(%s %s)">'%[x,y,a,sx,sy]

func _end():
	body+='</g>'

func _colour(x):
	return "#"+x

func _dab(x,y,rx,ry,tone,amount):
	body+='<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s" opacity="%.3f"/>'%[x,y,rx,ry,_colour(tone),amount]

func _mist(x,y,r,d,tone,amount,jitter=.064):
	for j in range(21,0,-1):
		var breadth=j/21.
		var a=rng.randf_range(.95,1.04)
		var b=rng.randf_range(-jitter,jitter)
		_dab(x+r*b,y-d*b,r*breadth*a,d*breadth,tone,amount*(1.-.38*breadth)*.115)

func _paint(data,tone,amount,variation=0.):
	var n=1 if variation==0. else 7
	for i in n:
		var dx=rng.randfn(0.,variation)
		var dy=rng.randfn(0.,variation)
		body+='<path d="'+data+'" fill="'+_colour(tone)+'" opacity="%.3f" transform="translate(%.2f %.2f)"/>'%[amount/n,dx,dy]

func _ground(tone):
	body+='<rect x="-500" y="-500" width="1000" height="1000" fill="'+_colour(tone)+'"/>'

func _ribbon(x,y,w,h,tone,count=13):
	for j in count:
		var u=w*rng.randf_range(.84,1.163)
		var v=h*rng.randf_range(.86,1.117)
		var k=rng.randf_range(-.28,.28)
		var path="M%.1f %.1f c%.1f %.1f %.1f %.1f %.1f %.1f q%.1f %.1f %.1f %.1f q%.1f %.1f %.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f"%[
			x+k*u,y,u*.62,v*.14,u*.81,v*.56,u*.48,v*.78,-u*.27,v*.24,-u*.36,v*.29,u*.091,-v*.083,u*.11,-v*.33,
			x+u*.41,y+v*.412,x+u*.31,y+v*.073,x+k*u,y]
		_paint(path,tone,rng.randf_range(.033,.123))

func _profile(x,y,scale,tone,edge,rot=0.,reflect=1.):
	_begin(x,y,scale*reflect,scale,rot)
	_mist(0,2,48,61,tone,.42)
	_paint("M7 -48Q44 -34 26 -12L34 4 24 6 25 12 21 13 24 17 20 19Q20 34 5 30Q-2 24 -11 22L-18 49Q-53 -49 7 -48Z",tone,1.2,1.8)
	_paint("M-29 -15Q-1 -24 27 -11L17 -20Q-5 -28 -29 -15M20 -9L9 -8 -4 -14Q8 -4 20 -9M20 -9L30 4 21 2M20 11L4 12 20 15",edge,.82,.78)
	_paint("M-9 -27Q15 -37 27 -19L12 -27 -7 1Q0 6 10 5Q-21 25 -34 44",edge,.21,2.7)
	for j in 3:_ribbon(0,-47,-78+j*11,105+j*19,edge,5)
	_end()

func _figure(x,y,sx,sy,tone,edge,angle):
	_begin(x,y,sx,sy,angle)
	_mist(-18,11,105,156,tone,.34)
	_paint("M-21 -35C2 -24 36 -4 106 -76Q92 -17 22 10C41 53 18 97 76 164C20 131 12 109 3 74C-13 104 -22 151 -68 194Q-16 99 -29 31Q-96 9 -135 -56Q-46 3 -21 -35Z",tone,.69,5.4)
	_profile(-2,-57,.643,tone,edge,13.)
	for side in [-1,1]:
		_begin(0,0,side,1.)
		_ribbon(-2,-31,37,156,edge,7)
		_ribbon(-2,-26,59,204,tone,8)
		_paint("M0 -18Q77 5 171 -140Q143 -49 83 -21Q37 7 0 -18",tone,.63,4.)
		_end()
	_end()

func _sweep(tone,rise,breadth,turn=0.,opacity=.29):
	for i in 9:
		var h=rise+rng.randfn(0.,breadth*.26)
		_begin(0,0,1.,1.,turn)
		var d="M-577 -9 C-361 %d -201 %d 67 %d S425 %d 573 -51 Q301 %d 29 %d T-577 -9Z"%[h*.31,h,h,h*1.32,h*.679,h-breadth]
		_paint(d,tone,opacity*.158)
		_end()

func _large():
	_ground("776e95")
	_mist(-26,-103,568,489,"48739a",.96)
	_mist(23,-351,453,304,"813976",1.21)
	_mist(0,-218,257,248,"fda788",.93)
	_mist(-181,203,326,337,"1d4267",1.01)
	_mist(173,295,275,339,"1d5c7f",.94)
	_mist(1,392,304,277,"d1a076",.92)
	for side in [-1,1]:
		_begin(0,0,side,1.)
		_ribbon(31,-440,671,822,"9e3c4e")
		_ribbon(102,471,442,-862,"e7944a")
		_ribbon(16,432,311,-881,"488f88")
		_ribbon(71,-109,522,509,"454385")
		_mist(325,23,218,305,"995872",.59)
		_mist(383,-117,206,237,"404c78",.63)
		_end()
	for i in 6:_sweep(["924058","d98243","e9bd6a","86ab77","51879e","7166a6"][i],-209+i*21,-51.,-8.,.58)
	# Western Genesis group and the two surrounding streams of colour.
	_figure(-128,338,.71,.874,"e3b792","633e55",-2.)
	_figure(134,342,-.694,.761,"c0bdad","354f71",19.)
	_figure(-2,307,.79,.912,"fff0b6","814954",-11.)
	_mist(-71,413,119,116,"df553c",.72)
	_mist(-3,387,74,67,"ffe68c",.93)
	for j in 14:
		_begin(32,357,1.,1.,j*28.)
		_ribbon(0,2,63,138,"ffdaa3",3)
		_end()
	for side in [-1,1]:
		_begin(0,0,side,1.)
		_figure(316,103,.82,.91,"ead8a1","394969",-69.)
		_figure(350,-104,.75,.94,"d98e84","58236a",-113.)
		_profile(264,171,.72,"e0977a","924858",-32.)
		_profile(370,234,.73,"f1b561","644459",-63.)
		_profile(242,-234,1.04,"9bc4ca","282f5f",-132.)
		_mist(375,38,85,131,"fed751",.68)
		_paint("M290 -221Q323 -80 416 -40Q498 53 281 254Q414 83 384 -2Q268 -92 290 -221","f8df87",.53,11.)
		_end()
	# East. A single extended figure emerging out of violet and peach.
	_figure(-2,-258,1.36,1.22,"f6bc9e","6b4472",178.)
	_mist(0,-52,147,191,"efd185",.89)
	_mist(18,-32,91,76,"ffe5a2",1.12)
	_mist(-63,127,194,91,"6589a2",.68)
	for side in [-1,1]:
		_begin(0,0,side,1.)
		_ribbon(-12,-97,189,308,"fff4b8",17)
		_ribbon(-7,-68,128,-367,"ab483c",9)
		_ribbon(-9,-65,241,-371,"fcc668",14)
		_end()
	_paint("M-127 32Q-29 181 111 27Q41 203 -127 32","f8d8a4",.62,5.2)

func _small():
	_ground("514c72")
	_mist(0,-273,541,364,"aa484d",1.23)
	_mist(98,-21,649,488,"765485",.63)
	_mist(0,279,515,304,"275876",1.12)
	for side in [-1,1]:
		_begin(0,0,side,1.)
		_ribbon(46,-420,612,807,"48acb0")
		_ribbon(64,-433,454,843,"47818d")
		_ribbon(173,-433,357,883,"f19756")
		_ribbon(31,341,361,-670,"cec77d")
		_ribbon(24,389,311,-571,"579ea5")
		_figure(319,-120,.75,.883,"f2d385","434879",-125.)
		_figure(339,93,.79,.901,"d77962","67435e",-76.)
		_figure(205,258,.739,1.04,"f1dba3","414c6b",-31.)
		_profile(271,-229,.77,"edb4a1","573552",-151.)
		_profile(197,95,.79,"ecbf98","5c4561",-59.)
		_ribbon(97,-204,416,486,"b45351")
		_end()
	for i in 6:_sweep(["54558a","466096","4e8f9b","cbb55b","ce7037","af4934"][i],178+i*26,65.,-4.,.38)
	_mist(0,-104,121,411,"eca459",1.29)
	_mist(2,-167,76,198,"ffeda5",1.13)
	_figure(0,-254,1.47,1.37,"ffe1a0","81374a",180.)
	_profile(0,-29,1.1,"f6c58a","aa5056",175.)
	for j in 19:
		_begin(0,-118,1.,1.,19.*j)
		_ribbon(0,0,113,254,"f9be79",3)
		_end()
	_mist(0,229,161,117,"653b79",.87)
	_paint("M-251 -71Q-117 71 -6 47Q173 65 200 -115Q213 159 2 141Q-147 166 -251 -71","bd4645",.57,14.)
	_paint("M-251 -71Q-84 228 135 35Q66 174 -90 122Q-212 82 -251 -71","ebb870",.72,6.)

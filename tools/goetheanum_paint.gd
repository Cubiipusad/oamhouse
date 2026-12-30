extends SceneTree
## Rebuild both historically based, equal-meridian ceiling projections.
## godot --headless --script tools/goetheanum_paint.gd -- DIRECTORY [SIZE] [pack]
## Omitting "pack" writes review PNGs only. Requires Node.js only at bake time.
## See Cupola research.md for orientation, provenance and licence information.

const PLATES={
	"EAST":"Goetheanum1-Kuppel.jpg",
	"LETTERS":"IAO.jpg",
	"WEST":"FMC00.580.jpg",
	"LEMURIA":"FMC00.579.jpg",
	"EYES":"AUGE-OHR_d136d519fd.jpg",
	"ATLANTIS":"Entwurf3_0ea11cc79c.jpg",
	"INDIA":"Entwurf5_8cef508a37.jpg",
	"GREECE":"Entwurf7_d593aa49dc.jpg",
	"PERSIA":"Urpersien.png",
	"EGYPT":"Aegypten.png",
	"WESTVIEW":"ga031.webp",
	"bk0001":"bk0001.jpg",
	"bk0004":"bk0004.jpg",
	"bk0005":"bk0005.jpg",
	"bk0007":"bk0007.jpg",
	"bk0010":"bk0010.jpg",
	"bk0014":"bk0014.jpg",
	"bk0015":"bk0015.jpg",
	"bk0016":"bk0016.jpg",
	"bk0019":"bk0019.jpg",
	"bk0022":"bk0022.jpg",
	"bk0023":"bk0023.jpg"
}
const LICENSE="https://creativecommons.org/licenses/by-sa/4.0/"
const TITLES={"major":"Auditorium • the creation, epochs and I A O","minor":"Stage • the Representative of Humanity"}
const CREDITS={
	"major":"After Rudolf Steiner. 1914 studies via Fons Blavus and Free Man Creator. West photograph in GA 289, Rudolf Steiner Archive. Egypt and Old Persia via Odyssee, AnthroWiki. Plan after Urs Schwendener (ed.). Composited, colourised and reprojected.",
	"minor":"Goetheanum1-Kuppel, via Odyssee, AnthroWiki, and archive photographs via rudolfsteinerweb.com. Composited, extended, recoloured and reprojected."
}
const REFS={
	"major":"https://anthrowiki.at/Die_Deckenmalerei_der_gro%C3%9Fen_Kuppel_des_ersten_Goetheanums",
	"minor":"https://anthrowiki.at/Datei:Goetheanum1-Kuppel.jpg"
}

const SOURCES={
	"major":[
		"https://www.fonsblavus.eu/aktuelles/buch-des-monats/dezember-2017/",
		"https://anthroposophy.eu/File:FMC00.577.jpg",
		"https://anthroposophy.eu/File:FMC00.579.jpg",
		"https://anthroposophy.eu/File:FMC00.580.jpg",
		"https://rsarchive.org/Lectures/GA289/images/289-031.webp",
		"https://anthrowiki.at/Datei:Goetheanum1_grosse_Kuppel.gif",
		"https://anthrowiki.at/Datei:Goetheanum1_grosse_Kuppel_Urpersien.gif",
		"https://anthrowiki.at/Datei:Goetheanum1_grosse_Kuppel_Aegypten.gif"
	],
	"minor":[
		"https://anthrowiki.at/Datei:Goetheanum1-Kuppel.jpg",
		"https://www.rudolfsteinerweb.com/galleries/Paintings/index.html"
	]
}

func _initialize():
	var args=OS.get_cmdline_user_args()
	if not args.size():
		print("Supply a working directory, optional size and optional 'pack'.")
		quit(ERR_INVALID_PARAMETER)
		return
	var workdir=args[0]
	var size=args[1].to_int() if args.size()>=2 else 4096
	var pack=args.size()>=3 and args[2]=="pack"
	if size<512 or size>8192 or size%4!=0 or (pack and size!=4096):
		push_error("Expected 512–8192px in multiples of four, or 4096 for packing.")
		quit(ERR_INVALID_PARAMETER)
		return
	if DirAccess.make_dir_recursive_absolute(workdir)!=OK:
		quit(ERR_CANT_CREATE)
		return
	for name in PLATES:
		var path=ProjectSettings.globalize_path("res://tools/cupola/"+PLATES[name])
		var input=Image.load_from_file(path)
		if not input or input.is_empty():
			push_error("Cannot load "+path)
			quit(ERR_FILE_NOT_FOUND)
			return
		input.convert(Image.FORMAT_RGB8)
		var fp=FileAccess.open(workdir.path_join(name+".rgb"),FileAccess.WRITE)
		if not fp:
			quit(FileAccess.get_open_error())
			return
		fp.store_32(input.get_width())
		fp.store_32(input.get_height())
		fp.store_buffer(input.get_data())
		fp.close()
	var cmd=ProjectSettings.globalize_path("res://tools/goetheanum_murals.cjs")
	var logs=[]
	var code=OS.execute("node",[cmd,workdir,str(size)],logs,true)
	for line in logs:print(line)
	if code!=0:
		quit(code)
		return
	for key in TITLES:
		var pixels=FileAccess.get_file_as_bytes(workdir.path_join(key+".rgb"))
		if pixels.size()!=3*size*size:
			push_error("Invalid texture "+key)
			quit(ERR_FILE_CORRUPT)
			return
		var img=Image.create_from_data(size,size,false,Image.FORMAT_RGB8,pixels)
		var title="goetheanum_"+key
		var status=img.save_png(workdir.path_join(title+".png"))
		if pack and status==OK:
			img.generate_mipmaps()
			status=img.compress(Image.COMPRESS_BPTC,Image.COMPRESS_SOURCE_SRGB)
			if status==OK:
				var paint=ImageTexture.create_from_image(img)
				paint.resource_name=TITLES[key]+" • CC BY-SA 4.0"
				paint.set_meta("credit",CREDITS[key])
				paint.set_meta("source",REFS[key])
				paint.set_meta("sources",SOURCES[key])
				paint.set_meta("license",LICENSE)
				status=ResourceSaver.save(paint,"res://art/"+title+".res",ResourceSaver.FLAG_COMPRESS)
		print(title," • ",img.get_size()," • ",error_string(status))
		if status!=OK:
			quit(status)
			return
	quit()

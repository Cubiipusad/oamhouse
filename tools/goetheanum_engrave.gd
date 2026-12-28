extends SceneTree
## Import the historical monochrome triptychs as an R8 light-transmission atlas.
## Keep the unaltered source scans in art/goetheanum_windows. Attribution,
## edition limits, and reuse terms are recorded in that directory's README.
## Run with godot --headless --script tools/goetheanum_engrave.gd
const SIZE=2048
const DIRECTORY="res://art/goetheanum_windows/"
const PLATES=[
	"Red_West","Green_North","Green_South","Blue_North","Blue_South",
	"Violet_North","Violet_South","Pink_North","Pink_South"
]
const CHANNELS=[1,0,0,0,0,1,1,1,1]

func _initialize():
	var atlas=Image.create(3*SIZE,3*SIZE,false,Image.FORMAT_R8)
	for index in PLATES.size():
		var path=DIRECTORY+"Goetheanum1_"+PLATES[index]+"_Window.jpg"
		var plate=Image.load_from_file(ProjectSettings.globalize_path(path))
		if not plate or plate.is_empty():
			push_error("Missing source plate "+path)
			quit(ERR_FILE_NOT_FOUND)
			return
		# Pick the channel with the best contrast between ink and paper.
		# Use the same ink levels for a centre panel and its two side panels.
		plate.convert(Image.FORMAT_RGB8)
		var pixels=plate.get_data()
		var channel=CHANNELS[index]
		var size=plate.get_width()*plate.get_height()
		var levels=PackedByteArray()
		var counts=PackedInt32Array()
		levels.resize(size)
		counts.resize(256)
		for j in size:
			var sample=pixels[3*j+channel]
			levels[j]=sample
			counts[sample]+=1
		var black=quantile(counts,int(.022*size))
		var white=quantile(counts,int(.863*size))
		print(PLATES[index]," · ",plate.get_size()," · ",black," to ",white)
		var curve=PackedByteArray()
		curve.resize(256)
		for j in 256:
			curve[j]=clampi(roundi(255.*(j-black)/maxf(1.,white-black)),0,255)
		for j in size:
			levels[j]=curve[levels[j]]
		# Scale in engine with the Lanczos reconstruction filter. Pane UVs
		# use original print coordinates, preserving each unique composition.
		var mask=Image.create_from_data(plate.get_width(),plate.get_height(),false,Image.FORMAT_R8,levels)
		mask.resize(SIZE,SIZE,Image.INTERPOLATE_LANCZOS)
		atlas.blit_rect(mask,Rect2i(0,0,SIZE,SIZE),Vector2i(index%3,index/3)*SIZE)
	atlas.generate_mipmaps()
	var texture=ImageTexture.create_from_image(atlas)
	texture.resource_name="First Goetheanum · nine window triptychs · CC BY-NC-SA 4.0"
	texture.set_meta("credit","AnthroWiki / Odyssee, after Rudolf Steiner. See art/goetheanum_windows/README.md")
	texture.set_meta("source","https://en.anthro.wiki/The_glass_windows_of_the_first_Goetheanum")
	texture.set_meta("license","https://creativecommons.org/licenses/by-nc-sa/4.0/")
	var status=ResourceSaver.save(texture,"res://art/goetheanum_etch.res",ResourceSaver.FLAG_COMPRESS)
	print(error_string(status))
	quit(status)

func quantile(counts:PackedInt32Array,position:int)->int:
	for j in counts.size():
		position-=counts[j]
		if position<=0:return j
	return 255

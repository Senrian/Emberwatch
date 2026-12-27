extends SceneTree
# Offline CPU alternative to the orthographic capture. It reads the exact
# LOD0 trees and alpha cutouts, then projects the same three views into
# a supersampled depth buffer. Headless builds require no graphics context.
const KINDS=preload("res://tools/east30_ibera_trees.gd").KINDS
const DIR=preload("res://tools/east30_ibera_trees.gd").DEST
const S=256
const W=S*2
const SUN=Vector3(.53,.81,.27)
const FOLIAGE=Color(2.7,1.98,2.4,1.)
var proof:Image
var target=""
var size=0
var sheets=[]
var projected=PackedVector3Array()
var uv=PackedVector2Array()
var pigment=PackedColorArray()
var positions=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()
var depth=PackedFloat32Array()
var output:Image
var atlas:FileAccess
var valid=true

func _initialize():
	for item in OS.get_cmdline_user_args():
		if item.begins_with("proof="):target=item.trim_prefix("proof=")
	if target!="":
		proof=Image.create(S*5,S*3,false,Image.FORMAT_RGBA8)
		proof.fill(Color("9fb5c2"))
	atlas=FileAccess.open(DIR+"silhouettes.staging",FileAccess.WRITE)
	atlas.store_32(S)
	atlas.store_32(KINDS.size())
	depth.resize(W*W)
	output=Image.create(W,W,false,Image.FORMAT_RGBA8)
	for i in KINDS.size():_tree(i)
	atlas.close()
	if proof:proof.save_png(target)
	if valid:
		var err=DirAccess.rename_absolute(DIR+"silhouettes.staging",DIR+"silhouettes.land")
		print("Captured ",size," bytes, saved ",err)
		quit(err)
	else:
		printerr("Unusable tree silhouette; retaining old atlas")
		quit(1)

func _leaves(i:int):
	sheets.clear()
	var image=Image.new()
	if i==2:
		image=load(DIR+"sprig.res").get_image()
	else:
		var path="res://assets/north/leaves_oak.png" if i==1 else "res://assets/north/leaves_pine.png"
		var status=image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
		assert(status==OK)
	if image.is_compressed():image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	image.clear_mipmaps()
	image.fix_alpha_edges()
	while image.get_width()>=8:
		sheets.append(image)
		var reduced=image.duplicate()
		reduced.shrink_x2()
		image=reduced

func _tree(i:int):
	var mesh=load(DIR+KINDS[i]+".res")
	var bounds=mesh.get_aabb()
	var span=maxf(bounds.end.y+.616,2.15*maxf(absf(bounds.position.x),absf(bounds.end.x)))
	span=ceilf(maxf(span,2.15*maxf(absf(bounds.position.z),absf(bounds.end.z)))+.43)
	atlas.store_float(span)
	_leaves(i)
	var data=mesh.surface_get_arrays(0)
	indices=data[Mesh.ARRAY_INDEX]
	positions=data[Mesh.ARRAY_VERTEX]
	normals=data[Mesh.ARRAY_NORMAL]
	colors=data[Mesh.ARRAY_COLOR]
	uv=data[Mesh.ARRAY_TEX_UV]
	projected.resize(positions.size())
	pigment.resize(positions.size())
	for j in positions.size():
		var p=positions[j]
		var tint=colors[j]
		var fill=.871+.153*normals[j].dot(SUN)
		var ambient=.723+.33*smoothstep(-1.,8.,p.y)
		if tint.a>.61 and tint.a<.71:
			tint*=FOLIAGE*(.87+.29*smoothstep(.26,4.,p.y))
		elif tint.a<.147:tint*=.81+.16*cos(uv[j].x*93.)
		else:tint*=.937+.24*smoothstep(.71,5.1,p.y)
		pigment[j]=tint*(fill*ambient)
	var amount=[]
	for k in 3:
		_project(deg_to_rad([.0,42.,89.97][k]),span)
		var thumb=output.duplicate()
		thumb.fix_alpha_edges()
		thumb.shrink_x2()
		thumb.fix_alpha_edges()
		if proof:proof.blend_rect(thumb,Rect2i(0,0,S,S),Vector2i(i*S,k*S))
		var opaque=0
		for pix in depth:
			if pix>-50.:opaque+=1
		amount.append(opaque)
		if opaque<1304 or opaque>W*W*.9:valid=false
		thumb.generate_mipmaps()
		var raw=thumb.get_data()
		var packed=raw.compress(FileAccess.COMPRESSION_ZSTD)
		atlas.store_32(raw.size())
		atlas.store_32(packed.size())
		atlas.store_buffer(packed)
		size+=packed.size()
	print(KINDS[i]," ",span," ",amount)

func _project(tilt:float,span:float):
	var c=cos(tilt)
	var s=sin(tilt)
	var scale=W/span
	var center=span*.477
	for j in positions.size():
		var p=positions[j]
		var x=p.x*scale+S
		var y=(s*p.z-c*(p.y-center))*scale+S
		projected[j]=Vector3(x,y,s*(p.y-center)+c*p.z)
	depth.fill(-81.)
	output.fill(Color.TRANSPARENT)
	for index in range(0,indices.size(),3):
		_face(indices[index],indices[index+1],indices[index+2])

func _face(i:int,j:int,k:int):
	var a=projected[i]
	var b=projected[j]
	var c=projected[k]
	var den=(b.y-c.y)*(a.x-c.x)+(c.x-b.x)*(a.y-c.y)
	if absf(den)<.0001:return
	var x0=maxi(0,floori(minf(a.x,minf(b.x,c.x))))
	var y0=maxi(0,floori(minf(a.y,minf(b.y,c.y))))
	var x1=mini(W,ceili(maxf(a.x,maxf(b.x,c.x))))
	var y1=mini(W,ceili(maxf(a.y,maxf(b.y,c.y))))
	var fx=(b.y-c.y)/den
	var fy=(c.x-b.x)/den
	var gx=(c.y-a.y)/den
	var gy=(a.x-c.x)/den
	var leaves=colors[i].a>.61 and colors[i].a<.71
	var sheet:Image
	var scale=1.
	var end=0
	if leaves:
		var q=(uv[i]-uv[k]).cross(uv[j]-uv[k])
		var res=float(sheets[0].get_width())
		var layer=.5*log(maxf(.001,res*res*absf(q/den)))/log(2.)-.36
		sheet=sheets[clampi(roundi(layer),0,sheets.size()-1)]
		scale=sheet.get_width()
		end=int(scale)-1
	for y in range(y0,y1):
		var f0=fx*(.5-c.x)+fy*(y+.5-c.y)
		var g0=gx*(.5-c.x)+gy*(y+.5-c.y)
		for x in range(x0,x1):
			var f=f0+fx*x
			if f<.0:continue
			var g=g0+gx*x
			if g<.0:continue
			var h=1.-f-g
			if h<.0:continue
			var at=x+W*y
			var front=a.z*f+b.z*g+c.z*h
			if front<=depth[at]:continue
			var color=pigment[i]*f+pigment[j]*g+pigment[k]*h
			if leaves:
				var t=uv[i]*f+uv[j]*g+uv[k]*h
				var pixel=sheet.get_pixel(clampi(int(t.x*scale),0,end),clampi(int(t.y*scale),0,end))
				if pixel.a<.342:continue
				color*=pixel.srgb_to_linear()
			color.a=1.
			output.set_pixel(x,y,color.linear_to_srgb())
			depth[at]=front

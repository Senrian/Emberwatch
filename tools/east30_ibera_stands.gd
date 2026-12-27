extends "res://tools/east29_crops_stands.gd"
const KINDS=preload("res://tools/east30_ibera_trees.gd").KINDS
const DEST=preload("res://tools/east30_ibera_trees.gd").DEST
const SPROUT=[
	preload("res://assets/north/leaves_pine.png"),
	preload("res://assets/north/leaves_oak.png"),
	preload("res://assets/east30_ibera/sprig.res")
]

func _folder():return DEST
func _types():return KINDS
func _model(i):return load(DEST+KINDS[i]+".res")
func _prepare(mat,_mesh,i,_j):
	mat.set_shader_parameter("mode",3)
	mat.set_shader_parameter("base",SPROUT[i if i<3 else 0])

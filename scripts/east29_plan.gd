extends RefCounted
# Survey for Chengwan and the South Sea. X east, Z south. These are the
# same metres as the northern fjord. West and east share one daylight clock.
const CENTRE=Vector2(7008.,1440.)
const PITCH=Vector2(112.,96.)
const BASE=2.50
const MAIN_HALF=7.0
const SIDE_HALF=4.0
const NORTH=-1024.
const SOUTH=7168.
const EAST=14336.
const ORIGIN=Vector2(0.,-1024.)
const EXTENT=Vector2(14336.,8192.)
const CELL=4.
const COLS=3585
const ROWS=2049

static func lamp_state(clock:float,north:bool)->int:
	var t=fposmod(clock+(30. if north else .0),60.)
	return 2 if t<26. else (1 if t<29. else 0)

static func grid(i:int,j:int)->Vector2:
	return CENTRE+Vector2(i,j)*PITCH

static func node(i:int,j:int,y:float=BASE)->Vector3:
	var p=grid(i,j)
	return Vector3(p.x,y,p.y)

static func boulevard(i:int):
	return i%3==0

static func half(i:int):
	return MAIN_HALF if boulevard(i) else SIDE_HALF

static func blocks(p:Vector2,padding:float=.0)->bool:
	var off=(p-CENTRE).abs()
	return off.x<672.+padding and off.y<576.+padding

static func here(x:float,z:float)->bool:
	return x>4096. or z>4096.

static func closest(p:Vector3,offset:float=.0):
	var delta=Vector2(p.x,p.z)-CENTRE
	var crossing=(delta/PITCH).round().clamp(Vector2.ONE*-6.,Vector2.ONE*6.)
	var rel=(delta-crossing*PITCH).abs()
	if absf(delta.x)>672.+8.+offset or absf(delta.y)>576.+8.+offset:return INF
	return minf(rel.x-half(int(crossing.x)),rel.y-half(int(crossing.y)))-offset

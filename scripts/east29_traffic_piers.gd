extends RefCounted
# Distances are measured southward from the end of the municipal promenade.
# The wall, its handrails, the collision ramps and the gangway all read this
# schedule. Y on the causeway is relative to the local high-water coping.
const SITES=[231,232]
const BASE={231:Vector3(12416.,3.074,5232.),232:Vector3(11144.,4.074,4860.)}
const BERTHS={231:Vector3(12421.,-8.,5308.),232:Vector3(11149.,-8.,4936.)}
const NAMES={231:"潮汐港",232:"蚝湾村"}
const VESSELS={
	231:["潮汐","锦江渔 0231","36537d"],
	232:["蚝湾","蚝湾渔 0232","a8512d"]}
const DRY={231:9,232:7}
const FLOOR=-6.33
const COPING=10.
const LENGTH=5.7
const FLAT=2.4
const FLIGHTS=4
const START=COPING+FLIGHTS*LENGTH+(FLIGHTS-1)*FLAT
const LANDING=81.
const PART=8.2
const WORKSIDE=56.4
const HOUSE_X=-22.6
const HOUSE_Z=56.4
const LIGHTHOUSE=Vector3(92.,.0,5.45)
const MAST={231:LIGHTHOUSE,232:Vector3(-61.,.0,5.45)}
const SIGN=Vector3(4.28,.0,4.15)
const CRANE=Vector3(-31.,.0,5.33)
const PENS=[Vector3(11025,-8,4992),Vector3(11054,-8,4992),Vector3(11083,-8,4992),
	Vector3(11025,-8,5024),Vector3(11054,-8,5024),Vector3(11083,-8,5024)]
const BEACONS=[Vector3(12528,-8,5440),Vector3(12304,-8,5632),Vector3(11854,-8,5520)]
# Service points stay outside the protected swing radius of working lights
# and submerged lines. Order is shared with the player's voyage ledger.
const POSTS=[Vector3(12508,-8,5450),Vector3(12326,-8,5648),Vector3(11877,-8,5532),
	Vector3(11114,-8,4986),Vector3(11114,-8,5032),Vector3(11025,-8,5055),
	Vector3(11844,-8,5784),Vector3(12702,-8,5740),Vector3(10850,-8,5760)]
const LABELS=["东汊一号灯","金带礁二号灯","白水三号灯","一号吊养线","二号育肥线","三号暂养线",
	"旧航道回声","客轮锚地回声","西沙脊回声"]
const PEN_EXTENT=Vector2(6.37,8.52)
const NOTICE={231:"潮汐港    ·    救助站",232:"蚝湾村    ·    养殖社"}
const COUNTER={231:"港  湾  巡  护  站",232:"金  湾  生  蚝  社"}

static func steps(id:int)->int:return 14 if id==231 else 16
static func fall(id:int)->float:return (BASE[id].y-FLOOR)/FLIGHTS
static func local_floor(id:int)->float:return FLOOR-BASE[id].y
static func landing(j:int,id:int)->Vector3:
	return Vector3(.0,-fall(id)*j,COPING+j*(LENGTH+FLAT))

static func pier(id:int)->Vector3:
	return BASE[id]+Vector3(.0,local_floor(id),LANDING-5.)

static func work(id:int)->Vector3:
	return BASE[id]+Vector3(HOUSE_X,local_floor(id),HOUSE_Z)

static func area(id:int):
	var p=Vector2(BASE[id].x,BASE[id].z)
	return [
		Rect2(p+Vector2(-2.386,9.7),Vector2(4.772,71.46)),
		Rect2(p+Vector2(-18.81,54.18),Vector2(17.,4.44)),
		Rect2(p+Vector2(HOUSE_X-6.,HOUSE_Z-7.7),Vector2(12.,15.4))]

static func surface(z:float,id:int)->float:
	if z<=COPING:return BASE[id].y
	if z>=START:return FLOOR
	var step=(z-COPING)/(LENGTH+FLAT)
	var j=floori(step)
	return BASE[id].y-fall(id)*(j+clampf((z-landing(j,id).z)/LENGTH,.0,1.))

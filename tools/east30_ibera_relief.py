"""Localized rain incisions and collapsed spurs, west of the strait.

Process only the upper slopes of four inland blocks. Rivers, fixed plateau
margins and coastal flats are retained exactly. All units are metres.
"""
import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from east30_marches import box, fade

# west, east, north, south, foot level, relief retained, storm strength
SIDES = [
    (-1416, -632, 4468, 5196, 47., .72, 1.09), # old mill, high folded escarpment
    (-2744, -2192, 4288, 4876, 23., .91, .77), # white port, southern flank of the cap
    (-3128, -2772, 5720, 6108, 28., .81, .79), # inland shoulder above the cove
    (-1568, -1020, 5492, 6088, 49., .81, 1.05) # port road, western massif
]


def _catchments(rock, damp):
    # Route rain down the two strongest slopes. A shallow fan divides
    # between them rather than forming straight stair steps on diagonals.
    drops = []
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            if not (i or j):
                continue
            descent = (rock - np.roll(rock, (i, j), (0, 1))) / np.hypot(i, j)
            drops.append((i, j, np.maximum(.0, descent).astype('f') ** 4))
    total = sum(row[2] for row in drops)
    routing = [(i, j, gradient/(total + .001)) for i, j, gradient in drops]
    rain = .817 + np.clip(.41*damp, -.49, 1.)
    runoff = rain.copy()
    for _ in range(17):
        discharge = sum(np.roll(runoff * share, (-i, -j), (0, 1))
                        for i, j, share in routing)
        runoff = rain + .942*discharge
    return gaussian_filter(np.log1p(runoff), .81)


def _ridge(h, bed, relative, rain, ordinal):
    rng = np.random.default_rng(59427 + ordinal*39)
    z, x = np.indices(h.shape, dtype='f')

    def noise(radius):
        field = gaussian_filter(rng.standard_normal(h.shape, dtype='f'), radius)
        return field / max(.0001, field.std())

    swell = noise(11.)
    rubble = noise(1.49)
    sand = noise(.71)
    # Smooth the talus toe while preserving projecting rock higher up.
    foot = fade(bed+15., bed+118., h)
    core = .47*h + .36*gaussian_filter(h, 5.4) + .17*gaussian_filter(h, 12.)
    axis = gaussian_filter(h, 9.1)
    dz, dx = np.gradient(axis, 4.)
    uphill = np.hypot(dx, dz)
    tilt = np.clip(uphill*.819, .0, 1.)
    # Fault displacement follows the contour; deeply cut channels carry
    # the weathered material out of the gullies and onto low terraces.
    dx /= np.maximum(.13, uphill)
    dz /= np.maximum(.13, uphill)
    shift = (2.74*noise(6.8) + .83*rubble) * (.79 + .21*foot)
    bent = map_coordinates(core, (z + shift*dz, x + shift*dx), order=1, mode='reflect')
    massif = (bent-bed)*(relative+.034*(foot-.5)) + bed
    if ordinal == 0:
        # The high valley has two successive shelves of washed gravel.
        # Keep the bluff at the head of the valley, then fold low wooded
        # spurs in front of it. Two asymmetric ravines open toward town.
        side = (x*4.-216.)*.852 + (z*4.-796.)*.524
        front = (x*4.-216.)*.524 - (z*4.-796.)*.852
        run = front + 17.3*swell
        bench = (44. + .176*np.maximum(.0, run-114.)
                 + 22.*fade(203., 266., run) + 19.*fade(289., 363., run))
        fork = side+.194*front + 9.*swell
        bench -= (18.*np.exp(-np.square((fork-59.)/33.))
                  + 13.*np.exp(-np.square((fork+133.)/18.)))
        skirt = fade(-317., -161., side)*fade(304., 147., side)
        skirt *= fade(548., 323., front)
        massif += (bench-massif)*(.899*skirt)
        # Two high ribs above the upper shelf; their fracture planes run
        # obliquely across the valley and break the skyline at different heights.
        def spur(a, b, width, depth, drop):
            along = (side-a + 8.*swell + 2.17*rubble)/width
            high = (front-b + 4.9*swell + drop*(side-a))/depth
            radius = .62*np.hypot(along, high) + .38*np.maximum(np.abs(along), np.abs(high))
            return np.maximum(.0, 1.-radius)**1.26
        massif += np.maximum.reduce([
            67.*spur(-116., 493., 139., 93., .31),
            43.*spur(-17., 454., 81., 96., -.71),
            51.*spur(91., 394., 88., 76., .214)])
        tilt *= 1.-.847*skirt
        rain *= 1.-.39*skirt
    massif += (.96 + .91*foot) * (3.1*swell + 1.041*rubble)
    # Layered strike-slip remnants. Elongate ribs up and down the fall line.
    ribs = noise(3.15)
    fissure = noise(1.34)
    for t in (1.13, 1.81, 2.39):
        for terrain in (ribs, fissure):
            upper = map_coordinates(terrain, (z+t*dz, x+t*dx), order=1, mode='reflect')
            lower = map_coordinates(terrain, (z-t*dz, x-t*dx), order=1, mode='reflect')
            terrain += .241 * (upper + lower - 2.*terrain)
    fissure = np.clip(.744-np.abs(fissure*1.173+ribs*.281), -.93, .74)
    spur = rain * (.379+.621*tilt) * (5.67*ribs + 1.883*rubble + .824*sand)
    ledge = tilt*(1.57+.91*foot)*fissure
    mass = massif + spur + ledge
    runoff = _catchments(gaussian_filter(mass, .81), swell)
    carve = np.clip(runoff - gaussian_filter(runoff, 5.31), -1.19, 1.843)
    scour = (.34+.96*tilt) * (.477+.523*foot) * rain
    mass -= (5.149*carve + 2.41*np.maximum(.0, runoff-2.14))*scour
    # A talus fan joins the steep rock to the apron; intermittent hollows
    # can carry oak and pine well above the valley floor.
    slip = (.149 + .41*(1.-tilt)) * (.41 + .59*(1.-foot))
    mass += (gaussian_filter(mass, 1.17)-mass)*slip
    return mass


def weather(x, z, h, roads, lip, river, pads):
    result = h.copy()
    for i, (west, east, north, south, foot, relative, rain) in enumerate(SIDES):
        bounds = np.s_[(north-4096)//4:(south-4096)//4+1, (west+4096)//4:(east+4096)//4+1]
        xs, zs = x[bounds], z[bounds]
        original = h[bounds]
        room = np.minimum.reduce([xs-west, east-xs, zs-north, south-zs])
        margin = np.minimum.reduce([box(xs, zs, pad) for pad in pads])
        alpha = fade(1., 79., room) * fade(27., 72., roads[bounds])
        alpha *= fade(12., 52., lip[bounds]) * (river[bounds] <= -8.)
        inland = fade(11., 41., original)
        if i==0:
            dry = distance_transform_edt(original>.0)*4.
            inland = np.maximum(inland, fade(45., 111., dry))
        alpha *= fade(21., 57., margin)*inland
        alpha *= fade(1., 47., box(xs, zs, (-1984., 4936., 288., 247., .0)))
        proposed = np.maximum(11., _ridge(original, foot, relative, rain, i))
        result[bounds] += alpha*(proposed - original)
    return result

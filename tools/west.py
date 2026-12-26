"""Generate the western strip without mutating the original 4 m survey.

Run with Python + NumPy and SciPy. west.land is an unpadded field of
1537 rows by 273 columns followed by a byte-per-sample road-distance map.
All paths and shore outlines use packed little-endian Vector2 coordinates.
"""
from pathlib import Path
import os

os.environ["OPENBLAS_NUM_THREADS"] = "1"
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.ndimage import gaussian_filter, map_coordinates, zoom
from scipy.spatial import cKDTree


ROOT = Path(__file__).resolve().parents[1] / "assets"
OUT = ROOT / "west"
SIDE = 1537
WIDTH = 273
CAB = (-2465., 207., -2680., -735.)
AIR = (-2312., -1368., 328.)
STOPS = [(-2456, 252, 111, 78), (-2692, -760, 318, 52), (-2500, 1020, 76, 61)]
LAKE = (-2724., 1056., 72., 126., 223.)
PATHS = {
    "main": [(-1984, 236), (-2044, 223), (-2152, 206), (-2250, 227), (-2340, 253), (-2378, 252), (-2456, 252)],
    "pass": [(-2456, 252), (-2428, 178), (-2401, 103), (-2457, -3), (-2496, -86), (-2432, -150), (-2323, -156), (-2291, -237), (-2406, -336), (-2434, -413), (-2351, -476), (-2338, -548), (-2427, -613), (-2555, -656), (-2641, -742), (-2692, -760)],
    "camp": [(-2456, 252), (-2428, 326), (-2410, 393), (-2454, 503), (-2495, 601), (-2499, 702), (-2424, 837), (-2434, 918), (-2465, 970), (-2500, 1020)],
    "airfield": [(-2692, -760), (-2650, -823), (-2590, -916), (-2520, -1031), (-2523, -1150), (-2454, -1296), (-2384, -1360), (-2312, -1368)],
}


def blend(a, b, t):
    return a + (b - a) * t


def sm(a, b, t):
    u = np.clip((t - a) / (b - a), .0, 1.)
    return u * u * (3. - 2. * u)


def original(filename, dtype):
    return np.fromfile(ROOT / "north" / filename, dtype=dtype).reshape(SIDE, SIDE)[:, :WIDTH].copy()


def position(field, px, pz):
    indices = np.broadcast_arrays((np.asarray(pz) + 3072.) / 4., (np.asarray(px) + 3072.) / 4.)
    return map_coordinates(field, indices, order=1, mode="nearest")


def shoreline(a):
    return 1. + .107 * np.sin(3. * a + .97) + .065 * np.cos(5. * a + 2.7) + .037 * np.sin(8. * a - 1.3) + .014 * np.sin(a * 17. + .4)


def road(name, controls, old):
    nodes = np.array(controls, dtype=float)
    chain = np.r_[.0, np.cumsum(np.linalg.norm(np.diff(nodes, axis=0), axis=1))]
    spline = CubicSpline(chain, nodes, axis=0, bc_type="natural")
    samples = spline(np.linspace(.0, chain[-1], int(chain[-1] / 1.27) + 1))
    d = np.r_[.0, np.cumsum(np.linalg.norm(np.diff(samples, axis=0), axis=1))]
    total = d[-1]
    if name == "main":
        pins = [0., 24., 74., 163., 272., total - 93., total]
        mouth = float(position(old, samples[[0], 0], samples[[0], 1])[0])
        values = [mouth, mouth + 1.41, mouth + 6.17, 90., 98., 111., 111.]
    elif name == "pass":
        pins = [0., 89., 157., total - 123., total - 63., total]
        values = [111., 111., 119., 311., 318., 318.]
    elif name == "camp":
        pins = [.0, 91., 225., 393., 520., total - 78., total]
        values = [111., 111., 101., 93., 94., 76., 76.]
    else:
        pins = [.0, 69., 193., 371., total - 117., total]
        values = [318., 318., 325., 334., 328., 328.]
    y = PchipInterpolator(pins, values)(d)
    return np.column_stack([samples, y])


def groves(h, trail, rng):
    # Preselect the bands in metres on the same survey as the roads. This
    # avoids testing tens of thousands of 3D locations at scene startup.
    x = rng.uniform(-3062., -1984., 41100)
    z = rng.uniform(-2340., 1792., x.size)
    y = position(h, x, z)
    dz, dx = np.gradient(h, 4.)
    grade = np.hypot(position(dx, x, z), position(dz, x, z))
    r = rng.random(x.size)

    def field(scale):
        pixels = rng.standard_normal((round(6144 / scale), round(1088 / scale)))
        return map_coordinates(pixels, [(z + 3072.) / scale, (x + 3072.) / scale], order=3, mode="nearest")

    slope = field(74.)
    shade = field(27.)
    wet = field(163.)
    cover = slope * .56 + wet * .4 + shade * .42
    d = np.hypot(x + 2456., (z - 252.) * .71)
    conifers = sm(124., 209., y) * .64 + sm(341., -283., z) * .27
    grove = .58 + .33 * cover + conifers * .27
    grove *= sm(143., 262., d)
    grove *= sm(371., 301., y + slope * 19.)
    meadow = np.exp(-((x + 2422.) / 171.) ** 2 - ((z - 658.) / 262.) ** 2)
    grove *= 1. - .75 * meadow
    plantation = sm(145., 216., abs(x + 2685.)) * sm(734., 858., z) * sm(1415., 1310., z)
    grove += .38 * plantation
    grove += .314 * sm(2700., 2890., -x) * sm(737., 923., z) * sm(1401., 1200., z)
    scale = (.47 + .66 * rng.random(x.size)) * np.clip(.93 + .121 * cover, .51, 1.19)
    scale *= 1. - .42 * sm(254., 386., y)
    species = np.where(rng.random(x.size) < np.clip(.668 + .264 * plantation + conifers - .19 * shade, .0, 1.), 0, np.where(wet > .165, 2, 1))
    species = np.where(y > 307. + slope * 21., 3, species)
    ledge = (grade >= .853) | (y >= 373.) | (y < -2.1)
    selection = (r < np.where(ledge, .061, grove)) & (y > -4.1)
    species = np.where(ledge, 4, species)
    scale = np.where(ledge, rng.uniform(.63, 2.89, x.size), scale)
    # Do not cover adjoining platforms, the foot of each cable tower, or
    # either climb-out path. Leave a little margin for each tree crown.
    ax, az, _ = AIR
    selection &= (abs(x - ax) > 89. + 61. * sm(315., 594., abs(z - az))) | (abs(z - az) > 608.)
    for px, pz, _, radius in STOPS:
        selection &= np.hypot(x - px, z - pz) > radius + 8.
    cx, cz, tx, tz = CAB
    t = np.clip((cz - z) / (cz - tz), .0, 1.)
    selection &= (abs(x - blend(cx, tx, t)) > 15.) | (z < -790.) | (z > 240.)
    lx, lz, _, _, _ = LAKE
    selection &= (abs(x - lx) > 209.) | (abs(z - lz) > 321.) | (y > 73.12)
    selection &= (x < -2629.) | (abs(z - 1020.) > 83.) | (x > -2535.)
    selection &= position(trail, x, z) > 32.
    group = np.column_stack([x, z, scale, species])[selection].astype("<f4")
    print("forest count", len(group), np.bincount(group[:, 3].astype(int)))
    group.tofile(OUT / "forest.land")


def incision(z, mass, rng):
    """Drainage rills on the talus and ramps, in the fall line.

    Route runoff to the steepest lower neighbour. Wet scree smooths through
    fans at a lower grade; near the headwall, secondary flutes join it.
    """
    rows, width = z.shape
    ids = np.arange(rows * width, dtype=np.int32).reshape(z.shape)
    downstream = ids.copy()
    gain = np.zeros_like(z)
    for dz, dx in ((-1, 0), (1, 0), (0, -1), (0, 1), (1, 1), (1, -1), (-1, -1), (-1, 1)):
        slope = (z - np.roll(z, (dz, dx), (0, 1))) * (.707107 if dx and dz else 1.)
        mask = slope > gain
        gain = np.maximum(gain, slope)
        downstream[mask] = np.roll(ids, (dz, dx), (0, 1))[mask]
    downstream[[0, -1], :] = ids[[0, -1], :]
    downstream[:, [0, -1]] = ids[:, [0, -1]]
    active = ids != downstream
    rain = rng.uniform(.76, 1.24, z.shape) * active
    stream = rain.copy()
    route = downstream.ravel()
    for _ in range(39):
        stream = rain + .932 * active * np.bincount(route, stream.ravel(), minlength=z.size).reshape(z.shape)
    power = np.log1p(stream)
    cut = (gaussian_filter(power, 1.61) * 9.7 + gaussian_filter(power, .6) * 4.96) * sm(1.1, 6., gain)
    return z - cut * sm(13., 123., mass)


def extend_skyline():
    # Continue the same pass through the existing 16 m atmospheric field.
    # The landward edge of this field already blends to the playable 4 m
    # edge. A pointwise maximum keeps repeat generation idempotent.
    path = ROOT / "atmosphere" / "watershed.land"
    if not path.is_file():
        return
    data = np.fromfile(path, dtype="<f2").reshape(641, 897)
    x0, x1, z0, z1 = 139, 256, 289, 574
    x, z = np.meshgrid(np.arange(x0, x1) * 16. - 7168., np.arange(z0, z1) * 16. - 7168.)
    rng = np.random.default_rng(897811)
    def rough(a, b):
        src = rng.standard_normal((a, b))
        return zoom(src, (len(x) / a, x.shape[1] / b), order=3)
    broad, ridge, talus, snow = rough(33, 17), rough(71, 27), rough(146, 76), rough(280, 119)
    u = x + 17.8 * broad + 3.9 * ridge + 2.9 * talus
    v = z + 14. * broad + 5.1 * ridge + 2.6 * talus
    peaks = np.zeros_like(x)
    for px, pz, sx, sz, top in [
        (-3828, -1744, 731, 586, 619), (-3536, -1286, 534, 621, 651),
        (-3758, -853, 615, 437, 875), (-4108, -424, 704, 477, 958),
        (-3534, -131, 423, 348, 602), (-3910, 246, 812, 519, 836),
        (-4098, 724, 789, 599, 1039), (-3686, 777, 689, 679, 631),
        (-3967, 1132, 778, 654, 848), (-3733, 1204, 668, 486, 769),
        (-3611, 1435, 539, 689, 526), (-3808, 1582, 811, 666, 625),
    ]:
        d = np.hypot((u - px) / sx, (v - pz - (u - px) * .334) / sz)
        peaks = np.maximum(peaks, top * np.maximum(.0, 1. - .69 * d) ** 1.24)
    # Fractured upper slopes above the firn line. Keep the broad eastern
    # faces below about 42 degrees so the accumulation zone retains snow.
    ragged = .63 * ridge + .37 * broad
    serrated = 28. * broad + 14. * abs(ragged) + 6.1 * talus + 3.6 * snow
    serrated -= 28. * (1. - sm(.0, .53, abs(broad)))
    outline = sm(-4912., -4304., x) * sm(-3072., -3441., x) * sm(-2544., -1872., z) * sm(2000., 1424., z)
    highlands = blend(-91., 134. + .915 * peaks + gaussian_filter(serrated, .53), outline)
    target = data[z0:z1, x0:x1]
    target[:] = np.where(outline > .001, np.maximum(target, highlands), target)
    data.tofile(path)


def generate():
    OUT.mkdir(parents=True, exist_ok=True)
    old = original("coast.land", "<f4")
    old_road = original("coast.trail", "u1")
    coords = np.arange(-3072, 3073, 4, dtype=np.float32)
    x, z = np.meshgrid(coords[:WIDTH], coords)
    rng = np.random.default_rng(229374)

    def noise(metres):
        shape = (round(6144 / metres) + 1, round(1088 / metres) + 1)
        source = rng.standard_normal(shape, dtype=np.float32)
        return zoom(source, (SIDE / shape[0], WIDTH / shape[1]), order=3)

    broad = noise(246.)
    spur = noise(117.)
    fold = noise(56.)
    crags = noise(27.)
    chip = noise(13.)
    grit = noise(7.5)
    relief = 1.8 * fold + .671 * crags + .231 * chip + .091 * grit
    valley = -2463. - 214. * sm(113., -882., z) - 92. * sm(585., 1130., z)
    axis = valley + 29. * np.cos(z * .012) + 16. * spur
    saddle = sm(186., -887., z)
    base = 106. + 215. * saddle - 23. * sm(240., 927., z)
    base += 72. * sm(-1080., -1821., z) - 88. * sm(1488., 1886., z)
    hummocks = 9.4 * broad + 6.1 * spur + relief
    h = base + hummocks + 22. * sm(163., 436., abs(x - axis))

    # Differential erosion of the carbonate ramparts. Each buttress has
    # a broad apron of talus and an asymmetrical, fluted headwall.
    u = x + 18.3 * spur + 5.61 * fold + 2.04 * crags + .94 * chip
    v = z + 16.8 * broad - 9.3 * fold + 3.52 * crags - 1.07 * chip
    ridges = np.zeros_like(h)
    peaks = [
        (-3013, -2154, 329, 404, 247, -.35),
        (-2660, -1857, 211, 278, 228, .48),
        (-2935, -1381, 253, 428, 330, -.16),
        (-2916, -936, 168, 223, 335, .36),
        (-2995, -476, 258, 412, 422, -.21),
        (-2844, -284, 147, 232, 401, .42),
        (-2786, -172, 119, 126, 349, -.22),
        (-2951, 84, 218, 251, 496, .53),
        (-3048, 365, 281, 253, 284, -.82),
        (-2926, 638, 179, 262, 415, .74),
        (-3042, 885, 185, 229, 453, -.44),
        (-3011, 1190, 181, 281, 487, .08),
        (-2903, 1447, 225, 203, 173, .61),
        (-2532, 1563, 316, 167, 147, -.41),
        (-2126, -1103, 142, 312, 132, -.41),
        (-2150, -566, 144, 234, 167, .2),
        (-2153, -239, 147, 312, 186, .31),
        (-2161, 648, 166, 213, 243, .45),
        (-2228, 864, 147, 193, 141, -.34),
        (-2322, 1323, 195, 205, 81, -.53),
    ]
    for cx, cz, rx, rz, altitude, bearing in peaks:
        c, s = np.cos(bearing), np.sin(bearing)
        a = ((u - cx) * c + (v - cz) * s) / rx
        b = ((v - cz) * c - (u - cx) * s) / rz
        radius = (abs(a) ** 2.46 + abs(b) ** 2.46) ** (1. / 2.46)
        facets = .066 * fold + .037 * crags + .011 * chip
        face = sm(.619, .247, radius + facets)
        scree = sm(1.52, .18, radius) ** 1.49
        crest = np.maximum(.0, 1. - radius) ** 1.31
        prominence = .386 * scree + .307 * face + .307 * crest
        detail = (.031 * crags + .047 * fold + .013 * chip) * face
        ridges = np.maximum(ridges, altitude * (prominence + detail))
    # Jagged shoulders and ledges rise above the main mass. Unequal
    # runout lengths preserve views through the saddles between summits.
    flutes = zoom(rng.standard_normal((132, 7), dtype=np.float32), (SIDE / 132., WIDTH / 7.), order=3)
    bands = zoom(rng.standard_normal((292, 11), dtype=np.float32), (SIDE / 292., WIDTH / 11.), order=3)
    trough = 1. - sm(.0, .437, abs(flutes + .226 * bands + .12 * crags))
    fluted = .82 + .42 * sm(.05, .62, np.abs(flutes + .27 * bands)) - .19 * trough
    for px, pz, rx, rz, rise in [
        (-2854, -305, 201, 74, 338), (-2788, -181, 161, 65, 314),
        (-2851, -71, 184, 61, 372), (-2964, 145, 208, 74, 342),
        (-2971, 246, 168, 73, 306), (-2916, 423, 149, 61, 303),
        (-2946, 676, 181, 94, 360), (-2991, 846, 218, 84, 376),
        (-3019, 965, 189, 67, 337), (-3032, 1044, 193, 63, 295),
        (-2981, 1136, 168, 62, 429), (-2932, 1262, 149, 78, 376),
        (-2880, 1370, 121, 127, 346), (-2904, -918, 170, 96, 246),
        (-2911, -741, 196, 85, 267), (-3058, -541, 267, 157, 314),
    ]:
        dx = np.abs((u - px) / rx)
        dz = np.abs((v - pz - .253 * (u - px)) / rz)
        shoulder = np.maximum(dx * .77 + dz * .41, dz)
        horn = sm(1.36, .31, shoulder + .061 * fold) ** .82
        ridges = np.maximum(ridges, rise * horn * (.89 + .11 * fluted))
    high = sm(42., 223., ridges)
    ridges += high * (25. * fold + 19. * (fluted - 1.) + 9. * bands - 24. * trough)
    ridges += sm(73., 218., ridges) * (6. * crags + 3.7 * chip)
    h += ridges * (1. - .203 * sm(303., 57., ridges))
    h += sm(38., 184., ridges) * (8.7 * crags + 3.74 * chip + 1.32 * grit)
    h += sm(-1663., -2044., z) * (42. + 28. * broad + 18. * spur + 2.8 * relief)
    h = incision(gaussian_filter(h, .42), ridges, rng)
    h = gaussian_filter(h, .376)
    # Leave room above the tallest summit for the 690 m flight ceiling.
    h = np.where(h > 418., 418. + 251. * (1. - np.exp(-(h - 418.) / 251.)), h)

    # Give the cirque a floor wide enough for pine stands between the
    # moraine and the water; reserve the tall rifted faces for the plateau.
    moraine = sm(508., 886., z) * sm(1668., 1280., z) * sm(2675., 2795., -x)
    baseline = 76. + 23. * sm(2836., 3065., -x) + 11. * np.sin(z * .013)
    distance = np.clip((-x - 2814.) / 257., .0, 1.)
    basin = sm(826., 1017., z) * sm(1273., 1096., z)
    theatre = baseline + 5.7 * spur + relief + (gaussian_filter(h, 3.1) - 76.) * (.076 + .241 * distance ** 1.56)
    theatre -= 24. * basin * distance
    h = blend(h, theatre, moraine)
    # The core rock mass is cut by longitudinal gullies. Rounded shoulders
    # connect crags across the lower benches instead of pencil-like peaks.
    # Keep low shoulders forested. In the main valley a wide bowl leaves
    # a view of the hanging glaciers between the two nearer rock walls.
    bay = sm(-170., 240., z) * sm(728., 518., z) * sm(2510., 2810., -x)
    saddle = 99. + 44. * sm(2754., 3065., -x) + hummocks * .86
    h = blend(h, saddle + (h - 102.) * .32, bay)
    shoulder = .71 * sm(15., 153., ridges)
    h = blend(h, gaussian_filter(h, 3.61), shoulder)
    step = sm(34., 187., ridges)
    h += step * (2.3 * crags + .82 * chip + .392 * grit)
    # A shallow, irregular tarn at 72 metres. The bathymetry and the map
    # use the same polar shoreline; only the outer apron gains loose scree.
    lx, lz, level, rx, rz = LAKE
    dx, dz = (x - lx) / rx, (z - lz) / rz
    angle = np.arctan2(dz, dx)
    dist = (np.hypot(dx, dz) - shoreline(angle)) * rx
    depth = np.clip(dist * .214, -15., 12.) + (.431 * fold + .13 * crags + .072 * chip) * sm(-.2, 13., abs(dist))
    apron = level + depth + sm(9., 63., dist) * (2.61 * fold + 1.34 * crags)
    h = blend(h, apron, sm(83., 7., dist))
    lake_area = (abs(x - lx) <= 196.) & (abs(z - lz) <= 319.)
    h = np.where(lake_area & (dist > 6.), np.maximum(h, level + 1.23), h)

    paths = {k: road(k, line, old) for k, line in PATHS.items()}
    all_points = np.concatenate(list(paths.values()))
    tree = cKDTree(all_points[:, :2])
    distance, idx = tree.query(np.column_stack([x.ravel(), z.ravel()]), workers=1)
    distance = distance.reshape(x.shape).astype(np.float32)
    road_height = all_points[idx, 2].reshape(x.shape).astype(np.float32)
    # Smooth the outer bank where two switchbacks meet. Preserve the small
    # crown between the wheel tracks on walkable grade.
    seam = sm(1988., 2156., -x) * sm(1992., 1760., z)
    h = blend(old, h, seam)
    cut = road_height + .063 * chip + .024 * grit
    approach = blend(gaussian_filter(road_height, 4.3), cut, sm(32., 7., distance))
    h = blend(h, approach, sm(84., 9., distance) * sm(1988., 2004., -x))

    # Preserve cable clearance above the hanging valley. The ends sit on
    # exact level foundations; the middle spans look down into the basin.
    cx, cz, tx, tz = CAB
    t = np.clip((cz - z) / (cz - tz), .0, 1.)
    offset = abs(x - blend(cx, tx, t))
    line = blend(111., 318., t)
    margin = sm(280., 205., z) * sm(-831., -728., z) * sm(84., 15., offset)
    sag = 46. * np.maximum(.0, np.sin(np.pi * t)) ** 1.6 * (.73 + .19 * np.sin(z * .017))
    floor = line - sag + np.clip(2.31 * fold + .68 * crags, -5., 1.41)
    h = blend(h, np.minimum(h, floor), margin)
    for px, pz, elev, radius in STOPS:
        r = np.hypot(x - px, z - pz)
        blend_end = radius + 58.
        pad = sm(blend_end, radius + 6., r)
        h = np.where(r <= radius + 6., elev, blend(h, elev, pad))
        h = blend(h, approach, sm(19., 8., distance) * sm(radius + 6., radius + 14., r) * sm(blend_end, radius + 18., r))
    r = np.hypot(x + 2692., z + 760.)
    ceiling = blend(318., line + 1.4, sm(58., 73., r))
    cutout = sm(35., 13., offset) * sm(-641., -676., z)
    h = blend(h, np.minimum(h, ceiling), cutout)
    # Roll the west end of the summer pasture down towards the shore.
    # The cabin platform is preserved, with clear sight lines from the deck.
    portal = sm(940., 999., z) * sm(1120., 1057., z) * sm(-2553., -2572., x)
    margin = np.hypot(x + 2500., z - 1020.)
    crest = 76. - sm(67., 92., margin) * 3.42
    h = blend(h, np.minimum(h, crest), portal * sm(65., 73., margin) * sm(-2657., -2612., x))
    # Flat mountain runway. Extend approach protection beyond the thresholds.
    ax, az, elevation = AIR
    lateral, forward = np.abs(x - ax), np.abs(z - az)
    edge = np.maximum(lateral - 72., forward - 312.)
    gap = sm(162., 79., lateral) * sm(683., 591., forward)
    limit = elevation + np.maximum(0., forward - 314.) * .089
    h = blend(h, np.minimum(h, limit), gap)
    h = blend(h, elevation, sm(109., .0, edge))
    h = np.where((x >= -1988.) | (z >= 1992.), old, h).astype("<f4")
    trail = np.minimum(old_road, np.clip(distance * 4., 0., 254.).astype(np.uint8))
    trail = np.where(x >= -1988., old_road, trail).astype(np.uint8)
    assert np.isfinite(h).all()
    assert np.array_equal(h[:, -1], old[:, -1]) and np.array_equal(h[z >= 1992.], old[z >= 1992.])
    assert np.array_equal(trail[:, -1], old_road[:, -1])
    assert np.all(h[(lateral <= 70.) & (forward <= 310.)] == elevation)
    for px, pz, elev, radius in STOPS:
        assert np.all(h[np.hypot(x - px, z - pz) <= radius + 4.] == elev)
    for name, route in paths.items():
        y = position(h, *route[:, :2].T)
        grade = np.abs(np.diff(y)) / np.linalg.norm(np.diff(route[:, :2], axis=0), axis=1)
        assert grade.max() < .245
        print(name, len(route), "worst", round(float(grade.max()), 3), "p99", round(float(np.percentile(grade, 99)), 3), "near", route[int(grade.argmax())].round(2))
        route[:, :2].astype("<f4").tofile(OUT / (name + ".trail"))
    t = np.linspace(0., 1., 1001)
    clearance = blend(111., 318., t) - position(h, blend(cx, tx, t), blend(cz, tz, t))
    assert np.min(clearance) > -6.9 and np.max(h) < 635.
    print("cable floor above line", round(float(-np.min(clearance)), 3), "middle clearance", round(float(clearance[500]), 2))
    print("highest playable point", float(h[(-2032 <= z) & (x >= -3032.)].max()))
    print("height range", round(float(h.min()), 1), round(float(h.max()), 1))
    polar = np.linspace(.0, 2. * np.pi, 385)
    ring = np.column_stack([lx + rx * np.cos(polar) * shoreline(polar), lz + rz * np.sin(polar) * shoreline(polar)])
    ring.astype("<f4").tofile(OUT / "lake.trail")
    with (OUT / "west.land").open("wb") as f:
        h.tofile(f)
        trail.tofile(f)
    groves(h, trail, rng)
    extend_skyline()


if __name__ == "__main__":
    generate()

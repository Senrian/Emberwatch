"""Bake one tiling organic horizon shared by the three regional surveys.

The four channels hold linear reflectance, decomposition state, and a signed
surface gradient. Shape details are generated in real units (one texel = 5 mm).
No photographs, external files or editor import are required.
"""
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy.ndimage import gaussian_filter

DEST = Path(__file__).resolve().parents[1] / "assets" / "east29_fields" / "humus.land"
N = 768


def main():
    rng = np.random.default_rng(230711)
    rand = rng.uniform

    def noise(radius):
        field = gaussian_filter(rng.standard_normal((N, N), dtype="f"), radius, mode="wrap")
        return field / field.std()

    chips = noise(.72)
    moss = noise(19.) + noise(8.1)*.41
    moisture = noise(66.) + .43*moss
    grain = noise(1.82) + .386*chips
    depth = .24*grain + .061*chips + .39*moss
    tint = .319 + .064*grain + .046*chips + .07*moss
    light = .349 - .056*moisture + .062*grain + .041*chips
    # Exposed cold zones retain dark wet fibers, the hollows catch broad leaves.
    for layer, amount in [(0, 1180), (1, 936), (2, 3160)]:
        for _ in range(amount):
            x0, z0 = rng.integers(N, size=2)
            if layer == 1 and moss[z0, x0] < -.565 and rng.random() < .69:
                continue
            ang = rand(0., np.pi * 2.)
            co, si = np.cos(ang), np.sin(ang)
            span = int(rand(*[(10, 39), (19, 35), (8, 24)][layer]))
            start, end = -span//2-2, span//2+3
            dz, dx = np.ogrid[start:end, start:end]
            u = .5 + (co*dx + si*dz) / span
            transverse = si*dx - co*dz
            curve = (1.-(u*2.-1.)**2)*rand(-.13, .13)*span
            pine = layer == 2
            blade = layer == 1
            half = rand(*[(.45, 1.67), (.147, .305), (.26, .58)][layer])
            if blade:
                half *= span
                tooth = np.sin(u*rand(25., 52.) + np.sign(transverse))
                radius = half * np.maximum(.0, np.sin(np.pi*np.clip(u, 0, 1)))**.75
                radius *= .867 - .285*(u-.5) + .098*tooth
                width = np.abs(transverse - curve)
                central = np.exp(-width*1.62)
                veins = np.cos(u*55.1 - width*1.043 + .48*np.sin(u*12.))
                value = rand(.392, .829) + .063*veins + .191*central + .053*(u-.5)
                height = .374 + .911*np.clip(width/half, .0, 1.)**1.56 + .253*central + .179*veins
                age = rand(.494, .981)
            else:
                radius = half*(1.203-u*(.94 if pine else .42))
                width = np.abs(transverse-curve)
                core = np.clip(1. - width / max(.1,half), .0, 1.)
                value = rand(.381, .694) + .18*core
                height = (.23 if pine else .47) + half*core
                age = rand(.55, .929) if pine else rand(.231, .576)
            inside = (u>.0) & (u<1.) & (width < radius + .51)
            z, x = np.nonzero(inside)
            idx = (z0 + z + start)%N, (x0 + x + start)%N
            fade = np.clip((radius-width+.51)[inside], .0, 1.)
            if blade:
                # Narrow vein splits and occasional broken edges.
                fade *= np.clip((1.001 - width[inside]/half)*5.17 + .74*chips[idx], .0, 1.)
            depth[idx] += height[inside] * fade
            light[idx] += (value[inside] - light[idx])*fade
            tint[idx] += (age-tint[idx])*fade
    grain = gaussian_filter(depth, .57, mode="wrap")
    relief = depth - gaussian_filter(depth, 2.7, mode="wrap")
    pixels = np.empty((N, N, 4), dtype="f")
    pixels[:, :, 0] = light + .054*chips + .114*np.clip(relief, -1., .51)
    pixels[:, :, 1] = tint + .059*chips
    for i in range(2):
        pixels[:, :, i+2] = .5 + .41*(np.roll(grain, 1, axis=1-i) - np.roll(grain, -1, axis=1-i))
    packed = zlib.compress(np.rint(np.clip(pixels, 0., 1.)*255.).astype("u1").tobytes(), 5)
    tmp = DEST.with_suffix(".staging")
    tmp.write_bytes(struct.pack("<4sI", b"SOIL", N) + packed)
    tmp.replace(DEST)
    print("Organic horizon", N, "px", len(packed), "bytes, reflectance", pixels[:, :, 0].mean())


if __name__ == "__main__":
    main()

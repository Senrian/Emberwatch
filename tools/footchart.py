"""Render hillshade, contour lines, water and main roads from the same
survey as the player's 3D collision mesh. Origin is in northing/easting
game metres, not the position of the camera. Run after watershed.py.
"""
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates

BASE = Path(__file__).resolve().parents[1] / "assets"
OUT = BASE / "canyon"
SIDE = 906
ORIGIN = (-1776,-291)


def chart():
    with (OUT/"whitehart.land").open("rb") as source:
        x0, z0, width, height = np.fromfile(source,"<i4",4)
        basin = np.fromfile(source,"<f4").reshape(height,width,4)
    land = np.fromfile(BASE/"north/coast.land","<f4").reshape(1537,1537)
    trails = np.fromfile(BASE/"north/coast.trail","u1").reshape(1537,1537)
    row, col = np.indices((SIDE,SIDE),np.float32)
    x, z = col + ORIGIN[0], row + ORIGIN[1]
    u, v = x-x0,z-z0
    coords = [z*.25+768,x*.25+768]
    h = map_coordinates(land,coords,order=1)
    active = (u>=0)&(u<width)&(v>=0)&(v<height)
    h[active] = basin[v[active].astype(int),u[active].astype(int),0]
    bank = map_coordinates(basin[:,:,1],[v,u],cval=1024,order=1)
    road = map_coordinates(trails,coords,order=1).astype(np.float32)*.25
    smoothed = gaussian_filter(h,1.5)
    dy,dx = np.gradient(smoothed)
    slope = np.hypot(dx,dy)
    shade = (.84+.83*dy+.65*dx)/np.sqrt(1.+slope**2)
    ramp = np.array([[85,120,96],[111,134,104],[130,137,104],
                     [155,147,109],[167,149,113],[181,166,134],[231,219,185]],np.float32)
    elevation = [-8,24,59,104,155,191,241]
    rgb = np.stack([np.interp(h,elevation,c) for c in ramp.T],axis=2).astype(np.float32)
    def mix(t,base):
        rgb[:] += t[...,None]*(np.asarray(base,np.float32)-rgb)
    rgb *= np.clip(.47+shade*.52,.42,1.32)[...,None]
    lines = np.abs((smoothed+8.+5.)%10.-5.)/(slope+.03)
    major = np.abs((smoothed+8.+25.)%50.-25.)/(slope+.03)
    mix(.29*np.exp(-(lines/.73)**2),[59,53,37])
    mix(.37*np.exp(-(major/1.02)**2),[55,49,35])
    mix(.81*np.clip((4.2-road)*.67,0.,1.),[243,212,156])
    # Sky blue near shore, deep water further offshore.
    wet = np.clip(np.maximum(-7.-h,.5-bank),0,1)
    mix(wet,[55,114,130])
    mix(.65*wet*np.clip(1.+np.maximum(bank/6.,(h+8.)/8.),0,1),[148,204,194])
    rgb += np.random.default_rng(4217).normal(0,2.4,h.shape)[...,None]
    np.uint8(np.clip(rgb,0,255)).tofile(OUT/"whitehart_map.land")


if __name__ == "__main__":
    chart()

"""Read USGS 3DEP one-metre floating point heights for the terrain bake.

Download the x58y541 Mt Baker 2015 DEM listed in CREDITS into a scratch
directory. Call python tools/terrain_survey.py path/to/wa.tif cache.npy.
Run outside the engine. Only the blended in-game surface is distributed.
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt

def read_survey(src):
    # 10 by 10 km plus six samples of overlap at each side. Read scan bands
    # rather than duplicating the lidar field in several working arrays.
    Image.MAX_IMAGE_PIXELS = 101_000_000
    out=np.empty((2500,2500),'f')
    with Image.open(src) as dem:
        if dem.size!=(10012,10012) or dem.mode!='F':
            raise ValueError("Expected x58y541 one-metre elevation grid")
        for z in range(0,2500,100):
            band=np.asarray(dem.crop((6,z*4+6,10006,z*4+406)))
            cell=band.reshape(100,4,2500,4)
            out[z:z+100]=cell.mean(axis=(1,3))
    # Outside the lidar flight line the raster can contain NODATA values.
    valid=np.isfinite(out)&(out>50)&(out<3500)
    if not np.all(valid):
        indices=distance_transform_edt(~valid,return_indices=True,return_distances=False)
        out=out[tuple(indices)]
    print('coverage',valid.mean(),'elevation span',out.min(),out.max())
    return out

if __name__=='__main__':
    result=read_survey(Path(sys.argv[1]))
    np.save(Path(sys.argv[2]),result)

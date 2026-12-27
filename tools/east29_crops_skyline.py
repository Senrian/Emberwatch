"""Extend the non-traversable watershed behind the eastern roads.

Relief comes from the project's own measured mountain range. A rotated
ridge belt supplies the broad forms, slope drainage and high-frequency
erosion. Follow the playable survey exactly along the south edge.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates

ROOT=Path(__file__).resolve().parents[1]/'assets'
WEST,EAST,NORTH,SOUTH,STEP=4096,14336,-7168,-1024,8
SHAPE=(2049,EAST//4+1)

def ramp(a,b,x):
    t=np.clip((x-a)/(b-a),0.,1.)
    return t*t*(3.-2.*t)

def pick(field,x,z,order=1):
    return map_coordinates(field,[z,x],order=order,mode='reflect')

def bake():
    ref=np.fromfile(ROOT/'atmosphere/watershed.land',dtype='<f2').reshape(641,897).astype('f')
    land=np.memmap(ROOT/'east29/delta.land',dtype='<f4',mode='r',offset=EAST,shape=SHAPE)
    x,z=np.meshgrid(np.arange(WEST,EAST+1,STEP,dtype='f'),np.arange(NORTH,SOUTH+1,STEP,dtype='f'))
    # Preserve the known massif beyond the reservoir. Use a cubic sample
    # for continuous slopes between the original sixteen-metre posts.
    old=pick(ref,(x+7168.)/16.,(z+7168.)/16.,3)
    u=(x-9810.)*.0611+(z+3812.)*.0141+356.
    v=(z+3456.)*.0489-(x-9312.)*.0104+162.
    u+=13.*np.sin(z*.00231)+7.*np.sin(x*.00211-z*.00038)
    v+=9.*np.sin(x*.00191+z*.00067)+4.*np.sin(z*.00304)
    strata=pick(ref,u,v,3)
    lo=gaussian_filter(strata,14.)
    plate=ramp(-1510.,-5150.,z+311.*np.sin(.00189*x))
    high=lo*(.338+.583*plate)+109.
    high+=(173.+91.*np.sin(.00245*x))*np.exp(-((z+2214.+206.*np.cos(.00214*x))*.00163)**2)
    high+=(strata-lo)*(.827+.213*plate)
    # Lower, irregular foothills by the eastern strait. The range loses
    # height toward the outer sea rather than ending in a vertical cut.
    shore=13760.+101.*np.sin(.00411*z)+51.*np.sin(.00778*z-.00311*x)
    high=-41.+ramp(322.,-533.,x-shore)*ramp(-7144.,-6117.,z)*(high+41.)
    blend=ramp(5632.,7024.,x)
    field=old+(high-old)*blend
    # Successive drainage scales, each taken at a different bearing. No
    # random height static or per-tile offsets on shared borders.
    sculpt=ref-gaussian_filter(ref,2.43)
    cleft=pick(sculpt,(x*.0773+z*.0381)-181.,(z*.0773-x*.0381)+762.,3)
    crinkle=pick(ref-gaussian_filter(ref,1.21),x*.105-z*.0791,z*.105+x*.0791,3)
    strength=ramp(4100.,4280.,x)*ramp(54.,263.,field)
    field+=strength*(cleft*.41+crinkle*.423)
    # Blend the actual border to a longer, conditioned profile, otherwise
    # a steep bank follows the entire parallel across the range.
    q=land[:40,WEST//4::2].copy()*4.
    north=q[0,:]
    apron=gaussian_filter1d(north,4.73)
    slope=gaussian_filter1d((q[1:5].mean(0)-q[13:17].mean(0))/48.,6.11)
    offset=-(z+1024.)
    low=north+(apron-north)*ramp(1.,90.,offset)
    low+=np.clip(slope,-.391,.391)*np.minimum(102.,offset)
    width=410.+np.clip(.746*(field-low),-103.,344.)
    weight=1.-ramp(.0,width,offset)
    field+=(low-field)*weight
    field+=strength*(cleft*.281+crinkle*.271)*weight*ramp(.0,79.,offset)
    field[-1,:]=north
    # Do not manufacture a new skyline at the west seam.
    field=old+(field-old)*ramp(4096.,4256.,x)
    result=field.astype('<f2')
    assert np.isfinite(result).all() and np.max(result)<1667
    assert np.max(abs(result[-1,20:].astype('f')-north[20:]))<.14
    assert np.max(result[:,-1])<-12.
    result.tofile(ROOT/'east29_fields/far_range.land')
    print('Far range',result.shape, 'elevation',float(result.min()),float(result.max()))
    for row in range(0,len(result)-1,128):
        print(row*STEP+NORTH, *['%4d'%np.max(result[row:row+128,i:i+128]) for i in range(0,result.shape[1]-1,128)])
    dx,dz=np.gradient(result.astype('f'),float(STEP))
    print('gradient quantiles',np.round(np.percentile(np.hypot(dx,dz),[25,50,75,95,99,100]),3))

if __name__=='__main__':
    bake()

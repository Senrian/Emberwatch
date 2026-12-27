"""Binary 256 m forest cells and 144 m streambank cells for both 4 m surveys."""
import math
import struct
import zlib
import numpy as np
from scipy.ndimage import gaussian_filter
from east30_marches import fade

def woodland(DEST,terrain,rng,W,N,x,z,h,k,s,slope):
    NZ,NX=terrain.shape
    cols=NX//64
    total=cols*(NZ//64)
    backdrop=np.zeros_like(terrain,dtype='f')
    a=np.rint((x-W)*.25).astype(int)
    b=np.rint((z-N)*.25).astype(int)
    np.add.at(backdrop,(b,a),np.where(k<11,1.,.254)*s*s)
    shadow=gaussian_filter(backdrop,.792)+.612*gaussian_filter(backdrop,1.87)
    packed=np.empty((NZ,NX,2),dtype='u1')
    packed[:,:,0]=np.rint(255.*np.exp(-2.863*shadow))
    short=gaussian_filter(terrain,2.67)
    long=gaussian_filter(terrain,11.61)
    curve=.219*(terrain-short)+.058*(terrain-long)
    packed[:,:,1]=np.rint(255.*(.5+.413*np.tanh(curve)))
    canopy=zlib.compress(packed.tobytes(),6)
    cells=((z//64.)%4*4+(x//64.)%4).astype('i4')
    tile=((z-N)//256.*cols+(x-W)//256.).astype('i4')
    seq=np.argsort(tile*16+cells,kind='stable')
    index=np.r_[0,np.cumsum(np.bincount(tile,minlength=total))]
    n=np.count_nonzero(np.diff(index))
    path=DEST/'woodland.staging'
    largest=0
    with path.open('wb') as f:
        f.write(struct.pack('<4sIIII',b'WOOD',3,n,NX,len(canopy)))
        f.write(canopy)
        for key in range(total):
            m=seq[index[key]:index[key+1]]
            if not len(m):continue
            tx=key%cols+W//256
            tz=key//cols+N//256
            counts=np.bincount(cells[m],minlength=16)
            largest=max(largest,int(counts.max()))
            span=np.cumsum(counts)
            buf=np.zeros((len(m),16),dtype='<f4')
            seed=rng.random(len(m))
            lean=np.sin(.032*x[m]+.014*z[m])+np.cos(.086*x[m]-.026*z[m])
            width=1.+.189*(seed-.5)+.087*lean
            high=1.-.179*(seed-.5)-.066*lean
            high*=1.-.447*fade(.42,1.16,slope[m])
            buf[:,0]=buf[:,10]=np.round(64.*s[m]*np.where(k[m]<5 if W<0 else k[m]<4,width,1.))/64.
            buf[:,5]=np.round(64.*s[m]*np.where(k[m]<5 if W<0 else k[m]<4,high,1.))/64.
            buf[:,3]=np.round((x[m]-tx*256.-128.)*128.)/128.
            buf[:,7]=np.round(h[m]*128.)/128.
            buf[:,11]=np.round((z[m]-tz*256.-128.)*128.)/128.
            buf[:,12]=k[m]
            buf[:,13]=rng.integers(0,256,len(m))/256.
            buf[:,14]=rng.integers(0,256,len(m))/256.
            buf[:,15]=1.
            data=zlib.compress(buf.tobytes(),5)
            f.write(struct.pack('<hhff16HI',tx,tz,h[m].min(),h[m].max(),*span,len(data)))
            f.write(data)
    (DEST/'strata.staging').replace(DEST/'strata.land')
    path.replace(DEST/'woodland.land')
    print('Tiles',n,'largest near cell',largest,'MiB',round((DEST/'woodland.land').stat().st_size/1048576,3))


def wetlands(DEST,CELL,ROWS,kind,x,y,z,spin,sw,sy,sd,tone,tone2,wet):
    tx=(x//CELL).astype(int)
    tz=(z//CELL).astype(int)
    tile=tx+tz*512
    keys,counts=np.unique(tile,return_counts=True)
    sequence=np.argsort(tile*ROWS+kind,kind='stable')
    data=np.zeros((len(x),16),dtype='<f4')
    co=np.cos(spin)
    si=np.sin(spin)
    data[:,0]=co*sw
    data[:,2]=si*sd
    data[:,3]=x-(tx+.5)*CELL
    data[:,5]=sy
    data[:,7]=y
    data[:,8]=-si*sw
    data[:,10]=co*sd
    data[:,11]=z-(tz+.5)*CELL
    data[:,12]=tone
    data[:,13]=tone2
    data[:,14]=wet
    data[:,15]=1.
    path=DEST/'streambanks.staging'
    count=0
    with path.open('wb') as f:
        f.write(struct.pack('<4sIII',b'SEED',1,CELL,len(keys)))
        for key,n in zip(keys,counts):
            ids=sequence[count:count+n]
            count+=n
            chunk=data[ids].copy()
            y0=math.floor(np.mean(chunk[:,7])*.0625)*16.
            chunk[:,7]-=y0
            census=np.bincount(kind[ids].astype(int),minlength=ROWS)
            # Quarter-centimetre horizontal precision for rooted foliage.
            chunk=np.rint(chunk*512.)/512.
            packed=zlib.compress(chunk.tobytes(),6)
            f.write(struct.pack('<hhf6HI',tx[ids[0]],tz[ids[0]],y0,*census,len(packed)))
            f.write(packed)
    path.replace(DEST/'streambanks.land')
    print(len(keys),'banks, largest',counts.max(),'plants',len(kind),'by mesh',np.bincount(kind.astype(int)))
    print('MiB',round((DEST/'streambanks.land').stat().st_size/1048576,3))

"""Render original signs as single-channel coverage, once during an art bake.

Only the coverage of complete printed phrases is shipped. A build requires
Pillow and a local Noto Sans SC variable font. The game needs neither.
"""
from os import environ
from pathlib import Path
from PIL import ImageFont

class Letterpress:
    def __init__(self,path=None):
        font=Path(path or Path(environ.get('WINDIR','C:/Windows'))/'Fonts'/'NotoSansSC-VF.ttf')
        self.font=ImageFont.truetype(str(font),36)
        assert self.font.getname()[0]=='Noto Sans SC'
        self.font.set_variation_by_axes([674])
        self.w=1536
        self.h=1024
        self.rows=bytearray(self.w*self.h)
        self.plates={}
        self.x=self.y=0
        self.stride=46

    def plate(self,words):
        if words in self.plates:return self.plates[words]
        raster=self.font.getmask(words,mode='L')
        w,h=raster.size
        assert 0<h<=self.stride-6 and 0<w<self.w-8,(words,w,h)
        if self.x+w+9>=self.w:
            self.x=0
            self.y+=self.stride
        assert self.y+self.stride<=self.h,('ink atlas full',words)
        u=self.x+4;v=self.y+(self.stride-h)//2
        alpha=bytes(raster)
        for row in range(h):
            i=(row+v)*self.w+u
            self.rows[i:i+w]=alpha[row*w:row*w+w]
        self.x+=w+9
        box=((u-1)/self.w,(v-1)/self.h,(u+w+1)/self.w,(v+h+1)/self.h,(w+2)/(h+2))
        self.plates[words]=box
        return box

    def write(self,path):
        from struct import pack
        with Path(path).open('wb')as fp:
            fp.write(pack('<II',self.w,self.h))
            fp.write(self.rows)
        print('PRINT',len(self.plates),'lines',self.y+self.stride,'of',self.h,'rows')

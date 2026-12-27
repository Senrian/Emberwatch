"""Reused articulated components. Door pivots sit on the hinge pin.
The furniture is static, but the shades and door leaves need distinct states.
"""
from east29_structures import *

class Fixtures(Structure):
    def __init__(self):
        super().__init__('home')
        self.lod=FAR
        self.leaf(-1)
        self.lod=MID
        self.leaf(1)
        self.lod=NEAR
        self.light()

    def chunks(self,fp):
        out=[]
        for label,g in zip(('home_left','home_right','home_shade'),self.geometry):
            self.base=g
            out.append((label,self.dump(fp,label,False),len(g)))
        return out

    def leaf(self,s):
        # A four-part stile and rail entry door. Each side is finished
        # independently; both can be seen in the open position.
        cx=-s*.623
        self.softbox((cx,0,0),(1.246,2.644,.069),.009,'5c382a','wood')
        for t in (-1,1):
            z=t*.039
            for i in (1,-1):
                self.softbox((cx+i*.549,0,z),(.127,2.613,.021),.004,'72452e','wood')
            for h in (-1.218,.007,1.218):
                self.softbox((cx,h,z),(.968,.168,.022),.006,'81503a','wood')
            for h in (-.609,.609):
                self.rail((cx,h,t*.044),.932,.979,.033,.032,'98673b','wood')
                self.softbox((cx,h,t*.055),(.811,.867,.035),.016,'794632','wood')
                self.rail((cx,h,t*.074),.712,.766,.012,.007,'bc8a49','steel')
                self.rail((cx,h,t*.074),.652,.706,.016,.009,'643b2a','wood')
            # A pair of cast metal fixing plates and gently arched pulls.
            hx=-s*1.141
            self.softbox((hx,-.227,t*.061),(.105,.775,.018),.008,'846337')
            self.softbox((hx,-.227,t*.072),(.088,.732,.011),.005,'b28442')
            self.pipe((hx,-.463,t*.139),(hx,.108,t*.139),.021,'steel',GOLD,12)
            for h in (-.436,.081):
                self.pipe((hx,h,t*.068),(hx,h,t*.139),.018,'steel',GOLD,12)
                self.pipe((hx,h,t*.064),(hx,h,t*.087),.033,'steel','8b6330',12)
            self.pipe((hx,-.531,t*.072),(hx,-.531,t*.086),.027,'steel',CHAR,12)
            self.box((hx,-.539,t*.087),(.006,.024,.003),'201d19','steel')
        if s<0:self.box((1.247,0,.042),(.038,2.639,.013),'70452c','wood')
        for y in (-1.097,.017,1.097):
            self.pipe((0,y-.081,0),(0,y+.081,0),.024,'steel',GOLD,12)

    def light(self):
        # The same diffuser serves the bedroom, kitchen and hall. Relative
        # to its base plane, 0.394 metres in radius at full size.
        r=.394
        self.lathe((0,0,0),[(0,.336),(.019,.379),(.039,r),(.081,.384),(.193,.323),
                            (.254,.278),(.289,.246),(.304,.217)],'paper',WHITE,32)
        self.lathe((0,0,0),[(-.021,.283),(-.016,.322),(-.011,.334),(.013,.331)],'paper',WHITE,32)

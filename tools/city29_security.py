"""F1–F6 steelwork, fitted to the 80 m outer ring and 35 m community walls.

+Z always faces the city or the inside of the community. Free-standing
decoration is kept off the firing lane, stair ramps and the build grid.
"""
from city29_mesh import (Workshop, O, RIGHT, UP, FWD, ALU, ASH, BARK, BRASS, COOL, COPPER, DARK, DUST,
    EMBER, IRON, MOSS, NAVY, OAK, ORANGE, RED, RUST, SALT, SEA, TAR, TEAL, WARM, YELLOW,
    add, sub, mul, unit, mid, tint, pair, sin, cos, pi, sqrt)

class Shutter(Workshop):
    """Child of the existing gate. Hides or rises with the old steel leaf."""
    def __init__(self,inner):
        super().__init__('rolling_shutter' if inner else 'blast_gate',53293+int(inner))
        for s in (-1,1):
            self.set_frame(O,pi if s<0 else 0.)
            if inner:self.rollers()
            else:self.blast()
        self.set_frame()

    def rollers(self):
        # Interlocking folded slats, leaving the inherited kick strip at
        # the bottom visible. Each slat has a slightly different patina.
        for j in range(2,14):
            y=.143+j*.31-(.031 if j==13 else 0.)
            c=tint('587172',.927+self.rng.random()*.125)
            self.block((0,y+.134,.153),(5.835,.241,.061),'steel',c)
            self.block((0,y+.009,.176),(5.886,.047,.042),'steel',IRON)
            if j in [4,10]:
                self.block((0,y+.054,.185),(5.857,.047,.028),'steel',ALU)
            self.fine=True
            for s in (-1,1):
                self.bolt((s*2.578,y+.141,.182),.019)
                self.block((s*2.772,y+.127,.198),(.123,.276,.029),'steel',TAR)
            self.fine=False
        self.block((0,.082,.182),(5.888,.095,.058),'steel',TAR)
        for s in (-1,1):
            self.block((s*2.904,2.251,.182),(.116,4.213,.083),'steel',ASH)
            self.frame((s*.918,2.083,.211),1.492,.478,.054,.101,'38454a')
            self.block((s*.918,2.077,.197),(1.391,.391,.033),'steel','182627')
            for k in range(7):
                x=s*.918+(k-3)*.198
                self.rod((x,1.889,.221),(x,2.271,.221),.017,ASH)
            self.block((s*.918,2.215,.219),(1.204,.027,.024),'warm','da9c55')
            self.fine=True
            for x in (s*2.114,s*2.477):
                self.block((x,1.126,.216),(.072,.109,.089),'steel',TAR)
            self.rod((s*2.114,1.126,.279),(s*2.478,1.126,.279),.026,ALU,True)
            self.fine=False
        self.block((0,3.561,.217),(1.339,.507,.059),'steel','364548')
        self.frame((0,3.556,.264),1.319,.499,.04,.033,ALU)
        for j in (-1,0,1):
            self.block((j*.337,3.56,.283),(.231,.091,.024),'signal','95eeae')

    def blast(self):
        # Checkerplate infill, box-section diagonal braces and stepped
        # hinges. The game's original yellow warning bands remain legible.
        for s in (-1,1):
            self.block((s*2.268,1.584,.267),(4.456,2.039,.044),'steel',tint('4e605f',.986+s*.088))
            for j in range(6):
                x=(j+.486)*.732*s
                self.block((x,1.584,.302),(.649,1.921,.051),'steel',tint('55686a',.866+.168*self.rng.random()))
            self.block((s*.092,1.563,.324),(.156,3.067,.109),'steel',TAR)
            self.block((s*4.371,1.691,.313),(.214,3.259,.137),'steel',IRON)
            for y in (.512,2.603,3.217):
                self.block((s*2.21,y,.328),(4.371,.118,.118),'steel',ASH)
            self.beam((s*.143,.614,.377),(s*4.268,2.541,.377),.171,.093,'steel',IRON)
            self.beam((s*.216,.688,.431),(s*4.219,2.564,.431),.049,.028,'steel',ASH)
            self.fine=True
            for y in (.814,2.287):
                x=s*4.289
                self.block((x,y,.389),(.431,.243,.061),'steel',ASH)
                self.pipe((x,y-.228,.472),(x,y+.23,.472),.079,'steel',IRON,10)
                for j in (-1,1):self.bolt((x+j*.161,y,.447),.037)
            for x in (.194,1.364,2.62,3.711,4.223):
                for y in (.513,2.602,3.219):
                    self.bolt((s*x,y,.392),.023,ALU)
            self.fine=False
        self.riveted_panel((0,1.579,.456),.584,.871,'354849')
        self.ring((0,1.58,.578),.211,.023,ORANGE,17)
        self.pipe((0,1.581,.501),(0,1.581,.627),.061,'steel',ALU,9)
        for i in range(4):
            self.rod((0,1.58,.579),(.216*cos(i*pi*.5),1.58+.216*sin(i*pi*.5),.579),.018,ORANGE)

class Portal(Workshop):
    """Heavy jambs, signal boxes and a shaded header on the two inner gates."""
    def __init__(self):
        super().__init__('inner_portal',23841)
        for s in (-1,1):
            self.set_frame((0,0,s*1.32),0 if s>0 else pi)
            self.trim()
        self.set_frame()
        for s in (-1,1):
            self.block((s*3.048,2.27,.0),(.164,4.498,.499),'steel',TAR)
            for side in (-1,1):
                self.block((s*3.018,2.273,side*.391),(.109,4.476,.13),'steel',ASH)
        # Exposed winding drum above the clear passage.
        self.pipe((-2.961,4.616,.734),(2.984,4.616,.734),.179,'steel',TAR,13)
        for j in range(10):
            a=(j-4.5)*.587
            self.pipe((a-.041,4.616,.734),(a+.041,4.616,.734),.18,'steel',ALU,10,cap=False)

    def trim(self):
        # Leave the centre of the original sign at z=1.34 clear. Everything
        # that crosses it is either a top cap or a very low weather strip.
        self.block((0,4.684,.091),(6.152,.393,.214),'steel',SEA)
        self.block((0,6.273,.048),(6.214,.183,.183),'steel',IRON)
        self.block((0,4.954,.064),(6.189,.078,.163),'steel',ASH)
        self.block((0,4.518,.217),(2.811,.064,.106),'signal','99ebac')
        self.corrugated((0,6.776,.309),7.81,1.282,.213,'4f655c',.284,.041)
        self.cable((-3.149,6.427,.314),(3.131,6.393,.306),.214,.021,TAR,12)
        for s in (-1,1):
            x=s*3.306
            self.block((x,3.443,.094),(.537,6.901,.319),'steel',SEA)
            self.block((x-s*.244,3.294,.271),(.087,6.403,.119),'steel',ASH)
            self.block((x+s*.216,3.226,.268),(.066,6.213,.093),'steel',TAR)
            self.block((x,.592,.216),(.661,1.097,.416),'wall','bab5a6')
            for y in (1.198,2.881,4.019,4.451,5.996):
                self.block((x,y,.219),(.588,.098,.262),'steel',ASH)
            self.beam((x,5.948,.266),(x,6.516,.939),.116,.117,'steel',ASH,RIGHT)
            self.frame((x,5.338,.314),.431,1.021,.049,.111,TAR)
            for j in range(3):
                self.pipe((x,5.076+j*.266,.324),(x,5.076+j*.266,.391),.088,
                          'signal' if j==1 else 'steel','87eed4' if j==1 else '4c4842',10)
            self.riveted_panel((x,1.876,.332),.414,.676,'5b6359')
            self.block((x,2.015,.371),(.269,.115,.024),'signal','a5f3d6')
            self.fine=True
            for j in (-1,0,1):
                self.bolt((x+j*.082,1.807,.36),.024,IRON)
            for y in (1.198,2.881,4.019,4.451,5.996):
                for d in (-1,1):
                    self.bolt((x+d*.168,y,.356),.027)
            self.fine=False
            self.cage_lamp((s*2.597,4.672,.231),.138,WARM,IRON)
            for j in range(7):
                self.block((s*(.958+j*.204),4.673,.214),(.103,.293,.046),
                           'steel',YELLOW,(unit((1,-.47*s,0)),unit((.47*s,1,0)),FWD))


class Gatehouse(Workshop):
    """A pair of industrial guard positions around the existing walkway."""
    def __init__(self):
        super().__init__('outer_gatehouse',7491)
        for s in (-1,1):
            self.pier(s)
            self.control(s)
            self.shell(s)
            self.stair(s)
            self.gun_platform(s)
        self.lintel()

    def pier(self,s):
        x=s*5.141
        # A clear central passage between both upper stanchions is just
        # as important as the opening at street level.
        for d in (-1,1):
            z=d*2.711
            self.block((x,2.371,z),(1.157,4.573,.119),'steel',NAVY)
            self.block((x,.574,z+d*.052),(1.287,1.161,.194),'wall','9a937e')
            self.block((x,5.759,d*2.689),(1.117,2.171,.109),'steel','557074')
            for sign in (-1,1):
                self.block((x+sign*.496,3.491,z+d*.071),(.111,6.639,.146),'steel',ASH)
                self.block((x+sign*.496,5.731,d*.934),(.104,2.12,.102),'steel',ASH)
            for y in [1.146,2.777,4.579,5.044,6.743]:
                self.block((x,y,z+d*.137),(1.186,.121,.139),'steel',tint(ASH,.791))
                if y>4.8:
                    self.block((x,y,d*1.803),(1.211,.128,1.864),'steel',IRON)
            self.fine=True
            for y in (1.146,2.777,4.579,5.044,6.743):
                for k in (-.462,.462):
                    self.bolt((x+k,y,z+d*.207),.031,ALU,mul(FWD,d))
            for j in range(6):
                self.block((x,5.371+.159*j,z+d*.128),(.71,.091,.119),'steel',IRON)
            self.fine=False
            # Emergency pull switch and electrical boot, within the footprint.
            self.block((x,2.104,z+d*.118),(.539,.698,.141),'steel','4c5352')
            self.block((x,2.209,z+d*.196),(.278,.069,.032),'signal','77d8ca')
            self.pipe((x,1.998,z+d*.181),(x,1.998,z+d*.254),.074,'steel',RED,11)
            for j in range(6):
                q=(x+(j-2.5)*.166,.727,z+d*.162)
                self.beam(add(q,(-.08,-.139,0)),add(q,(.08,.139,0)),.086,.046,'steel',YELLOW)
        for z in (-2.117,-.768,.764,2.121):
            self.block((s*4.568,2.311,z),(.104,4.49,.122),'steel',ASH)
        for d in (-1,1):
            for y in (.647,3.767):
                self.block((s*4.532,y,d*1.541),(.091,.178,1.891),'steel',IRON)
        self.block((x,7.011,.0),(1.372,.213,5.628),'steel','444e55')

    def shell(self,s):
        # The radio/signal canopy is carried by the original gate piers.
        # It never bridges the open centre or the firing position.
        x=s*5.146
        self.corrugated((x,7.763,-.083),1.904,5.981,.039,'41535a',.192,.036)
        for z in (-2.471,0.,2.447):
            self.block((x,7.558,z),(1.793,.12,.113),'steel',IRON)
            for j in (-1,1):
                self.beam((x+j*.299,7.082,z),(x+j*.773,7.588,z),.083,.086,'steel',ASH)
        for j in (-1,1):
            self.beam((x+j*.813,7.8,-3.064),(x+j*.813,7.563,2.893),.132,.071,'steel',IRON,RIGHT)
            self.block((x+j*.713,7.33,2.526),(.094,.518,.11),'steel',ASH)
        self.pipe((x,7.819,2.254),(x,8.034,2.254),.141,'steel',TAR,10)
        self.pipe((x,8.025,2.254),(x,8.284,2.254),.098,'signal','8ae5ba',10)
        self.block((x,8.301,2.254),(.226,.044,.222),'steel',IRON)
        self.beam((x,7.012,-2.941),(x,7.012,-2.796),.349,.824,'steel',IRON,RIGHT)
        self.block((x,7.012,-3.022),(.699,.205,.038),'neon',WARM)
        self.fine=True
        for i in (-2,-1,0,1,2):
            self.rod((x+.134*i,6.887,-3.05),(x+.134*i,7.134,-3.05),.009,ASH)
        self.fine=False
        # Whip antenna, ground plane and coax.
        if s>0:
            self.rod((x+.217,7.764,-.424),(x+.217,10.606,-.424),.027,ALU)
            self.pipe((x+.217,10.586,-.424),(x+.217,10.733,-.424),.044,'neon',RED,9)
            for j in range(4):
                self.rod((x+.218,8.36,-.424),(x+.219+.423*cos(j*pi*.5),8.196,-.424+.422*sin(j*pi*.5)),.017,ASH)
            self.cable((x+.207,8.492,-.424),(x+.668,7.087,2.016),.453,.018,TAR,8)

    def gun_platform(self,s):
        # The automatic gun rotors and flash origins belong to outpost.gd.
        # Only the previously missing brackets beneath the mounts are new.
        x=s*4.26
        self.block((x,4.958,-3.173),(1.237,.148,1.315),'steel',IRON)
        self.pipe((x,4.981,-3.2),(x,5.077,-3.2),.452,'steel',ASH,16)
        self.block((x,4.964,-3.834),(1.224,.072,.039),'steel',YELLOW)
        for d in (-1,1):
            dx=x+.404*d
            self.beam((dx,4.432,-2.543),(dx,4.892,-3.572),.128,.082,'steel',ASH,RIGHT)
            self.block((dx,4.814,-3.161),(.131,.164,1.293),'steel',NAVY)
            self.rod((dx,4.634,-2.571),(dx,4.707,-2.879),.034,TAR)
        self.fine=True
        for j in range(8):
            a=j*pi*.25
            self.bolt((x+.392*cos(a),5.076,-3.2+.392*sin(a)),.026,ALU,UP)
        self.fine=False

    def control(self,s):
        # A protected relay cabinet fitted against the original wall,
        # avoiding the large existing gate number panels.
        x=s*6.197
        self.block((x,1.498,2.596),(.576,1.691,.297),'steel',IRON)
        self.block((x,1.566,2.769),(.452,1.423,.053),'steel','65746d')
        self.frame((x,1.553,2.813),.453,1.486,.047,.052,ASH)
        self.block((x,1.906,2.827),(.234,.147,.034),'signal','89e5bf')
        self.block((x,.923,2.803),(.24,.062,.053),'steel',ORANGE)
        self.cable((x,2.277,2.623),(s*5.714,3.551,2.731),.321,.026,TAR,11)
        self.cable((x,.761,2.609),(s*6.013,.263,2.432),.154,.033,IRON,6)
        self.frame((s*8.,1.571,2.478),3.055,2.417,.069,.091,ASH)
        self.block((s*8.,2.861,2.597),(3.239,.096,.556),'steel',IRON)
        self.cage_lamp((s*8.,3.234,2.721),.156,WARM,SEA)
        self.fine=True
        for j in range(6):
            self.block((x,1.178+j*.083,2.811),(.265,.038,.071),'steel',TAR)
        for i in (-1,1):
            for j in (-1,1):self.bolt((s*8.+i*1.477,1.571+j*1.174,2.531),.026)
        self.fine=False

    def stair(self,s):
        # Metal stringer on the outside of the step solids. The light
        # sources remain below the yellow tread edges rather than on them.
        x=s*2.274
        self.beam((x,.183,11.834),(x,4.542,3.121),.206,.058,'steel','4c595c',RIGHT)
        self.beam((x,.058,11.64),(x,4.371,3.016),.082,.047,'steel',IRON,RIGHT)
        for i in range(7):
            zz=10.821-i*1.201
            y=.572+i*.6
            self.block((x,y-.211,zz),(.042,.419,.181),'steel','647270')
            self.block((x-s*.037,y-.134,zz),(.064,.117,.141),'neon',YELLOW)
        self.fine=True
        # Equip each of the existing 24 concrete steps with grip plates.
        for i in range(24):
            y=(i+1)*.2
            zz=12.04-i*.4
            if i%2==0:
                self.block((s*3.36,y+.009,zz-.019),(1.731,.011,.213),'steel','6a6d67')
            self.bolt((x-s*.048,y-.113,zz),.021,ALU,mul(RIGHT,-s))
        self.fine=False
        for i in range(6):
            p=(4.4*s,.89+i*.8,11.6-i*1.6)
            self.pipe(add(p,(0,-.494,0)),add(p,(0,-.336,0)),.072,'steel',ASH,8)
        self.rod((s*4.4,1.269,11.872),(s*4.4,5.423,3.564),.033,YELLOW)

    def lintel(self):
        # Keep all metal out of the 9.1 m breach and out of the centre lane
        # above the ramp. The existing title and arrow stay unobscured.
        self.frame((0,3.631,2.647),8.031,1.323,.067,.08,'899188')
        self.block((0,4.331,2.678),(8.972,.162,.173),'steel',TAR)
        self.block((0,4.636,2.656),(8.939,.21,.122),'steel','455358')
        for i in range(-8,9):
            self.bolt((i*.506,4.629,2.736),.037,ALU)
        self.block((0,4.474,-2.656),(9.117,.512,.177),'steel','5b6461')
        self.block((0,4.251,-2.773),(9.122,.058,.092),'steel',YELLOW)
        self.block((0,4.697,-2.741),(9.122,.061,.087),'steel',IRON)
        for s in (-1,1):
            self.block((s*3.438,4.463,-2.749),(1.707,.097,.039),'signal','7bcfbc')
            for i in range(7):
                x=s*(.283+i*.281)
                self.beam((x-.111,4.336,-2.766),(x+.117,4.603,-2.766),.125,.037,'steel',YELLOW)
        self.cable((-3.634,4.479,2.82),(3.683,4.519,2.8),.104,.018,TAR,14)

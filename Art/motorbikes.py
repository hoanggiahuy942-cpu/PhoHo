# Blender modelling helpers are provided by city.py. +Y points to the headlamp.
def bike_model(index,c):
    classic=index in (1,2)
    sport=index in (3,4)
    r=.305 if classic else .288
    base=.672 if sport else .63
    for t in [-1,1]:wheel(0,t*base,r,r)
    # Fender, fork, kickstand and foot pegs.
    for t in [-1,1]:
        pole((t*.107,base,r),(t*.107,.37,1.11),.033,metal)
        pole((t*.112,-base,r),(t*.112,-.12,.41),.032,dark)
        pole((t*.121,-base,.32),(t*.121,-.42,.71),.028,metal)
    box(0,base,r*2+.028,.236,.49,.094,c,.77,0,.068)
    box(0,-.42,.54,.37 if classic else .48,.87,.39,c,.91,-.04,.09)
    box(0,-.26,.796,.373 if classic else .45,1.04 if sport else .87,.134,'563c2f' if index==2 else black,.87,0,.085)
    pole((-.29,-.074,.33),(.29,-.074,.33),.028,dark)
    pole((.186,-.12,.289),(.23,-.87,.414),.073,'546274',9,1.32)
    pole((.23,-.87,.414),(.236,-.895,.419),.062,black)
    if classic:
        # Narrow backbone, exposed engine, leg shield and parcel rack.
        pole((0,.035,.44),(0,.44,.913),.121,c,8,1.1)
        box(0,.009,.37,.34,.35,.26,metal,.89,0,.055)
        box(0,.137,.427,.253,.25,.173,dark,.88,.025,.036)
        for i in range(3):box(0,.207,.374+i*.05,.26,.144,.019,metal)
        box(0,.385,.697,.411,.105,.56,white if index==2 else c,1,-.09,.043)
        for t in [-1,1]:
            box(t*.185,-.326,.599,.034,.53,.068,white if index==1 else '9fe1be')
            pole((t*.146,-.67,.758),(t*.146,-.983,.787),.018,metal)
        for y in [-.83,-.91,-.98]:pole((-.15,y,.78),(.15,y,.78),.016,metal)
    else:
        box(0,.093,.315,.43,.76,.111,dark,1,0,.055)
        box(0,.443,.744,.498,.31,.561,c,.89,-.107,.082)
        if sport:
            box(0,.24,.549,.37,.46,.326,c,.78,.095,.056)
            box(0,-.609,.676,.476,.63,.162,c,.86,-.07,.062)
            for t in [-1,1]:
                pole((t*.212,.507,.793),(t*.088,.583,.651),.041,white,5)
                box(t*.23,-.435,.682,.022,.68,.047,gold if index==4 else white)
    # Distinct round or angular headlamp clusters and mirrors.
    pole((-.426,.364,1.105),(.426,.364,1.105),.035,black)
    if index==2:
        pole((0,.341,1.122),(0,.53,1.122),.14,metal,12)
        pole((0,.52,1.122),(0,.548,1.122),.117,white,12)
    else:
        box(0,.376,1.105,.46,.282,.203,c,.85,0,.063)
        box(0,.52,1.103,.277,.042,.116,white,.8,0,.027)
    if index==4:
        box(0,.46,1.125,.31,.111,.34,glass,.74,-.133,.046)
        box(0,-.9,.93,.454,.346,.375,'1b333f',1,0,.047)
        box(0,-1.077,.941,.38,.014,.068,gold)
    for t in [-1,1]:
        pole((t*.238,.365,1.146),(t*.338,.41,1.38),.014,black)
        ball(t*.338,.41,1.38,.1,.049,.068,metal)
        box(t*.155,-.865,.603,.071,.063,.075,gold)
    box(0,-.869,.658,.24,.078,.104,'ff3623')
    box(0,-.871,.492,.217,.028,.146,white)
    box(0,-.891,.483,.157,.017,.048,dark)
    done('Scooter'+str(index))

bike_names=['Vision','Wave Alpha','Cub 50','Exciter','Air Blade']
for j,paint in enumerate(['e74848','1d64be','279876','ed831b','d9e0ea']):
    bike_model(j,paint)
for j,(x,z,a) in enumerate([(-56,-32,0),(-33,56,90),(4,-56,270),(38,-116,90),(-53,9,0)]):
    place('Scooter'+str(j),x,z,a,kind='car',label=bike_names[j])
for j in range(5):
    place('Scooter'+str(j),-53,-21+j*2.65,255,kind='car',label=bike_names[j])

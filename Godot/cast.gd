extends Node3D
const PAINT=preload("res://mobile/paint.gd")
# Mỗi bộ quần áo dùng cùng lưới. Khớp gối/khuỷu được uốn mềm trong shader.
var high
var low
var low_arm
var high_arms=[]
var narrow=false
var body
var arms=[]
var legs=[]
static var contact: PlaneMesh
var shadow
var phase=0.
var stride=0.

var coat
var hair
var specs
var bag
var stature:float
var hip:float
var hip_width:float
var shoulder:float
var shoulder_width:float
var elbow:float
var knee:float
var wrist:float
var shirt_color:Color
var face_profile:=Vector3.ZERO
var person_id:=0
const PANTS=["243855","584634","201c29","36383f"]
const TONES=["241b19","392521","191618","54352a"]

func setup(g,female,tint,hero=false):
    narrow=female
    if contact==null:
        contact=PlaneMesh.new()
        contact.size=Vector2(1.08,.78)
        var m=ShaderMaterial.new()
        m.shader=preload("res://mobile/contact.gdshader")
        contact.material=m
    shadow=MeshInstance3D.new()
    shadow.mesh=contact
    shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    shadow.position.y=.022
    shadow.visibility_range_end=16.
    add_child(shadow)
    low_arm=g.bank["Arm"]
    var cutoff=0 if hero else 34
    body=g.spawn(self,"PortraitM")
    body.visibility_range_end=cutoff
    hair=g.spawn(body,"HairM0")
    coat=g.spawn(body,"CoatM0")
    if hero:bag=g.spawn(body,"Sling")
    for i in 2:
        var arm=g.spawn(self,"SleeveM0L")
        var leg=g.spawn(self,"LegFitM")
        arm.visibility_range_end=cutoff
        leg.visibility_range_end=cutoff
        arms.append(arm)
        legs.append(leg)
    dress(g,female,0,0,tint)

# Mốc HM08 theo mét. Bù khoảng hở của vải ở vai, dùng chung khớp cho súng và vật lý.
func dress(g,female,cut,outfit,tint):
    narrow=female
    shirt_color=tint
    var code="F" if female else "M"
    var tag=code+str(outfit)
    stature=1.64 if female else 1.76
    hip=.838 if female else .922
    hip_width=.097 if female else .103
    shoulder=1.301 if female else 1.389
    shoulder_width=(.172 if female else .194)*(1.+.03*face_profile.y)
    elbow=.250 if female else .269
    wrist=.49 if female else .54
    knee=hip-(.461 if female else .494)
    var delta=-.090 if female else .022
    high=g.bank["Portrait"+code]
    if !bag:low=g.bank["Resident0" if female else "Resident1"]
    body.mesh=high
    body.scale=Vector3.ONE
    hair.mesh=g.bank["Hair"+code+str(cut)]
    coat.mesh=g.bank["Coat"+tag]
    coat.scale.x=1.+.05*face_profile.y
    coat.scale.z=1.+.081*face_profile.x
    if specs:specs.position.y=delta+.011*face_profile.z
    if bag:
        bag.position.y=shoulder-1.34
        bag.scale.x=.91 if female else 1.
        bag.visible=outfit in [0,3]
    for part in [body,hair]:
        PAINT.apply(part,"profile",face_profile)
        PAINT.apply(part,"eye_shift",delta)
    PAINT.apply(hair,"palette",Color(TONES[(person_id*3+cut)%4]))
    high_arms.clear()
    for i in 2:
        var side=i*2-1
        var arm=arms[i]
        arm.mesh=g.bank["Sleeve"+tag+("L" if i==0 else "R")]
        arm.scale.x=side
        high_arms.append(arm.mesh)
        PAINT.apply(arm,"profile",face_profile)
        var leg=legs[i]
        leg.mesh=g.bank["LegFit"+code]
        leg.position.x=side*hip_width
        leg.scale.x=side
        PAINT.apply(leg,"foot_pivot",hip-(.070 if female else .072))
        PAINT.apply(leg,"palette",Color(PANTS[outfit]))
    for piece in [body,coat]+arms:
        PAINT.apply(piece,"palette",tint)
        PAINT.apply(piece,"fabric",float([0,1,0,3][outfit]))
    pose(0.,0.,0.)

func pose(speed,dt,t,wave=false,distance=0.):
    # Chỉ đổi lưới khi vượt biên, giữ nguyên tay chân và pha bước.
    if low!=null:
        if (distance>19. and body.mesh==high) or (distance<16. and body.mesh==low):
            var near=distance<16.
            body.mesh=high if near else low
            body.scale.y=1. if near else stature/1.8
            coat.visible=near
            hair.visible=near
        for i in 2:
            if body.mesh==low and arms[i].mesh!=low_arm:arms[i].mesh=low_arm
            elif body.mesh==high and arms[i].mesh!=high_arms[i]:arms[i].mesh=high_arms[i]
    var running=smoothstep(1.85,4.25,speed)
    stride=lerpf(stride,smoothstep(.01,1.28,speed),1.-exp(-dt*12.))
    phase+=dt*minf(12.,speed*(4.26-1.66*running))
    # Chân trụ thấp nhất lúc hai bàn chân cách xa nhau.
    var bounce=.003*sin(t*3.)-stride*(.059+.043*running)*pow(sin(phase),2)
    body.position.y=bounce
    body.position.x=.025*stride*cos(phase)
    body.rotation.y=sin(phase)*stride*.123
    body.rotation.x=-.061*running
    body.position.z=running*.064
    for i in 2:
        var s=i*2-1
        var a=sin(phase)*s*stride
        var bend=maxf(0.,s*cos(phase))*stride
        var leg=legs[i]
        leg.position.y=hip+bounce
        leg.rotation.z=s*.037*(1.-stride)
        leg.rotation.y=-s*.11*(1.-stride)
        leg.rotation.x=a*(.39+.31*running)+bend*(.18+.27*running)
        var bend_angle=-bend*(.66+.68*running)-.044
        PAINT.apply(leg,"flex",Vector2(knee,bend_angle))
        PAINT.apply(leg,"ankle",(-leg.rotation.x-bend_angle)*(.97-.76*bend))
        var arm=arms[i]
        arm.position.y=shoulder+bounce
        arm.position.x=s*shoulder_width+body.position.x
        arm.position.z=body.position.z-s*.212*body.rotation.y
        arm.rotation.z=s*(.094+.03*stride+.018*sin(t*2.)+(.078 if high!=null and low==null and i==1 else 0.))
        arm.rotation.y=0.
        arm.rotation.x=-a*(.31+.27*running)-.055-.22*running+.023*sin(t*2.)
        PAINT.apply(arm,"flex",Vector2(elbow,.248+.83*running))
        if wave and i==1:
            arm.rotation.x=.94
            arm.rotation.z=1.97+.27*sin(7.*t)

func identity(g,index):
    # Thay đổi đường hàm, xương gò má và độ cao của mặt theo từng nhân vật.
    person_id=index
    face_profile=Vector3(sin(index*3.2+1.),cos(index*1.7),sin(index*2.31))
    if index%4==1:
        specs=g.spawn(body,"Specs")
        specs.visibility_range_end=10.
    var k=maxi(0,index-1)
    dress(g,narrow,(k>>1)%4,((k>>1)+(k>>3)*2+k%2)%4,shirt_color)

func sit_pose(eating,t):
    var lift=.5-.5*cos((2.4-eating)*TAU/1.2) if eating>0 else 0.
    var seat=.51/scale.y
    body.position.y=seat-hip
    body.rotation.x=-.11-lift*.09
    body.position.z=.12
    for i in 2:
        legs[i].position.y=seat
        legs[i].rotation.x=1.54
        PAINT.apply(legs[i],"flex",Vector2(knee,-1.54))
        PAINT.apply(legs[i],"ankle",0.)
        arms[i].position.y=seat+shoulder-hip
        arms[i].position.z=-.034
        arms[i].rotation.y=.69*lift if i==1 else .06
        arms[i].rotation.x=.81 if i==0 else .87+lift*.044
        PAINT.apply(arms[i],"flex",Vector2(elbow,.87 if i==0 else .9+lift*1.06))

# Cùng đầu, áo, quần và bàn tay với lúc đi bộ. Đưa mũ về đúng cao độ mắt.
func ride_pose(g,blade):
    shadow.hide()
    if bag:bag.hide()
    if specs:specs.hide()
    var helmet=g.spawn(body,"RideHelmet")
    helmet.position.y=-.09 if narrow else .022
    var seat=.823 if blade else .814
    body.position.y=seat-hip
    body.rotation.x=-.095
    body.position.z=.078
    for i in 2:
        var side=i*2-1
        legs[i].position=Vector3(.158*side,seat,0.)
        legs[i].rotation=Vector3(1.07,0,side*.17)
        PAINT.apply(legs[i],"flex",Vector2(knee,-1.59))
        PAINT.apply(legs[i],"ankle",.48)
        var arm=arms[i]
        arm.position=Vector3(side*shoulder_width,seat+shoulder-hip,-.052)
        arm.rotation=Vector3(.61,-side*.13,0)
        PAINT.apply(arm,"flex",Vector2(elbow,.97))

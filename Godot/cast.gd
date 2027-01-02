extends Node3D
# Mỗi bộ quần áo dùng cùng lưới. Khớp gối/khuỷu được uốn mềm trong shader.
var high
var low
var low_arm
var high_arms=[]
var narrow=false
var body
var arms=[]
var legs=[]
var phase=0.
var stride=0.

func setup(g,female,tint,hero=false):
    narrow=female
    low_arm=g.bank["Arm"]
    var cutoff=0 if hero else 34
    body=g.spawn(self,"PortraitF" if female else "PortraitM")
    if hero:g.spawn(body,"Sling")
    high=body.mesh
    if !hero:low=g.bank["Resident0" if female else "Resident1"]
    body.visibility_range_end=cutoff
    body.set_instance_shader_parameter("palette",tint)
    for s in [-1,1]:
        var arm=g.spawn(self,"SleeveL" if s<0 else "SleeveR",s*(.208 if female else .223),1.32)
        arm.scale.x=s
        arm.visibility_range_end=cutoff
        arm.set_instance_shader_parameter("palette",tint)
        if female:arm.scale=Vector3(s*.84,.91,.84)
        arms.append(arm)
        high_arms.append(arm.mesh)
        var leg=g.spawn(self,"LegDark" if hero or (!female and tint.r>.46) else "LegWoman" if female else "LegDenim",s*.096,.835)
        leg.visibility_range_end=cutoff
        leg.scale.x=s
        legs.append(leg)
    pose(0.,0.,0.)

func pose(speed,dt,t,wave=false,distance=0.):
    # Chỉ đổi lưới khi vượt biên, giữ nguyên tay chân và pha bước.
    if low!=null:
        if distance>19. and body.mesh==high:body.mesh=low
        if distance<16. and body.mesh==low:body.mesh=high
    if low!=null:
        for i in 2:
            if body.mesh==low and arms[i].mesh!=low_arm:arms[i].mesh=low_arm
            elif body.mesh==high and arms[i].mesh!=high_arms[i]:arms[i].mesh=high_arms[i]
    var running=smoothstep(1.85,4.25,speed)
    stride=lerpf(stride,smoothstep(.01,1.28,speed),1.-exp(-dt*12.))
    phase+=dt*minf(12.,speed*(4.26-1.66*running))
    # Chân trụ thấp nhất lúc hai bàn chân cách xa nhau.
    var bounce=.003*sin(t*3.)-stride*(.059+.043*running)*pow(sin(phase),2)
    body.position.y=bounce-.027
    body.position.x=.025*stride*cos(phase)
    body.rotation.y=sin(phase)*stride*.123
    body.rotation.x=-.061*running
    body.position.z=running*.064
    for i in 2:
        var s=i*2-1
        var a=sin(phase)*s*stride
        var bend=maxf(0.,s*cos(phase))*stride
        var leg=legs[i]
        leg.position.y=.828+bounce
        leg.rotation.z=s*.069*(1.-stride)
        leg.rotation.y=-s*.11*(1.-stride)
        leg.rotation.x=a*(.39+.31*running)+bend*(.18+.27*running)
        var knee=-bend*(.66+.68*running)-.044
        leg.set_instance_shader_parameter("flex",Vector2(.397,knee))
        leg.set_instance_shader_parameter("ankle",(-leg.rotation.x-knee)*(.97-.76*bend))
        var arm=arms[i]
        arm.position.y=1.29+bounce
        arm.position.x=s*(.198 if narrow else .22)+body.position.x
        arm.position.z=body.position.z-s*.212*body.rotation.y
        arm.rotation.z=s*(.094+.03*stride+.018*sin(t*2.)+(.078 if high!=null and low==null and i==1 else 0.))
        arm.rotation.x=-a*(.31+.27*running)-.055-.22*running+.023*sin(t*2.)
        arm.set_instance_shader_parameter("flex",Vector2(.3,.248+.83*running))
        if wave and i==1:
            arm.rotation.x=.94
            arm.rotation.z=1.97+.27*sin(7.*t)

extends SceneTree
var g
var l
var ui
func _initialize():call_deferred("test")

func frames(n=3):
    for i in n:await process_frame

func tap(at):
    for down in [true,false]:
        var e=InputEventScreenTouch.new()
        e.position=at
        e.index=2
        e.pressed=down
        ui._input(e)

func button(id):
    await frames()
    for entry in ui.labels:
        if entry[1] is String and entry[1]==id:
            var pos=entry[0].get_center()
            tap(pos)
            await frames()
            return
    push_error("Missing button "+id+" / "+str(ui.labels))
    quit(1)

func enter(i):
    await button("life:book")
    assert(paused)
    await button("life:go"+str(i))
    assert(!paused and l.near_id()==-1 and !g.plaza.blocked(g.player.position,.25))
    ui.stick=Vector2.UP
    for n in 104:g.plaza.stroll(1./60.)
    ui.stick=Vector2.ZERO
    assert(l.near_id()==i)
    await button("life:visit")

func order(i):
    assert(l.seated)
    await button("life:menu")
    await button("life:meal"+str(i))
    assert(l.dish==i and !paused)
    await button("life:eat")
    for k in 165:l.tick(1./60.)
    assert(l.fed>0 and l.dish<0)
    await button("life:stand")
    assert(!l.seated and !g.plaza.blocked(g.player.position,.25))

func test():
    root.size=Vector2i(1600,720)
    g=load("res://Main.tscn").instantiate()
    root.add_child(g)
    await frames(6)
    l=g.plaza.life
    ui=g.hud
    var c=g.plaza.world.combat
    var cuts={}
    var outfits={}
    for npc in g.plaza.people:
        cuts[npc.hair.mesh]=true
        outfits[npc.coat.mesh]=true
        assert(npc.shoulder>npc.hip and npc.hip>npc.knee)
        assert(absf(npc.legs[0].mesh.get_aabb().position.y+npc.hip)<.001)
        npc.pose(0.,.016,0.,false,25.)
        assert(!npc.hair.visible and !npc.coat.visible)
        npc.pose(0.,.016,0.,false,8.)
        assert(npc.hair.visible and npc.coat.visible)
    assert(cuts.size()==8 and outfits.size()==8)
    assert(g.crisp and root.scaling_3d_scale>.99)
    await button("aim")
    var at=Vector2(ui.w-111,ui.h-119)
    tap(at)
    await frames(3)
    assert(c.gun.shots==1)
    tap(at)
    await frames(15)
    assert(c.gun.shots==2)
    await button("aim")
    await enter(0)
    await order(0)
    assert(l.chapter==1 and g.money==62)
    await enter(1)
    await button("life:basket")
    assert(l.basket and l.chapter==2)
    await enter(5)
    await button("life:deliver")
    assert(!l.basket and l.chapter==3)
    await enter(5)
    await order(1)
    await enter(2)
    await button("life:shirt2")
    assert(l.trial==2 and l.equipped==0 and paused)
    await button("life:shape")
    await button("life:cut")
    await button("life:turn")
    assert(l.female and l.cut==1 and g.plaza.walker.narrow)
    assert(is_equal_approx(g.plaza.world.fall.capsule.shape.height,1.64))
    await button("life:apply")
    assert(l.equipped==2 and l.chapter==4)
    await enter(3)
    var cash=g.money
    g.money=2
    await button("life:auto")
    assert(!l.automatic and g.money==2 and paused)
    g.money=cash
    await button("life:auto")
    assert(l.automatic and c.weapon==1 and g.money==cash-48)
    await enter(4)
    await button("life:receipt")
    assert(l.chapter==5 and g.money==cash+12)
    l.chapter=4
    await enter(4)
    await button("life:heist")
    assert(l.remaining>0.)
    assert(l.security.body.visible)
    for j in 235:l.tick(1./60.)
    assert(l.remaining==0. and !l.security.body.visible)
    assert(l.chapter==4 and g.money==cash+12)
    l.tick(130.)
    await button("life:visit")
    await button("life:heist")
    assert(l.remaining>0.)
    # Mang túi qua cửa, vỉa hè và phố, kiểm tra khoảng cách với bảo vệ.
    var dest=l.destination(-1)
    for step in [Vector3(11.,.043,22.),dest]:
        for j in 400:
            if l.remaining<=0. or g.player.position.distance_to(step)<.12:break
            g.plaza.move((step-g.player.position).normalized()*(4.58/60.))
            l.tick(1./60.)
    assert(!l.security.body.visible)
    assert(l.chapter==5 and g.money==cash+122)
    var saved=ConfigFile.new()
    assert(saved.load("user://lantern.cfg")==OK)
    assert(saved.get_value("lake","chapter")==5 and saved.get_value("lake","shirt")==2 and saved.get_value("lake","automatic"))
    assert(saved.get_value("lake","female") and saved.get_value("lake","cut")==1)
    print("LAKESIDE PASS")
    quit()

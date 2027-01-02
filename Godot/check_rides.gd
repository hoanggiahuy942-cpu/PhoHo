extends SceneTree
var game
func _initialize():
    call_deferred("test")

func tap(x,y):
    var event=InputEventScreenTouch.new()
    event.position=Vector2(x,y)
    event.pressed=true
    game.hud._input(event)
    event.pressed=false
    game.hud._input(event)
    await process_frame
    await process_frame

func test():
    game=load("res://Main.tscn").instantiate()
    root.add_child(game)
    root.size=Vector2i(1280,720)
    await process_frame
    await process_frame
    var jobs=game.jobs
    var count=jobs.serial
    var wallet=game.money
    await tap(1145,463)
    assert(!game.plaza.walking)
    await tap(117,440)
    assert(jobs.status==jobs.OFFER)
    await tap(775,420)
    assert(jobs.status==jobs.PICKUP)
    jobs.stop()
    assert(jobs.status==jobs.PICKUP)
    game.player.position=jobs.at(jobs.pickup)
    game.speed=3.
    jobs.stop()
    assert(jobs.status==jobs.PICKUP)
    game.speed=0.
    await process_frame
    await process_frame
    await tap(620,265)
    assert(jobs.status==jobs.TRIP and is_instance_valid(jobs.rider))
    game.player.position=jobs.at(jobs.target)
    await process_frame
    await process_frame
    await tap(620,265)
    assert(jobs.status==jobs.FREE and game.money==wallet+8)
    jobs.stop()
    assert(game.money==wallet+8)
    game.model=3
    for id in [0,1,4,6]:
        game.start(id)
        jobs.offer()
        print("Route ",id," → ",jobs.to_name," / ",jobs.route.size()," / ",jobs.quoted)
        assert(jobs.status==jobs.OFFER and jobs.taxi and jobs.route.size()>2)
        jobs.accept()
        assert(is_instance_valid(jobs.taxi_sign))
        game.player.position=jobs.at(jobs.pickup)
        jobs.stop()
        assert(jobs.status==jobs.TRIP and jobs.rider==null)
        var paid=game.money
        for i in range(jobs.next,jobs.route.size()):
            game.player.position=jobs.at(jobs.route[i])
            jobs.update_trip(.1)
        jobs.stop()
        assert(game.money==paid+jobs.quoted and jobs.meters>0)
    game.start(-2)
    game.plaza.mount()
    jobs.offer()
    jobs.accept()
    jobs.update_trip(121.)
    assert(!jobs.busy())
    game.money=wallet
    jobs.serial=count
    game.storage.set_value("game","jobs",count)
    game.save()
    print("RIDES PASS")
    quit()

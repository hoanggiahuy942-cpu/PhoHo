extends Node3D
## Mỗi tệp là một PackedScene đặt tại gốc ô. Không gọi load_threaded_get trước LOADED.
@export var focus: Node3D
@export var tile_size := 96.
@export var pattern := "res://chunks/%d_%d.tscn"
@export_range(1,4) var radius := 1
@export_range(1,4) var parallel := 2
var pending := {}
var loaded := {}
var missing := {}
var queue := []
var center := Vector2i(999999,999999)

func distance(cell: Vector2i) -> int:
    var delta := (cell-center).abs()
    return maxi(delta.x,delta.y)

func _process(_dt):
    if !is_instance_valid(focus):return
    var p := focus.global_position
    var here := Vector2i((Vector2(p.x,p.z)/tile_size).floor())
    if center!=here:
        center=here
        queue.clear()
        for i in range(-radius,radius+1):
            for j in range(-radius,radius+1):
                var cell := here+Vector2i(i,j)
                if !loaded.has(cell) and !pending.has(cell) and !missing.has(cell):queue.append(cell)
        queue.sort_custom(func(a,b):return a.distance_squared_to(here)<b.distance_squared_to(here))
    for cell in loaded.keys():
        if distance(cell)>radius+1:
            loaded[cell].queue_free()
            loaded.erase(cell)
            break
    while !queue.is_empty() and pending.size()<parallel:
        var cell: Vector2i=queue.pop_front()
        var path := pattern%[cell.x,cell.y]
        if !ResourceLoader.exists(path) or ResourceLoader.load_threaded_request(path,"PackedScene",false)!=OK:
            missing[cell]=true
            continue
        pending[cell]=path
    for cell in pending.keys():
        var path: String=pending[cell]
        var state:=ResourceLoader.load_threaded_get_status(path)
        if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
        pending.erase(cell)
        if state!=ResourceLoader.THREAD_LOAD_LOADED:
            missing[cell]=true
            push_warning("Không tải được "+path)
            continue
        var packed:=ResourceLoader.load_threaded_get(path) as PackedScene
        if distance(cell)>radius or !packed:continue
        var tile:=packed.instantiate() as Node3D
        if !tile:
            missing[cell]=true
            continue
        tile.position=Vector3(cell.x*tile_size,0.,cell.y*tile_size)
        loaded[cell]=tile
        add_child(tile)
        break # Giới hạn một lần gắn cảnh mỗi khung, kể cả khi nhiều ô cùng xong.

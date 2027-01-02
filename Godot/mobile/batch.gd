extends RefCounted
# Mỗi nhóm chỉ dùng một mesh và cùng thiết lập bóng, tầm nhìn.
static func make(parent: Node3D, mesh: Mesh, transforms: Array, limit: float, shadows: int) -> MultiMeshInstance3D:
    var draw := MultiMeshInstance3D.new()
    var instances := MultiMesh.new()
    instances.transform_format = MultiMesh.TRANSFORM_3D
    instances.mesh = mesh
    instances.instance_count = transforms.size()
    for i in transforms.size():
        instances.set_instance_transform(i, transforms[i])
    draw.multimesh = instances
    draw.visibility_range_end = limit
    draw.cast_shadow = shadows
    parent.add_child(draw)
    return draw

static func group(parent: Node3D, cell_size := 32.0):
    var buckets := {}
    for item in parent.get_children():
        if !(item is MeshInstance3D) or item.get_child_count() != 0: continue
        if !item.has_meta("batchable"): continue
        var cell := Vector2i((Vector2(item.position.x,item.position.z)/cell_size).floor())
        var key := [cell,item.mesh,item.visibility_range_end,item.cast_shadow]
        if !buckets.has(key): buckets[key] = []
        buckets[key].append(item)
    for key in buckets:
        var items: Array = buckets[key]
        if items.size()<2: continue
        var transforms := []
        for item in items:
            transforms.append(item.transform)
            item.free()
        make(parent,key[1],transforms,key[2],key[3])

extends RefCounted
# GLES 3 chia sẻ một bộ đệm rất nhỏ cho instance uniform. Giữ vật liệu
# tĩnh dùng chung, chỉ tách thông số cho trang phục, khớp và đèn xe.
static func apply(item: MeshInstance3D, key: StringName, value: Variant):
    var mat:=item.material_override as ShaderMaterial
    if mat==null or item.get_meta(&"paint_mesh")!=item.mesh:
        var source:=item.mesh.surface_get_material(0) as ShaderMaterial
        var next:=source.duplicate() as ShaderMaterial
        if mat:
            for name in ["profile","palette","fabric","eye_shift","foot_pivot"]:
                next.set_shader_parameter(name,mat.get_shader_parameter(name))
        item.material_override=next
        item.set_meta(&"paint_mesh",item.mesh)
        mat=next
    mat.set_shader_parameter(key,value)

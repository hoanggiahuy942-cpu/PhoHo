extends RefCounted
# Tạo bản sao một lần khi nhập GLB, giữ các map và UV gốc.
static func tune(src:StandardMaterial3D,kind:String,desktop:=false)->StandardMaterial3D:
    var mat:=src.duplicate() as StandardMaterial3D
    mat.metallic=0.
    mat.clearcoat_enabled=false
    mat.subsurf_scatter_enabled=false
    match kind:
        "skin":
            mat.roughness=.68 if !mat.roughness_texture else .96
            mat.metallic_specular=.29
            mat.normal_scale=.62
            if desktop:
                mat.subsurf_scatter_enabled=true
                mat.subsurf_scatter_skin_mode=true
                mat.subsurf_scatter_strength=.16
            else:
                mat.rim_enabled=true
                mat.rim=.09
                mat.rim_tint=.76
        "cornea":
            mat.roughness=.075
            mat.metallic_specular=.52
            mat.clearcoat_enabled=true
            mat.clearcoat=.86
            mat.clearcoat_roughness=.06
        "iris":
            mat.roughness=.39
            mat.metallic_specular=.28
        "hair":
            mat.cull_mode=BaseMaterial3D.CULL_DISABLED
            mat.roughness=.78
            mat.metallic_specular=.27
            mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_HASH if desktop else BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
            mat.alpha_hash_scale=1.
            mat.alpha_scissor_threshold=.43
        "cloth":
            mat.roughness=.93
            mat.metallic_specular=.22
    return mat

extends CanvasLayer
# Canvas độc lập, không preload shader hay script của cảnh 3D.
var caption:=Label.new()
var bar:=ProgressBar.new()
var status:=Label.new()
var retry:=Button.new()
var completed:=false
var elapsed:=0.
var stage:="B01"

func _ready():
    if DisplayServer.get_name()=="headless":
        completed=true
        for node in [caption,bar,status,retry]:node.free()
        var root=load("res://Main.tscn").instantiate()
        add_child(root)
        return
    var bg=ColorRect.new()
    bg.color=Color("102932")
    add_child(bg)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var panel=VBoxContainer.new()
    bg.add_child(panel)
    panel.add_theme_constant_override("separation",18)
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.offset_left=-355
    panel.offset_right=355
    panel.offset_top=-147
    panel.offset_bottom=147
    var heading=Label.new()
    heading.text="PHỐ HỒ"
    for pair in [[heading,68,"fff0cd"],[caption,28,"fbfcf9"],[status,19,"93d9c9"]]:
        var label=pair[0]
        label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        label.add_theme_font_size_override("font_size",pair[1])
        label.add_theme_color_override("font_color",Color(pair[2]))
        panel.add_child(label)
        if label==caption:
            bar.show_percentage=false
            bar.custom_minimum_size.y=10
            var fill=StyleBoxFlat.new()
            fill.bg_color=Color("72e7c8")
            bar.add_theme_stylebox_override("fill",fill)
            panel.add_child(bar)
    retry.text="Thử lại"
    retry.custom_minimum_size.y=66
    retry.add_theme_font_size_override("font_size",26)
    retry.pressed.connect(func():get_tree().reload_current_scene())
    panel.add_child(retry)
    retry.hide()
    launch()

func show_stage(code,text,amount):
    stage=code
    elapsed=0.
    bar.value=amount
    caption.text=text
    var backend="OpenGL ES" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else "Vulkan"
    status.text=str(ProjectSettings.get_setting("application/config/version"))+"    •    "+backend+"    •    "+stage
    print("PHOHO ",stage," ",text)
    await RenderingServer.frame_post_draw

func fail():
    completed=true
    caption.text="Không mở được game. Hãy gửi mã "+stage
    retry.show()

func _process(dt):
    if completed:return
    elapsed+=dt
    if elapsed>45.:fail()

func launch():
    await show_stage("B01","Đang mở Hồ Gươm…",8)
    var scene=load("res://Main.tscn")
    if !scene:
        fail()
        return
    var game=scene.instantiate()
    if !game or !game.has_method("load_meshes"):
        if game:game.free()
        fail()
        return
    game.process_mode=Node.PROCESS_MODE_DISABLED
    await show_stage("B02","Đang tải người và xe…",26)
    if !game.load_meshes():
        game.free()
        fail()
        return
    await show_stage("B03","Đang dựng quảng trường…",64)
    # Đặt cảnh 3D ngoài CanvasLayer để dùng viewport chính.
    get_tree().root.add_child(game)
    if !game.initialized:
        game.queue_free()
        fail()
        return
    await show_stage("B04","Đang chuẩn bị điều khiển…",92)
    game.process_mode=Node.PROCESS_MODE_INHERIT
    get_tree().current_scene=game
    completed=true
    hide()
    await RenderingServer.frame_post_draw
    print("PHOHO_PLAYABLE ",RenderingServer.get_current_rendering_method())
    queue_free()

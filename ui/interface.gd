extends CanvasLayer
var game
var panel
func _ready():
    process_mode=Node.PROCESS_MODE_ALWAYS
    panel=preload("res://ui/hud.gd").new()
    panel.game=game
    panel.net=game.link
    add_child(panel)
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func open(id):panel.open(id)
func receive_input(e):return panel.input_event(e)
func note(msg):panel.note(msg)

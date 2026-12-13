extends Control
## Touch control + sound settings.

const UI = preload("res://scripts/ui/UI.gd")

func _ready() -> void:
	var body := UI.screen(self, "Settings", "Touch controls and sound", _done)
	var cc := CenterContainer.new()
	body.add_child(cc)
	var panel := UI.panel()
	panel.custom_minimum_size = Vector2(820, 0)
	cc.add_child(panel)
	var v := UI.vbox(6)
	panel.add_child(v)
	_row(v, "joystick", "Controls layout", "Move and resize every button, stick and panel",
		UI.button("Customize", func(): get_tree().change_scene_to_file("res://scenes/ControlsEditor.tscn"), 18, Vector2(220, 52), UI.ORANGE, "edit"))
	_row(v, "fire", "Fire sensitivity", "High = fires with a small push",
		UI.chips(["Low", "Normal", "High"], Settings.fire_sens, func(i): Settings.fire_sens = i; Settings.save(), 16, 110))
	_row(v, "sound", "Sound", "Guns, explosions and menu sounds",
		UI.switch(Settings.sound_on, func(on): Settings.sound_on = on; Settings.save()))
	v.add_child(UI.spacer(0, 6))
	var foot := UI.hbox(12)
	v.add_child(foot)
	var notes := UI.vbox(2)
	foot.add_child(notes)
	notes.add_child(UI.label("New settings apply from the next match.", 16, UI.MUTED))
	notes.add_child(UI.label("Mini Warriors v%s  •  Created by Sowpnil Roy" % ProjectSettings.get_setting("application/config/version", ""), 15, UI.GOLD))
	foot.add_child(UI.spacer(0, 0, true))
	foot.add_child(UI.button("Done", _done, 20, Vector2(190, 56), UI.GREEN, "check"))

func _row(parent: VBoxContainer, icon_name: String, title_text: String, sub: String, control: Control) -> void:
	var card := UI.card(Color(1, 1, 1, 0.04))
	parent.add_child(card)
	var r := UI.hbox(16)
	card.add_child(r)
	var ic := UI.icon(icon_name, 34, UI.ORANGE)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(ic)
	var tv := UI.vbox(0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UI.title(title_text, 20))
	tv.add_child(UI.label(sub, 15, UI.MUTED))
	r.add_child(tv)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(control)

func _done() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

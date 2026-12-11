class_name GameHUD
extends Label

func show_timer(time_left: float) -> void:
	text = str(int(ceil(time_left)))

func show_banner(message: String) -> void:
	text = message

func show_loadout_maxed(player_label: String) -> void:
	text = player_label + ": loadout maxed"

func show_ability_pick(player_label: String, subtitle: String, options: Array) -> void:
	var message := player_label + " CHOOSE AN ABILITY\n" + subtitle + "\nPress 1, 2, or 3."
	for i in range(options.size()):
		var option: Dictionary = options[i]
		message += "\n" + str(i + 1) + ". " + str(option["name"]) + " [" + str(option["level_label"]) + "] " + str(option["description"])
	text = message

func show_match_over(player_label: String, scores: Array[int], round_number: int) -> void:
	text = player_label + " WINS"
	text += "\nFinal score:  P1 " + str(scores[0]) + " : " + str(scores[1]) + " P2"
	text += "\nRound " + str(round_number) + " was the last round of the match."
	text += "\nPLAY AGAIN: R or Enter"

func show_tag(label: Label, tagger: bool) -> void:
	label.text = "TAGGER"
	label.visible = tagger

func show_escape(label: Label) -> void:
	label.text = "ESCAPE"

func show_ult(label: Label, runner: bool, active: bool, meter: float, max_meter: float, prefix: String) -> void:
	label.visible = runner and (active or meter > 0.0)
	if active:
		label.text = "ULT ACTIVE!"
		label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
	elif meter >= max_meter:
		var key := "Q" if prefix == "p1_" else "Num1"
		label.text = "ULT READY [" + key + "]"
		label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
	elif meter > 0.0:
		label.text = "ULT " + str(int(round(meter / max_meter * 100.0))) + "%"
		label.add_theme_color_override("font_color", Color(0.65, 0.9, 1.0))

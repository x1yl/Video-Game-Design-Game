class_name GameHUD
extends Label

func show_timer(time_left):
	text = str(int(ceil(time_left)))

func show_banner(message):
	text = message

func show_loadout_maxed(player_label):
	text = player_label + ": loadout maxed"

func show_ability_pick(player_label, subtitle, options):
	var message = player_label + " CHOOSE AN ABILITY\n" + subtitle + "\nPress 1, 2, or 3."
	var i = 0
	while i < options.size():
		var option = options[i]
		message = message + "\n" + str(i + 1) + ". " + str(option["name"]) + " [" + str(option["level_label"]) + "] " + str(option["description"])
		i = i + 1
	text = message

func show_match_over(player_label, scores, round_number):
	text = player_label + " WINS"
	text = text + "\nFinal score:  P1 " + str(scores[0]) + " : " + str(scores[1]) + " P2"
	text = text + "\nRound " + str(round_number) + " was the last round of the match."
	text = text + "\nPLAY AGAIN: R or Enter"

func show_tag(label, tagger):
	label.text = "TAGGER"
	if tagger == true:
		label.visible = true
	else:
		label.visible = false

func show_escape(label):
	label.text = "ESCAPE"

func show_ult(label, runner, active, meter, max_meter, prefix):
	if runner and (active or meter > 0.0):
		label.visible = true
	else:
		label.visible = false

	if active:
		label.text = "ULT ACTIVE!"
		label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
	elif meter >= max_meter:
		var key = "Q"
		if prefix == "p2_":
			key = "Num1"
		label.text = "ULT READY [" + key + "]"
		label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
	elif meter > 0.0:
		var percent = int(round(meter / max_meter * 100.0))
		label.text = "ULT " + str(percent) + "%"
		label.add_theme_color_override("font_color", Color(0.65, 0.9, 1.0))

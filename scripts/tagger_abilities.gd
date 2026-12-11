class_name TaggerAbilities

const LIST := [
	{
		"id": "swift",
		"name": "Swift",
		"max_level": 3,
		"flavor": "Move faster while hunting.",
	},
	{
		"id": "reach",
		"name": "Reach",
		"max_level": 3,
		"flavor": "Tag the runner from farther away.",
	},
	{
		"id": "closing_in",
		"name": "Closing In",
		"max_level": 3,
		"flavor": "Gain speed when you get close to the runner.",
	},
]

static func describe(id: String, level: int) -> String:
	match id:
		"swift":
			return "+" + str(10 * level) + "% movement speed"
		"reach":
			return "+" + str(12 * level) + " px tag range"
		"closing_in":
			return "+" + str(12 * level) + "% speed near the runner"
	return ""

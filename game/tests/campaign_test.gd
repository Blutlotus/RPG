extends Node
## Startet einen Kampf aus einem frischen Spielstand heraus (für automatische Tests).
## Start: godot --headless --path game res://tests/campaign_test.tscn -- --autoplay --seed=1 --test-kampf=wegelagerer

func _ready() -> void:
	var id := "wegelagerer"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test-kampf="):
			id = a.substr(13)
	Game.new_game()
	# --test-ausbildung: Der Speerträger lernt gerade und muss im Kampf fehlen.
	if "--test-ausbildung" in OS.get_cmdline_user_args():
		Game.start_training("veteran", 1, "axt")
	# --test-ohne-seldanna: Sie lernt gerade; die anderen kämpfen allein.
	if "--test-ohne-seldanna" in OS.get_cmdline_user_args():
		Game.start_training("jaegerin", 0, "bogen")
	Game.pending_battle = id
	get_tree().change_scene_to_file.call_deferred("res://scenes/battle.tscn")

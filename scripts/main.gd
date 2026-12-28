extends Control

# App controller: owns the data, the game, and swaps between screens.

var db: ContentDB
var game: Game
var current_screen: Control = null


func _ready() -> void:
	db = ContentDB.new()
	db.load_all()
	game = Game.new(db)
	theme = Ui.theme()
	get_window().title = "Steam Gate — Life Simulator"
	show_main_menu()


func _set_screen(screen: Control) -> void:
	if current_screen != null and is_instance_valid(current_screen):
		remove_child(current_screen)
		current_screen.queue_free()
	current_screen = screen
	add_child(screen)


func show_main_menu() -> void:
	var menu := MainMenu.new()
	menu.main = self
	_set_screen(menu)


func show_creation() -> void:
	var cs := CreationScreen.new()
	cs.main = self
	_set_screen(cs)


func show_life() -> void:
	var ls := LifeScreen.new()
	ls.main = self
	ls.game = game
	_set_screen(ls)


func show_ending() -> void:
	var es := EndingScreen.new()
	es.main = self
	es.game = game
	_set_screen(es)


func start_new_game(opts: Dictionary) -> void:
	game.new_game(opts)
	autosave()
	show_life()


func autosave() -> void:
	game.save_autosave()


func save_to_slot(slot: int) -> bool:
	return game.save_slot(slot)


func load_from_slot(slot: int) -> bool:
	if not game.load_slot(slot):
		return false
	if game.is_alive():
		show_life()
	else:
		show_ending()
	return true


func continue_autosave() -> bool:
	if not game.load_autosave():
		return false
	if game.is_alive():
		show_life()
	else:
		show_ending()
	return true

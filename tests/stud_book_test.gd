extends SceneTree
const Book = preload("res://game/stud_book.gd")


func _initialize() -> void:
	var book := Book.new()
	var card := [{"species": "fox"}, {"species": "hare"}, {"species": "badger"}]
	for heat in range(1, 4):
		book.record(heat, card, 1, 1)
		book.record(heat, card, 1, 1)
	var ok := book.discovered() == 3 and book.gilded() == 1
	var restored := Book.new()
	restored.restore(book.to_dict(), 3)
	restored.record(3, card, 1, 1)
	restored.record(4, card, 2, 0)
	ok = ok and restored.progress("hare") == {"starts": 4, "wins": 3, "tickets": 3}
	ok = ok and restored.progress("badger") == {"starts": 4, "wins": 1, "tickets": 0}
	print("Stud book sightings, ribbons and idempotent restore: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)

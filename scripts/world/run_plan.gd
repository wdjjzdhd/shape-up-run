class_name RunPlan
extends RefCounted

## 15 房 5 主题防连撞、跨幕避邻编排器。
## 规则：
## - 第 1 房固定 KEYBOARD（KB_CHASM 垂直样板）；
## - 三幕（1~5 / 6~10 / 11~15）每幕恰好覆盖 5 个主题各 1 次；
## - 相邻两房（含跨幕交界 5→6、10→11、15→16）严禁重复同主题；
## - 16+ 无尽模式按 5 主题洗牌袋延续，并同样规避与上一房重图。

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _sequence: Array[int] = []
var _last_theme: int = -1


func reset(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	_sequence.clear()
	_last_theme = -1
	_build_campaign_sequence()


func get_theme_for_room(room_number: int) -> int:
	if room_number <= 1:
		_last_theme = MapCatalog.ThemeId.KEYBOARD
		return _last_theme
	if _sequence.is_empty():
		_build_campaign_sequence()
	while _sequence.size() < room_number:
		_append_bag(false)
	var chosen := _sequence[room_number - 1]
	_last_theme = chosen
	return chosen


func get_planned_sequence() -> Array[int]:
	if _sequence.is_empty():
		_build_campaign_sequence()
	return _sequence.duplicate()


func _build_campaign_sequence() -> void:
	_sequence.clear()
	# 第 1 幕：固定第 1 房 KEYBOARD，后 4 房覆盖其余 4 主题
	var act1: Array[int] = [
		MapCatalog.ThemeId.MAZE,
		MapCatalog.ThemeId.TOILET,
		MapCatalog.ThemeId.BATHTUB,
		MapCatalog.ThemeId.CLOCK,
	]
	_shuffle_ints(act1)
	_sequence.append(MapCatalog.ThemeId.KEYBOARD)
	for t in act1:
		_sequence.append(t)
	# 第 2、3 幕：每幕各覆盖 5 主题 1 次且与上一幕末尾不相邻
	_append_bag(true)
	_append_bag(true)


func _append_bag(_is_campaign: bool) -> void:
	var bag: Array[int] = MapCatalog.get_all_themes()
	_shuffle_ints(bag)
	if not _sequence.is_empty() and bag[0] == _sequence[_sequence.size() - 1]:
		# 若首张撞上上一幕末尾，则与袋内任意靠后项交换，确保跨幕不连撞
		var swap_idx := _rng.randi_range(1, bag.size() - 1)
		var tmp := bag[0]
		bag[0] = bag[swap_idx]
		bag[swap_idx] = tmp
	for t in bag:
		_sequence.append(t)


func _shuffle_ints(arr: Array[int]) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := arr[i]
		arr[i] = arr[j]
		arr[j] = tmp

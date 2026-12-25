class_name CollectorPriorityHelper
extends RefCounted

const CFG_PATH := "user://collector_priority_config.json"
const SAMPLE_CAP: int = 64

# Canonical itemID -> Display Name list matching vanilla Coal LLC resources/Items
const MINERAL_OPTIONS: Array[Dictionary] = [
	{ "id": "Coal",        "label": "Coal" },
	{ "id": "CopperOre",   "label": "Copper Ore" },
	{ "id": "IronOre",     "label": "Iron Ore" },
	{ "id": "SilverOre",   "label": "Silver Ore" },
	{ "id": "GoldOre",     "label": "Gold Ore" },
	{ "id": "Sapphire",    "label": "Sapphire" },
	{ "id": "Emerald",     "label": "Emerald" },
	{ "id": "Amethyst",    "label": "Amethyst" },
	{ "id": "Ruby",        "label": "Ruby" },
	{ "id": "Diamond",     "label": "Diamond" },
	{ "id": "PinkDiamond", "label": "Pink Diamond" },
	{ "id": "spinel",      "label": "Spinel" },
	{ "id": "uranium",     "label": "Uranium" },
	{ "id": "moonstone",   "label": "Moonstone" },
	{ "id": "onyx",        "label": "Onyx" },
]

static var _loaded: bool = false
static var _mode: int = 1
static var _target_mineral_id: String = "Coal"
static var _tabatha_assist: bool = false

static var _scan_cursor: int = 0
static var _cached_tabatha_qp: QuestPoint = null
static var _tabatha_cache_tick: int = 0

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(CFG_PATH):
		var f := FileAccess.open(CFG_PATH, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				_mode = clampi(int(parsed.get("mode", 1)), 0, 4)
				_target_mineral_id = str(parsed.get("target_mineral_id", "Coal"))
				_tabatha_assist = bool(parsed.get("tabatha_assist", false))

static func save_config() -> void:
	var data := {
		"mode": _mode,
		"target_mineral_id": _target_mineral_id,
		"tabatha_assist": _tabatha_assist,
	}
	var f := FileAccess.open(CFG_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()

static func get_mode() -> int:
	_ensure_loaded()
	return _mode

static func set_mode(m: int) -> void:
	_ensure_loaded()
	_mode = clampi(m, 0, 4)
	save_config()

static func get_target_mineral_id() -> String:
	_ensure_loaded()
	return _target_mineral_id

static func set_target_mineral_id(item_id: String) -> void:
	_ensure_loaded()
	_target_mineral_id = item_id
	save_config()

static func get_tabatha_assist() -> bool:
	_ensure_loaded()
	return _tabatha_assist

static func set_tabatha_assist(enabled: bool) -> void:
	_ensure_loaded()
	_tabatha_assist = enabled
	save_config()

static func get_active_tabatha_quest(node: Node) -> QuestPoint:
	_tabatha_cache_tick += 1
	if is_instance_valid(_cached_tabatha_qp) and _cached_tabatha_qp.is_inside_tree():
		if _cached_tabatha_qp.state in [QuestManager.States.STARTED, QuestManager.States.AVAILABLE]:
			if (_tabatha_cache_tick % 60) != 0:
				return _cached_tabatha_qp

	_cached_tabatha_qp = null
	var tree: SceneTree = node.get_tree()
	if not tree:
		return null

	var available_fallback: QuestPoint = null
	for qp_node in tree.get_nodes_in_group("quest_points"):
		if not (qp_node is QuestPoint):
			continue
		var qp: QuestPoint = qp_node as QuestPoint
		if not is_instance_valid(qp.quest_giver) or not is_instance_valid(qp.quest_item):
			continue
		var is_tabatha: bool = (qp.quest_giver.name == "MermaidNPC")
		if not is_tabatha and ("character" in qp.quest_giver) and qp.quest_giver.character:
			is_tabatha = ("tabatha" in str(qp.quest_giver.character.name).to_lower())
		if not is_tabatha:
			continue
		if qp.state == QuestManager.States.STARTED:
			_cached_tabatha_qp = qp
			return qp
		elif qp.state == QuestManager.States.AVAILABLE and available_fallback == null:
			available_fallback = qp

	_cached_tabatha_qp = available_fallback
	return _cached_tabatha_qp

static func _matches_item_id(item: Item, target_id: String) -> bool:
	if not is_instance_valid(item) or target_id.is_empty():
		return false
	return str(item.itemID).to_lower() == target_id.to_lower()

static func find_loot_with_priority(ld: LootDropsManager, collector: LootCollector) -> bool:
	_ensure_loaded()
	var loots: Array = ld.loot_drops.get_children()
	var total: int = loots.size()
	if total == 0:
		return false

	Gvars.live_loot_count = total

	# 1. Tabatha Quest Assist overrides target when Tabatha has an active/available quest and that item is on the floor
	if _tabatha_assist:
		var tab_qp: QuestPoint = get_active_tabatha_quest(ld)
		if is_instance_valid(tab_qp) and is_instance_valid(tab_qp.quest_item):
			var tab_id: String = str(tab_qp.quest_item.itemID)
			var tab_pick = _find_specific_mineral(loots, total, collector.global_position, tab_id)
			if tab_pick != null:
				collector.target_pos = tab_pick.global_position
				collector.state = collector.States.MOVING_TO_LOOT
				return true

	# Determine effective mode for this collector
	var eff_mode: int = _mode
	if eff_mode == 3:
		# Random / Mixed Workforce: distribute collectors across 4 strategies deterministically per worker
		var bucket: int = int(abs(collector.get_instance_id())) % 4
		match bucket:
			0: eff_mode = 0 # Closest
			1: eff_mode = 1 # Most Valuable
			2: eff_mode = 2 # Quota (Coal first)
			_: eff_mode = 99 # Pure Random Floor Loot

	if eff_mode == 0:
		return false # Fall through to fast vanilla Closest First

	if eff_mode == 4:
		var target_pick = _find_specific_mineral(loots, total, collector.global_position, _target_mineral_id)
		if target_pick != null:
			collector.target_pos = target_pick.global_position
			collector.state = collector.States.MOVING_TO_LOOT
			return true
		return false # Fallback to Closest if chosen mineral not present

	if eff_mode == 99:
		# Pick a random stockpilable item from a small random sample
		for _attempt in range(8):
			var cand = loots[randi() % total]
			if is_instance_valid(cand) and cand is ItemPickup and cand.pickupItem and (cand.pickupItem.itemType in Gvars.STOCKPILABLE_ITEM_TYPES):
				collector.target_pos = cand.global_position
				collector.state = collector.States.MOVING_TO_LOOT
				return true
		return false

	if eff_mode == 2:
		# Quota Priority: Coal first until daily coal quota is met, then Most Valuable
		var needs_coal: bool = true
		if Gvars and ("coalCount" in Gvars) and ("coalQuota" in Gvars):
			needs_coal = float(Gvars.coalCount) < float(Gvars.coalQuota)
		if needs_coal:
			var coal_pick = _find_specific_mineral(loots, total, collector.global_position, "Coal")
			if coal_pick != null:
				collector.target_pos = coal_pick.global_position
				collector.state = collector.States.MOVING_TO_LOOT
				return true
		eff_mode = 1

	# Mode 1: Most Valuable First (bounded rotating sample so collectors spread out & stay O(1))
	var best_loot = null
	var highest_val: float = -1.0
	var best_dist_sq: float = INF
	var c_pos: Vector2 = collector.global_position
	var limit: int = mini(total, SAMPLE_CAP)
	var start: int = _scan_cursor % total
	_scan_cursor = (_scan_cursor + 17) % maxi(1, total)

	for i in range(limit):
		var loot = loots[(start + i) % total]
		if not is_instance_valid(loot) or not (loot is ItemPickup) or not loot.pickupItem:
			continue
		if not (loot.pickupItem.itemType in Gvars.STOCKPILABLE_ITEM_TYPES):
			continue
		var val: float = float(loot.pickupItem.itemSellPrice)
		var d_sq: float = c_pos.distance_squared_to(loot.global_position)
		if val > highest_val or (val == highest_val and d_sq < best_dist_sq):
			highest_val = val
			best_dist_sq = d_sq
			best_loot = loot

	if best_loot != null:
		collector.target_pos = best_loot.global_position
		collector.state = collector.States.MOVING_TO_LOOT
		return true

	return false

static func _find_specific_mineral(loots: Array, total: int, c_pos: Vector2, target_id: String) -> Node2D:
	var best: Node2D = null
	var best_d_sq: float = INF
	var limit: int = mini(total, SAMPLE_CAP * 2)
	var start: int = _scan_cursor % total
	_scan_cursor = (_scan_cursor + 11) % maxi(1, total)
	var tid_low: String = target_id.to_lower()

	for i in range(limit):
		var loot = loots[(start + i) % total]
		if not is_instance_valid(loot) or not (loot is ItemPickup) or not loot.pickupItem:
			continue
		if str(loot.pickupItem.itemID).to_lower() == tid_low:
			var d_sq: float = c_pos.distance_squared_to(loot.global_position)
			if d_sq < best_d_sq:
				best_d_sq = d_sq
				best = loot
	return best

static func deliver_to_tabatha_if_needed(ufo: LootCollector) -> void:
	_ensure_loaded()
	if not _tabatha_assist or not is_instance_valid(ufo) or not ufo.inventory:
		return

	var qp: QuestPoint = get_active_tabatha_quest(ufo)
	if not is_instance_valid(qp) or not is_instance_valid(qp.quest_item):
		return

	var qm: QuestManager = Gvars.quest_manager if (Gvars and ("quest_manager" in Gvars)) else null
	if not qm:
		return

	# Check if collector carries any of Tabatha's required quest item
	var needed_id: String = str(qp.quest_item.itemID).to_lower()
	var carried: float = 0.0
	var matching_item: Item = null
	for inv_item in ufo.inventory.items:
		if inv_item and inv_item.item and inv_item.count > 0 and str(inv_item.item.itemID).to_lower() == needed_id:
			carried += float(inv_item.count)
			matching_item = inv_item.item

	if carried <= 0.0 or matching_item == null:
		return

	# Auto-start AVAILABLE Tabatha quest so collectors can complete her chain hands-free
	if qp.state == QuestManager.States.AVAILABLE:
		qp.state = QuestManager.States.STARTED
		qm.change_quest_state(qp.quest, QuestManager.States.STARTED, qp.count_so_far)

	if qp.state != QuestManager.States.STARTED:
		return

	var remaining: int = maxi(0, int(qp.count_required) - int(qp.count_so_far))
	if remaining <= 0:
		return

	var to_deliver: int = mini(int(floor(carried)), remaining)
	if to_deliver <= 0:
		return

	ufo.inventory.removeFromInventory(matching_item, float(to_deliver))
	qp.count_so_far += to_deliver

	if qp.count_so_far >= qp.count_required:
		if is_instance_valid(qp.quest_reward):
			qp.quest_reward.reward()
		qp.state = QuestManager.States.COMPLETE
		qm.change_quest_state(qp.quest, QuestManager.States.COMPLETE, qp.count_so_far)
		if "quest_complete" in qp and is_instance_valid(qp.quest_complete):
			qp.quest_complete.play()
		if qp.has_method("play_dialogue") and is_instance_valid(qp.quest_giver):
			qp.play_dialogue(qp.quest_complete_dialogue, Dialogue.Emotion.HAPPY)
		_cached_tabatha_qp = null
	else:
		qm.change_quest_state(qp.quest, QuestManager.States.STARTED, qp.count_so_far)

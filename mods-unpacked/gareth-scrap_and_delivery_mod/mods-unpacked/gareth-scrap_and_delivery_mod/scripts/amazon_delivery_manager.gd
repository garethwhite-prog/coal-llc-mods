extends Node

var canvas: CanvasLayer
var hud_btn: Button
var store_window: PanelContainer
var toast_label: Label
var queue_label: Label

var search_box: LineEdit
var sort_dropdown: OptionButton
var chk_affordable: CheckBox
var item_grid: GridContainer
var cash_label: Label

var pending_orders: Array = []
var all_shop_items: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_catalog()
	_build_ui()

func _load_catalog() -> void:
	all_shop_items = []
	var item_unlocks = load("res://resources/unlockable_items/scripts/item_unlocks.tres")
	if item_unlocks and ("all_equipment_items" in item_unlocks):
		for it in item_unlocks.all_equipment_items:
			if is_instance_valid(it):
				all_shop_items.append(it)

	var extra_paths = [
		"res://resources/Items/BonusEffects/add_inventory_slots_1.tres",
		"res://resources/Items/BonusEffects/add_inventory_slots_2.tres",
		"res://resources/Items/BonusEffects/add_inventory_slots_3.tres",
		"res://mods-unpacked/gareth-more_inventory_slots_mod/items/add_inventory_slots_4.tres",
		"res://mods-unpacked/gareth-more_inventory_slots_mod/items/add_inventory_slots_5.tres",
		"res://mods-unpacked/gareth-more_inventory_slots_mod/items/add_inventory_slots_6.tres",
		"res://mods-unpacked/gareth-more_inventory_slots_mod/items/add_inventory_slots_10.tres",
		"res://resources/Items/BonusEffects/add_inventory_stacks_1.tres",
		"res://resources/Items/BonusEffects/add_inventory_stacks_2.tres",
		"res://resources/Items/BonusEffects/add_inventory_stacks_3.tres",
		"res://resources/Items/BonusEffects/bonus_equipment/vacuum_cleaner_1.tres",
		"res://resources/Items/BonusEffects/bonus_equipment/vacuum_cleaner_2.tres",
		"res://resources/Items/BonusEffects/bonus_equipment/vacuum_cleaner_3.tres",
		"res://mods-unpacked/gareth-buyable_vacuums_mod/items/vacuum_cleaner_5.tres",
		"res://mods-unpacked/gareth-buyable_vacuums_mod/items/vacuum_cleaner_8.tres"
	]
	for ep in extra_paths:
		if ResourceLoader.exists(ep):
			var res = load(ep)
			if res and not res in all_shop_items:
				all_shop_items.append(res)

func _build_ui() -> void:
	canvas = CanvasLayer.new()
	canvas.name = "AmazonDeliveryCanvas"
	canvas.layer = 96
	add_child(canvas)

	# Bottom-Right Docked HUD Button (above Speed Controls)
	hud_btn = Button.new()
	hud_btn.name = "AmazonHUDButton"
	hud_btn.text = "📦 Amazon (B)"
	hud_btn.add_theme_font_size_override("font_size", 10)
	hud_btn.custom_minimum_size = Vector2(150, 24)
	hud_btn.anchor_left = 1.0
	hud_btn.anchor_right = 1.0
	hud_btn.anchor_top = 1.0
	hud_btn.anchor_bottom = 1.0
	hud_btn.offset_left = -160.0
	hud_btn.offset_right = -10.0
	hud_btn.offset_top = -72.0
	hud_btn.offset_bottom = -46.0
	hud_btn.modulate = Color(1.0, 0.85, 0.3, 1.0)
	hud_btn.tooltip_text = "Open Amazon Same-Day Emergency Delivery (Hotkey B)"
	hud_btn.pressed.connect(toggle_store)
	canvas.add_child(hud_btn)

	queue_label = Label.new()
	queue_label.anchor_left = 0.5
	queue_label.anchor_right = 0.5
	queue_label.offset_left = -250.0
	queue_label.offset_right = 250.0
	queue_label.offset_top = 60.0
	queue_label.offset_bottom = 90.0
	queue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	queue_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2, 1.0))
	queue_label.visible = false
	canvas.add_child(queue_label)

	toast_label = Label.new()
	toast_label.anchor_left = 0.5
	toast_label.anchor_right = 0.5
	toast_label.offset_left = -250.0
	toast_label.offset_right = 250.0
	toast_label.offset_top = 92.0
	toast_label.offset_bottom = 122.0
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5, 1.0))
	toast_label.visible = false
	canvas.add_child(toast_label)

	store_window = PanelContainer.new()
	store_window.name = "AmazonStoreWindow"
	store_window.anchor_left = 0.08
	store_window.anchor_right = 0.92
	store_window.anchor_top = 0.14
	store_window.anchor_bottom = 0.86
	store_window.offset_left = 0.0
	store_window.offset_right = 0.0
	store_window.offset_top = 0.0
	store_window.offset_bottom = 0.0
	store_window.grow_horizontal = Control.GROW_DIRECTION_BOTH
	store_window.grow_vertical = Control.GROW_DIRECTION_BOTH
	store_window.clip_contents = true
	store_window.visible = false

	var v_box = VBoxContainer.new()
	v_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v_box.add_theme_constant_override("separation", 6)

	var header = HBoxContainer.new()
	var title = Label.new()
	title.text = "📦 AMAZON SAME-DAY EMERGENCY DELIVERY"
	title.add_theme_font_size_override("font_size", 14)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2, 1.0))
	header.add_child(title)

	var btn_close = Button.new()
	btn_close.text = "✖"
	btn_close.add_theme_font_size_override("font_size", 13)
	btn_close.custom_minimum_size = Vector2(28, 24)
	btn_close.pressed.connect(func(): store_window.visible = false)
	header.add_child(btn_close)
	v_box.add_child(header)

	var sub_bar = HBoxContainer.new()
	sub_bar.add_theme_constant_override("separation", 6)
	cash_label = Label.new()
	cash_label.add_theme_font_size_override("font_size", 12)
	cash_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_bar.add_child(cash_label)

	var btn_scrap_all = Button.new()
	btn_scrap_all.text = "♻️ Scrap All Ores (50%)"
	btn_scrap_all.add_theme_font_size_override("font_size", 12)
	btn_scrap_all.modulate = Color(0.4, 1.0, 0.6, 1.0)
	btn_scrap_all.pressed.connect(_quick_scrap_from_shop)
	sub_bar.add_child(btn_scrap_all)

	var btn_scrap_gear = Button.new()
	btn_scrap_gear.text = "♻️ Scrap Gear (50%)"
	btn_scrap_gear.add_theme_font_size_override("font_size", 12)
	btn_scrap_gear.modulate = Color(0.9, 0.6, 0.3, 1.0)
	btn_scrap_gear.tooltip_text = "Sell redundant weapons, platforms, and bombs from inventory for 50% refund."
	btn_scrap_gear.pressed.connect(_scrap_redundant_gear)
	sub_bar.add_child(btn_scrap_gear)
	v_box.add_child(sub_bar)

	var filter_bar = HBoxContainer.new()
	filter_bar.add_theme_constant_override("separation", 6)
	search_box = LineEdit.new()
	search_box.placeholder_text = "Search platforms, ladders, slots, stacks, vacuums, weapons..."
	search_box.add_theme_font_size_override("font_size", 12)
	search_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_box.clear_button_enabled = true
	search_box.text_changed.connect(func(_t): _render_catalog())
	filter_bar.add_child(search_box)

	sort_dropdown = OptionButton.new()
	sort_dropdown.add_theme_font_size_override("font_size", 12)
	sort_dropdown.add_item("Sort: Default", 0)
	sort_dropdown.add_item("Price: Low to High", 1)
	sort_dropdown.add_item("Price: High to Low", 2)
	sort_dropdown.add_item("Name: A to Z", 3)
	sort_dropdown.item_selected.connect(func(_idx): _render_catalog())
	filter_bar.add_child(sort_dropdown)

	chk_affordable = CheckBox.new()
	chk_affordable.text = "Affordable"
	chk_affordable.add_theme_font_size_override("font_size", 12)
	chk_affordable.toggled.connect(func(_t): _render_catalog())
	filter_bar.add_child(chk_affordable)
	v_box.add_child(filter_bar)

	var scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	item_grid = GridContainer.new()
	item_grid.columns = 3
	item_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_grid.add_theme_constant_override("h_separation", 8)
	item_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(item_grid)
	v_box.add_child(scroll)

	store_window.add_child(v_box)
	canvas.add_child(store_window)

func _process(delta: float) -> void:
	var tree = get_tree()
	var in_mining_shift := false
	var player_char = null
	if tree and tree.root:
		var players = tree.get_nodes_in_group("player")
		if players.size() > 0 and players[0] is Node2D:
			player_char = players[0]
		else:
			var candidate = tree.root.find_child("Player", true, false)
			if candidate is Node2D:
				player_char = candidate

		var tm = tree.root.find_child("TileMapManager", true, false)
		var pause = tree.root.find_child("PauseMenu", true, false)
		in_mining_shift = is_instance_valid(player_char) and is_instance_valid(tm) and (not is_instance_valid(pause) or not pause.visible)

	if hud_btn:
		hud_btn.visible = in_mining_shift

	if not in_mining_shift and store_window and store_window.visible:
		store_window.visible = false

	if is_instance_valid(cash_label) and Gvars:
		if is_nan(Gvars.CashCount):
			Gvars.CashCount = 0.0
		cash_label.text = "Wallet: $%.2f" % (Gvars.CashCount / 100.0)

	_update_orders(delta, player_char)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_B and hud_btn and hud_btn.visible:
			toggle_store()

func toggle_store() -> void:
	if not store_window:
		return
	store_window.visible = not store_window.visible
	if store_window.visible:
		if all_shop_items.is_empty():
			_load_catalog()
		_render_catalog()

func _render_catalog() -> void:
	if not item_grid:
		return
	for c in item_grid.get_children():
		c.queue_free()

	var q: String = search_box.text.strip_edges().to_lower()
	var only_afford: bool = chk_affordable.button_pressed
	var cur_cash: float = Gvars.CashCount if Gvars else 0.0

	var filtered: Array = []
	for it in all_shop_items:
		if not is_instance_valid(it):
			continue
		var nm: String = str(it.itemName)
		var id_str: String = str(it.itemID).to_lower()
		var desc: String = str(it.itemDescription).to_lower()
		if not q.is_empty() and (not q in nm.to_lower() and not q in id_str and not q in desc):
			continue
		if only_afford and it.itemBuyPrice > cur_cash and it.itemBuyPrice > 0.0:
			continue
		filtered.append(it)

	var sort_mode = sort_dropdown.selected
	if sort_mode == 1:
		filtered.sort_custom(func(a, b): return a.itemBuyPrice < b.itemBuyPrice)
	elif sort_mode == 2:
		filtered.sort_custom(func(a, b): return a.itemBuyPrice > b.itemBuyPrice)
	elif sort_mode == 3:
		filtered.sort_custom(func(a, b): return str(a.itemName).nocasecmp_to(str(b.itemName)) < 0)

	for it in filtered:
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 56)

		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)

		var tex = TextureRect.new()
		tex.texture = it.itemTexture
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.custom_minimum_size = Vector2(32, 32)
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hbox.add_child(tex)

		var info_box = VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var name_lbl = Label.new()
		name_lbl.text = it.itemName
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_box.add_child(name_lbl)

		var price_val: float = it.itemBuyPrice
		var price_lbl = Label.new()
		price_lbl.text = "$%.2f" % (price_val / 100.0)
		price_lbl.add_theme_font_size_override("font_size", 11)
		price_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2, 1.0))
		info_box.add_child(price_lbl)
		hbox.add_child(info_box)

		var btn_order = Button.new()
		btn_order.text = "Order\n(10s)"
		btn_order.add_theme_font_size_override("font_size", 11)
		btn_order.custom_minimum_size = Vector2(54, 36)
		var can_afford = (cur_cash >= price_val or price_val <= 0.0)
		btn_order.disabled = not can_afford
		btn_order.pressed.connect(func(): _place_order(it))
		hbox.add_child(btn_order)

		card.add_child(hbox)
		item_grid.add_child(card)

func _place_order(it: Item) -> void:
	if not Gvars or (Gvars.CashCount < it.itemBuyPrice and it.itemBuyPrice > 0.0):
		show_toast("❌ Insufficient funds in wallet!")
		return

	if it.itemBuyPrice > 0.0:
		Gvars.CashCount -= it.itemBuyPrice
	pending_orders.append({ "item": it, "time_left": 10.0 })
	show_toast("📦 Order placed for %s! Parachute delivery in 10s." % it.itemName)
	_render_catalog()

func _update_orders(delta: float, player_node) -> void:
	if pending_orders.is_empty():
		if queue_label and queue_label.visible:
			queue_label.visible = false
		return

	queue_label.visible = true
	var min_time: float = 999.0
	var current_item_name: String = ""

	var i = pending_orders.size() - 1
	while i >= 0:
		var order = pending_orders[i]
		order["time_left"] -= delta
		if order["time_left"] < min_time:
			min_time = order["time_left"]
			current_item_name = order["item"].itemName

		if order["time_left"] <= 0.0:
			_spawn_parachute_crate(order["item"], player_node)
			pending_orders.remove_at(i)
		i -= 1

	if is_instance_valid(queue_label):
		queue_label.text = "📦 Amazon Drone en route: [%s] arriving in %.1fs" % [current_item_name, max(0.0, min_time)]

func _spawn_parachute_crate(item: Item, player_node) -> void:
	var tree = get_tree()
	if not tree or not tree.root:
		return

	var p = player_node if is_instance_valid(player_node) else tree.root.find_child("Player", true, false)
	if not is_instance_valid(p):
		return

	var crate = Node2D.new()
	crate.name = "AmazonDeliveryCrate"
	crate.z_index = 60
	crate.global_position = Vector2(p.global_position.x, p.global_position.y - 320.0)

	var spr = Sprite2D.new()
	spr.texture = item.itemTexture if is_instance_valid(item.itemTexture) else load("res://assets/Equipment/kicks/kick_04_sapphire.png")
	spr.scale = Vector2(2.0, 2.0)
	crate.add_child(spr)

	p.get_parent().add_child(crate)

	var target_y = p.global_position.y - 12.0
	var tween = tree.create_tween()
	tween.tween_property(crate, "global_position:y", target_y, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func():
		if item.itemBuyEffect:
			# Prevent double-charge cash checks from failing inside buy_effect
			var original_price = 0.0
			if "itemBuyPrice" in item:
				original_price = item.itemBuyPrice
				item.itemBuyPrice = 0.0
			
			item.itemBuyEffect.buy_effect(item, 1)
			
			if "itemBuyPrice" in item:
				item.itemBuyPrice = original_price

			# Directly update player inventory capacity if defined on the effect
			var inv: Inventory = load("res://resources/Inventories/PlayerInventory.tres")
			if inv:
				if "max_stack_to_add" in item.itemBuyEffect:
					inv.maxStack += int(item.itemBuyEffect.max_stack_to_add)
					inv.initialise_slots()
				if "slots_to_add" in item.itemBuyEffect:
					inv.inventorySize += int(item.itemBuyEffect.slots_to_add)
					inv.initialise_slots()
		else:
			var inv: Inventory = load("res://resources/Inventories/PlayerInventory.tres")
			if inv:
				inv.addToInventory(item, 1)
		Bus.inventory_changed.emit()
		show_toast("📦 DELIVERED! [%s] upgraded/received." % item.itemName)
		crate.queue_free()
	)

func _quick_scrap_from_shop() -> void:
	var inv: Inventory = load("res://resources/Inventories/PlayerInventory.tres")
	if not inv or not Gvars:
		return
	var total_cash: float = 0.0
	var count_cleared: int = 0
	var empty_res = load("res://resources/Items/Empty.tres")

	for i in range(inv.items.size()):
		var slot_item = inv.items[i]
		if not is_instance_valid(slot_item) or not is_instance_valid(slot_item.item) or slot_item.count <= 0:
			continue
		var it = slot_item.item
		var type_str = str(it.itemType).to_lower()
		var id_str = str(it.itemID).to_lower()
		var is_ore = type_str in ["ore", "resource", "mineral", "material"] or "coal" in id_str or "copper" in id_str or "iron" in id_str
		if is_ore and type_str != "equipment" and type_str != "weapon":
			var val = it.itemSellPrice * 0.5 if it.itemSellPrice > 0.0 else 5.0
			total_cash += val * slot_item.count
			count_cleared += int(slot_item.count)
			slot_item.count = 0
			if empty_res:
				slot_item.item = empty_res

	if total_cash > 0.0:
		if is_nan(Gvars.CashCount):
			Gvars.CashCount = 0.0
		Gvars.CashCount += total_cash
		if inv.has_signal("inventory_changed"):
			inv.emit_signal("inventory_changed")
		Bus.inventory_changed.emit()
		show_toast("♻️ Scrapped %d ores for +$%.2f cash!" % [count_cleared, total_cash / 100.0])
		_render_catalog()

func _scrap_redundant_gear() -> void:
	var inv: Inventory = load("res://resources/Inventories/PlayerInventory.tres")
	if not inv or not Gvars:
		return
	var total_refund: float = 0.0
	var gear_count: int = 0
	var empty_res = load("res://resources/Items/Empty.tres")
	for slot_item in inv.items:
		if not is_instance_valid(slot_item) or not is_instance_valid(slot_item.item) or slot_item.count <= 0:
			continue
		var it = slot_item.item
		var type_str = str(it.itemType).to_lower()
		if type_str in ["equipment", "weapon", "sword", "gun", "bomb", "turret"]:
			var refund_val = it.itemBuyPrice * 0.5 if it.itemBuyPrice > 0.0 else (it.itemSellPrice * 0.5)
			if refund_val > 0.0:
				total_refund += refund_val * slot_item.count
				gear_count += int(slot_item.count)
				slot_item.count = 0
				if empty_res:
					slot_item.item = empty_res

	if total_refund > 0.0:
		if is_nan(Gvars.CashCount):
			Gvars.CashCount = 0.0
		Gvars.CashCount += total_refund
		Bus.inventory_changed.emit()
		show_toast("♻️ Scrapped %d gear items for +$%.2f cash refund!" % [gear_count, total_refund / 100.0])
		_render_catalog()
	else:
		show_toast("ℹ️ No scrapable gear found in inventory.")

func show_toast(msg: String) -> void:
	if is_instance_valid(toast_label):
		toast_label.text = msg
		toast_label.visible = true
		var tree = get_tree()
		if tree:
			var tw = tree.create_tween()
			tw.tween_interval(3.0)
			tw.tween_callback(func():
				if is_instance_valid(toast_label):
					toast_label.visible = false
			)


















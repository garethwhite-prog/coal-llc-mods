extends Node

const SAVE_PATH := "user://coal_llc_roguelite_state.json"

const RELICS: Array[Dictionary] = [
	{
		"id": "venture_seed",
		"title": "Venture Capital Seed",
		"tag": "ECONOMY  •  COMPOUND INTEREST",
		"col": Color(0.36, 0.96, 0.56),
		"desc": "Immediate +2,500g Venture Capital grant into your treasury!\nAt the start of every new shift, unspent Cash earns +15% Compound Dividend Interest."
	},
	{
		"id": "molten_overclock",
		"title": "Molten Overclock Protocol",
		"tag": "AUTOMATION  •  SMELTER SYNERGY",
		"col": Color(1.00, 0.56, 0.22),
		"desc": "Subterranean Blast Furnaces smelt ore for +75% higher Refined Value (3.94x total!)\nand emit periodic thermal shockwaves that crack surrounding rock!"
	},
	{
		"id": "gravity_harness",
		"title": "Singularity Gravity Harness",
		"tag": "EXOSUIT  •  MAGNETIC FIELD",
		"col": Color(0.45, 0.88, 1.00),
		"desc": "Projects a 125px personal magnetic gravity well around your miner,\nsmoothly pulling loose coal, minerals, and gems straight into your backpack!"
	},
	{
		"id": "seismic_resonance",
		"title": "Geological Resonance Core",
		"tag": "EXCAVATION  •  SHOCKWAVE",
		"col": Color(1.00, 0.84, 0.34),
		"desc": "While actively mining or firing weapons, unleashes a golden Seismic Resonance\npulse at your aim point every 1.7s, shattering a 3-tile rock cluster!"
	},
	{
		"id": "chrono_charter",
		"title": "Chrono-Shift Executive Charter",
		"tag": "TEMPORAL  •  MOBILITY",
		"col": Color(0.38, 0.95, 0.86),
		"desc": "Permanently extends every shift timer by +20 Seconds\nand grants +25% Miner Sprint Speed & +35% Ladder Climb Speed!"
	},
	{
		"id": "union_overdrive",
		"title": "Autonomous Swarm Overdrive",
		"tag": "WORKFORCE  •  DRONES & MINERS",
		"col": Color(0.98, 0.76, 0.30),
		"desc": "Supercharges your entire workforce: +45% Employee Miner Damage,\n+45% Miner & Collector Speed, and +50% Collector Carry Capacity!"
	},
	{
		"id": "demo_dividend",
		"title": "Demolitionist's Blast Dividend",
		"tag": "ORDNANCE  •  BOUNTY",
		"col": Color(1.00, 0.38, 0.44),
		"desc": "Grants +65% Bomb, Mortar, Tank & Airstrike Damage —\nand every explosion mints an instant Corporate Blast Bounty in Cash!"
	},
	{
		"id": "deep_hazard_pay",
		"title": "Deep-Core Hazard Pay",
		"tag": "EXPLORATION  •  DEPTH SCALING",
		"col": Color(0.76, 0.52, 1.00),
		"desc": "Operating below 40m depth pays continuous Deep-Core Hazard Dividends\nevery 2 seconds — scaling exponentially the deeper you descend!"
	},
	{
		"id": "arcane_dynamo",
		"title": "Arcane Elemental Dynamo",
		"tag": "ELEMENTAL  •  MANA",
		"col": Color(0.44, 0.68, 1.00),
		"desc": "Grants +65% Magic Missile, Fire, Wet & Poison Damage\nand +80% Magic Regeneration across all staffs & elemental tools!"
	},
	{
		"id": "gun_munitions",
		"title": "Hyper-Velocity Munitions",
		"tag": "BALLISTICS  •  ARSENAL",
		"col": Color(1.00, 0.72, 0.36),
		"desc": "Grants +60% Bullet & Turret Damage, +40% Recoil Control,\nand +35% Pickaxe Mining Speed & Damage!"
	},
	{
		"id": "prismatic_jackpot",
		"title": "Prismatic Vein Jackpot",
		"tag": "TREASURY  •  CRITICAL YIELD",
		"col": Color(0.98, 0.48, 0.88),
		"desc": "While excavating in the mine, periodically strikes Prismatic Motherlodes\nthat deposit instant scaled Gem Jackpot payouts straight into Cash!"
	},
	{
		"id": "golden_parachute",
		"title": "Executive Golden Parachute",
		"tag": "CORPORATE  •  QUOTA RELIEF",
		"col": Color(1.00, 0.88, 0.46),
		"desc": "Reduces daily Coal Quota pressure by 18% every shift,\ngrants immediate +1,200g Reserve Cash, and +30% Jump Velocity!"
	}
]

var _active_relics: Array[String] = []
var _drafted_days: Array[int] = []
var _interest_paid_days: Array[int] = []
var _quota_adjusted_days: Array[int] = []
var _tracked_scene: Node = null
var _draft_modal: Control = null
var _hud_layer: CanvasLayer = null
var _contract_panel: PanelContainer = null
var _contract_title: Label = null
var _contract_desc: Label = null
var _contract_bar: ProgressBar = null

var _in_mine_elapsed: float = 0.0
var _resonance_cd: float = 0.0
var _hazard_timer: float = 0.0
var _jackpot_timer: float = 0.0
var _magnet_timer: float = 0.0
var _explosion_count_shift: int = 0

# Active Flash Contract state
var _contract_launched_this_shift: bool = false
var _contract_active: bool = false
var _contract_done: bool = false
var _contract_kind: String = ""
var _contract_target: float = 0.0
var _contract_baseline: float = 0.0
var _contract_time_left: float = 0.0
var _contract_reward: float = 0.0
var _contract_hide_timer: float = 0.0
var _pending_draft_day: int = -1

func _ready() -> void:
	name = "RogueliteDirectivesController"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_state()
	_build_hud_layer()
	if Bus and Bus.has_signal("BombExplode"):
		if not Bus.is_connected("BombExplode", _on_bomb_explode):
			Bus.connect("BombExplode", _on_bomb_explode)
	set_process(true)

func _build_hud_layer() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "RogueliteHUDLayer"
	_hud_layer.layer = 18
	add_child(_hud_layer)

	_contract_panel = PanelContainer.new()
	_contract_panel.visible = false
	_contract_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contract_panel.anchor_left = 0.5
	_contract_panel.anchor_right = 0.5
	_contract_panel.offset_left = -185.0
	_contract_panel.offset_right = 185.0
	_contract_panel.offset_top = 86.0
	_contract_panel.offset_bottom = 158.0

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.09, 0.14, 0.93)
	sb.border_color = Color(1.0, 0.82, 0.34, 0.96)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(9)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	sb.shadow_size = 8
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 7.0
	sb.content_margin_bottom = 7.0
	_contract_panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	_contract_title = Label.new()
	_contract_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contract_title.add_theme_font_size_override("font_size", 13)
	_contract_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.40, 1.0))

	_contract_desc = Label.new()
	_contract_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contract_desc.add_theme_font_size_override("font_size", 11)
	_contract_desc.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.95))

	_contract_bar = ProgressBar.new()
	_contract_bar.custom_minimum_size = Vector2(320.0, 10.0)
	_contract_bar.show_percentage = false
	var b_bg := StyleBoxFlat.new()
	b_bg.bg_color = Color(0.14, 0.17, 0.25, 0.95)
	b_bg.set_corner_radius_all(4)
	var b_fg := StyleBoxFlat.new()
	b_fg.bg_color = Color(0.98, 0.78, 0.28, 1.0)
	b_fg.set_corner_radius_all(4)
	_contract_bar.add_theme_stylebox_override("background", b_bg)
	_contract_bar.add_theme_stylebox_override("fill", b_fg)

	vb.add_child(_contract_title)
	vb.add_child(_contract_desc)
	vb.add_child(_contract_bar)
	_contract_panel.add_child(vb)
	_hud_layer.add_child(_contract_panel)

func _on_bomb_explode(_pos, radius, _dmg = 0.0) -> void:
	_explosion_count_shift += 1
	if _active_relics.has("demo_dividend") and Gvars and ("CashCount" in Gvars):
		var day_n: int = maxi(1, int(Gvars.dayCount))
		var bounty: float = maxf(25.0, float(radius) * 14.0 * pow(1.34, float(mini(day_n, 28))))
		Gvars.CashCount += bounty

func _is_draft_day(upcoming_day: int) -> bool:
	if upcoming_day in [1, 3, 6, 9, 12, 15]:
		return true
	if upcoming_day > 15 and ((upcoming_day - 15) % 4 == 0):
		return true
	return false

func _process(delta: float) -> void:
	var cur: Node = Game.current_node if (Game and "current_node" in Game) else null
	if cur != _tracked_scene:
		_tracked_scene = cur
		_on_stage_changed(cur)

	if not is_instance_valid(cur):
		return

	if cur is MineRegion and not get_tree().paused:
		_process_in_mine(cur, delta)
	else:
		if is_instance_valid(_contract_panel) and _contract_panel.visible and not (cur is MineRegion):
			_contract_panel.visible = false
		if _pending_draft_day > 0 and str(cur.name) == "EndOfDayOverlay2" and not is_instance_valid(_draft_modal):
			if not _is_earnings_summary_blocking(cur):
				var d_day: int = _pending_draft_day
				_pending_draft_day = -1
				_open_boardroom_draft(cur, d_day)

func _on_stage_changed(cur: Node) -> void:
	if is_instance_valid(_draft_modal):
		_draft_modal.queue_free()
		_draft_modal = null
	if is_instance_valid(_contract_panel):
		_contract_panel.visible = false

	if not is_instance_valid(cur) or not Gvars:
		return

	var cname: String = str(cur.name)
	# Management Screen (EndOfDayOverlay2): check new-run reset, pay compound interest, show Relic badge & Boardroom Draft!
	if cname == "EndOfDayOverlay2":
		var upcoming_day: int = int(Gvars.dayCount) + 1
		if upcoming_day == 1 and float(Gvars.CashCount) == 0.0 and int(Gvars.daysPassed) == 0:
			_reset_run_state()

		# Pay Venture Capital Seed +15% Compound Interest once per shift transition!
		if _active_relics.has("venture_seed") and upcoming_day > 1 and not _interest_paid_days.has(upcoming_day):
			_interest_paid_days.append(upcoming_day)
			if float(Gvars.CashCount) > 0.0:
				Gvars.CashCount += floor(float(Gvars.CashCount) * 0.15)
			_save_state()

		_sync_relic_globals()
		_attach_management_relic_badge.call_deferred(cur, upcoming_day)
		if _is_draft_day(upcoming_day) and not _drafted_days.has(upcoming_day) and _active_relics.size() < RELICS.size():
			_pending_draft_day = upcoming_day
		else:
			_pending_draft_day = -1

	elif cur is MineRegion:
		_in_mine_elapsed = 0.0
		_explosion_count_shift = 0
		_contract_launched_this_shift = false
		_contract_active = false
		_contract_done = false
		_contract_hide_timer = 0.0
		if Gvars:
			Gvars.set_meta("contract_smelted_count", 0)
		_sync_relic_globals()

		# Apply Golden Parachute -18% Quota relief once per day
		var cur_day: int = int(Gvars.dayCount)
		if _active_relics.has("golden_parachute") and not _quota_adjusted_days.has(cur_day):
			_quota_adjusted_days.append(cur_day)
			Gvars.coalQuota = maxf(10.0, floor(float(Gvars.coalQuota) * 0.82))
			if Bus and Bus.has_signal("UpdateUI"):
				Bus.UpdateUI.emit()
		# Apply Chrono-Shift Charter +20s round bonus directly to live shift timer!
		if _active_relics.has("chrono_charter") and ("secondsLeft" in Gvars):
			Gvars.secondsLeft += 20.0

func _is_earnings_summary_blocking(mgmt: Node) -> bool:
	if not is_instance_valid(mgmt):
		return false
	for b in mgmt.find_children("*", "Button", true, false):
		var btn := b as Button
		if is_instance_valid(btn) and btn.is_visible_in_tree():
			if str(btn.text).strip_edges().to_lower() == "continue":
				return true
	return false

func _attach_management_relic_badge(mgmt: Node, upcoming_day: int) -> void:
	if not is_instance_valid(mgmt):
		return
	var existing = mgmt.get_node_or_null("BoardroomRelicsButton")
	if is_instance_valid(existing):
		existing.queue_free()
	var btn := Button.new()
	btn.name = "BoardroomRelicsButton"
	btn.text = "✦ Corporate Relics (%d)" % _active_relics.size()
	btn.anchor_left = 1.0
	btn.anchor_right = 1.0
	btn.anchor_top = 0.0
	btn.anchor_bottom = 0.0
	btn.offset_left = -232.0
	btn.offset_right = -18.0
	btn.offset_top = 14.0
	btn.offset_bottom = 46.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.17, 0.26, 0.96)
	sb.border_color = Color(1.0, 0.82, 0.34, 0.96)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(7)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0))
	btn.pressed.connect(func():
		if _is_draft_day(upcoming_day) and not _drafted_days.has(upcoming_day) and _active_relics.size() < RELICS.size():
			_open_boardroom_draft(mgmt, upcoming_day)
		else:
			_open_relic_codex_popup(mgmt)
	)
	mgmt.add_child(btn)

func _open_relic_codex_popup(mgmt: Node) -> void:
	if is_instance_valid(_draft_modal):
		_draft_modal.queue_free()
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.03, 0.04, 0.08, 0.82)
	_draft_modal = overlay

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760.0, 420.0)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.08, 0.10, 0.16, 0.98)
	psb.border_color = Color(1.0, 0.82, 0.34, 1.0)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(12)
	psb.content_margin_left = 24.0; psb.content_margin_right = 24.0
	psb.content_margin_top = 20.0; psb.content_margin_bottom = 20.0
	panel.add_theme_stylebox_override("panel", psb)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "✦  ACTIVE CORPORATE RELICS & DIRECTIVES (%d / %d)  ✦" % [_active_relics.size(), RELICS.size()]
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42, 1.0))
	vb.add_child(hdr)

	var list_lbl := RichTextLabel.new()
	list_lbl.bbcode_enabled = true
	list_lbl.custom_minimum_size = Vector2(700.0, 290.0)
	if _active_relics.is_empty():
		list_lbl.text = "[center]No Corporate Relics drafted yet. Boardroom Drafts occur on Days 1, 3, 6, 9, 12, 15, and every 4 days in Endless Mode![/center]"
	else:
		var lines: String = ""
		for rid in _active_relics:
			for rdef in RELICS:
				if rdef["id"] == rid:
					lines += "• [b]" + str(rdef["title"]) + "[/b] — " + str(rdef["desc"]).replace("\n", " ") + "\n\n"
		list_lbl.text = lines
	vb.add_child(list_lbl)

	var close_btn := Button.new()
	close_btn.text = "Return to Management"
	close_btn.custom_minimum_size = Vector2(220.0, 38.0)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func():
		if is_instance_valid(_draft_modal):
			_draft_modal.queue_free()
			_draft_modal = null
	)
	vb.add_child(close_btn)
	mgmt.add_child(overlay)

func _open_boardroom_draft(mgmt: Node, upcoming_day: int) -> void:
	if not is_instance_valid(mgmt) or is_instance_valid(_draft_modal):
		return
	var pool: Array[Dictionary] = []
	for r in RELICS:
		if not _active_relics.has(str(r["id"])):
			pool.append(r)
	if pool.is_empty():
		return
	pool.shuffle()
	var choices: Array[Dictionary] = []
	for i in range(mini(3, pool.size())):
		choices.append(pool[i])

	var overlay := ColorRect.new()
	overlay.name = "BoardroomDraftModal"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.03, 0.04, 0.08, 0.86)
	_draft_modal = overlay

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var outer := VBoxContainer.new()
	outer.alignment = BoxContainer.ALIGNMENT_CENTER
	outer.add_theme_constant_override("separation", 18)
	center.add_child(outer)

	var title := Label.new()
	title.text = "✦  COAL LLC 2.0  •  BOARDROOM EXECUTIVE DIRECTIVE  (DAY %d)  ✦" % upcoming_day
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42, 1.0))
	outer.add_child(title)

	var sub := Label.new()
	sub.text = "Select one permanent Corporate Relic to shape your mining empire for this run:"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.86, 0.89, 0.96, 0.95))
	outer.add_child(sub)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	outer.add_child(row)

	for ch in choices:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(330.0, 270.0)
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.09, 0.12, 0.19, 0.98)
		csb.border_color = ch["col"]
		csb.set_border_width_all(3)
		csb.set_corner_radius_all(12)
		csb.shadow_color = Color(ch["col"].r, ch["col"].g, ch["col"].b, 0.30)
		csb.shadow_size = 14
		csb.content_margin_left = 18.0; csb.content_margin_right = 18.0
		csb.content_margin_top = 18.0; csb.content_margin_bottom = 18.0
		card.add_theme_stylebox_override("panel", csb)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 10)
		card.add_child(cvb)

		var tag_lbl := Label.new()
		tag_lbl.text = str(ch["tag"])
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_lbl.add_theme_font_size_override("font_size", 11)
		tag_lbl.add_theme_color_override("font_color", ch["col"])
		cvb.add_child(tag_lbl)

		var ct := Label.new()
		ct.text = str(ch["title"])
		ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ct.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ct.add_theme_font_size_override("font_size", 18)
		ct.add_theme_color_override("font_color", Color(1.0, 0.95, 0.84, 1.0))
		cvb.add_child(ct)

		var cd := Label.new()
		cd.text = str(ch["desc"])
		cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cd.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cd.add_theme_font_size_override("font_size", 13)
		cd.add_theme_color_override("font_color", Color(0.84, 0.88, 0.95, 0.96))
		cvb.add_child(cd)

		var pick_btn := Button.new()
		pick_btn.text = "Enact Directive"
		pick_btn.custom_minimum_size = Vector2(0.0, 38.0)
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.18, 0.22, 0.34, 0.98)
		bsb.border_color = ch["col"]
		bsb.set_border_width_all(2)
		bsb.set_corner_radius_all(8)
		pick_btn.add_theme_stylebox_override("normal", bsb)
		pick_btn.add_theme_stylebox_override("hover", bsb)
		pick_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65, 1.0))
		var relic_id: String = str(ch["id"])
		pick_btn.pressed.connect(func():
			_select_relic(mgmt, upcoming_day, relic_id)
		)
		cvb.add_child(pick_btn)
		row.add_child(card)

	var skip_btn := Button.new()
	skip_btn.text = "Defer Decision (+500g Stipend)"
	skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip_btn.pressed.connect(func():
		_drafted_days.append(upcoming_day)
		if Gvars and ("CashCount" in Gvars):
			Gvars.CashCount += 500.0
			if Bus and Bus.has_signal("UpdateUI"):
				Bus.UpdateUI.emit()
		_save_state()
		if is_instance_valid(_draft_modal):
			_draft_modal.queue_free()
			_draft_modal = null
	)
	outer.add_child(skip_btn)
	mgmt.add_child(overlay)

func _select_relic(mgmt: Node, upcoming_day: int, relic_id: String) -> void:
	if not _active_relics.has(relic_id):
		_active_relics.append(relic_id)
	if not _drafted_days.has(upcoming_day):
		_drafted_days.append(upcoming_day)

	# Immediate one-time Relic acquisition effects!
	if Gvars:
		if relic_id == "venture_seed":
			Gvars.CashCount += 2500.0
		elif relic_id == "golden_parachute":
			Gvars.CashCount += 1200.0
		_apply_one_time_passive_grant(relic_id)
		_sync_relic_globals()
		if Bus and Bus.has_signal("UpdateUI"):
			Bus.UpdateUI.emit()

	_save_state()
	var badge = mgmt.get_node_or_null("BoardroomRelicsButton") if is_instance_valid(mgmt) else null
	if is_instance_valid(badge) and badge is Button:
		(badge as Button).text = "✦ Corporate Relics (%d)" % _active_relics.size()

	if is_instance_valid(_draft_modal):
		_draft_modal.queue_free()
		_draft_modal = null

	# Refresh shop affordability immediately if Venture Capital cash was granted!
	if is_instance_valid(mgmt):
		for card in mgmt.find_children("*", "ShopItemCard", true, false):
			if card.has_method("refreshDetails"):
				card.refreshDetails()

func _apply_one_time_passive_grant(relic_id: String) -> void:
	if not Gvars or not ("passives" in Gvars) or not Gvars.passives or not Gvars.passives.has_method("apply_effect"):
		return
	var p = Gvars.passives
	match relic_id:
		"chrono_charter":
			p.apply_effect("player_sprint_speed", 0.25)
			p.apply_effect("player_climb_speed", 0.35)
		"union_overdrive":
			p.apply_effect("employee_miner_damage", 0.45)
			p.apply_effect("employee_miner_speed", 0.45)
			p.apply_effect("employee_collector_speed", 0.45)
			p.apply_effect("employee_collector_capacity", 0.50)
		"demo_dividend":
			p.apply_effect("bomb_damage", 0.65)
			p.apply_effect("mortar_gun_damage", 0.65)
			p.apply_effect("tank_damage", 0.65)
			p.apply_effect("airstrike_damage", 0.65)
		"arcane_dynamo":
			p.apply_effect("magic_missiles_damage", 0.65)
			p.apply_effect("fire_damage", 0.65)
			p.apply_effect("poison_damage", 0.65)
			p.apply_effect("wet_damage", 0.25)
			p.apply_effect("magic_regen", 0.80)
		"gun_munitions":
			p.apply_effect("bullet_damage", 0.60)
			p.apply_effect("gun_recoil", 0.40)
			p.apply_effect("player_pickaxe_mining_speed", 0.35)
			p.apply_effect("player_pickaxe_mining_damage", 0.35)
		"golden_parachute":
			p.apply_effect("player_jump_velocity", 0.30)

func _sync_relic_globals() -> void:
	if not Gvars:
		return
	Gvars.set_meta("relic_furnace_mult", 1.75 if _active_relics.has("molten_overclock") else 1.0)
	Gvars.set_meta("active_relic_count", _active_relics.size())

func _process_in_mine(mine: Node, delta: float) -> void:
	_in_mine_elapsed += delta
	var player = mine.get_node_or_null("Player")
	if not is_instance_valid(player):
		return

	# 1. Singularity Gravity Harness (10 Hz smooth personal ore magnet!)
	if _active_relics.has("gravity_harness"):
		_magnet_timer += delta
		if _magnet_timer >= 0.09:
			_magnet_timer = 0.0
			var ldm = mine.get_node_or_null("LootDropsManager")
			var ld = ldm.get_node_or_null("LootDrops") if is_instance_valid(ldm) else null
			if is_instance_valid(ld):
				var ppos: Vector2 = player.global_position
				for d in ld.get_children():
					if is_instance_valid(d) and d is RigidBody2D:
						var dsq: float = d.global_position.distance_squared_to(ppos)
						if dsq > 64.0 and dsq <= 16900.0: # 130px radius
							var rb := d as RigidBody2D
							rb.sleeping = false
							rb.freeze = false
							rb.linear_velocity = rb.linear_velocity.lerp((ppos - rb.global_position).normalized() * 260.0, 0.50)

	# 2. Geological Resonance Core (1.7s resonant rock-shatter wave while using tool/weapon!)
	if _active_relics.has("seismic_resonance"):
		if _resonance_cd > 0.0:
			_resonance_cd -= delta
		elif Input.is_action_pressed("useItem") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			_resonance_cd = 1.70
			var tm = mine.get_node_or_null("TileMapManager")
			if is_instance_valid(tm) and ("pointer_global_pos" in player):
				var target_p: Vector2 = player.pointer_global_pos
				if target_p.distance_to(player.global_position) > 135.0:
					target_p = player.global_position + (target_p - player.global_position).normalized() * 96.0
				var day_n: int = maxi(1, int(Gvars.dayCount))
				var base_p: float = maxf(35.0, float(player.pickaxe_strength)) if ("pickaxe_strength" in player) else 35.0
				var dmg: float = base_p * 1.85 * pow(1.28, float(mini(day_n - 1, 30)))
				var c_cell: Vector2i = tm.local_to_map(target_p)
				for dx in range(-2, 3):
					for dy in range(-2, 3):
						if dx * dx + dy * dy <= 5:
							var cell := Vector2i(c_cell.x + dx, c_cell.y + dy)
							if tm.is_tile_breakable(cell):
								tm.damageTileCoords(cell, dmg)

	# 3. Deep-Core Hazard Pay (every 2.0s below 40m depth!)
	if _active_relics.has("deep_hazard_pay"):
		_hazard_timer += delta
		if _hazard_timer >= 2.0:
			_hazard_timer = 0.0
			var depth_m: float = maxf(0.0, player.global_position.y / 16.0)
			if depth_m >= 40.0 and Gvars:
				var day_n2: int = maxi(1, int(Gvars.dayCount))
				var div: float = (depth_m - 30.0) * 3.5 * pow(1.36, float(mini(day_n2 - 1, 32)))
				Gvars.CashCount += div

	# 4. Prismatic Vein Jackpot (every 9.5s while actively mining!)
	if _active_relics.has("prismatic_jackpot"):
		if Input.is_action_pressed("useItem") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_jackpot_timer += delta
			if _jackpot_timer >= 9.5:
				_jackpot_timer = 0.0
				var day_n3: int = maxi(1, int(Gvars.dayCount))
				var jp: float = 180.0 * pow(1.48, float(mini(day_n3 - 1, 32)))
				Gvars.CashCount += jp

	# 5. Live Mid-Shift HQ Flash Contract (launches once per shift at t = 12s!)
	_update_flash_contract(mine, player, delta)

func _update_flash_contract(_mine: Node, player: Node2D, delta: float) -> void:
	if not _contract_launched_this_shift and _in_mine_elapsed >= 12.0 and Gvars and float(Gvars.secondsLeft) > 22.0:
		_contract_launched_this_shift = true
		_contract_active = true
		_contract_done = false
		_contract_time_left = minf(28.0, float(Gvars.secondsLeft) - 4.0)
		var day_n: int = maxi(1, int(Gvars.dayCount))
		_contract_reward = round(350.0 * pow(1.45, float(mini(day_n - 1, 32))))

		var roll: int = (day_n + randi()) % 3
		if roll == 0:
			_contract_kind = "coal"
			_contract_baseline = float(Gvars.coalCount)
			_contract_target = maxf(18.0, round(float(Gvars.coalQuota) * 0.35))
		elif roll == 1:
			_contract_kind = "depth"
			var cur_m: float = maxf(0.0, absf(player.global_position.y) / 16.0)
			_contract_baseline = 0.0
			_contract_target = round(cur_m + 24.0 + float(mini(day_n * 3, 45)))
		else:
			_contract_kind = "cash"
			_contract_baseline = float(Gvars.CashCount)
			_contract_target = round(maxf(150.0, _contract_reward * 0.65))

		_contract_panel.modulate.a = 1.0
		_contract_panel.visible = true

	if _contract_active and not _contract_done:
		_contract_time_left -= delta
		var progress: float = 0.0
		if _contract_kind == "coal":
			progress = maxf(0.0, float(Gvars.coalCount) - _contract_baseline)
			_contract_desc.text = "Bank +%.0f Coal to Stockpile  (%.0f / %.0f)  •  %.0fs" % [_contract_target, minf(progress, _contract_target), _contract_target, maxf(0.0, _contract_time_left)]
		elif _contract_kind == "depth":
			progress = maxf(0.0, absf(player.global_position.y) / 16.0)
			_contract_desc.text = "Reach %.0fm Mine Depth  (%.0fm / %.0fm)  •  %.0fs" % [_contract_target, minf(progress, _contract_target), _contract_target, maxf(0.0, _contract_time_left)]
		else:
			progress = maxf(0.0, float(Gvars.CashCount) - _contract_baseline)
			_contract_desc.text = "Earn +%sg Corporate Revenue  (%s / %s)  •  %.0fs" % [_fmt(_contract_target), _fmt(minf(progress, _contract_target)), _fmt(_contract_target), maxf(0.0, _contract_time_left)]

		_contract_title.text = "⚡  HQ FLASH CONTRACT  •  REWARD: +%sg + PASSIVE" % _fmt(_contract_reward)
		_contract_bar.max_value = maxf(1.0, _contract_target)
		_contract_bar.value = clampf(progress, 0.0, _contract_target)

		if progress >= _contract_target:
			_contract_done = true
			_contract_active = false
			_contract_hide_timer = 3.2
			Gvars.CashCount += _contract_reward
			_contract_title.text = "✦  FLASH CONTRACT COMPLETE!  +%sg PAID!  ✦" % _fmt(_contract_reward)
			_contract_desc.text = "Bonus Passive Upgrade Scroll delivered to your miner!"
			if Bus and Bus.has_signal("drop_loot") and ResourceLoader.exists("res://resources/Items/power_ups/PassiveUpgrade.tres"):
				Bus.drop_loot.emit(player.global_position + Vector2(0.0, -12.0), "res://resources/Items/power_ups/PassiveUpgrade.tres", 1.0, false)
		elif _contract_time_left <= 0.0:
			_contract_active = false
			_contract_hide_timer = 1.5
			_contract_title.text = "HQ FLASH CONTRACT EXPIRED"
			_contract_desc.text = "Next contract transmission tomorrow!"

	elif _contract_hide_timer > 0.0 and is_instance_valid(_contract_panel):
		_contract_hide_timer -= delta
		if _contract_hide_timer <= 0.0:
			_contract_panel.visible = false
		elif _contract_hide_timer < 0.6:
			_contract_panel.modulate.a = _contract_hide_timer / 0.6

func _reset_run_state() -> void:
	_active_relics.clear()
	_drafted_days.clear()
	_interest_paid_days.clear()
	_quota_adjusted_days.clear()
	_save_state()

func _save_state() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"relics": _active_relics,
			"drafted_days": _drafted_days,
			"interest_days": _interest_paid_days
		}))
		f.close()

func _load_state() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var txt: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary:
		_active_relics.clear()
		for r in parsed.get("relics", []):
			_active_relics.append(str(r))
		_drafted_days.clear()
		for d in parsed.get("drafted_days", []):
			_drafted_days.append(int(d))
		_interest_paid_days.clear()
		for iday in parsed.get("interest_days", []):
			_interest_paid_days.append(int(iday))

func _fmt(v: float) -> String:
	if v < 1000.0:
		return "%.0f" % v
	const S: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc"]
	var t: int = int(floor(log(v) / log(1000.0)))
	if t < S.size():
		return "%.1f%s" % [v / pow(1000.0, float(t)), S[t]]
	var exp10: int = int(floor(log(v) / log(10.0)))
	return "%.2fe+%d" % [v / pow(10.0, float(exp10)), exp10]

extends Object

const ENGINE := preload("res://mods-unpacked/gareth-hardware_booster_mod/helpers/PerformanceEngine.gd")

func _physics_process(chain: ModLoaderHookChain, delta: float) -> void:
	var player = chain.reference_object
	if is_instance_valid(player) and ("ready_to_shoot" in player) and (not player.ready_to_shoot):
		if ("gun_cooldown" in player) and is_instance_valid(player.gun_cooldown) and player.gun_cooldown.is_stopped():
			player.ready_to_shoot = true
	chain.execute_next([delta])

func on_fire_gun_attempt(chain: ModLoaderHookChain, cooldown_time: float, gun_shot_audio_stream: AudioStream, gun_recoil: float,
		bullet_count: int, bullet_spread: float, bullet_speed: float, bullet_damage: float, bullet_max_distance: float,
		weapon_length: float, is_reloaded: bool = false, gun_reload_audio_stream: AudioStream = AudioStream.new(),
		gun_reload_delay_time: float = 0.0) -> void:
	var player = chain.reference_object
	if is_instance_valid(player) and (not player.ready_to_shoot):
		if is_instance_valid(player.gun_cooldown) and player.gun_cooldown.is_stopped():
			player.ready_to_shoot = true

	var raw_cd: float = maxf(0.005, float(cooldown_time))
	var safe_cd: float = maxf(0.035, raw_cd)
	var rate_fold: float = safe_cd / raw_cd
	var safe_dmg: float = float(bullet_damage) * rate_fold
	var safe_count: int = clampi(int(bullet_count), 1, 16)
	var safe_recoil: float = clampf(float(gun_recoil), 0.0, 2.0)

	chain.execute_next([
		safe_cd, gun_shot_audio_stream, safe_recoil, safe_count,
		bullet_spread, bullet_speed, safe_dmg, bullet_max_distance,
		weapon_length, is_reloaded, gun_reload_audio_stream, gun_reload_delay_time
	])

func shoot_bullets(chain: ModLoaderHookChain, p_bullet_count, p_speed, p_damage, p_distance, p_bullet_spread) -> void:
	var player = chain.reference_object
	if not is_instance_valid(player):
		chain.execute_next([p_bullet_count, p_speed, p_damage, p_distance, p_bullet_spread])
		return
	ENGINE.shoot_bullets_pooled(player, int(p_bullet_count), float(p_speed), float(p_damage), float(p_distance), float(p_bullet_spread))

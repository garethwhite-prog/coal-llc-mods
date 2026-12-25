extends Object

func _physics_process(chain: ModLoaderHookChain, delta: float) -> void:
	var qp = chain.reference_object as QuestPoint
	if not is_instance_valid(qp) or not is_instance_valid(qp.quest_giver):
		chain.execute_next([delta])
		return
	qp.global_position = qp.quest_giver.global_position
	var tick: int = int(qp.get_meta("hb_qp_tick", 0)) + 1
	qp.set_meta("hb_qp_tick", tick)
	if (tick % 20) == 1:
		qp.refresh_state()

extends Node
signal gameplay_event(event_type: String, target_id: String, amount: int)
signal region_entered(region_id: String, hub_id: String)
signal quest_completed(quest_id: String, reward_exp: int, reward_currency: int, reward_item_ids: Array)

func publish(event_type: String, target_id: String, amount: int = 1) -> void:
	if event_type.is_empty() or target_id.is_empty():
		return
	gameplay_event.emit(event_type, target_id, maxi(1, amount))

func enter_region(region_id: String, hub_id: String = "") -> void:
	region_entered.emit(region_id, hub_id)

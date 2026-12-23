extends Node

signal transaction_completed(kind: String, target_id: String, message: String)
signal transaction_failed(kind: String, target_id: String, reason: String)

const ITEMS_PATH := "res://data/items-materials.json"
const SERVICES_PATH := "res://data/services.json"
const SAVE_PATH := "user://crafting_economy_state.json"

var recipe_catalog: Dictionary = {}
var service_catalog: Dictionary = {}
var completed_transactions: Array[String] = []
var vendor_stock: Dictionary = {}
var salvage_rules: Dictionary = {}

func _ready() -> void:
	_load_catalogs()
	_load_save()

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("Missing crafting/economy data: " + path)
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

func _load_catalogs() -> void:
	var item_data := _read_json(ITEMS_PATH)
	for recipe in item_data.get("recipes", []):
		if recipe is Dictionary and recipe.has("id"):
			recipe_catalog[str(recipe.id)] = recipe
	var service_data := _read_json(SERVICES_PATH)
	for recipe in service_data.get("recipes", []):
		if recipe is Dictionary and recipe.has("id"):
			recipe_catalog[str(recipe.id)] = recipe
	for service in service_data.get("services", []):
		if service is Dictionary and service.has("id"):
			service_catalog[str(service.id)] = service
	salvage_rules = service_data.get("salvage_rules", {})
	if vendor_stock.is_empty():
		for service in service_catalog.values():
			for entry in service.get("price_list", []):
				if entry is Dictionary:
					vendor_stock[str(service.id) + ":" + str(entry.get("item_id", ""))] = int(entry.get("stock_limit", -1))

func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_save()
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if parsed is Dictionary:
		completed_transactions.assign(parsed.get("completed_transactions", []))
		vendor_stock = parsed.get("vendor_stock", vendor_stock)

func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"completed_transactions": completed_transactions, "vendor_stock": vendor_stock}))

func _fail(kind: String, target_id: String, reason: String) -> Dictionary:
	transaction_failed.emit(kind, target_id, reason)
	return {"ok": false, "reason": reason}

func _has_materials(inputs: Array) -> bool:
	for ingredient in inputs:
		if not ingredient is Dictionary:
			return false
		var item_id := str(ingredient.get("item_id", ""))
		var count := int(ingredient.get("count", 0))
		if item_id.is_empty() or count <= 0 or int(ProgressionRuntime.inventory.get(item_id, 0)) < count:
			return false
	return true

func _consume_materials(inputs: Array) -> void:
	for ingredient in inputs:
		var item_id := str(ingredient.get("item_id", ""))
		var remaining := int(ProgressionRuntime.inventory.get(item_id, 0)) - int(ingredient.get("count", 0))
		if remaining > 0:
			ProgressionRuntime.inventory[item_id] = remaining
		else:
			ProgressionRuntime.inventory.erase(item_id)
		ProgressionRuntime.inventory_changed.emit(item_id, maxi(0, remaining))

func get_recipe_quote(recipe_id: String) -> Dictionary:
	if not recipe_catalog.has(recipe_id):
		return {"ok": false, "reason": "Resep tidak ditemukan."}
	var recipe: Dictionary = recipe_catalog[recipe_id]
	var inputs: Array = recipe.get("inputs", recipe.get("ingredients", []))
	var raw_output: Variant = recipe.get("output", {})
	var output: Dictionary = {}
	if raw_output is Dictionary:
		output = raw_output
	elif raw_output is String:
		output = {"equipment_id": str(raw_output), "count": 1}
	var requirements: Dictionary = recipe.get("requirements", {})
	if ProgressionRuntime.level < int(requirements.get("player_level", 1)):
		return {"ok": false, "reason": "Level belum memenuhi syarat resep."}
	if not _has_materials(inputs):
		return {"ok": false, "reason": "Material crafting tidak cukup."}
	var cost := int(recipe.get("currency_cost", 0))
	if ProgressionRuntime.currency < cost:
		return {"ok": false, "reason": "Silver Marks tidak cukup."}
	var equipment_id := str(output.get("equipment_id", ""))
	if not equipment_id.is_empty():
		if not LoadoutRuntime.equipment_catalog.has(equipment_id):
			return {"ok": false, "reason": "Equipment hasil resep tidak terdaftar."}
		if LoadoutRuntime.owned_equipment.has(equipment_id):
			return {"ok": false, "reason": "Equipment ini sudah dimiliki."}
	else:
		var item_id := str(output.get("item_id", ""))
		if not ProgressionRuntime.item_catalog.has(item_id) or int(output.get("count", 1)) <= 0:
			return {"ok": false, "reason": "Output resep tidak valid."}
	var service_id := str(recipe.get("service_id", ""))
	if not service_id.is_empty() and not service_catalog.has(service_id):
		return {"ok": false, "reason": "Tempat crafting tidak tersedia."}
	return {"ok": true, "recipe_id": recipe_id, "inputs": inputs, "output": output, "currency_cost": cost, "service_id": service_id}

func craft(recipe_id: String, transaction_id: String = "") -> Dictionary:
	if not transaction_id.is_empty() and completed_transactions.has(transaction_id):
		return _fail("craft", recipe_id, "Transaksi ini sudah pernah diproses.")
	var quote := get_recipe_quote(recipe_id)
	if not bool(quote.get("ok", false)):
		return _fail("craft", recipe_id, str(quote.get("reason", "Resep tidak dapat dibuat.")))
	_consume_materials(quote.inputs)
	ProgressionRuntime.currency -= int(quote.currency_cost)
	var output: Dictionary = quote.output
	var equipment_id := str(output.get("equipment_id", ""))
	if not equipment_id.is_empty():
		LoadoutRuntime.own_equipment(equipment_id)
	else:
		ProgressionRuntime.add_item(str(output.get("item_id", "")), int(output.get("count", 1)))
	ProgressionRuntime._save()
	ProgressionRuntime._emit_state()
	LoadoutRuntime._save()
	if not transaction_id.is_empty():
		completed_transactions.append(transaction_id)
		if completed_transactions.size() > 300:
			completed_transactions.pop_front()
	_save()
	var message := "Crafting berhasil."
	transaction_completed.emit("craft", recipe_id, message)
	return {"ok": true, "message": message, "output": output}

func _get_price(service: Dictionary, item_id: String) -> Dictionary:
	for entry in service.get("price_list", []):
		if entry is Dictionary and str(entry.get("item_id", "")) == item_id:
			return entry
	return {}

func buy_item(service_id: String, item_id: String, count: int = 1, transaction_id: String = "") -> Dictionary:
	if count <= 0:
		return _fail("buy", item_id, "Jumlah pembelian tidak valid.")
	if not transaction_id.is_empty() and completed_transactions.has(transaction_id):
		return _fail("buy", item_id, "Transaksi ini sudah pernah diproses.")
	if not service_catalog.has(service_id):
		return _fail("buy", item_id, "Vendor tidak ditemukan.")
	var service: Dictionary = service_catalog[service_id]
	if str(service.get("type", "")) != "vendor":
		return _fail("buy", item_id, "Layanan ini bukan vendor.")
	var price := _get_price(service, item_id)
	if price.is_empty() or not service.get("stock", []).has(item_id):
		return _fail("buy", item_id, "Barang tidak dijual oleh vendor ini.")
	var stock_key := service_id + ":" + item_id
	var stock := int(vendor_stock.get(stock_key, -1))
	if stock >= 0 and stock < count:
		return _fail("buy", item_id, "Stok vendor tidak cukup.")
	var total := int(price.get("buy_price", 0)) * count
	if total <= 0 or ProgressionRuntime.currency < total:
		return _fail("buy", item_id, "Silver Marks tidak cukup atau harga tidak valid.")
	var equipment := LoadoutRuntime.equipment_catalog.has(item_id)
	if equipment:
		if count != 1 or LoadoutRuntime.owned_equipment.has(item_id):
			return _fail("buy", item_id, "Equipment sudah dimiliki atau jumlah pembelian tidak valid.")
	else:
		if not ProgressionRuntime.item_catalog.has(item_id):
			return _fail("buy", item_id, "Item tidak terdaftar.")
	ProgressionRuntime.currency -= total
	if equipment:
		LoadoutRuntime.own_equipment(item_id)
	else:
		ProgressionRuntime.add_item(item_id, count)
	if stock >= 0:
		vendor_stock[stock_key] = stock - count
	ProgressionRuntime._save()
	ProgressionRuntime._emit_state()
	if not transaction_id.is_empty():
		completed_transactions.append(transaction_id)
	_save()
	transaction_completed.emit("buy", item_id, "Pembelian berhasil.")
	return {"ok": true, "message": "Pembelian berhasil.", "total_cost": total, "remaining_stock": int(vendor_stock.get(stock_key, -1))}

func sell_item(item_id: String, count: int = 1) -> Dictionary:
	if count <= 0 or not ProgressionRuntime.item_catalog.has(item_id):
		return _fail("sell", item_id, "Item atau jumlah tidak valid.")
	var definition: Dictionary = ProgressionRuntime.item_catalog[item_id]
	if str(definition.get("category", "")) in ["quest", "unlock_token"]:
		return _fail("sell", item_id, "Item quest dan unlock tidak dapat dijual.")
	var owned := int(ProgressionRuntime.inventory.get(item_id, 0))
	if owned < count:
		return _fail("sell", item_id, "Jumlah item tidak cukup.")
	var unit_value := int(definition.get("sell_value", 0))
	if unit_value <= 0:
		return _fail("sell", item_id, "Item ini tidak memiliki nilai jual.")
	ProgressionRuntime.inventory[item_id] = owned - count
	if int(ProgressionRuntime.inventory[item_id]) <= 0:
		ProgressionRuntime.inventory.erase(item_id)
	ProgressionRuntime.add_currency(unit_value * count)
	ProgressionRuntime.inventory_changed.emit(item_id, int(ProgressionRuntime.inventory.get(item_id, 0)))
	ProgressionRuntime._save()
	transaction_completed.emit("sell", item_id, "Penjualan berhasil.")
	return {"ok": true, "message": "Penjualan berhasil.", "earned": unit_value * count}

func dismantle_equipment(item_id: String) -> Dictionary:
	if not LoadoutRuntime.owned_equipment.has(item_id) or not LoadoutRuntime.equipment_catalog.has(item_id):
		return _fail("dismantle", item_id, "Equipment tidak dimiliki.")
	if LoadoutRuntime.equipped.values().has(item_id):
		return _fail("dismantle", item_id, "Lepaskan equipment sebelum dismantle.")
	var definition: Dictionary = LoadoutRuntime.equipment_catalog[item_id]
	var rarity := str(definition.get("rarity", "common"))
	var currency_yield := int(salvage_rules.get("currency_reward_by_rarity", {}).get(rarity, 0))
	var material: Dictionary = salvage_rules.get("material_yield_by_rarity", {}).get(rarity, {})
	LoadoutRuntime.owned_equipment.erase(item_id)
	LoadoutRuntime.upgrade_ranks.erase(item_id)
	LoadoutRuntime.enchantment_ranks.erase(item_id)
	LoadoutRuntime.socketed_gems.erase(item_id)
	if not material.is_empty():
		ProgressionRuntime.add_item(str(material.get("item_id", "")), int(material.get("count", 0)))
	ProgressionRuntime.add_currency(currency_yield)
	LoadoutRuntime._save()
	ProgressionRuntime._save()
	LoadoutRuntime.loadout_changed.emit()
	transaction_completed.emit("dismantle", item_id, "Equipment berhasil dibongkar.")
	return {"ok": true, "message": "Equipment berhasil dibongkar.", "silver_marks": currency_yield, "materials": material}

func get_vendor_stock(service_id: String) -> Array:
	if not service_catalog.has(service_id):
		return []
	var result: Array = []
	var service: Dictionary = service_catalog[service_id]
	for entry in service.get("price_list", []):
		if entry is Dictionary:
			var stock_key := service_id + ":" + str(entry.get("item_id", ""))
			result.append({"item_id": str(entry.get("item_id", "")), "buy_price": int(entry.get("buy_price", 0)), "sell_price": int(entry.get("sell_price", 0)), "stock": int(vendor_stock.get(stock_key, -1))})
	return result

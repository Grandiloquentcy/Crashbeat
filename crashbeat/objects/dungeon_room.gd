extends Node2D

func get_connectors() -> Array:
	var connectors_node = get_node_or_null("Connectors")
	if connectors_node == null:
		return []
	var result = []
	for child in connectors_node.get_children():
		result.append(child.name)
	return result

func has_connector(dir: String) -> bool:
	var connectors_node = get_node_or_null("Connectors")
	if connectors_node == null:
		return false
	return connectors_node.has_node(dir)

func get_connector_pos(dir: String) -> Vector2:
	var connectors_node = get_node_or_null("Connectors")
	if connectors_node == null:
		return Vector2.ZERO
	var connector = connectors_node.get_node_or_null(dir)
	if connector == null:
		return Vector2.ZERO
	return connector.position

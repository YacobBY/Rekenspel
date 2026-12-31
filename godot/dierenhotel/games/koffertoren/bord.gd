class_name KoffertorenBord
extends BordVlak
## De koffertoren — the tall picture.  SHELL: an empty card, still to build.

func _teken(v: Rect2) -> void:
	paneel(v, Color("#FFF7EC"), 14.0, Color("#E2BE8E"))
	dier(str(p.get("gast", "hond")), Vector2(v.size.x * 0.5, v.size.y - 12.0), minf(120.0, v.size.y * 0.5))

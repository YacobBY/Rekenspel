class_name Eigenaar
extends RefCounted
## Van wie is dit hotel?  (2026-12-27; het idee komt uit Baab en Leesspel, waar
## elk bewaard spel een dier en een naam heeft.)  Een hotel kan een DIER en een
## NAAM krijgen, zodat een kind zijn eigen hotel herkent op het startblad:
## "🦊 Sara" in plaats van "🐰 Hotel 3".  Ze doen niets in het spel — geen som,
## geen gast, geen beloning leest ze.
##
## Save field `eigenaar = {"naam": "", "dier": ""}`; leeg = het hotel heet
## "Hotel n" met het dier van zijn plek, zoals altijd.  Puur en statisch.

## De dieren om uit te kiezen (allemaal in de lettertypen).
const DIEREN: Array[String] = ["🐶", "🐱", "🐰", "🦆", "🦊", "🐷"]
const NAAM_MAX := 12

## A clean owner on a save that is being read (`State.ontleed`).
static func normaliseer(uit: Dictionary) -> void:
	var e = uit.get("eigenaar", null)
	var naam := ""
	var dier := ""
	if typeof(e) == TYPE_DICTIONARY:
		if typeof(e.get("naam", "")) == TYPE_STRING:
			naam = schoon(str(e["naam"]))
		if typeof(e.get("dier", "")) == TYPE_STRING and DIEREN.has(str(e["dier"])):
			dier = str(e["dier"])
	uit["eigenaar"] = {"naam": naam, "dier": dier}

## A name as the tile can show it: one line, at most NAAM_MAX characters, only
## signs the bundled fonts have (a name typed with another keyboard would show
## as boxes).
static func schoon(naam: String) -> String:
	var uit := ""
	for i in naam.length():
		var c := naam.unicode_at(i)
		if c < 32 or c == 127:
			continue
		if c != 32 and not Ui.heeft_teken(c):
			continue
		uit += char(c)
	uit = uit.strip_edges()
	while uit.contains("  "):
		uit = uit.replace("  ", " ")
	return uit.substr(0, NAAM_MAX).strip_edges()

static func naam_van(s: Dictionary) -> String:
	var e = s.get("eigenaar", null)
	return str(e.get("naam", "")) if typeof(e) == TYPE_DICTIONARY else ""

static func dier_van(s: Dictionary) -> String:
	var e = s.get("eigenaar", null)
	return str(e.get("dier", "")) if typeof(e) == TYPE_DICTIONARY else ""

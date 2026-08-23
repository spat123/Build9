extends Node
## Human-readable tags + icons for instant scanning.

const ORDER := ["law", "chaos", "speed", "charm", "bug", "faith", "violence", "meta"]

const DATA := {
	"law": {"icon": "⚖", "name": "Порядок", "hint": "правила, прецеденты, «как задумано»"},
	"chaos": {"icon": "✶", "name": "Хаос", "hint": "дубли, импровизация, всё не так"},
	"speed": {"icon": "⏩", "name": "Скорость", "hint": "скипы, any%, короткие пути"},
	"charm": {"icon": "♪", "name": "Обаяние", "hint": "уговоры, песни, дипломатия"},
	"bug": {"icon": "🪲", "name": "Баг", "hint": "OOB, тикеты, поломки мира"},
	"faith": {"icon": "✦", "name": "Вера", "hint": "лор, храм, «официальный сюжет»"},
	"violence": {"icon": "⚔", "name": "Сила", "hint": "бой, меч, давление"},
	"meta": {"icon": "▣", "name": "Мета", "hint": "рассказчик, debug, четвёртая стена"},
}

const STA_ICON := "♥"
const FOC_ICON := "◎"
const TICKET_ICON := "🎫"
const ROLE_ICON := "🎭"


func icon(tag: String) -> String:
	return str(DATA.get(tag, {}).get("icon", "•"))


func tag_name(tag: String) -> String:
	return str(DATA.get(tag, {}).get("name", tag))


func format_tag(tag: String, amount: int = 0) -> String:
	var base := "%s %s" % [icon(tag), tag_name(tag)]
	if amount == 0:
		return base
	return "%s %+d" % [base, amount]


func format_tag_value(tag: String, value: int) -> String:
	return "%s %s %d" % [icon(tag), tag_name(tag), value]


func format_stability(delta: int = 0, absolute: int = -1) -> String:
	if absolute >= 0 and delta == 0:
		return "%s Стабильность %d" % [STA_ICON, absolute]
	if absolute >= 0:
		return "%s Стабильность %+d → %d" % [STA_ICON, delta, absolute]
	return "%s Стабильность %+d" % [STA_ICON, delta]


func format_focus(delta: int = 0, absolute: int = -1) -> String:
	if absolute >= 0 and delta == 0:
		return "%s Фокус %d" % [FOC_ICON, absolute]
	if absolute >= 0:
		return "%s Фокус %+d → %d" % [FOC_ICON, delta, absolute]
	return "%s Фокус %+d" % [FOC_ICON, delta]


func ending_hint_line() -> String:
	return "%s / %s / %s — набери 5 в одном: свой финал · ♥0 = краш" % [
		format_tag("bug"), format_tag("speed"), format_tag("charm")
	]

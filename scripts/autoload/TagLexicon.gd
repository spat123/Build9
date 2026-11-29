extends Node
## Human-readable tags + icons for instant scanning.
## Внутренние ключи (law, chaos, bug…) не меняются — меняются только подписи для игрока («Меч и миска»).

const ORDER := ["law", "chaos", "speed", "charm", "bug", "faith", "violence", "meta"]

const DATA := {
	"law": {"icon": "♛", "name": "Достоинство", "hint": "осанка, этикет, «так подобает рыцарю»"},
	"chaos": {"icon": "⚡", "name": "Тыгыдык", "hint": "внезапно, громко, по всей квартире"},
	"speed": {"icon": "⏩", "name": "Прыть", "hint": "прыжки, шкафы, короткие пути"},
	"charm": {"icon": "♪", "name": "Мурчание", "hint": "уговоры, мурчание, глаза побольше"},
	"bug": {"icon": "🧶", "name": "Шкода", "hint": "сбросить со стола, погрызть, порвать"},
	"faith": {"icon": "☾", "name": "Лень", "hint": "лежать, спать, солнечное пятно"},
	"violence": {"icon": "⚔", "name": "Когти", "hint": "бой, когти, царапины на диване"},
	"meta": {"icon": "⌂", "name": "Хозяин", "hint": "его голос, его руки, его тапки"},
}

const STA_ICON := "♥"
const FOC_ICON := "◎"
const TICKET_ICON := "💎"
const ROLE_ICON := "🐈"
const GOLD_ICON := "🍪"
## Очки действия (action_points) — «Лапы». Эмодзи 🐾 в шрифте чёрное и на тёмной плашке не читается — пишем словом.
const AP_NAME := "Лапы"

## Помехи (внутри — bug id): что игрок видит вместо lag / memory_leak.
const BUG_NAMES := {
	"lag": "Залип",
	"memory_leak": "Блоха",
}

## Типы карт (внутри — type): подпись в углу карты.
const CARD_TYPE_NAMES := {
	"action": "Приём",
	"patch": "Привычка",
	"glitch": "Проказа",
	"role": "Повадка",
	"hero": "Оружие",
	"consequence": "Последствие",
}

## Запасные имена повадок, если в cards.json у карты role_<id> нет имени.
const ROLE_FALLBACK_NAMES := {
	"knight": "Охотник",
	"lawyer": "Сфинкс",
	"bard": "Мурлыка",
	"speedrunner": "Ниндзя",
	"heretic": "Пухляш",
	"archer": "Мастер Отступления",
}


func icon(tag: String) -> String:
	return str(DATA.get(tag, {}).get("icon", "•"))


func tag_name(tag: String) -> String:
	return str(DATA.get(tag, {}).get("name", tag))


func bug_name(bug_id: String) -> String:
	return str(BUG_NAMES.get(bug_id, "Помеха"))


func card_type_name(card_type: String) -> String:
	return str(CARD_TYPE_NAMES.get(card_type, card_type))


func role_name(role_id: String) -> String:
	var fallback := str(ROLE_FALLBACK_NAMES.get(role_id, "Повадка"))
	if role_id == "":
		return fallback
	return str(ContentDB.get_card("role_%s" % role_id).get("name", fallback))


func format_tag(tag: String, amount: int = 0) -> String:
	var base := "%s %s" % [icon(tag), tag_name(tag)]
	if amount == 0:
		return base
	return "%s %+d" % [base, amount]


func format_tag_value(tag: String, value: int) -> String:
	return "%s %s %d" % [icon(tag), tag_name(tag), value]


func format_stability(delta: int = 0, absolute: int = -1) -> String:
	if absolute >= 0 and delta == 0:
		return "%s Бодрость %d" % [STA_ICON, absolute]
	if absolute >= 0:
		return "%s Бодрость %+d → %d" % [STA_ICON, delta, absolute]
	return "%s Бодрость %+d" % [STA_ICON, delta]


func format_focus(delta: int = 0, absolute: int = -1) -> String:
	if absolute >= 0 and delta == 0:
		return "%s Азарт %d" % [FOC_ICON, absolute]
	if absolute >= 0:
		return "%s Азарт %+d → %d" % [FOC_ICON, delta, absolute]
	return "%s Азарт %+d" % [FOC_ICON, delta]


func ending_hint_line() -> String:
	return "%s / %s / %s — набери 5 в одном: свой финал · ♥0 = Мави уснул" % [
		format_tag("law"), format_tag("faith"), format_tag("speed")
	]

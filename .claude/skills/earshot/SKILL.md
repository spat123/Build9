---
name: earshot
description: Звуки для pixel-game кодом, без нейросети и сети — earshot (MIT, github.com/Leonxlnx/earshot): звук по описанию словами, из каталога 922 звуков по имени, по рецепту JSON из частей каталога, целый набор по спецификации и звуковой спрайт для браузера. Use when the game needs a sound effect, UI sounds, a pickup/hit/explosion/footstep sound, a set of game sounds, or an audio sprite.
---

# earshot — звуки игры

Установка своя: `tools/earshot/.venv` (Python 3.11, коммит `7a7f7c5`). Временные файлы — на диск Work:
`export TMPDIR=/Volumes/Work/lab/_времянка/tmp`. Звуки игры — `sfx/<имя>.wav`, рецепты — `sfx/recipes/<имя>.json`.

```bash
cd /Volumes/Work/pixel-game && E=tools/earshot/.venv/bin/earshot
```

## Три пути

1. **Словами** — быстрый черновик: `$E make "a bright coin pickup, two short metallic rings" -o sfx/coin.wav`.
   Запрос пишем по-английски. `--seed N` — другой вариант того же; `--n 4` — несколько сразу, выбрать на слух.
2. **Из каталога** — когда нужное там есть: `$E sounds --search coin` → `$E make --sound <id> -o sfx/coin.wav`.
3. **Рецептом** — когда в каталоге нет или нужно точнее: JSON из частей каталога (`$E recipe --example`, форма —
   `$E recipe --help`), `$E make --recipe sfx/recipes/<имя>.json -o sfx/<имя>.wav`. Образцы рецептов из проб —
   `sfx/recipes/` (монета, пушка). Разнообразие даёт правка слоёв в рецепте, а не новые формулировки: разные
   слова часто дают один и тот же рецепт.

Набор сразу: `$E make --set game -o sfx/set/` (готовый игровой набор) или `--spec sfx/sounds.json` со списком
`{"name", "want"}` — набор в одном стиле, с `--format webm,mp3` для браузера и `--sprite` для одного файла с картой
(`$E pack` — то же из готовых файлов).

## Что усвоено на пробах (`/Volumes/Work/lab/README.md`)

- Слово «echo» в запросе уводит звук «далеко в зал» — не писать.
- Мультяшные короткие звуки (поп, бум, звяк) читаются лучше реалистичных — так и для роликов канала.
- Слушающие команды (`describe`, `match`, `critique`…) требуют torch и моделей на несколько ГБ — не установлены,
  ставить только с согласия пользователя. Без них звук проверяем, слушая сами: даём пользователю файл или кнопку в демо.
- Одно событие игры — один звук и один эффект pixelfx в одном кадре (`CLAUDE.md`, «Гибрид», п. 6).

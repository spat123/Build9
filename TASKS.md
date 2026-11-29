# Tasks

## 2026-11-29 — план «Меч и миска»: средневековое фэнтези (утверждён пользователем)

Заменяет план квартиры ниже (он остаётся как история). Концепт — `docs/STORY.md`, раздел «Средневековое фэнтези».

**Решения пользователя (2026-11-29):** хозяина нет — рассказывает летопись (эпос — Мави, сухая правда — рассказчик и
кадр «в лунном свете»); квартира уходит в Корзину отдельным шагом уборки (этап E); хаб между походами — лагерь у костра;
порядок — сначала Лунная дорога целиком, потом крепость и колокольня по её образцу.

### Уже есть (коммит 1e5bf8b)

- Герой — двуногий сэр Мави с мечом, щитом и плащом: `pixel-art/mavi-knight/build.js` → `assets/heroes/mavi_knight.png`.
- Зоны: Лунная дорога `moonroad`, Крепостная дорога `city`, Колокольня `dungeon`; фоны по 5 слоёв (`bg/moonroad`,
  `bg/fortress`, `bg/belfry`; Magnific → codixel), ближний план просвечивает вокруг Мави, в бою фон стоит и приглушается.
- Враги: Соломенный сторож и Сторож межи, Пустые латы и Караульный стены, Колокол-сторож и Большой благовест
  (`pixel-art/fantasy-enemies/build.js`); босс — Змей Колокольни (на деле флюгер на шпиле).
- Бой: открытая рука до 5 карт, портрет Мави с Бодростью, жетоны лап, полоска здоровья врага, предпросмотр защиты.
- Пролог Лунной дороги (`moonroad_wake` → сразу дорога, оружие «Выпад»), 6 средневековых концовок.
- Общие эффекты и звуки: удар лапой, получил удар, мурчание, победа, сон, затвор (`fx/`, `sfx/`); кадр правды
  «В лунном свете» у пугала, сторожа, благовеста и Змея.

### Этап A — Лунная дорога целиком

Готово, когда прогон от `moonroad_wake` до Сторожа межи идёт без единого слова о квартире; у каждого врага зоны свои
эффект и звук атаки и свой кадр правды; событий хватает на 4 комнаты; `Godot --headless --path . --quit-after 400` —
ноль `SCRIPT ERROR`; кадры всех экранов показаны пользователю.

- [ ] A1. **Тексты без квартиры.** 25 из 63 карт и вся лавка (`data/cards.json`, `data/enemies.json` → `shop_catalog`)
  ещё про диван, ручку, миску и хозяина — переписать под рыцаря (механику не трогать). Словарь: тег `meta` сейчас
  называется «Хозяин» (`scripts/autoload/TagLexicon.gd`) — нужно новое имя; «Хрустики» и «Вкусняшка» — оставить или
  заменить. Решить с пользователем в начале шага.
- [ ] A2. **Повадка.** Выбор 1 из 3 рубашек, который давал Мави повадку, был только в старом прологе — на Лунной дороге
  его нет. Решить с пользователем, где Мави получает повадку (например, после первого боя или у первого события).
- [ ] A3. **События.** У зоны 2 события (`moon_milestone`, `moon_fire`) на 4 комнаты — добавить ещё 2 (тексты в
  `data/zones.json`, реплики летописи в `data/narrator.json`).
- [ ] A4. **Атаки врагов зоны:** эффект pixelfx + звук earshot для Соломенного сторожа и Сторожа межи (солома, ветки,
  скрип жердей), запись в `HIT_FX` (`scripts/ui/SideRunnerStage.gd`). Сейчас звучат только общие эффекты.
- [ ] A5. **Правда:** у Сторожа межи картинка правды та же, что у пугала — решить, нужна ли своя.
- [ ] A6. **Прогон.** `scripts/dev/shots.gd` написан под старый пролог — переделать под Лунную дорогу, снять кадры всех
  экранов, показать пользователю.

### Этап B — Крепостная дорога (по образцу A)

Правда (`truth_line`, `truth_caption`, картинка) для Пустых лат и Караульного стены; атаки (лязг, искры); события зоны
(`c_board`, `c_church`, `c_tavern`; «Забытая кузница» `c_smith` есть в данных, но не в зоне — включить или убрать);
прогон и кадры.

### Этап C — Колокольня и Змей

Правда для Колокола-сторожа; атаки колоколов (звуковые кольца — за основу можно взять `fx/doorbell`); события зоны;
бой со Змеем проверить прогоном до финала (в коде уже есть точки `BELL_ROPE_CUT`, `DRAGON_AXIS_JAM`) и все 6 концовок.

### Этап D — лагерь у костра (хаб)

Экран между походами вместо меню на фоне Лунной дороги: Мави просыпается у костра после «Уснул на середине подвига»,
прокачка за сокровища (`scripts/autoload/MetaSave.gd`), торговец или кузнец; пиксельный фон и спрайты.

### Этап E — уборка квартиры и Build9

Только по списку и с согласия пользователя — в Корзину Work (в git всё остаётся):
- враги `cucumber`, `laser_dot`, `doorbell`, `robo_vacuum` — `data/enemies.json`, `assets/enemies/`, ходы в
  `scripts/autoload/ContentRules.gd`, `HIT_FX`; `pixel-art/zone1-monsters/`; их эффекты и звуки (cucumber, laser,
  doorbell — если не взят для колоколов, robovac);
- зона `village` и гостиная: события `v_*`, реплики `village_*`, `bg/livingroom/`, `assets/zones/livingroom*`;
- старый пролог (`wake`, `after_first`, `boom`, `throw_intro`, `after_throw`, ветки в
  `scripts/core/flow/GameSessionPrologueFlow.gd`) — после того как A2 решит судьбу выбора повадки;
- тапки хозяина: `pixel-art/owner/`, `assets/ui/owner_slippers.png`, ветка в `scripts/ui/OwnerView.gd`;
- старые ИИ-картинки Build9 в `assets/` (враги, события, герой, портреты, профессии, таверна, логотип), если их
  ничто не использует;
- `docs/STORY.md`: раздел «Прежний концепт квартиры» — сократить до ссылки на git.

## 2026-11-26 — план переделки Build9 в «Меч и миска» (утверждён пользователем)

**Заменён планом 2026-11-29 (средневековое фэнтези)** — ниже история.

Концепт — `docs/STORY.md` (утверждён). Порядок — решение пользователя: **сначала одна зона целиком**, остальные по её
образцу. Код Build9 меняем по этапам; механики остаются, сюжет и картинки — новые.

### Этап 1 — гостиная целиком

Готово, когда игра идёт от пролога через «Солнечные Земли» (гостиная, зона `village`) до элиты, в этой зоне не осталось
ничего от Build9, `Godot --headless --path . --quit-after 400` даёт ноль `SCRIPT ERROR`, кадры `--write-movie` показаны
пользователю.

- [x] 1. **Пиксельный режим Godot.** Сделано: фильтр — ближайший сосед, снап по пикселям, герой и враги не растягиваются (×4), окно «Меч и миска» (сохранения теперь в новой папке user://). Пиксельный шрифт — Press Start 2P (OFL) для заголовков, цифр и кнопок; длинные тексты гладкие (решение пользователя; у Pixelify Sans сломана кириллица). Было: `project.godot`: фильтр текстур — ближайший сосед (сейчас по умолчанию сглаживание),
  мир 320×180 пикселей игры ×4 = 1280×720, пиксельный шрифт с кириллицей. Сверить размер героя (32 px → 128 px на экране)
  с раннером: `scripts/ui/SideRunnerStage.gd`, `scripts/ui/HeroAnimSprite.gd` (сейчас герой — ИИ-картинки 572×683).
- [x] 2. **Словарь** (сделано агентом, проверено: 0 ошибок; HUD — Лапы, Шкода, Повадка, Нрав, Заначка; цена карты «Лапы: N»). (таблица в `docs/STORY.md`) — только строки, которые видит игрок: `scripts/autoload/TagLexicon.gd`
  (повадки, ♥/◎/🎫), `scripts/core/RunState.gd`, `scripts/core/EffectResolver.gd`, `scripts/core/flow/*`, `scripts/ui/*`
  («Рассказчик» → «Хозяин», «Стабильность» → «Бодрость», «тикеты» → «сокровища»…), `data/zones.json` → `path_labels`.
  Внутренние имена (`stability`, `glitch`, `law`…) не трогаем — не ломаем логику и сохранения.
- [x] 3. **Тексты `data/*.json`.** (сделано агентом; пролог переведён на огурец и звонок в коде; `village_*` в narrator.json игра не читает — работают `setup` событий.) `prologue.json` — Мави просыпается в коробке, хозяин на созвоне; `cards.json` — все 53
  карты (они общие на весь забег); `enemies.json` — 3 стартовых оружия (`starters`) и враги зоны 1; `zones.json` — зона
  `village` и её 4 события (`v_gate`, `v_elder`, `v_quest`, `v_road`); `locations.json` — тон и события `village`;
  `narrator.json` — реплики хозяина. Эпос — высокий штиль Мави, правда — сухие реплики хозяина.
- [x] 4. **Мави** (утверждён пользователем; из рыцарского — только ошейник-«орден»; лист `assets/heroes/mavi_sheet.png` + JSON, теги sit/ready/run/attack/hurt/sleep). — с нуля в pixel-art-studio (решение пользователя), `pixel-art/mavi/build.py`: серый британец в профиль —
  бег, удар лапой, получил удар, сон, сидит (хаб); портрет для диалогов. Палитра Мави (серо-голубой, медные глаза,
  контур `#1a1320`) становится базовой палитрой игры — обновить правило 2 «Гибрида» в `CLAUDE.md`.
- [x] 5. **Чудовища гостиной в двух видах** (`pixel-art/zone1-monsters/build.py`; робот-пылесос плоский, не стопка: вид строго сбоку, поворот не виден). (чудовище / правда): Зелёный Гад — огурец, Блуждающий Огонёк — лазерная
  указка, Колокол-Банши — дверной звонок (плоские, pixel-art-studio); элита Железный Жук — робот-пылесос (стопка,
  sprite-stacking: ездит и разворачивается). Картинки в `assets/enemies/`, пути — `scripts/autoload/ContentAssets.gd`,
  `assets/ASSETS_MANIFEST.json`.
- [x] 6. **Фон гостиной** (сделан в pixel-art-studio — интерьер из прямоугольников, природа codixel не нужна: `bg/livingroom/build.py`, параллакс 3 слоя `scripts/ui/PixelParallax.gd`; фон сцен исправлен — в Build9 он был 0×0; события пока на фоне гостиной, старые картинки событий village убраны из манифеста; жители событий — рыбка, утка — ещё не нарисованы). для раннера — codixel `bg/livingroom/scene.js` по образцу `bg/meadow/` (окно с солнцем, диван,
  ковёр, параллакс); картинки 4 событий зоны.
- [x] 7. **«Взгляд хозяина»** (`scripts/ui/OwnerView.gd`: фото-полароид, «правда» врага, тапки хозяина, подпись `truth_line`; работает и в прологе). — новый кадр после победы (1–1,5 с): чудовище сменяется вещью, в углу тапки или рука,
  реплика хозяина. Новый код рядом с `scripts/ui/CombatReturnStage.gd`.
- [x] 8. **Интерфейс в пикселях:** (`pixel-art/ui/build.py` → `assets/ui/px/`: рамки-девятисрезы, рубашка, значки развилок, чутья, припасов, логотип «меч в миске»; меню на фоне гостиной). Было: рамки карт и рубашка (`assets/cards/`), иконки ресурсов, повадок, путей и намерений
  (`assets/ui/`), логотип «Меч и миска» вместо `assets/logo_build_09.png`.
- [ ] 9. **Эффекты и звуки:** одно событие — pixelfx (лист в `fx/`) + earshot (`sfx/`): удар лапой, испуг (огурец),
  вспышка лазера, звонок, мурчание, победа, засыпание (Бодрость 0), переход во «взгляд хозяина».
- [ ] 10. **Проверка:** ноль `SCRIPT ERROR` без окна, кадры игры, показать пользователю.

### Этап 2 — кухня, ванная и кладовка

По образцу этапа 1: `city` → «Город Изобилия — кухня», `dungeon` → «Мокрые Подземелья — ванная и кладовка». Чудовища:
пакет, скотч, брызгалка + элита блендер; фен, стиралка + элиты переноска и зеркало. 8 событий, 2 фона, эффекты и звуки.
Новые приёмы врагов — код (`scripts/core/CombatState.gd`): скотч приклеивает карту в руке, блендер раскручивается два
хода, Двойник повторяет карту кота, Мимик притворяется наградой.

### Этап 3 — Ревущий Змей и концовки

Босс-пылесос в несколько фаз (ревёт, втягивает карты из руки, ездит сам) вместо `final_boss` «Дракон билда 0.9»
(`data/zones.json`). Пять концовок в `data/endings.json` по таблице `docs/STORY.md`: Достоинство 5 → «Хозяин сдался»,
Лень 5 → «Диван навеки», Прыть 5 → «Ушёл к соседке», Бодрость 0 → «Уснул на середине подвига», иначе «Змей повержен»;
подсказка — `TagLexicon.ending_hint_line()`.

### Этап 4 — новые механики

Терпение хозяина — в коде Build9 его нет, новая логика (шкала, вмешательство брызгалкой или переноской, вкусняшка-награда
за выдержку); коробка-хаб с сокровищами вместо хаба Build9 (`assets/hub/hub_bug_tavern.png`, тикеты); карты-помехи
(комок шерсти, блоха, зевота); привал (в Build9 только событие `d_camp`) — солнечное пятно, миска, аквариум.

### Этап 5 — уборка

Старые картинки Build9 — в Корзину Work, только с согласия пользователя. В `game_design_concept.md` и
`docs/MVP_BUILD_PLAN.md` пометить, что сюжет в них устарел (механики — по-прежнему источник).

## 2026-08-20 — ручная установка Cursor 3.16.29

- Cursor не открывался: автоапдейт застрял (3.16.17 + папка `_` с 3.16.29).
- Скачан официальный user-setup: `Downloads\CursorUserSetup-x64-3.16.29.exe` (194 MB).
- Скрипт `Downloads\install-cursor-3.16.29.ps1`: закрывает процессы, удаляет `_`, тихая установка, запуск Cursor.
- Настройки не трогаем: `%APPDATA%\Cursor` и `%USERPROFILE%\.cursor`.
- Лог: `%TEMP%\cursor-manual-install.log`

## 2026-08-20 — Cursor не обновился после перезагрузки Windows

- Сейчас крутится **3.16.17** (stable). Новая сборка **3.16.29** уже скачана в `%LOCALAPPDATA%\Programs\cursor\_`.
- 19.08 дважды: `checking → downloading → downloaded → updating → ready`. `quitAndInstall` не было.
- Перезагрузка Windows **не ставит** обновление Cursor. Нужен Restart to Update внутри приложения.
- Папка `_` — staging автоапдейтера. Если ребутнуть до swap, апдейт зависает (известный баг Windows).

## 2026-08-15 — пролог: профессия скрыта

- Три карты выбора — рубашки ???, без имени класса. Лучник всплывает только после compile error.

Файлы:
- `scripts/ui/ChoiceCardBuilder.gd`
- `scripts/ui/SideRunnerStage.gd`
- `data/prologue.json`


## 2026-08-15 — прицел не кликался + hover_tween

- Прицел слушал `_gui_input` и не получал клики поверх боя. Теперь `_input`, стрелка на весь экран.
- `get_meta(..., null)` в Godot = нет дефолта, из‑за этого сыпался `hover_tween`.

Файлы:
- `scripts/ui/CombatAimArrow.gd`
- `scripts/ui/HandFanBuilder.gd`
- `scripts/ui/SideRunnerStage.gd`


## 2026-08-15 — краш старта: typed Array

- `RunState.deck_cards` это `Array[String]`. Снаружи нельзя писать `= []`.
- В прологе теперь `.clear()`.

Файлы:
- `scripts/core/flow/GameSessionPrologueFlow.gd`


## 2026-08-15 — пролог, прицел карты, черновое сохранение

- Старт: герой стоит без класса и оружия, рассказчик даёт временный меч и говорит бежать.
- После первого боя: выбрать 1 из 3 → остальные гаснут → boom → карта профессии «Лучник».
- Второй бой: TEMP-карта «Бросить меч». Меч не возвращается, враг бьёт сразу, дальше обычный забег.
- Атакующие карты наводятся на врага стрелкой (ЛКМ по врагу, ПКМ отмена).
- Черновое сохранение: `user://run_save.json`, кнопка «Продолжить забег».

Файлы:
- `data/prologue.json`
- `scripts/core/flow/GameSessionPrologueFlow.gd`
- `scripts/autoload/RunSave.gd`
- `scripts/ui/CombatAimArrow.gd`
- `scripts/ui/SideRunnerStage.gd`
- `scripts/ui/Main.gd`
- `scripts/core/GameSession.gd`
- `data/cards.json`



## 2026-08-15 — замедлил бег

- 23 кадра игрались при 24 FPS — слишком быстро. Теперь 12 FPS (~2 с на цикл).

Файлы:
- `scripts/ui/HeroAnimSprite.gd`



## 2026-08-15 — кадры бега с рабочего стола

- Взял 23 PNG из `Desktop/Моя игра/Аним/` (1–23, 24-го не было).
- Положил в `assets/heroes/run/01.png` … `23.png`. Размер героя на экране не менял (168×236).

Файлы:
- `assets/heroes/run/`



## 2026-08-15 — ждём 24 кадра бега с Magnific

- Папка `assets/heroes/run/`: кидаешь `01.png`…`24.png`, раннер подхватывает сам.
- Если папка пустая — играют старые 4 кадра. 12+ кадров крутятся при 24 FPS.

Файлы:
- `assets/heroes/run/README.txt`
- `scripts/autoload/ContentAssets.gd`
- `scripts/ui/HeroAnimSprite.gd`



## 2026-08-15 — стиль-реф, морда не аниме

- Перерисовал `hero_style_exp_from_ref.png`: глаза/нос как у `magnific_br-br-br_79NGNzWJAL 1.png`, не аниме.
- Другой перс, без эмблемы. В игру не ставил.

Файлы:
- `docs/art_refs/hero_style_exp_from_ref.png`


## 2026-08-15 — повтор стиля с файлом-рефом

- Реф: `docs/art_refs/magnific_br-br-br_79NGNzWJAL 1.png`
- Новый перс нарисован с этой картинки как visual reference, не по описанию.
- В игру не ставил.

Файлы:
- `docs/art_refs/hero_style_exp_from_ref.png`


## 2026-08-15 — эксперимент: стиль рефа (кожаный RPG)

- Скопировал рисовку рефа (чистый контур, плоский цел, чёрный фон, без зерна).
- Новый персонаж, не копия блондина и не синий скетч. В игру не ставил.

Файлы:
- `docs/art_refs/hero_style_exp_rpg.png`


## 2026-08-15 — тот же синий перс без зерна

- Ещё один лист: фильтр зернистости снят. Плащ и наплечник без рисунков.
- Предыдущие скетчи не перезаписывал. В игру не ставил.

Файлы:
- `docs/art_refs/hero_sketch_young_blue_nograins.png`


## 2026-08-15 — канон героя: синий плащ без росписи

- Взяли синего парня. Убрали рисунки с плаща и наплечника.
- Больше ничего не делал: в раннер не ставил, кадры не трогал.

Файлы:
- `docs/art_refs/hero_sketch_young_blue_plain.png`


## 2026-08-15 — диагностика вылета Deathless. Tales of Old Rus

- Нашёл лог Unity: `%LOCALAPPDATA%Low\1CGS\Deathless\Player.log` (и `ConsoleLogFile.txt`).
- Игра стартует с `F:\Users\Игорь\Downloads\Deathless. Tales of Old Rus (2024)\...`, не из Steam.
- В Steam-библиотеках app 2727210 нет.
- Железо ок: Unity 2022.3, D3D11, RX 6700 XT, драйвер поднимается.
- Краш на `Deckbuilder.Boot.Init` → `SteamManager`: `DllNotFoundException` / WinError 7E на `steam_api64`.
- Не чинил неофициальную копию; легальный путь — установка из Steam.

## 2026-08-14 — плоский цвет + кадры бега/боя

- Запретил тени, цел-шейд, sharpen и зерно: пока только плоская заливка.
- Тот же парень: idle анфас, 4 кадра бега вправо, боевая стойка.
- В раннере крутится бег, в бою — стойка (`HeroAnimSprite`).

Файлы:
- `assets/heroes/hero_idle_front.png`
- `assets/heroes/hero_run_1.png` … `hero_run_4.png`
- `assets/heroes/hero_combat.png`
- `scripts/ui/HeroAnimSprite.gd`
- `scripts/ui/SceneStageBuilder.gd`
- `scripts/ui/SideRunnerStage.gd`
- `scripts/autoload/ContentAssets.gd`
- `scripts/autoload/ContentDB.gd`
- `assets/ASSETS_MANIFEST.json`
- `.cursor/rules/art-style.mdc`


## 2026-08-14 — гоблин в чистом цел-стиле

- Похожий на реф (шляпа, шарф, перчатка, магия), рисовка как у `hero_sketch_clean_cel.png`.
- Без зерна. В игру не ставил.

Файлы:
- `docs/art_refs/goblin_cel.png`


## 2026-08-14 — убрал луны с цел-скеча

- Тот же перс: плащ и наплечник без полумесяцев.

Файлы:
- `docs/art_refs/hero_sketch_clean_cel.png`


## 2026-08-14 — чистый цел-шейд, без зерна

- Рефы (гоблин-маг, разведчик, огненный меч, плащ/очки): одна стилистика.
- Запрет зерна/грязи/canvas. Плоская заливка, жёсткие тени, жирный контур.
- Новый молодой перс в этом стиле, старые цветные скетчи не перезаписывал.
- Обновил канон в гайде и правиле.

Файлы:
- `docs/art_refs/hero_sketch_clean_cel.png`
- `docs/ART_STYLE_GUIDE.md`
- `.cursor/rules/art-style.mdc`


## 2026-08-14 — новый перс в стиле синего скетча

- Стиль-канон: `docs/art_refs/hero_sketch_young_blue.png` (не аниме).
- Новый персонаж, не копия синего: рыжий, зелёный плащ, наплечник-солнце, одна фляжка.
- Старые листы не перезаписывал.

Файлы:
- `docs/art_refs/hero_sketch_new_cartoon.png`


## 2026-08-14 — линейный скетч нового молодого перса

- Красный, синий и графитный листы не трогал.
- Новый персонаж: моложе, мультяшнее. Скетч линиями (кисть/лайнер), не карандашная штриховка.
- В раннер не ставил.

Файлы:
- `docs/art_refs/hero_sketch_lines_young.png`


## 2026-08-14 — карандашный скетч другого молодого перса

- Красный и синий листы не трогал.
- Новый персонаж, молодое лицо, тот же мульт (не аниме), только графит: штриховка, вспомогательные линии.
- В раннер не ставил.

Файлы:
- `docs/art_refs/hero_sketch_pencil.png`


## 2026-08-14 — скетч героя v3 (синий плащ, меньше деталей)

- Красный скетч не трогал: `docs/art_refs/hero_sketch_young.png`
- Отдельный тот же перс: плащ синий с той же росписью, фонарь снят, колокольчики с сапог сняты.
- На поясе только красная фляжка. В раннер не ставил.

Файлы:
- `docs/art_refs/hero_sketch_young_blue.png`

## 2026-08-14 — скетч героя v2 (меньше аниме, проще пояс)

- Тот же молодой человек лицом к нам, но пропорции ближе к Tony Sart / сказкам: не бисёнэн.
- На поясе только фляжка и фонарь.
- Костюм тот же: накладной лат, красный расписной плащ, сапоги с колокольчиком.
- В раннер не ставил.

Файлы:
- `docs/art_refs/hero_sketch_young.png`



## 2026-08-14 — GDScript diagnostics (class resolve / unused signal)

- Убрал `preload()` глобальных классов `GameSessionRunFlow`, `GameSessionCombatFlow` и `RunRoleLogic`.
  Скрипты уже имеют `class_name`, а константы с теми же именами давали
  `Could not resolve script` и `SHADOWED_GLOBAL_IDENTIFIER`.
- Вызовы идут напрямую через глобальные классы:
  `GameSessionRunFlow.*`, `GameSessionCombatFlow.*`, `RunRoleLogic.*`.
- Сигнал `GameSession.state_changed` теперь эмитится внутри класса
  через `emit_state_changed()`, flow-скрипты вызывают этот метод.
  Это снимает `UNUSED_SIGNAL`.

Файлы:
- `scripts/core/GameSession.gd`
- `scripts/core/flow/GameSessionRunFlow.gd`
- `scripts/core/flow/GameSessionCombatFlow.gd`
- `scripts/ui/RunHudShell.gd`

## 2026-08-14 — ContentDB shadowed global classes

- Убрал `preload()` констант `ContentRules` и `ContentAssets` в `ContentDB.gd`.
  Оба скрипта уже имеют `class_name`, вызовы идут через глобальные классы.

Файлы:
- `scripts/autoload/ContentDB.gd`

## 2026-08-14 — remaining GDScript warnings

- `CombatState.roll_next_intent`: неиспользуемый `rng` переименован в `_rng`.
- `EffectResolver._apply_role_combat_passives`: убран неиспользуемый параметр `combat`.
- `CombatScreenBuilder._build_pile_widget`: `wrap` переименован в `pile_box` (тень встроенной функции).
- Убрал оставшиеся `preload()` глобальных UI-классов (`RunStageScaffold`,
  `HandFanBuilder`, `SceneStageBuilder`, `ChoiceCardBuilder`, `CardVisuals`
  и stage-классы в `Main.gd`).

Файлы:
- `scripts/core/CombatState.gd`
- `scripts/core/EffectResolver.gd`
- `scripts/ui/CombatReturnStage.gd`
- `scripts/ui/CombatScreenBuilder.gd`
- `scripts/ui/Main.gd`
- `scripts/ui/ResolveStage.gd`
- `scripts/ui/HeroPickStage.gd`
- `scripts/ui/RolePickStage.gd`
- `scripts/ui/RunStageScaffold.gd`
- `scripts/ui/EventStage.gd`
- `scripts/ui/ShopStage.gd`
- `scripts/ui/ChoiceCardBuilder.gd`
- `scripts/ui/EndingStage.gd`

## 2026-08-14 — INTEGER_DIVISION in RunState

- `starting_stability()`: бонус считается как `int(runs_completed / 3.0)`,
  чтобы не ломать парсер (оператора `//` в этой версии GDScript нет)
  и не получать INTEGER_DIVISION.

Файлы:
- `scripts/core/RunState.gd`

## 2026-08-14 — sign / wrap shadows

- `SideRunnerStage`: локальная переменная `sign` переименована в `signpost`.
- `UiKit.label`: параметр `wrap` переименован в `autowrap`.
- `RunFlowPanels.gd` в репозитории нет — варнинг `CardVisuals` по этому файлу
  починить нечем (возможно, несохранённый буфер Godot).

Файлы:
- `scripts/ui/SideRunnerStage.gd`
- `scripts/ui/UiKit.gd`

## 2026-08-14 — RunState parser cascade

- `starting_stability()` больше не делит числа: бонус 0/1/2/3 через пороги
  0/3/6/9 забегов. Так нет ни `//`, ни INTEGER_DIVISION, парсер RunState живой.
- `EffectResolver.apply`: `combat` типизирован как `CombatState`, `damage` как `int`.
- `RunFlowPanels.gd` на диске нет — варнинги по нему из LSP/несохранённого буфера.

Файлы:
- `scripts/core/RunState.gd`
- `scripts/core/EffectResolver.gd`

## 2026-08-14 — ContentDB / RunState cycle

- `ContentDB.is_card_available_for_event` больше не ссылается на класс `RunState`.
  Порог стабильности берётся с экземпляра (`state.STABILITY_MAX`), цикл
  autoload ↔ class_name разорван.

Файлы:
- `scripts/autoload/ContentDB.gd`

## 2026-08-14 — обзор проекта

- Разобрал GDD, MVP-план, скрипты, JSON и сцену.
- Вывод: играбельный вертикальный срез есть; GDD шире кода;
  хаб-апгрейды и сигнатура в данных есть, в петле почти не подключены.

## 2026-08-14 — бой на той же дороге

- Бой больше не меняет фон: `SideRunnerStage` живёт через path → стойка → бой → снова бег.
- Враг выходит на ту же дорожку, телеметрия висит над ним, карты выезжают снизу.
- `CombatScreenBuilder` рисует только оверлей, без второго backdrop/героя.
- HUD не перехватывает клики (`MOUSE_FILTER_IGNORE`).

Файлы:
- `scripts/ui/SideRunnerStage.gd`
- `scripts/ui/CombatScreenBuilder.gd`
- `scripts/ui/Main.gd`
- `scripts/ui/RunHudShell.gd`
- `scripts/core/flow/GameSessionCombatFlow.gd`

## 2026-08-14 — стопки как в STS

- Колода всегда слева внизу, сброс всегда справа внизу (постоянный HUD).
- В бою слева число добора, вне боя — размер колоды забега.
- «Конец хода» стоит над сбросом.

Файлы:
- `scripts/ui/RunHudShell.gd`
- `scripts/ui/CombatScreenBuilder.gd`
- `scripts/ui/SideRunnerStage.gd`

## 2026-08-14 — парсер GameSessionCombatFlow

- Ternary вынесен из `.get()`: ключ пула считается отдельно.
- В тексте победы убран символ 🪙.

Файлы:
- `scripts/core/flow/GameSessionCombatFlow.gd`

## 2026-08-14 — старт забега: подход к бою

- После выбора роли герой сразу бежит по дороге (`ui_mode = approach`).
- Справа мигает «СКОРО БОЙ», имя врага, остаток дистанции в метрах и кнопка «В бой».
- За 8 секунд (180 м) можно переложить карманы ↑↓; инвентарь открывается сам.
- «В бой» есть и на панели справа, и в ящике карманов; шторой клики не перекрываются.
- Время 0 или кнопка → тот же контакт, без второго экрана.
- Стартовый карман: два расходника, чтобы порядок было чем менять.

Файлы:
- `scripts/ui/SideRunnerStage.gd`
- `scripts/ui/RunHudShell.gd`
- `scripts/ui/Main.gd`
- `scripts/core/GameSession.gd`
- `scripts/core/RunState.gd`
- `scripts/core/flow/GameSessionCombatFlow.gd`
- `scripts/core/flow/GameSessionRunFlow.gd`

## 2026-08-14 — подход без спрайта врага

- На беге противник больше не появляется: обычная дорога и герой.
- Справа только мигающий алерт «СКОРО БОЙ», метры и кнопка «В бой».
- `GameSessionRunFlow` больше не ссылается на class_name `GameSessionCombatFlow`
  (вызов через `session.prepare_path_combat_transition`), чтобы LSP не падал
  на «Could not resolve class».
- `RunFlowPanels.gd` на диске по-прежнему нет — варнинг CardVisuals из
  несохранённого буфера Godot/LSP.

Файлы:
- `scripts/ui/SideRunnerStage.gd`
- `scripts/core/flow/GameSessionCombatFlow.gd`
- `scripts/core/flow/GameSessionRunFlow.gd`

## 2026-08-14 — оружие без копий

- Оружие — одна sticky-карта в руке каждый ход, в колоду добора не кладётся.
- У клинка убраны две `act_sword`: пакет теперь «Угроза» + блок, без дублей удара.
- Добор больше не запрещает две одинаковые не-оружейные карты в руке.

Файлы:
- `scripts/autoload/ContentRules.gd`
- `scripts/core/RunState.gd`

## 2026-08-14 — лут на дороге и вторая волна элиты

- После обычного боя герой снова бежит: справа мигает «ЛУТ ВПЕРЕДИ».
- «Взять» / добежать — выбор одной карты в колоду; «Пробежать» — пропуск.
- Элита: бой → лут → вторая волна (обычный моб зоны) → указатели, без второго лута.
- Магазин / событие / квест по-прежнему отдельные развилки.

Файлы:
- `scripts/ui/SideRunnerStage.gd`
- `scripts/ui/Main.gd`
- `scripts/core/GameSession.gd`
- `scripts/core/flow/GameSessionCombatFlow.gd`
- `scripts/core/flow/GameSessionRunFlow.gd`
- `scripts/autoload/ContentRules.gd`
- `data/zones.json`

## 2026-08-14 — временный спрайт героя

- Сгенерирован side-view спрайт `assets/heroes/hero_runner.png` (TEMP-бирка, бежит вправо).
- На дороге больше не портрет в панели: полноростовой спрайт с тенью.
- Портрет `portrait_hero_npc.png` оставлен для карточек/UI.

Файлы:
- `assets/heroes/hero_runner.png`
- `assets/ASSETS_MANIFEST.json`
- `scripts/ui/SceneStageBuilder.gd`
- `scripts/ui/SideRunnerStage.gd`
- `scripts/ui/RunStageScaffold.gd`
- `scripts/ui/EventStage.gd`
- `scripts/ui/EndingStage.gd`
- `scripts/ui/CombatReturnStage.gd`
- `scripts/autoload/ContentAssets.gd`
- `scripts/autoload/ContentDB.gd`

## 2026-08-14 — оружие 1/ход и выбор из трёх карт

- Карта оружия играет один раз за ход, остаётся в руке, копий нет.
- Прокачка урона отдельно: магазин «Прокачать карту героя», можно несколько раз.
- После победы на дороге три карты — берёшь одну в колоду (не оружие).

Файлы:
- `scripts/core/RunState.gd`
- `scripts/core/flow/GameSessionCombatFlow.gd`
- `scripts/core/flow/GameSessionRunFlow.gd`
- `scripts/ui/HandFanBuilder.gd`
- `scripts/ui/SideRunnerStage.gd`
- `data/enemies.json`

## 2026-08-14 — канон визуала зафиксирован

- Три правила на все новые арты: неровная обводка, мультяшный рисунок, цвет мазками кисти.
- Запрет реализма/Gwent/ровного вектора. Правило в `.cursor/rules/art-style.mdc`.
- Герой `hero_runner.png` перерисован в этом каноне.

Файлы:
- `docs/ART_STYLE_GUIDE.md`
- `.cursor/rules/art-style.mdc`
- `assets/heroes/hero_runner.png`

# Tasks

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

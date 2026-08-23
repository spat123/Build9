class_name CombatReturnStage
extends Control

var session: GameSession
var on_finish: Callable

var hero: Control
var enemy_art: TextureRect
var dust_layer: Control
var road_line_a: ColorRect
var road_line_b: ColorRect
var hero_t: float = 0.0
var hero_base_y: float = 456.0
var transition_started: bool = false


func configure(p_session: GameSession, p_on_finish: Callable) -> void:
        session = p_session
        on_finish = p_on_finish
        set_anchors_preset(PRESET_FULL_RECT)
        mouse_filter = Control.MOUSE_FILTER_PASS
        set_process(true)
        if is_inside_tree():
                _build()


func _ready() -> void:
        if session != null:
                _build()


func _build() -> void:
        for child in get_children():
                child.queue_free()
        hero_t = 0.0
        transition_started = false

        var built := RunStageScaffold.build(
                self,
                session,
                session.pending_transition_title if session.pending_transition_title != "" else "Сектор очищен",
                session.pending_transition_subtitle if session.pending_transition_subtitle != "" else "Петля снова собирается в side-view бег.",
                "После боя",
                session.narrator_line,
                {
                        "animate_in": false,
                        "hero_pos": Vector2(160, 318),
                        "hero_scale": 1.08,
                        "actor_pos": Vector2(842, 84)
                }
        )
        var stage: Control = built["stage"]
        hero = built["hero"]

        _build_road(stage)
        _build_enemy_echo(stage)
        _build_runner()
        _build_overlays(stage)
        _begin_transition(stage)


func _process(delta: float) -> void:
        if session == null:
                return
        hero_t += delta
        _animate_runner()
        _animate_road()


func _build_road(stage: Control) -> void:
        var road := ColorRect.new()
        road.position = Vector2(0, 560)
        road.size = Vector2(1280, 110)
        road.color = Color(0.15, 0.10, 0.07, 0.34)
        road.mouse_filter = Control.MOUSE_FILTER_IGNORE
        stage.add_child(road)

        road_line_a = ColorRect.new()
        road_line_a.position = Vector2(40, 612)
        road_line_a.size = Vector2(220, 6)
        road_line_a.color = Color(0.86, 0.72, 0.42, 0.30)
        road_line_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
        stage.add_child(road_line_a)

        road_line_b = ColorRect.new()
        road_line_b.position = Vector2(460, 612)
        road_line_b.size = Vector2(220, 6)
        road_line_b.color = Color(0.86, 0.72, 0.42, 0.24)
        road_line_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
        stage.add_child(road_line_b)

        dust_layer = Control.new()
        dust_layer.set_anchors_preset(PRESET_FULL_RECT)
        dust_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
        stage.add_child(dust_layer)
        for i in range(5):
                var puff := ColorRect.new()
                puff.position = Vector2(168 + i * 48, 606 + i % 2 * 8)
                puff.size = Vector2(26 + i * 3, 8)
                puff.color = Color(0.92, 0.82, 0.60, 0.08)
                dust_layer.add_child(puff)


func _build_enemy_echo(stage: Control) -> void:
        if session.combat == null:
                return
        enemy_art = UiKit.texture_rect_from_path(ContentDB.enemy_asset_path(session.combat.enemy_id), 420, 320)
        if enemy_art == null:
                return
        enemy_art.position = Vector2(792, 216)
        enemy_art.size = Vector2(296, 248)
        enemy_art.modulate = Color(1, 1, 1, 0.68)
        stage.add_child(enemy_art)


func _build_runner() -> void:
        if hero == null:
                return
        hero_base_y = hero.position.y
        var tag := UiKit.label("RUN RESUME", 12, UiKit.C_ACCENT, false)
        tag.position = Vector2(52, 4)
        tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
        hero.add_child(tag)


func _build_overlays(stage: Control) -> void:
        var info := RunStageScaffold.add_info_panel(
                stage,
                session.last_resolve_text,
                Vector2(738, 490),
                Vector2(486, 110),
                UiKit.C_OK,
                Color("141924"),
                14
        )
        RunStageScaffold.animate_node_in(info, Vector2(0, 12), 0.08, 0.22)
        var status := RunStageScaffold.add_status_strip(
                stage,
                "SECTOR CLEARED  |  дорожка снова подхватывает героя",
                Vector2(26, 598),
                Vector2(420, 54)
        )
        RunStageScaffold.animate_node_in(status, Vector2(0, 10), 0.04, 0.22)


func _begin_transition(stage: Control) -> void:
        if transition_started:
                return
        transition_started = true

        var fade := ColorRect.new()
        fade.set_anchors_preset(PRESET_FULL_RECT)
        fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
        fade.color = Color(0.04, 0.05, 0.08, 0.30)
        fade.z_index = 400
        stage.add_child(fade)

        var tween := create_tween()
        tween.set_parallel(true)
        if hero != null:
                tween.tween_property(hero, "position:x", 184.0, 0.48).from(hero.position.x)
                tween.tween_property(hero, "scale", Vector2(1.05, 1.05), 0.48).from(hero.scale)
        if enemy_art != null:
                tween.tween_property(enemy_art, "position:x", 948.0, 0.48).from(enemy_art.position.x)
                tween.tween_property(enemy_art, "modulate:a", 0.0, 0.48).from(enemy_art.modulate.a)
        tween.tween_property(fade, "color:a", 0.06, 0.48).from(fade.color.a)

        var chained := tween.chain()
        chained.tween_interval(0.14)
        chained.tween_callback(func() -> void:
                if on_finish.is_valid():
                        on_finish.call()
        )


func _animate_runner() -> void:
        if hero == null:
                return
        hero.position.y = hero_base_y + sin(hero_t * 8.0) * 4.0


func _animate_road() -> void:
        if road_line_a != null:
                road_line_a.position.x -= 220.0 * get_process_delta_time()
                if road_line_a.position.x < -240.0:
                        road_line_a.position.x = 1280.0
        if road_line_b != null:
                road_line_b.position.x -= 220.0 * get_process_delta_time()
                if road_line_b.position.x < -240.0:
                        road_line_b.position.x = 1280.0
        if dust_layer != null:
                for i in range(dust_layer.get_child_count()):
                        var puff := dust_layer.get_child(i) as ColorRect
                        if puff == null:
                                continue
                        puff.position.x -= (80.0 + i * 12.0) * get_process_delta_time()
                        if puff.position.x < 120.0:
                                puff.position.x = 332.0 + i * 24.0

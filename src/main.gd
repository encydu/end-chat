extends Control

const StoryRepositoryScript = preload("res://src/domain/story_repository.gd")
const StoryEngineScript = preload("res://src/domain/story_engine.gd")
const StoryLanguageScript = preload("res://src/services/story_language.gd")
const SaveRepositoryScript = preload("res://src/infrastructure/save_repository.gd")
const DisplayPreferencesScript = preload("res://src/infrastructure/display_preferences.gd")
const OwnedAppStateRepositoryScript = preload("res://src/infrastructure/owned_app_state_repository.gd")
const OnboardingStateScript = preload("res://src/infrastructure/onboarding_state.gd")
const OnboardingFlowScript = preload("res://src/onboarding/onboarding_flow.gd")
const MascotOverlayScript = preload("res://src/onboarding/mascot_overlay.gd")
const MascotTutorialScript = preload("res://src/onboarding/mascot_tutorial.gd")
const DesktopSurfaceScript = preload("res://src/shell/desktop/desktop_surface.gd")
const QuestsScreenScript = preload("res://src/apps/quests_screen.gd")
const GhostlinkScreenScript = preload("res://src/apps/ghostlink_screen.gd")
const KeyholeScreenScript = preload("res://src/apps/keyhole_screen.gd")
const TwerchScreenScript = preload("res://src/apps/twerch_screen.gd")
const WallpaperScreenScript = preload("res://src/apps/wallpaper_screen.gd")
const LivestreamScreenScript = preload("res://src/apps/livestream_screen.gd")
const WallpaperBadgeScript = preload("res://src/ui/wallpaper_badge.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const CryptoStateScript = preload("res://src/domain/crypto_state.gd")
const FreelanceStateScript = preload("res://src/domain/freelance_state.gd")
const SecondLineProfileScript = preload("res://src/domain/second_line_profile.gd")

const TimeJumpOverlayScript = preload("res://src/ui/overlays/time_jump_overlay.gd")
const StoryContextScript = preload("res://src/services/story_context.gd")
const DayCardOverlayScript = preload("res://src/ui/overlays/day_card_overlay.gd")
const MonologueOverlayScript = preload("res://src/ui/overlays/monologue_overlay.gd")
const SceneOverlayScript = preload("res://src/ui/overlays/scene_overlay.gd")
const LiveSceneOverlayScript = preload("res://src/ui/overlays/live_scene_overlay.gd")
const VnSceneOverlayScript = preload("res://src/ui/overlays/vn_scene_overlay.gd")
const InputOverlayScript = preload("res://src/ui/overlays/input_overlay.gd")
const JumpOverlayScript = preload("res://src/ui/overlays/jump_overlay.gd")
const ChangelogOverlayScript = preload("res://src/ui/overlays/changelog_overlay.gd")
const NotificationToastScript = preload("res://src/ui/overlays/notification_toast.gd")
const EndingOverlayScript = preload("res://src/ui/overlays/ending_overlay.gd")

const MessagesViewScript = preload("res://src/ui/views/messages_view.gd")
const GalleryViewScript = preload("res://src/ui/views/gallery_view.gd")
const SettingsViewScript = preload("res://src/ui/views/settings_view.gd")
const SavesViewScript = preload("res://src/ui/views/saves_view.gd")
const SlutifyScreenScript = preload("res://src/apps/slutify_screen.gd")
const CreditsScreenScript = preload("res://src/apps/credits_screen.gd")
const DiscordScreenScript = preload("res://src/apps/discord_screen.gd")
const MusicPlayerScript = preload("res://src/services/music_player.gd")
const PrologueSkipScript = preload("res://src/services/prologue_skip.gd")
const TesterJumpScript = preload("res://src/services/tester_jump.gd")
const TesterJumpScreenScript = preload("res://src/apps/tester_jump_screen.gd")
const NovaCoinScript = preload("res://src/services/nova_coin.gd")
const NovaCoinBadgeScript = preload("res://src/ui/nova_coin_badge.gd")
const NovaCoinPanelScript = preload("res://src/ui/nova_coin_panel.gd")
const BugReportScript = preload("res://src/services/bug_report.gd")
const BugReportBadgeScript = preload("res://src/ui/bug_report_badge.gd")
const BugReportPanelScript = preload("res://src/ui/bug_report_panel.gd")
const NovaShopScript = preload("res://src/services/nova_shop.gd")
const NovaShopScreenScript = preload("res://src/apps/nova_shop_screen.gd")
const NovaCoinToastScript = preload("res://src/ui/nova_coin_toast.gd")
const JournalScript = preload("res://src/services/game_journal.gd")
const NovaCasinoScript = preload("res://src/services/nova_casino.gd")
const NovaBlackjackScript = preload("res://src/services/nova_blackjack.gd")
const NovaCasinoScreenScript = preload("res://src/apps/nova_casino_screen.gd")
const GalleryCollectionScript = preload("res://src/services/gallery_collection.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
const AchievementSyncScript = preload("res://src/services/achievement_sync.gd")
const AchievementsScreenScript = preload("res://src/apps/achievements_screen.gd")

const PathScreenScript = preload("res://src/apps/path_screen.gd")
const PackageShiftStateScript = preload("res://src/domain/package_shift_state.gd")
const LobbyNarrativeScript = preload("res://src/services/lobby_narrative.gd")

const NEXT_UPDATE_APPS:= OsAppCatalog.NEXT_UPDATE_APPS

const NATIVE_VIEWS:= ["messages", "gallery", "stats", "settings", "saves", "story_tree", "slutify", "credits", "discord", "twerch", "wallpaper", "livestream", "achievements", "path", "chaos"]

const OWNED_SCENES:= {
	"wallet": preload("res://src/apps/wallet_screen.tscn"),
	"crypto": preload("res://src/apps/crypto_screen.tscn"),
	"browser": preload("res://src/apps/browser_screen.tscn"),
	"mail": preload("res://src/apps/mail_screen.tscn"),
	"wixel": preload("res://src/apps/freelance_studio_screen.tscn"),
	"package_inspector": preload("res://src/apps/package_inspector_screen.tscn"),

	"story_tree": preload("res://src/apps/story_tree_screen.tscn"),
}

var repository: StoryRepository
var engine: StoryEngine
var saves: SaveRepository
var preferences: DisplayPreferences
var owned_states: OwnedAppStateRepository
var onboarding: OnboardingState
var shell: Control

var novacoin: NovaCoin
var novashop: NovaShop
var novacasino: NovaCasino
var novablackjack: NovaBlackjack

var achievement_sync: AchievementSync
var _novacoin_badge: NovaCoinBadge
var _novacoin_panel: NovaCoinPanel

var bug_report: BugReport
var _report_badge: BugReportBadge
var _report_panel: BugReportPanel
var desktop_surface: DesktopSurface
var park_root: Control
var app_views: Dictionary = {}

var cinematic: CinematicOverlay

var monologue: MonologueOverlay

var _monologue_thread:= ""

var scene_overlay: SceneOverlay

var live_overlay: LiveSceneOverlay
var _live_thread:= ""
var _live_shown:= ""

var _live_stepping:= false

var vn_overlay
var _vn_thread:= ""
var _vn_shown:= ""
var _vn_stepping:= false
var _auto_vn_threads: Dictionary = {}

var input_overlay: Control

var ending: EndingOverlay

var nova_overlay: Control

var _settings_close_allowed:= false

var toasts: NotificationToastLayer

var _intro_overlay: Control

var _playtime:= 0.0

const AUTOSAVE_DELAY:= 1.5
var _save_pending:= false
var _loading_slot:= false
var _freelance_revision_seen:= -1

var _wiped:= false
var _save_timer:= 0.0

var _startup_report: Dictionary = {}

var _rewinding:= false

var _jump_overlay: Control = null

const JUMP_SLICE_PASSES:= 25
const JUMP_FRAME_BUDGET_MS:= 24

const JUMP_TIME_LIMIT_S:= 300.0

func _ready() -> void:

	HalloweenTheme.install(self, true)

	UiKit.install_emoji_font()

	StoryLanguageScript.active()

	repository = StoryRepositoryScript.new()
	if not repository.load_story("lucia_pilihan_sendiri"):
		_show_fatal_error(TextCatalog.ui_text("error.story_missing", "The story content cannot be loaded."))
		return
	LobbyNarrativeScript.install(repository)
	engine = StoryEngineScript.new(repository)
	Engine.set_meta("ec_story_engine", engine)
	saves = SaveRepositoryScript.new()
	preferences = DisplayPreferencesScript.new();preferences.load_preferences()
	Engine.set_meta("ec_ui_preferences", preferences)
	_apply_startup_display()
	owned_states = OwnedAppStateRepositoryScript.new()
	onboarding = OnboardingStateScript.new();onboarding.load_state()
	_restore_last_session()

	GalleryCollectionScript.synchronize(engine, saves)

	AchievementsScript.catch_up(engine, saves)
	print("[story] day 1: %d steps â€” mc_lucia can advance: %s" % [
		repository.get_block(str(repository.flow.get("start_block", ""))).size(),
		"yes" if engine.can_advance(str(repository.flow.get("start_thread", "mc_lucia"))) else "no"])
	if onboarding.has_identity():
		engine.player_first_name = onboarding.first_name;engine.player_last_name = onboarding.last_name
	park_root = Control.new();park_root.name = "ParkRoot";park_root.visible = false;add_child(park_root)

	add_child(MusicPlayerScript.new())

	preferences.changed.connect(_on_mode_changed)
	engine.changed.connect(_on_engine_changed)
	engine.time_jumped.connect(_on_time_jumped)
	engine.day_completed.connect(_on_day_completed)
	engine.day_started.connect(_on_day_started)
	engine.day_advanced.connect(_on_day_advanced)
	engine.quest_due.connect(_on_quest_due)
	engine.app_enabled.connect(_on_app_enabled)
	Engine.set_meta("ec_notification_sink", Callable(self, "_notify"))

	Engine.set_meta("ec_nova_hint", Callable(self, "_on_nova_hint"))

	Engine.set_meta("ec_prologue_skip", Callable(self, "_skip_prologue"))
	Engine.set_meta("ec_route_choice_skip", Callable(self, "_skip_to_route_choice"))

	Engine.set_meta("ec_tester_jump", Callable(self, "_tester_jump"))
	_sync_playtest_app()

	Engine.set_meta("ec_open_app", Callable(self, "_open_app"))

	Engine.set_meta("ec_repair_story", Callable(self, "_repair_story"))

	bug_report = BugReportScript.new()
	bug_report.name = "BugReport"
	add_child(bug_report)
	novacoin = NovaCoinScript.new()
	novacoin.name = "NovaCoin"
	add_child(novacoin)
	Engine.set_meta("ec_novacoin", novacoin)
	Engine.set_meta("ec_novacoin_open", Callable(self, "_toggle_novacoin_panel"))

	novashop = NovaShopScript.new()

	Engine.set_meta("ec_nova_shop", novashop)
	novashop.name = "NovaShop"
	novashop.coin = novacoin
	add_child(novashop)
	Engine.set_meta("ec_novashop", novashop)

	novacasino = NovaCasinoScript.new()
	novacasino.name = "NovaCasino"
	novacasino.coin = novacoin
	add_child(novacasino)
	Engine.set_meta("ec_novacasino", novacasino)
	novablackjack = NovaBlackjackScript.new()
	novablackjack.name = "NovaBlackjack"
	novablackjack.coin = novacoin
	add_child(novablackjack)
	Engine.set_meta("ec_novablackjack", novablackjack)
	achievement_sync = AchievementSyncScript.new()
	achievement_sync.name = "AchievementSync"
	achievement_sync.coin = novacoin
	add_child(achievement_sync)
	Engine.set_meta("ec_achievement_sync", achievement_sync)

	_build_shell()

	if not _startup_report.is_empty():
		call_deferred("_announce_restore", _startup_report)
	if _onboarding_complete():
		call_deferred("_on_onboarding_completed", preferences.mode, not onboarding.nova_seen)
	else:
		var flow:= OnboardingFlowScript.new()
		flow.preferences = preferences
		flow.configure(onboarding, engine)
		flow.completed.connect(_on_onboarding_completed)
		add_child(flow)

	_refresh_story_languages()

func _onboarding_complete() -> bool:
	if onboarding == null or preferences == null: return false
	if not onboarding.language_selected: return false
	if not (onboarding.age_confirmed and onboarding.disclaimer_confirmed): return false
	if not onboarding.has_identity(): return false
	if not (preferences.display_setup_done or UiMode.is_handheld()): return false
	return true

func _refresh_story_languages() -> void:
	if StoryLanguageScript.installed_codes().is_empty():
		return
	var updater: StoryLanguageScript = StoryLanguageScript.new()
	add_child(updater)
	updater.updated.connect(_on_story_language_updated)
	await updater.update_installed()
	updater.queue_free()

func _on_story_language_updated(code: String, _layers: Array) -> void:
	if code == StoryLanguageScript.active():
		_reload_story_texts.call_deferred()

func _restore_last_session() -> void:
	saves.adopt_legacy()
	var slot:= saves.latest_slot_id()
	if slot.is_empty():
		owned_states.seed_if_empty()
		return
	var payload:= saves.read(slot)

	var fresh_machine:= not FileAccess.file_exists(UiPreferences.path())
	if not GameSnapshot.apply(payload.get("sections", {}), engine, owned_states, onboarding, preferences, fresh_machine):

		owned_states.seed_if_empty()
		push_warning("Save ignored: %s" % slot)
		return

	if not fresh_machine and onboarding != null\
	and onboarding.language != UiPreferences.get_language_id():
		onboarding.language = UiPreferences.get_language_id()
		onboarding.save_state()
	_playtime = float(payload.get("playtime", 0.0))
	_startup_report = SaveCompatibility.reconcile(engine, str(payload.get("game_version", "")), true)
	if not SaveCompatibility.is_noteworthy(_startup_report):
		_startup_report = {}

const BACKGROUND_TICK:= 0.5

const STORY_STEP_DELAY:= 2.2

var _background_timer:= 0.0
const ACHIEVEMENT_TICK:= 1.0
var _achievement_timer:= 0.0
var _story_timer:= 0.0

var _background_ready:= false

func _process(delta: float) -> void:

	if _rewinding: return
	_advance_autosave(delta)
	_watch_owned_revisions()

	_reconcile_story_hold()
	if not _background_ready or engine == null or shell == null: return
	_playtime += delta
	AchievementsScript.add_playtime(delta)
	_background_timer -= delta
	if _background_timer > 0.0: return
	_background_timer = BACKGROUND_TICK

	_achievement_timer -= BACKGROUND_TICK
	if _achievement_timer <= 0.0:
		_achievement_timer = ACHIEVEMENT_TICK
		AchievementsScript.evaluate(engine)

	var device_id: String = DeviceDirectory.current_device_id()

	CryptoStateScript.advance_market(device_id)

	FreelanceStateScript.advance(device_id)

	_story_timer -= BACKGROUND_TICK
	if _story_timer <= 0.0:
		_story_timer = STORY_STEP_DELAY
		_tick_story()

	_check_ending()

func _reconcile_story_hold() -> void:
	var held:= (cinematic != null and is_instance_valid(cinematic))\
		or (live_overlay != null and is_instance_valid(live_overlay))\
		or (vn_overlay != null and is_instance_valid(vn_overlay))\
		or _package_shift_holds_story()
	if held != StoryContextScript.is_story_held():
		StoryContextScript.set_story_hold(held)

func _tick_story() -> void:

	if StoryContextScript.is_story_held(): return
	var reading:= ""
	var view: Variant = app_views.get("messages")
	if view is Control and is_instance_valid(view) and view.visible:

		reading = str(view.call("reading_thread")) if view.has_method("reading_thread")\
		else str(view.selected_thread)

	var auto_send:= UiPreferences.get_auto_send()
	for thread_id in engine.unlocked_threads:
		var id:= str(thread_id)
		if not engine.get_pending_choice(id).is_empty(): continue
		if not engine.get_pending_monologue(id).is_empty(): continue
		if not engine.get_pending_scene(id).is_empty(): continue
		if not engine.get_pending_payment(id).is_empty(): continue
		if not auto_send and id != reading:
			var automatic: Array = engine.repository.get_thread(id).get("auto_advance_closed_blocks", [])
			if not automatic.has(engine.thread_block(id)): continue
		var step: Dictionary = engine.next_stop_step(id)
		var kind:= str(step.get("kind", ""))
		var from_player:= kind in ["message", "image"]\
		and engine.is_player_sender(str(step.get("sender", "")))
		if not engine.can_background_advance(id, reading): continue

		engine.advance(id)

		if not from_player: _announce_message(id, step)
		return

func _announce_message(thread_id: String, step: Dictionary) -> void:
	if str(step.get("kind", "")) not in ["message", "image"]: return
	var view: Variant = app_views.get("messages")
	if view is Control and is_instance_valid(view) and view.visible: return
	var body:= _step_text(step)
	if str(step.get("kind", "")) == "image":
		body = TextCatalog.ui_text("notification.photo", "Photo")
	_notify({
		"title": engine.get_profile_name(str(step.get("sender", ""))),
		"body": body,
		"app_id": "messages",
		"thread": thread_id,
	})

func _build_shell() -> void:
	UiMode.apply_root_stretch()
	Engine.set_meta("ec_phone_mode", preferences.is_phone())
	if preferences.is_phone():
		shell = PhoneShell.new()
		shell.park_root = park_root
		add_child(shell)
		shell.back_requested.connect(_phone_back)
		shell.home_requested.connect(shell.show_desktop)
		desktop_surface = null
	else:
		shell = OsDesktopShell.new()
		var screen_root:= Control.new();screen_root.name = "Stage";screen_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shell.add_child(screen_root)
		add_child(shell)
		desktop_surface = DesktopSurfaceScript.new()
		screen_root.add_child(desktop_surface)
		shell.set_desktop_screen(desktop_surface)
		desktop_surface.app_activated.connect(_open_app)

	if preferences.is_phone():
		shell.close_guard = _can_close_app
	else:
		shell.window_manager.close_guard = _can_close_app
	shell.app_launch_requested.connect(_open_app)
	shell.quick_action.connect(_on_quick_action)
	shell.power_action.connect(_on_power_action)
	shell.notification_activated.connect(_on_notification_activated)
	shell.move_to_front()

	_build_report_badge()
	_build_novacoin_badge()
	_build_wallpaper_badge()
	_build_toast_layer()

	if _intro_overlay != null and is_instance_valid(_intro_overlay):
		_intro_overlay.move_to_front()

func _build_report_badge() -> void:
	_report_panel = null
	if bug_report == null or shell == null or not shell.has_method("add_status_widget"):
		return
	_report_badge = BugReportBadgeScript.create(preferences.is_phone())
	shell.add_status_widget(_report_badge)
	_report_badge.pressed.connect(_toggle_report_panel)

func _toggle_report_panel() -> void:
	if shell == null or _report_badge == null or not is_instance_valid(_report_badge):
		return
	if _report_panel == null or not is_instance_valid(_report_panel):
		var unit:= 1.0
		if preferences.is_phone() and shell.has_method("get_ui_scale"):
			unit = shell.get_ui_scale()
		_report_panel = BugReportPanelScript.create(bug_report, unit)
		shell.add_flyout(_report_panel)
	if _report_panel.visible:
		_report_panel.visible = false
		return
	shell.close_overlays()
	_report_panel.visible = true
	shell.position_flyout(_report_panel, _report_badge.get_global_rect())
	_report_panel.focus_text()
	await get_tree().process_frame
	if _report_panel != null and is_instance_valid(_report_panel) and _report_panel.visible\
	and _report_badge != null and is_instance_valid(_report_badge):
		shell.position_flyout(_report_panel, _report_badge.get_global_rect())

func _build_wallpaper_badge() -> void:
	if shell == null or preferences.is_phone() or not shell.has_method("add_status_widget"): return
	var badge:= WallpaperBadgeScript.create()
	shell.add_status_widget(badge)
	badge.pressed.connect(_open_app.bind("wallpaper"))

func _build_novacoin_badge() -> void:
	_novacoin_panel = null
	if novacoin == null or shell == null or not shell.has_method("add_status_widget"):
		return
	_novacoin_badge = NovaCoinBadgeScript.create(novacoin, preferences.is_phone())
	shell.add_status_widget(_novacoin_badge)
	_novacoin_badge.pressed.connect(_toggle_novacoin_panel)

	if not novacoin.balance_moved.is_connected(_show_coin_move):
		novacoin.balance_moved.connect(_show_coin_move)

func _show_coin_move(delta: int) -> void:
	if delta == 0 or shell == null or not is_instance_valid(shell):
		return
	if _novacoin_badge == null or not is_instance_valid(_novacoin_badge):
		return
	if not shell.has_method("add_overlay") or not shell.has_method("position_flyout"):
		return
	var unit:= 1.0
	if preferences.is_phone() and shell.has_method("get_ui_scale"):
		unit = shell.get_ui_scale()
	var toast:= NovaCoinToastScript.create(delta, unit)
	shell.add_overlay(toast)
	shell.position_flyout(toast, _novacoin_badge.get_global_rect())
	toast.play()

func _toggle_novacoin_panel() -> void:
	if shell == null or _novacoin_badge == null or not is_instance_valid(_novacoin_badge):
		return
	if _novacoin_panel == null or not is_instance_valid(_novacoin_panel):
		var unit:= 1.0
		if preferences.is_phone() and shell.has_method("get_ui_scale"):
			unit = shell.get_ui_scale()
		_novacoin_panel = NovaCoinPanelScript.create(novacoin, unit)
		shell.add_flyout(_novacoin_panel)
	if _novacoin_panel.visible:
		_novacoin_panel.visible = false
		return
	shell.close_overlays()
	_novacoin_panel.visible = true
	shell.position_flyout(_novacoin_panel, _novacoin_badge.get_global_rect())
	novacoin.refresh()

	await get_tree().process_frame
	if _novacoin_panel != null and is_instance_valid(_novacoin_panel) and _novacoin_panel.visible\
	and _novacoin_badge != null and is_instance_valid(_novacoin_badge):
		shell.position_flyout(_novacoin_panel, _novacoin_badge.get_global_rect())

func _build_toast_layer() -> void:
	if toasts != null and is_instance_valid(toasts):
		toasts.queue_free()
	toasts = NotificationToastScript.new()
	toasts.name = "Notifications"
	toasts.activated.connect(_on_notification_activated)
	add_child(toasts)
	_place_toasts()

	if not get_viewport().size_changed.is_connected(_place_toasts):
		get_viewport().size_changed.connect(_place_toasts)

func _place_toasts() -> void:
	if toasts == null or not is_instance_valid(toasts) or shell == null: return
	if preferences.is_phone() and shell.has_method("get_device_rect"):
		toasts.configure(true, shell.get_status_bar_height(), shell.get_device_rect(), shell.get_ui_scale())
	else:
		toasts.configure(false, OsTheme.TOP_BAR_HEIGHT)
	toasts.move_to_front()

func _open_app(app_id: String) -> void:
	if app_id == "files" and shell is OsDesktopShell:
		shell.open_files()
		return
	if not OsAppCatalog.has_app(app_id):
		JournalScript.write_problem("app", "open refused: %s is not in the catalogue" % app_id)
		return
	if not OsAppCatalog.is_app_visible(app_id):
		JournalScript.write_problem("app", "open refused: %s is hidden for this update" % app_id)
		return
	var view:= _get_app_view(app_id)
	if view == null:
		JournalScript.write_problem("app", "cannot open: %s has no screen" % app_id)
		return
	JournalScript.write("app", "ouvre %s" % app_id,
		{"day": engine.day if engine != null else 0, "time": engine.clock if engine != null else ""})
	AchievementsScript.note_app(app_id)
	shell.open_app(app_id, view, OsAppCatalog.title(app_id))

func _open_media_in_desktop(media_id: String) -> bool:
	if preferences.is_phone() or not (shell is OsDesktopShell) or not is_instance_valid(shell): return false
	return (shell as OsDesktopShell).open_image(DesktopImageLibrary.PREFIX + media_id) != null

func _open_card_in_desktop(item_id: String) -> bool:
	if preferences.is_phone() or not (shell is OsDesktopShell) or not is_instance_valid(shell): return false
	return (shell as OsDesktopShell).open_image(DesktopImageLibrary.CARD_PREFIX + item_id) != null

func _get_app_view(app_id: String) -> Control:
	if app_views.has(app_id) and is_instance_valid(app_views[app_id]): return app_views[app_id]
	var view: Control

	if NEXT_UPDATE_APPS.has(app_id):
		return null
	elif app_id == "quests":
		var quests:= QuestsScreenScript.new()

		quests.quest_started.connect(_on_quest_started)
		view = quests
	else:
		match app_id:
			"messages":
				view = MessagesViewScript.new()
				view.set("external_media_opener", Callable(self, "_open_media_in_desktop"))
			"gallery": view = GalleryViewScript.new()
			"settings": view = SettingsViewScript.new()
			"saves": view = SavesViewScript.new()
			"slutify": view = SlutifyScreenScript.new()
			"credits": view = CreditsScreenScript.new()
			"discord": view = DiscordScreenScript.new()
			"ghostlink":
				view = GhostlinkScreenScript.new()
				view.set("external_media_opener", Callable(self, "_open_media_in_desktop"))
			"keyhole": view = KeyholeScreenScript.new()
			"twerch": view = TwerchScreenScript.new()
			"playtest": view = TesterJumpScreenScript.new()
			"wallpaper": view = WallpaperScreenScript.new()
			"livestream": view = LivestreamScreenScript.new()
			"novashop":
				view = NovaShopScreenScript.new()
				view.set("external_card_opener", Callable(self, "_open_card_in_desktop"))
			"novacasino": view = NovaCasinoScreenScript.new()
			"achievements": view = AchievementsScreenScript.new()
			"path": view = PathScreenScript.new()
			_:
				if OWNED_SCENES.has(app_id): view = OWNED_SCENES[app_id].instantiate()
	if view == null: return null
	if NATIVE_VIEWS.has(app_id): view.set_meta("desktop_native_layout", true)
	view.name = "%sView" % app_id.capitalize()
	view.visible = false
	park_root.add_child(view)
	if view.has_method("set_compact_layout"): view.set_compact_layout(preferences.is_phone())
	if view.has_method("setup"): view.setup(engine)
	elif view.has_method("refresh"): view.call_deferred("refresh")
	if view is SettingsView:
		view.mode_requested.connect(UiMode.set_mode)
		view.reset_requested.connect(_reset_story)
		view.wipe_requested.connect(_wipe_everything)
		view.saves_requested.connect(_open_app.bind("saves"))
		view.wallpaper_requested.connect(_open_app.bind("wallpaper"))
		view.display_requested.connect(_apply_display_settings)
		view.restart_requested.connect(_restart_for_language)
		view.restart_cancelled.connect(_on_restart_cancelled)

		view.close_confirmed.connect( func() -> void:
			_settings_close_allowed = true
			if shell != null: shell.close_app("settings")
			_settings_close_allowed = false)

	if view is SavesView:
		view.attach(saves, engine)
		view.save_requested.connect(_on_slot_save_requested)
		view.load_requested.connect(_load_slot)
		view.delete_requested.connect(_on_slot_delete_requested)
		view.rename_requested.connect(_on_slot_rename_requested)

	if view.has_signal("studio_requested"):
		view.studio_requested.connect(_on_studio_requested)

	if view.has_signal("site_requested"):
		view.site_requested.connect(_on_site_requested)

	if view.has_signal("close_requested"):
		view.close_requested.connect( func() -> void:
			if shell != null: shell.close_app(app_id))
	if view.has_signal("ghostlink_installed"):
		view.ghostlink_installed.connect(_on_ghostlink_installed)
	if view.has_signal("payment_requested"):
		view.payment_requested.connect(_on_payment_requested)

	if view.has_signal("cinematic_requested"):
		view.cinematic_requested.connect(_release_cinematic)

	if view.has_method("attach_rewind"):
		view.attach_rewind(_capture_game, _restore_game)
	if app_id == "package_inspector":
		view.progress_changed.connect(_save_all)
		view.case_resolved.connect(_on_package_case_resolved)
		view.shift_finished.connect(_on_package_shift_finished)
		view.shift_started.connect(_on_package_shift_started)
	app_views[app_id] = view
	return view

func _package_shift_holds_story() -> bool:
	var view: Variant = app_views.get("package_inspector")
	return view is Control and is_instance_valid(view) and view.has_method("holds_story") and bool(view.holds_story())

func _on_package_shift_started(shift_id: String) -> void:
	if engine == null: return
	LobbyNarrativeScript.note_shift_started(engine, shift_id)
	engine.changed.emit()

func _on_package_case_resolved(result: Dictionary) -> void:
	if bool(result.get("security_ok", false)) and str(result.get("decision", "")) == PackageShiftStateScript.REPORT:
		AchievementsScript.bump("package_suspicious_reports")

func _on_package_shift_finished(summary: Dictionary) -> void:
	var device:= DeviceDirectory.current_device_id()
	var bonus:= PackageShiftStateScript.claim_bonus(device, summary)
	AchievementsScript.bump("package_shifts_completed")
	AchievementsScript.record_max("package_perfect_shift", int(summary.get("perfect_count", 0)))
	AchievementsScript.record_max("package_best_accuracy", int(summary.get("accuracy", 0)))
	if bonus > 0.0:
		WalletState.credit(device, bonus, PackageShiftStateScript.text("packages.payment.label", "Lobby shift bonus"),
			PackageShiftStateScript.text("packages.payment.lobby", "Apartment lobby"), StoryContextScript.story_time(), "income")
		LobbyNarrativeScript.on_shift_paid(engine, summary, bonus)
	var message:= PackageShiftStateScript.text("packages.notify.complete", "Shift complete · grade {grade} · {perfect}/{total} perfect")
	message = message.replace("{grade}", str(summary.get("grade", "D"))).replace("{perfect}", str(summary.get("perfect_count", 0))).replace("{total}", str(summary.get("package_count", 0)))
	if bonus > 0.0:
		message += "\n" + (PackageShiftStateScript.text("packages.notify.reward", "One-time bonus · €{amount}").replace("{amount}", "%.2f" % bonus))
	_notify({"title": PackageShiftStateScript.text("packages.title", "Lobby Parcels"), "body": message, "app_id": "package_inspector", "source": "package_inspector"})
	JournalScript.write("package_inspector", "shift complete", {"shift": summary.get("shift_id", ""), "grade": summary.get("grade", "D"), "bonus": bonus})
	_save_all()

func _capture_game() -> Dictionary:
	return GameSnapshot.collect(engine, owned_states, onboarding, preferences)

func _restore_game(sections: Dictionary) -> bool:
	var applied:= GameSnapshot.apply(sections, engine, owned_states, null, null, false)
	_sync_owned_revisions()
	if not applied:
		return false
	GalleryCollectionScript.synchronize(engine, saves)
	_refresh_all_views()
	return true

func _on_payment_requested(item: Dictionary) -> void:
	var thread:= str(item.get("thread", ""))
	if thread.is_empty(): thread = "mc_lucia"

	if engine.get_pending_payment(thread).is_empty(): return
	var amount:= float(item.get("amount", 0.0))
	var device:= DeviceDirectory.current_device_id()
	if not WalletState.can_afford(device, amount):
		_report_saves(TextCatalog.ui_text("messages.payment_poor", "Not enough money for this request."))
		return
	WalletState.debit(device, amount,
		str(item.get("label", "Transfert")),
		engine.get_profile_name(str(item.get("sender", ""))),
		engine.clock, "transfer")
	engine.settle_payment(thread, true)
	AchievementsScript.bump("story_payments_paid")
	AchievementsScript.bump("story_payments_paid_amount", amount)

func _can_open_lobby_job() -> bool:
	if not _background_ready: return false
	for overlay in [_intro_overlay, nova_overlay, ending]:
		if overlay != null and is_instance_valid(overlay): return false
	return not _cinematic_on_screen() and not _cinematic_waiting()

func _start_package_shift(url: String) -> bool:
	var normalized:= url.strip_edges()
	if engine == null or not normalized.begins_with(LobbyNarrativeScript.SHIFT_PREFIX): return false
	if not OsAppCatalog.has_app("package_inspector"): return false
	var shift_id:= normalized.trim_prefix(LobbyNarrativeScript.SHIFT_PREFIX)
	var deferred: bool = bool(engine.flags.get(LobbyNarrativeScript.FLAG_WORK_DEFERRED, engine.flags.get(LobbyNarrativeScript.FLAG_DEFERRED, false)))
	if deferred and not LobbyNarrativeScript.can_start_shift(engine, shift_id): return false
	var action:= LobbyNarrativeScript.start_from_link(engine, normalized)
	if action == LobbyNarrativeScript.Action.UNAVAILABLE: return false
	_open_app("package_inspector")
	var inspector: Variant = app_views.get("package_inspector")
	if inspector is Control and is_instance_valid(inspector) and inspector.has_method("refresh"):
		inspector.refresh()
	_reconcile_story_hold()
	return true

func _on_lobby_job_requested(url: String) -> void:
	if engine == null: return
	if not _can_open_lobby_job():
		_notify({
			"title": LobbyNarrativeScript.guard_name(engine),
			"body": PackageShiftStateScript.text("packages.guard.link_wait", "Finish the current scene first. The job offer will remain available in Messages."),
			"app_id": "messages",
			"thread": LobbyNarrativeScript.THREAD_ID,
		})
		return
	var waiting:= engine.thread_waiting_for_link(url)
	if not waiting.is_empty() and waiting != LobbyNarrativeScript.THREAD_ID: return
	if not _start_package_shift(url): return
	# Acknowledge hanya setelah aksi valid dan layar boleh dibuka.
	if not waiting.is_empty(): engine.acknowledge_link(waiting)
	_open_app("package_inspector")

func _on_site_requested(url: String) -> void:
	if url.strip_edges().begins_with(LobbyNarrativeScript.SHIFT_PREFIX):
		_on_lobby_job_requested(url.strip_edges())
		return

	if engine != null:
		var waiting:= engine.thread_waiting_for_link(url)
		if not waiting.is_empty(): engine.acknowledge_link(waiting)

		if not waiting.is_empty() and url.to_lower().contains(TesterJump.GHOSTLINK_SITE)\
		and bool(engine.flags.get("ghostlink_installed", false)):
			var resumed:= "CH7D_INSTALLED" if bool(engine.flags.get("laura_route_domination", false)) else "CH3_LAURA_SOFTWARE_INSTALLED"
			if not engine.repository.get_block(resumed).is_empty():
				engine.route_thread(waiting, resumed)
				engine.changed.emit()

	if url.begins_with("twerch") and url.ends_with("/live"):
		_open_app("livestream")
		return
	if url.begins_with("twerch"):
		_open_app("twerch")
		var twerch: Variant = app_views.get("twerch")
		if twerch is Control and is_instance_valid(twerch) and twerch.has_method("refresh"): twerch.call_deferred("refresh")
		return
	if not OsAppCatalog.has_app("browser"): return
	_open_app("browser")
	var browser: Variant = app_views.get("browser")
	if browser is Control and is_instance_valid(browser) and browser.has_method("open_site"):
		browser.call_deferred("open_site", url)

func _on_ghostlink_installed() -> void:
	if engine == null: return
	var story_id:= str(repository.story.get("id", ""))
	var flag:= "lnr_ghostlink_installed" if story_id == "lucia_nier_ruth" else "ghostlink_installed"
	if bool(engine.flags.get(flag, false)): return
	engine.flags[flag] = true
	engine.call("_apply_effect", {"effect": "enable_app", "args": {"app": "ghostlink"}})
	_notify({
		"title": "GhostLink",
		"body": TextCatalog.ui_text("ghostlink.installed_body", "New application installed: GhostLink"),
		"app_id": "ghostlink",
	})
	if story_id == "lucia_nier_ruth":
		engine.changed.emit()
		return
	var after:= "CH7D_INSTALLED" if bool(engine.flags.get("laura_route_domination", false)) else "CH3_LAURA_SOFTWARE_INSTALLED"
	if not engine.repository.get_block(after).is_empty():
		engine.route_thread("mc_laura", after)
	engine.changed.emit()

func _on_studio_requested(job_id: int) -> void:
	if not OsAppCatalog.has_app("wixel"):
		return
	_open_app("wixel")
	var studio: Variant = app_views.get("wixel")
	if studio is Control and is_instance_valid(studio) and studio.has_method("start_job"):
		studio.call_deferred("start_job", job_id)

func _on_mode_changed() -> void:
	if shell == null: return
	var settings_view: Variant = app_views.get("settings")
	if settings_view is SettingsView and is_instance_valid(settings_view) and settings_view.has_method("is_restart_pending") and bool(settings_view.call("is_restart_pending")):
		return
	# Mode changed: update the root stretch policy before the shell is rebuilt.
	UiMode.apply_root_stretch()
	_shell_to_park()
	for app_id in NATIVE_VIEWS:
		if app_views.has(app_id):
			var responsive_view: Control = app_views[app_id]
			app_views.erase(app_id)
			if is_instance_valid(responsive_view): responsive_view.queue_free()
	var old_shell:= shell
	shell = null
	old_shell.queue_free()
	call_deferred("_build_shell")

func _on_restart_cancelled() -> void:
	# A combined mode+language Apply already saved the new mode; if the player
	# stays instead of restarting, bring the shell to that mode now.
	if shell == null or preferences == null: return
	if bool(Engine.get_meta("ec_phone_mode", false)) == preferences.is_phone(): return
	_on_mode_changed()

func _shell_to_park() -> void:
	if shell != null and shell.has_method("close_all_apps"): shell.close_all_apps()
	for view in app_views.values():
		if is_instance_valid(view) and view.get_parent() != park_root: view.reparent(park_root, false)

func _phone_back() -> void:
	if shell == null: return
	var current: String = str(shell.get_focused_id()) if shell.has_method("get_focused_id") else ""
	if current.is_empty(): return

	var view: Variant = app_views.get(current)
	if view is Control and is_instance_valid(view) and view.has_method("handle_back") and bool(view.call("handle_back")): return
	shell.close_app(current)

func _on_onboarding_completed(_mode: String, run_nova: bool) -> void:
	_save_all()

	if _should_play_boot_intro():
		_show_boot_intro(run_nova)
		return
	_after_intro(run_nova)

func _after_intro(run_nova: bool) -> void:
	var go:= func() -> void:
		if run_nova: call_deferred("_start_nova")
		else: _start_background()
	if _should_play_boot_intro() and UiPreferences.is_changelog_pending():
		_show_changelog(go)
		return
	go.call()

func _show_changelog(then: Callable) -> void:
	var overlay:= ChangelogOverlayScript.new()
	overlay.closed.connect( func() -> void:
		UiPreferences.set_changelog_seen(str(ProjectSettings.get_setting("application/config/version", "")))
		then.call())
	_overlay_parent().add_child(overlay)
	overlay.move_to_front()

func _should_play_boot_intro() -> bool:
	if bool(Engine.get_meta("ec_intro_forced", false)): return true
	return DisplayServer.get_name() != "headless"

func _show_boot_intro(run_nova:= false) -> void:
	var intro: Control
	if preferences.is_phone():
		intro = PhoneLockScreen.new()
	else:
		var boot:= OsBootScreen.new()
		boot.configure(onboarding.first_name, onboarding.last_name)
		intro = boot
	_intro_overlay = intro
	intro.finished.connect( func() -> void:
		_intro_overlay = null
		_after_intro(run_nova))
	add_child(intro)
	intro.move_to_front()

func _start_nova() -> void:
	if shell == null: return
	var overlay:= MascotOverlayScript.new()
	nova_overlay = overlay
	overlay.app_open_requested.connect(_open_app)
	overlay.app_close_requested.connect( func(id: String): shell.close_app(id))
	overlay.finished.connect( func():
		onboarding.nova_seen = true;onboarding.save_state();overlay.queue_free()
		nova_overlay = null
		_show_day_card()
	)
	add_child(overlay)
	var icon_source: Node = shell.home if shell is PhoneShell else desktop_surface
	overlay.start(icon_source)

func _show_day_card() -> void:
	var title:= repository.day_title(engine.day_id)
	if title.is_empty():
		_start_background()
		return
	var card:= DayCardOverlayScript.new()
	card.configure(title, repository.day_subtitle(engine.day_id))

	card.dismissed.connect(_start_background)
	_show_cinematic(card)

func _on_day_advanced(number: int) -> void:
	if _rewinding: return
	Salary.on_day_started(engine, number)

func _on_day_started(day_id: String, _number: int) -> void:
	if _rewinding: return
	var title:= repository.day_title(day_id)
	if title.is_empty():
		return
	var card:= DayCardOverlayScript.new()
	card.configure(title, repository.day_subtitle(day_id))
	_show_cinematic(card)

func _start_background() -> void:
	_background_ready = true
	if LobbyNarrativeScript.reconcile_after_restore(engine): _notify_lobby_offer()

	_announce_ntr_route()

func _check_ending() -> void:
	if onboarding == null or engine == null: return
	if ending != null and is_instance_valid(ending): return
	if engine.ending_seen_version == SaveMigrations.current_game_version(): return

	if cinematic != null and is_instance_valid(cinematic): return
	if nova_overlay != null and is_instance_valid(nova_overlay): return
	if _cinematic_on_screen() or _cinematic_waiting(): return
	if not engine.is_story_exhausted(): return
	_show_ending()

func _show_ending() -> void:
	ending = EndingOverlayScript.new()

	ending.configure(engine.unlocked_media.size(), repository.gallery_media.size())
	ending.closed.connect( func() -> void: ending = null)
	_overlay_parent().add_child(ending)
	ending.move_to_front()

	engine.ending_seen_version = SaveMigrations.current_game_version()
	_save_all()

func _on_time_jumped(from_time: String, to_time: String) -> void:
	if _rewinding: return
	if not TimeJumpOverlayScript.worth_showing(from_time, to_time): return
	var overlay:= TimeJumpOverlayScript.new()

	var date_text:= engine.date_label() if TimeJumpOverlayScript.crosses_midnight(from_time, to_time) else ""
	overlay.configure(from_time, to_time, date_text)
	_show_cinematic(overlay)

func _show_cinematic(overlay: CinematicOverlay) -> void:
	if _package_shift_holds_story():
		_reconcile_story_hold()
		overlay.queue_free()
		return
	if cinematic != null and is_instance_valid(cinematic):
		overlay.queue_free()
		return
	cinematic = overlay
	overlay.dismissed.connect( func(): cinematic = null)
	_overlay_parent().add_child(overlay)
	overlay.move_to_front()

func _overlay_parent() -> Node:
	if preferences != null and preferences.is_phone()\
	and shell != null and shell.has_method("get_overlay_host"):
		return shell.get_overlay_host()
	return self

func get_phone_device_rect() -> Rect2:
	if preferences != null and preferences.is_phone()\
	and shell != null and shell.has_method("get_device_rect"):
		return shell.get_device_rect()
	return Rect2()

func _apply_startup_display() -> void:
	# Root stretch policy is decided here, early in _ready and before the shell is built.
	UiMode.apply_root_stretch()
	if preferences == null or UiMode.is_handheld(): return
	if not preferences.display_setup_done:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	UiMode.apply_display()

func _apply_display_settings(resolution: Vector2i, fullscreen: bool) -> void:
	if preferences == null: return
	preferences.set_display(resolution, fullscreen)
	UiMode.apply_display()

func _can_close_app(app_id: String) -> bool:
	if _settings_close_allowed: return true
	var view: Variant = app_views.get(app_id)
	if view is Control and is_instance_valid(view) and view.has_method("request_close"):
		return bool(view.call("request_close"))
	return true

var _cinematic_gate:= false

func _on_engine_changed() -> void:

	if _rewinding: return
	LobbyNarrativeScript.observe_progress(engine)
	GalleryCollectionScript.capture(engine)
	_save_all()
	if shell != null: shell.refresh()

	engine.pump_quests()

	_sync_live_scene()
	_sync_vn_scene()
	if not _cinematic_gate and _cinematic_waiting():

		return

	_show_pending_scene()
	_show_pending_monologue()
	_show_pending_input()

	if not _cinematic_waiting() and not _cinematic_on_screen():
		_cinematic_gate = false

func _cinematic_on_screen() -> bool:
	if scene_overlay != null and is_instance_valid(scene_overlay): return true
	if live_overlay != null and is_instance_valid(live_overlay): return true
	if vn_overlay != null and is_instance_valid(vn_overlay): return true
	if input_overlay != null and is_instance_valid(input_overlay): return true
	return monologue != null and is_instance_valid(monologue)

func _cinematic_waiting() -> bool:
	if engine == null: return false
	for thread_id in engine.unlocked_threads:
		if not engine.get_pending_monologue(str(thread_id)).is_empty():
			return true
		if not engine.get_pending_vn(str(thread_id)).is_empty():
			return true
		var scene: Dictionary = engine.get_pending_scene(str(thread_id))

		if str(scene.get("kind", "")) == "live_scene":
			return true

		if scene.is_empty() or str(scene.get("kind", "")) in ["scene_end", "call"]:
			continue
		if _scene_is_played(scene):
			return true
	return false

func _scene_is_played(scene: Dictionary) -> bool:
	if preferences != null and preferences.is_phone(): return false
	var scene_path:= str(scene.get("path", ""))
	if not scene_path.is_empty(): return ResourceLoader.exists(scene_path)
	return SceneOverlayScript.has_scene(str(scene.get("scene", "")))

func _release_cinematic() -> void:
	if not _cinematic_waiting(): return
	_cinematic_gate = true
	_show_pending_scene()
	_show_pending_monologue()
	_show_pending_input()

func _show_pending_scene() -> void:
	if _package_shift_holds_story(): return

	if _sync_live_scene(): return
	if _sync_vn_scene(): return
	for thread_id in engine.unlocked_threads:
		var pending: Dictionary = engine.get_pending_scene(str(thread_id))
		if pending.is_empty() or str(pending.get("kind", "")) in ["call", "live_scene", "vn_scene"]: continue
		var thread:= str(thread_id)
		if str(pending.get("kind", "")) == "scene_end":
			_close_scene(thread)
			return
		if scene_overlay != null and is_instance_valid(scene_overlay): return
		var scene_id:= str(pending.get("scene", ""))

		var scene_path:= str(pending.get("path", ""))
		var packed: Texture2D = null
		if not scene_path.is_empty() and ResourceLoader.exists(scene_path):
			packed = load(scene_path) as Texture2D
		if preferences.is_phone() or (packed == null and not SceneOverlayScript.has_scene(scene_id)):
			engine.acknowledge_scene(thread)
			return
		var overlay:= SceneOverlayScript.new()
		if packed != null: overlay.configure_texture(packed)
		else: overlay.configure(scene_id)

		overlay.revealed.connect( func() -> void: engine.acknowledge_scene(thread))
		overlay.dismissed.connect( func() -> void: scene_overlay = null)
		scene_overlay = overlay
		add_child(overlay)
		overlay.move_to_front()
		return

func _sync_live_scene() -> bool:
	if _live_stepping: return true
	var thread:= _live_pending_thread()
	var open:= live_overlay != null and is_instance_valid(live_overlay)
	if thread.is_empty():
		if open and not live_overlay.is_ending():
			var finished_thread:= _live_thread
			live_overlay.close_scene()
			engine.finish_live(finished_thread)
		return false
	var resume:= engine.live_resume(thread)
	var step: Dictionary = resume.get("step", {})
	if step.is_empty(): return false
	var choice:= engine.get_pending_live_choice(thread)
	var key:= "%s|%s" % [str(step.get("id", "")), "choice:" + str(choice.get("id", "")) if not choice.is_empty() else str(step.get("part", ""))]
	if open and live_overlay.is_ending():

		return true
	if not open:

		if not bool(resume.get("resume", false)) and not _cinematic_gate: return true
		_open_live_overlay(thread)
	if key == _live_shown and _live_thread == thread: return true
	var already:= _live_shown.begins_with(str(step.get("id", "")) + "|")
	_live_thread = thread
	_live_shown = key
	if choice.is_empty() or not already:
		live_overlay.configure(step, _live_progress_for(resume), _live_text, repository)
	if not choice.is_empty():
		live_overlay.show_choice(choice)
	return true

func _live_pending_thread() -> String:
	if not _live_thread.is_empty() and engine.unlocked_threads.has(_live_thread):
		if not engine.get_pending_live(_live_thread).is_empty() or not engine.get_pending_live_choice(_live_thread).is_empty():
			return _live_thread
	for thread_id in engine.unlocked_threads:
		var id:= str(thread_id)
		if not engine.get_pending_live(id).is_empty() or not engine.get_pending_live_choice(id).is_empty():
			return id
	return ""

func _open_live_overlay(thread: String) -> void:
	var overlay: LiveSceneOverlay = LiveSceneOverlayScript.new()
	overlay.set_compact_layout(preferences != null and preferences.is_phone())
	overlay.reduced_motion = UiPreferences.reduced_effects()
	overlay.progressed.connect(_on_live_progressed)
	overlay.finished.connect(_on_live_finished)
	overlay.choice_made.connect(_on_live_choice)
	overlay.closed.connect( func() -> void:
		if live_overlay == overlay:
			live_overlay = null
			_live_shown = ""
			_live_thread = "")
	live_overlay = overlay
	_live_thread = thread
	_live_shown = ""
	_overlay_parent().add_child(overlay)
	overlay.move_to_front()

func _drop_live_overlay() -> void:
	if live_overlay != null and is_instance_valid(live_overlay):
		live_overlay.queue_free()
	live_overlay = null
	_live_shown = ""
	_live_thread = ""

func _sync_vn_scene() -> bool:
	if _vn_stepping: return true
	var thread:= _vn_pending_thread()
	var open:= vn_overlay != null and is_instance_valid(vn_overlay)
	if thread.is_empty():
		if open and not vn_overlay.is_ending():
			var finished_thread:= _vn_thread
			vn_overlay.close_scene()
			engine.finish_vn(finished_thread)
		return false
	var resume:= engine.vn_resume(thread)
	var step: Dictionary = resume.get("step", {})
	if step.is_empty(): return false
	var key:= str(step.get("id", ""))
	if open and vn_overlay.is_ending():
		return true
	if not open and _auto_vn_threads.has(thread):
		var jump_on_screen:= cinematic != null and is_instance_valid(cinematic)
		if not jump_on_screen:
			_cinematic_gate = true
	if not open:
		if not bool(resume.get("resume", false)) and not _cinematic_gate: return true
		_open_vn_overlay(thread)
	if key == _vn_shown and _vn_thread == thread: return true
	_vn_thread = thread
	_vn_shown = key
	vn_overlay.configure(step, resume, _vn_text, repository, _vn_name)
	return true

func _vn_pending_thread() -> String:
	if not _vn_thread.is_empty() and engine.unlocked_threads.has(_vn_thread):
		if not engine.get_pending_vn(_vn_thread).is_empty():
			return _vn_thread
	for thread_id in engine.unlocked_threads:
		var id:= str(thread_id)
		if not engine.get_pending_vn(id).is_empty():
			return id
	return ""

func _open_vn_overlay(thread: String) -> void:
	var overlay = VnSceneOverlayScript.new()
	overlay.set_compact_layout(preferences != null and preferences.is_phone())
	overlay.reduced_motion = UiPreferences.reduced_effects()
	overlay.progressed.connect(_on_vn_progressed)
	overlay.finished.connect(_on_vn_finished)
	overlay.closed.connect( func() -> void:
		if vn_overlay == overlay:
			vn_overlay = null
			_vn_shown = ""
			_vn_thread = "")
	_auto_vn_threads.erase(thread)
	vn_overlay = overlay
	_vn_thread = thread
	_vn_shown = ""
	_overlay_parent().add_child(overlay)
	overlay.move_to_front()

func _drop_vn_overlay() -> void:
	_auto_vn_threads.clear()
	if vn_overlay != null and is_instance_valid(vn_overlay):
		vn_overlay.queue_free()
	vn_overlay = null
	_vn_shown = ""
	_vn_thread = ""

func _vn_text(entry: Dictionary, field: String) -> String:
	var text:= TextCatalog.content_field(entry, field, "")
	return text.replace("{player}", engine.player_first_name).replace("{mc_surname}", engine.player_last_name).strip_edges()

func _vn_name(who: String) -> String:
	if who == "narrator" or who.is_empty(): return ""
	if who == "mc":
		var first:= str(engine.player_first_name).strip_edges()
		return first if not first.is_empty() else TextCatalog.ui_text("vn.you", "You")
	var profile: Dictionary = repository.get_profile(who)
	if not profile.is_empty(): return TextCatalog.content_field(profile, "name", who)
	return who.capitalize()

func _on_vn_progressed(cursor: int) -> void:
	if _vn_thread.is_empty(): return
	engine.vn_progressed(_vn_thread, cursor)

func _on_vn_finished() -> void:
	var thread:= _vn_thread
	if thread.is_empty() or engine.get_pending_vn(thread).is_empty(): return
	AchievementsScript.bump("vn_scenes_seen")
	_vn_stepping = true
	engine.acknowledge_scene(thread)
	if engine.can_background_advance(thread, ""): engine.advance(thread)
	_vn_stepping = false
	_sync_vn_scene()

func _live_progress_for(resume: Dictionary) -> Dictionary:
	var progress:= resume.duplicate()
	var step: Dictionary = resume.get("step", {})
	var names:= {}
	var gl_names:= {}
	var senders:= {}
	for line in (resume.get("earlier", []) as Array) + (step.get("lines", []) as Array):
		var sender:= str((line as Dictionary).get("sender", ""))
		if not sender.is_empty(): senders[sender] = true
	var column_player:= str(step.get("column_player", ""))
	senders[column_player] = true
	for sender in senders:
		names[sender] = engine.get_profile_name(str(sender)) if not repository.get_profile(str(sender)).is_empty() else str(sender)
		gl_names[sender] = names[sender]
	for target in GhostlinkScreenScript.TARGETS:
		if str(target.get("profile", "")) == column_player:
			for sender in senders:
				if str(sender) != column_player and repository.get_profile(str(sender)).is_empty():
					gl_names[sender] = str(target.get("other", sender))
	progress["names"] = names
	progress["gl_names"] = gl_names
	return progress

func _live_text(entry: Dictionary, field: String) -> String:
	var text:= TextCatalog.content_field(entry, field, "")
	return text.replace("{player}", engine.player_first_name).replace("{mc_surname}", engine.player_last_name).strip_edges()

func _on_live_progressed(cursor: int, clock_s: int) -> void:
	if _live_thread.is_empty(): return

	if live_overlay != null and is_instance_valid(live_overlay) and live_overlay.player != null\
	and live_overlay.player.vibrates() and UiMode.is_handheld() and not UiPreferences.reduced_effects():
		Input.vibrate_handheld(180)
	engine.live_progressed(_live_thread, cursor, clock_s)

func _on_live_finished() -> void:
	var thread:= _live_thread
	if thread.is_empty() or engine.get_pending_live(thread).is_empty(): return
	_live_stepping = true
	engine.acknowledge_scene(thread)
	if engine.can_background_advance(thread, ""): engine.advance(thread)
	_live_stepping = false
	_sync_live_scene()

func _on_live_choice(index: int) -> void:
	var thread:= _live_thread
	if thread.is_empty() or engine.get_pending_live_choice(thread).is_empty(): return
	_live_stepping = true
	engine.choose(thread, index)
	if engine.can_background_advance(thread, ""): engine.advance(thread)
	_live_stepping = false
	_sync_live_scene()

func _close_scene(thread: String) -> void:
	if scene_overlay == null or not is_instance_valid(scene_overlay):
		engine.acknowledge_scene(thread)
		return
	if scene_overlay.is_ending(): return
	scene_overlay.dismissed.connect( func() -> void: engine.acknowledge_scene(thread))
	scene_overlay.close_scene()

func _show_pending_monologue() -> void:
	var pending: Dictionary = {}
	var thread:= ""
	for thread_id in engine.unlocked_threads:
		var candidate: Dictionary = engine.get_pending_monologue(str(thread_id))
		if candidate.is_empty(): continue
		pending = candidate
		thread = str(thread_id)
		break

	if pending.is_empty():

		call_deferred("_close_monologue_if_idle")
		return

	_monologue_thread = thread
	if monologue != null and is_instance_valid(monologue):
		monologue.show_text(_monologue_text(pending), _monologue_speaker(pending))
		return

	var overlay:= MonologueOverlayScript.new()
	overlay.configure(_monologue_text(pending), _monologue_speaker(pending))

	overlay.acknowledged.connect( func() -> void:
		var thread_read:= _monologue_thread
		engine.acknowledge_monologue(thread_read)

		if engine.can_background_advance(thread_read, ""): engine.advance(thread_read))
	monologue = overlay
	_overlay_parent().add_child(overlay)
	overlay.move_to_front()

func _close_monologue_if_idle() -> void:
	if monologue == null or not is_instance_valid(monologue): return
	for thread_id in engine.unlocked_threads:
		if not engine.get_pending_monologue(str(thread_id)).is_empty(): return
	monologue.close()
	monologue = null

func _show_pending_input() -> void:
	if scene_overlay == null or not is_instance_valid(scene_overlay): return
	if input_overlay != null and is_instance_valid(input_overlay): return
	for thread_id in engine.unlocked_threads:
		var ask: Dictionary = engine.get_pending_input(str(thread_id))
		if ask.is_empty(): continue
		var thread:= str(thread_id)
		var overlay:= InputOverlayScript.new()
		overlay.configure(TextCatalog.content_field(ask, "prompt"), str(ask.get("default", "")),
			int(ask.get("max_length", 60)), engine.get_profile_name(str(ask.get("sender", ""))))
		overlay.submitted.connect( func(text: String) -> void:
			input_overlay = null
			engine.answer_input(thread, text)

			if engine.can_background_advance(thread, ""): engine.advance(thread))
		input_overlay = overlay
		_overlay_parent().add_child(overlay)
		overlay.move_to_front()
		return

func _monologue_text(step: Dictionary) -> String:
	return _step_text(step)

func _monologue_speaker(step: Dictionary) -> String:
	if not bool(step.get("spoken", false)): return ""
	var who:= str(step.get("sender", ""))
	if who.is_empty(): return ""
	if who == "mc_second": return _second_identity()
	return engine.get_profile_name(who)

func _step_text(step: Dictionary) -> String:
	var raw:= TextCatalog.content_field(step, "body")
	var text:= raw.replace("{player}", engine.player_first_name).replace("{mc_surname}", engine.player_last_name)
	if text.contains("{second_name}"):
		text = text.replace("{second_name}", _second_identity())

	for name in engine.variables:
		text = text.replace("{%s}" % str(name), str(engine.variables[name]))
	return text.strip_edges()

func _second_identity() -> String:
	var chosen:= SecondLineProfileScript.get_display_name("mc_main").strip_edges()
	return chosen if not chosen.is_empty() else TextCatalog.ui_text("messages.second_line", "Second line")

func _wipe_everything() -> void:
	_save_pending = false
	set_process(false)
	UserPaths.wipe()

	AchievementsScript.reload_from_disk()
	UiPreferences.forget_everything()
	if owned_states != null: owned_states.reset()

	_wiped = true
	if _can_restart_process():
		OS.set_restart_on_exit(true)
		_quit_cleanly()
		return

	get_tree().reload_current_scene()

func _restart_for_language() -> void:

	if onboarding != null:
		onboarding.language = UiPreferences.get_language_id()
		onboarding.save_state()
	if _can_restart_process():
		OS.set_restart_on_exit(true)
		_quit_cleanly()
		return

	_write_slot(SaveRepositoryScript.AUTO_SLOT)
	get_tree().reload_current_scene()

func _reload_story_texts() -> void:
	for id in app_views.keys():
		var view: Variant = app_views[id]
		if view is Control and is_instance_valid(view) and view.has_method("reload_texts"):
			view.call("reload_texts")
	_refresh_all_views()

func _can_restart_process() -> bool:
	if OS.has_feature("editor"): return false
	return OS.get_name() in ["Windows", "macOS", "Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD"]

func _reset_story() -> void:
	_keep_game_before_reset()
	_playtime = 0.0;_save_pending = false
	owned_states.reset();engine.reset();engine.age_confirmed = true
	_sync_owned_revisions()
	engine.player_first_name = onboarding.first_name;engine.player_last_name = onboarding.last_name
	for id in app_views.keys():
		var view: Control = app_views[id]
		if view.has_method("refresh"): view.refresh()
	_open_app("messages")

func _keep_game_before_reset() -> void:
	if saves == null or engine == null: return
	var label:= TextCatalog.ui_text("saves.before_reset", "Before restarting")
	for slot_id in SaveRepositoryScript.manual_slot_ids():
		if saves.has_slot(slot_id): continue
		if _write_slot(slot_id, label):
			JournalScript.write("save", "game kept before restarting", {"emplacement": slot_id})
			return
		break
	var archive_dir:= UserPaths.directory("reset-backups")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(archive_dir))
	var stamp:= "%d-%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	var archive:= FileAccess.open(archive_dir.path_join(stamp + ".json"), FileAccess.WRITE)
	if archive == null: return
	archive.store_string(JSON.stringify(_capture_game()))
	archive.close()
	JournalScript.write("save", "game kept before restarting (copy)", {"fichier": stamp})

func _notify(entry: Dictionary) -> void:
	if shell == null: return

	shell.notify(entry)
	if toasts != null and is_instance_valid(toasts): toasts.push(entry)

	var player:= get_tree().root.get_node_or_null("/root/SoundPlayer") if get_tree() != null else null
	if player != null: player.play_notification()

func _on_nova_hint(topic: String) -> bool:
	if onboarding == null or not onboarding.nova_seen: return false
	var steps: Array = []
	match str(topic):
		"fivurr":
			if onboarding.fivurr_seen: return false
			onboarding.fivurr_seen = true
			steps = MascotTutorialScript.get_fivurr_steps()
		"wixel":
			if onboarding.wixel_seen: return false
			onboarding.wixel_seen = true
			steps = MascotTutorialScript.get_wixel_steps()
		"quests":
			if onboarding.quests_seen: return false
			onboarding.quests_seen = true
			steps = MascotTutorialScript.get_quest_steps()
		_:
			return false
	onboarding.save_state()
	call_deferred("_play_nova_steps", steps)
	return true

func _on_app_enabled(app_id: String) -> void:
	if app_id != "quests": return
	if onboarding == null or not onboarding.nova_seen: return

	if SaveCompatibility.is_ntr_route(engine):
		_announce_ntr_route()
		return

	if onboarding.quests_seen: return
	onboarding.quests_seen = true
	onboarding.save_state()
	call_deferred("_wake_nova_for_quests")

func _wake_nova_for_quests() -> void:
	if shell == null: return
	shell.show_desktop()
	_play_nova_steps(MascotTutorialScript.get_prologue_steps())

func _announce_ntr_route() -> bool:
	if engine == null or onboarding == null or not onboarding.nova_seen or onboarding.ntr_seen: return false
	if not SaveCompatibility.is_ntr_route(engine) or not SaveCompatibility.quests_app_enabled(): return false

	var explain:= not onboarding.quests_seen
	onboarding.ntr_seen = true
	onboarding.quests_seen = true
	onboarding.save_state()
	JournalScript.write("nova", "annonce de la route NTR", {"mode d'emploi": explain})
	call_deferred("_wake_nova_for_ntr", explain)
	return true

func _wake_nova_for_ntr(explain_quests: bool) -> void:
	if shell == null: return
	shell.show_desktop()
	_play_nova_steps(MascotTutorialScript.get_ntr_steps(explain_quests, SaveCompatibility.ntr_content_ready(engine)))

func _sync_playtest_app() -> void:
	var directory: Node = get_tree().root.get_node_or_null("DeviceDirectory") if get_tree() != null else null
	if directory == null or not directory.has_method("set_application_enabled"): return
	var tester:= TesterJumpScript.is_available()
	if tester == bool(directory.applications_for_current_device().get("playtest", false)): return
	directory.set_application_enabled(str(directory.current_device_id()), "playtest", tester)
	if shell != null and is_instance_valid(shell) and shell.has_method("refresh"):
		shell.call("refresh")

func _skip_to_route_choice() -> bool:

	var stamp:= "%d-%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	var archive_dir:= UserPaths.directory("route-choice-backups")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(archive_dir))
	var archive:= FileAccess.open(archive_dir.path_join(stamp + ".json"), FileAccess.WRITE)
	if archive == null: return false
	archive.store_string(JSON.stringify(_capture_game()))
	archive.close()
	GalleryCollectionScript.capture(engine)
	DeviceDirectory.select_device("mc_main")
	var ok:= _skip_prologue("", true)
	if ok:
		AchievementsScript.bump("route_skips")
		_open_app("messages")
		var messages: Variant = app_views.get("messages")
		if messages is Control and is_instance_valid(messages):
			messages.call_deferred("open_thread", "mc_marc")
	return ok

func _skip_prologue(second_name: String, stop_at_route_choice: bool = false) -> bool:

	JournalScript.write("prologue", "jump requested", {
		"first name": second_name if not second_name.is_empty() else "(default)",
		"stop at route choice": stop_at_route_choice,
		"moteur": engine != null,
		"possible": engine != null and PrologueSkipScript.is_available(engine),
		"already done": engine != null and PrologueSkipScript.is_done(engine),
		"day": engine.day if engine != null else -1,
		"time": engine.clock if engine != null else "?",
	})
	if engine == null or ( not PrologueSkipScript.route_choice_available(engine) if stop_at_route_choice else not PrologueSkipScript.is_available(engine)):
		JournalScript.write_problem("prologue", "jump refused: nothing to jump in this save")
		return false
	_rewinding = true
	var result: Dictionary
	if stop_at_route_choice:
		result = PrologueSkipScript.skip_to_route_choice(engine, DeviceDirectory.current_device_id())
	else:
		result = PrologueSkipScript.skip(engine, DeviceDirectory.current_device_id(), {"display_name": second_name})
	_rewinding = false

	if monologue != null and is_instance_valid(monologue):
		monologue.close()
		monologue = null
	if scene_overlay != null and is_instance_valid(scene_overlay) and not scene_overlay.is_ending():
		scene_overlay.close_scene()
	_drop_live_overlay()
	_drop_vn_overlay()
	_cinematic_gate = false
	if not bool(result.get("ok", false)):
		JournalScript.write_problem("prologue", "jump failed after %d passes" % int(result.get("passes", 0)), {
			"day": engine.day, "time": engine.clock, "restarted": bool(result.get("restarted", false))})
		return false
	JournalScript.write("prologue", "jump ok", {
		"passes": int(result.get("passes", 0)),
		"restarted": bool(result.get("restarted", false)),
		"day": engine.day, "time": engine.clock})
	print("[progress] %s in %d passes%s" % ["route choice reached" if stop_at_route_choice else "prologue done", int(result.get("passes", 0)),
		" (story restarted)" if bool(result.get("restarted", false)) else ""])

	for open_view in app_views.values():
		if open_view is Control and is_instance_valid(open_view) and open_view.has_method("clear_rewind"):
			open_view.call("clear_rewind")
	var messages: Variant = app_views.get("messages")
	if messages is Control and is_instance_valid(messages) and messages.has_method("setup"):
		messages.call("setup", engine)
	_refresh_all_views()
	if not stop_at_route_choice: AchievementsScript.bump("prologue_skips")
	_write_slot(SaveRepositoryScript.AUTO_SLOT)
	return true

func _tester_jump(quest_id: String, step_index: int) -> Dictionary:
	if engine == null:
		JournalScript.write_problem("tester", "jump refused: no story loaded")
		return {"ok": false}
	if _jump_overlay != null and is_instance_valid(_jump_overlay):
		return {"ok": false}
	var timings:= {}
	var clock:= Time.get_ticks_usec()
	var limit_s:= _jump_time_limit()
	var slowdown:= _jump_slowdown()
	var before_jump:= _capture_game().duplicate(true)
	_rewinding = true
	var steps:= TesterJumpScript.steps_of(engine, quest_id)
	var target:= TesterJumpScript.step_title(steps[step_index]) if step_index < steps.size() else ""
	var overlay:= JumpOverlayScript.new()
	overlay.configure(target)
	_jump_overlay = overlay
	_overlay_parent().add_child(overlay)
	overlay.move_to_front()
	overlay.set_progress(0, 0, TextCatalog.ui_text("playtest.loading_prologue", "The prologueâ€¦"))
	timings["avant"] = _jump_lap(clock, slowdown)

	await get_tree().process_frame
	await get_tree().process_frame

	_close_messages_for_jump()
	var quiet:= _enter_jump_mode(overlay)
	await get_tree().process_frame

	clock = Time.get_ticks_usec()
	var plan: Dictionary = TesterJumpScript.begin_jump(engine, DeviceDirectory.current_device_id(), quest_id, step_index, true)
	timings["prepare"] = _jump_lap(clock, slowdown)
	await get_tree().process_frame
	var replay_started:= Time.get_ticks_msec()
	var waited_ms:= 0
	var frames:= 0
	var worst_ms:= 0.0
	var work_ms:= 0.0
	var stop:= ""
	var more:= true
	while more:
		var frame_started:= Time.get_ticks_usec()

		while more:
			var chunk_started:= Time.get_ticks_usec()
			more = TesterJumpScript.step_jump(plan, JUMP_SLICE_PASSES)
			work_ms += _jump_lap(chunk_started, slowdown)
			if not (plan.get("pending_choice", {}) as Dictionary).is_empty(): break
			if Time.get_ticks_usec() - frame_started >= JUMP_FRAME_BUDGET_MS * 1000: break
		worst_ms = maxf(worst_ms, _jump_lap(frame_started, 1.0))
		frames += 1
		if not more: break
		var pending: Dictionary = plan.get("pending_choice", {})
		if not pending.is_empty():
			var asked_at:= Time.get_ticks_msec()
			var answer: int = await overlay.ask_prior_choice(pending)

			waited_ms += Time.get_ticks_msec() - asked_at
			if answer < 0 or not TesterJumpScript.answer_choice(plan, answer):
				stop = "cancelled"
				break
		if overlay.cancel_requested():
			stop = "cancelled"
			break
		if float(Time.get_ticks_msec() - replay_started - waited_ms) > limit_s * 1000.0:
			stop = "too_long"
			break
		var progress: Dictionary = TesterJumpScript.progress_of(plan)
		overlay.set_progress(int(progress["done"]), int(progress["total"]), str(progress["step"]))
		await get_tree().process_frame
	timings["rejeu"] = float(Time.get_ticks_msec() - replay_started - waited_ms)
	timings["dont rejeu pur"] = work_ms
	timings["images du rejeu"] = frames
	timings["pire image du rejeu"] = worst_ms
	if not stop.is_empty():
		var why:= "cancelled by player" if stop == "cancelled" else "too long (over %d s)" % int(limit_s)
		JournalScript.write_problem("tester", "jump to %s step %d %s : save restored as it was" % [quest_id, step_index, why],
			{"passes": int((plan.get("report", {}) as Dictionary).get("passes", 0)), "ms": int(timings["rejeu"])})
		return await _abandon_jump(overlay, quiet, before_jump, {"ok": false, "cancelled": stop == "cancelled", "too_long": stop == "too_long",
			"passes": int((plan.get("report", {}) as Dictionary).get("passes", 0)), "timings": timings})
	clock = Time.get_ticks_usec()
	var report: Dictionary = TesterJumpScript.finish_jump(plan)
	timings["photos"] = _jump_lap(clock, slowdown)
	report["timings"] = timings
	if not bool(report.get("ok", false)):
		return await _abandon_jump(overlay, quiet, before_jump, report)
	overlay.set_progress(int(plan.get("total", 0)), int(plan.get("total", 0)), "")

	overlay.lock_cancel()
	_rewinding = false

	overlay.set_phase(TextCatalog.ui_text("playtest.loading_screens", "Putting the screens back togetherâ€¦"))
	await get_tree().process_frame
	clock = Time.get_ticks_usec()

	if monologue != null and is_instance_valid(monologue):
		monologue.close()
		monologue = null
	if scene_overlay != null and is_instance_valid(scene_overlay) and not scene_overlay.is_ending():
		scene_overlay.close_scene()
	_drop_live_overlay()
	_drop_vn_overlay()
	_cinematic_gate = false

	for open_view in app_views.values():
		if open_view is Control and is_instance_valid(open_view) and open_view.has_method("clear_rewind"):
			open_view.call("clear_rewind")
	var messages: Variant = app_views.get("messages")
	if messages is Control and is_instance_valid(messages) and messages.has_method("setup"):
		messages.call("setup", engine)
	timings["screens"] = _jump_lap(clock, slowdown)
	await get_tree().process_frame

	await _wake_after_jump(quiet, timings, slowdown)
	clock = Time.get_ticks_usec()
	if shell != null and is_instance_valid(shell): shell.refresh()
	if desktop_surface != null and is_instance_valid(desktop_surface):
		desktop_surface.apply_widget_state()
	timings["coque"] = _jump_lap(clock, slowdown)
	await get_tree().process_frame
	overlay.set_phase(TextCatalog.ui_text("playtest.loading_save", "Savingâ€¦"))
	await get_tree().process_frame
	clock = Time.get_ticks_usec()
	_write_slot(SaveRepositoryScript.AUTO_SLOT)
	timings["save"] = _jump_lap(clock, slowdown)
	JournalScript.write("tester", "jump: timings (ms)", _rounded(timings))
	print("[tester] jump to %s step %d: %s (%d passes)" % [quest_id, step_index,
		"ok" if bool(report.get("ok", false)) else "failed", int(report.get("passes", 0))])
	if is_instance_valid(overlay): overlay.close()
	_jump_overlay = null
	return report

func _abandon_jump(overlay: Control, quiet: Dictionary, before_jump: Dictionary, report: Dictionary) -> Dictionary:
	if is_instance_valid(overlay):
		overlay.lock_cancel()
		overlay.set_phase(TextCatalog.ui_text("playtest.loading_restore", "Putting your game back the way it wasâ€¦"))
	await get_tree().process_frame
	_leave_jump_mode(quiet)
	_restore_game(before_jump)
	_rewinding = false

	_save_pending = false
	if is_instance_valid(overlay): overlay.close()
	_jump_overlay = null
	return report

func _enter_jump_mode(overlay: Control) -> Dictionary:
	var parked: Array = []
	for connection in engine.changed.get_connections():
		var callable: Callable = connection["callable"]
		if callable.get_object() == self: continue
		parked.append({"callable": callable, "flags": int(connection["flags"])})
		engine.changed.disconnect(callable)
	var paused: Array = []
	for view in app_views.values():
		if not (view is Node) or not is_instance_valid(view): continue
		if (view as Node) == overlay or (view as Node).is_ancestor_of(overlay): continue
		paused.append({"node": weakref(view), "mode": (view as Node).process_mode})
		(view as Node).process_mode = Node.PROCESS_MODE_DISABLED
	return {"parked": parked, "paused": paused}

func _leave_jump_mode(quiet: Dictionary) -> void:
	for entry in quiet.get("parked", []):
		var callable: Callable = entry["callable"]

		if callable.is_valid() and not engine.changed.is_connected(callable):
			engine.changed.connect(callable, int(entry["flags"]))
	for entry in quiet.get("paused", []):
		var node: Variant = (entry["node"] as WeakRef).get_ref()
		if node is Node and is_instance_valid(node): (node as Node).process_mode = int(entry["mode"])
	quiet.clear()

func _wake_after_jump(quiet: Dictionary, timings: Dictionary, slowdown: float) -> void:
	var views:= {}
	for view in app_views.values():
		if view is Node and is_instance_valid(view): views[(view as Node).get_instance_id()] = true
	for entry in quiet.get("parked", []):
		var callable: Callable = entry["callable"]
		if not callable.is_valid() or engine.changed.is_connected(callable): continue
		engine.changed.connect(callable, int(entry["flags"]))
		var target:= callable.get_object()
		if target != null and views.has(target.get_instance_id()) and target.has_method("refresh"): continue
		var clock:= Time.get_ticks_usec()
		callable.call()
		timings["listen " + str(callable.get_method())] = _jump_lap(clock, slowdown)
		await get_tree().process_frame
	for entry in quiet.get("paused", []):
		var node: Variant = (entry["node"] as WeakRef).get_ref()
		if not (node is Node) or not is_instance_valid(node): continue
		(node as Node).process_mode = int(entry["mode"])
		if not (node as Node).has_method("refresh"): continue

		if node == app_views.get("playtest"): continue
		var clock:= Time.get_ticks_usec()
		(node as Node).call("refresh")
		timings["screen " + str((node as Node).name)] = _jump_lap(clock, slowdown)
		await get_tree().process_frame

	for view in app_views.values():
		if view is Control and is_instance_valid(view) and view.has_method("refresh")\
		and not _was_paused(quiet, view):
			view.call("refresh")
	quiet.clear()

func _was_paused(quiet: Dictionary, view: Object) -> bool:
	for entry in quiet.get("paused", []):
		if (entry["node"] as WeakRef).get_ref() == view: return true
	return false

func _jump_lap(started: int, slowdown: float) -> float:
	var spent:= Time.get_ticks_usec() - started
	if slowdown > 1.0: OS.delay_usec(int(float(spent) * (slowdown - 1.0)))
	return float(Time.get_ticks_usec() - started) / 1000.0

func _jump_time_limit() -> float:
	var forced:= OS.get_environment("ENDCHAT_SAUT_LIMITE_S")
	return float(forced) if forced.is_valid_float() and float(forced) > 0.0 else JUMP_TIME_LIMIT_S

func _jump_slowdown() -> float:
	var forced:= OS.get_environment("ENDCHAT_SAUT_LENTEUR")
	return clampf(float(forced), 1.0, 20.0) if forced.is_valid_float() else 1.0

func _rounded(values: Dictionary) -> Dictionary:
	var out:= {}
	for key in values: out[key] = snappedf(float(values[key]), 0.1) if values[key] is float else values[key]
	return out

func _close_messages_for_jump() -> void:
	if shell != null: shell.close_app("messages")
	var view: Variant = app_views.get("messages")
	app_views.erase("messages")
	if view is Control and is_instance_valid(view):
		(view as Control).queue_free()

func _repair_story() -> Dictionary:
	if engine == null: return {"ok": false, "action": ""}
	if PrologueSkipScript.is_available(engine):
		return {"ok": _skip_prologue(""), "action": "prologue"}
	DeviceDirectory.set_application_enabled(DeviceDirectory.current_device_id(), "quests", true)

	engine.release_spent_steps()
	engine.pump_quests()
	if shell != null and is_instance_valid(shell): shell.refresh()
	_refresh_all_views()
	_write_slot(SaveRepositoryScript.AUTO_SLOT)
	return {"ok": true, "action": "quests"}

func _play_nova_steps(steps: Array) -> void:
	if shell == null or steps.is_empty(): return
	var overlay:= MascotOverlayScript.new()
	nova_overlay = overlay
	overlay.app_open_requested.connect(_open_app)
	overlay.app_close_requested.connect( func(id: String): shell.close_app(id))
	overlay.finished.connect( func(): nova_overlay = null;overlay.queue_free())
	add_child(overlay)
	var icon_source: Node = shell.home if shell is PhoneShell else desktop_surface
	overlay.start_steps(icon_source, steps)

func _on_notification_activated(payload: Dictionary) -> void:
	var app_id:= str(payload.get("app_id", payload.get("app", "messages")))
	_open_app(app_id if OsAppCatalog.has_app(app_id) else "messages")
	if app_id == "messages":
		var thread_id:= str(payload.get("thread", ""))
		var message_view: Variant = app_views.get("messages")
		if not thread_id.is_empty() and message_view is Control and is_instance_valid(message_view) and message_view.has_method("open_thread"):
			message_view.call_deferred("open_thread", thread_id)

func _on_power_action(action_id: String) -> void:
	if action_id in ["shutdown", "quit", "power_off"]: _quit_cleanly()
	elif action_id in ["restart", "reboot"]: get_tree().reload_current_scene()
	elif action_id == "save_game": _quick_save()

	elif action_id == "load_game": _open_app("saves")

func _on_quick_action(action_id: String, value: Variant) -> void:
	match action_id:
		"sfx_volume": UiPreferences.set_sfx_volume(float(value))
		"music_volume":
			var music:= MusicPlayerScript.instance()
			if music != null: music.set_volume(float(value))
		"open_slutify": _open_app("slutify")
		"save_game": _quick_save()
		"open_settings": _open_app("settings")
		"open_saves": _open_app("saves")

func _save_all() -> void:
	if _loading_slot: return
	_save_pending = true
	_save_timer = AUTOSAVE_DELAY

func _watch_owned_revisions() -> void:
	if _loading_slot: return
	var revision:= RevisionBus.revision(RevisionBus.FREELANCE)
	if _freelance_revision_seen < 0:
		_freelance_revision_seen = revision
		return
	if revision == _freelance_revision_seen: return
	_freelance_revision_seen = revision
	_save_all()

func _sync_owned_revisions() -> void:
	_freelance_revision_seen = RevisionBus.revision(RevisionBus.FREELANCE)

func _advance_autosave(delta: float) -> void:
	if _rewinding or _loading_slot: return
	if not _save_pending: return
	_save_timer -= delta
	if _save_timer > 0.0: return
	_save_pending = false
	_write_slot(SaveRepositoryScript.AUTO_SLOT)

func _write_slot(slot_id: String, label: String = "") -> bool:
	if _rewinding: return false
	if saves == null or engine == null or owned_states == null: return false
	if slot_id == SaveRepositoryScript.AUTO_SLOT:
		_save_pending = false
	GalleryCollectionScript.capture(engine)
	var sections:= GameSnapshot.collect(engine, owned_states, onboarding, preferences)
	var written:= saves.write(slot_id, sections, _playtime, label, repository)
	AchievementsScript.flush()
	JournalScript.write("save", "wrote %s" % slot_id,
		{"ok": written, "day": engine.day, "time": engine.clock,
		"busy quest": engine.busy_quest(), "armed": str(engine.armed_quests.keys())})
	return written

func _quick_save() -> void:
	if not _write_slot(SaveRepositoryScript.QUICK_SLOT):
		_report_saves(TextCatalog.ui_text("saves.write_failed", "The save could not be written."))
		return

	_write_slot(SaveRepositoryScript.AUTO_SLOT)
	_report_saves(TextCatalog.ui_text("saves.saved_quick", "Quick save done."))

func _quick_load() -> void:
	var slot:= SaveRepositoryScript.QUICK_SLOT
	if not saves.has_slot(slot):
		slot = SaveRepositoryScript.AUTO_SLOT
	if not saves.has_slot(slot):
		_report_saves(TextCatalog.ui_text("saves.none", "No save to load."))
		return
	_load_slot(slot)

func _load_slot(slot_id: String) -> void:
	JournalScript.write("save", "load %s" % slot_id)
	var payload:= saves.read(slot_id)
	if payload.is_empty():
		_report_saves(TextCatalog.ui_text("saves.load_failed", "This save could not be read."))
		return
	# The game on screen replaces the loaded slot, so keep it in the automatic
	# resume first. The slot was already read above, so loading AUTO itself works.
	if not _write_slot(SaveRepositoryScript.AUTO_SLOT):
		_report_saves(TextCatalog.ui_text("saves.write_failed", "The save could not be written."))
		return
	_save_pending = false
	_save_timer = 0.0
	_loading_slot = true
	var applied:= GameSnapshot.apply(payload.get("sections", {}), engine, owned_states, onboarding, null, false)
	if not applied:
		_loading_slot = false
		_save_pending = false
		_sync_owned_revisions()
		_report_saves(TextCatalog.ui_text("saves.load_failed", "This save could not be read."))
		return

	if onboarding != null:
		onboarding.language = UiPreferences.get_language_id()
		onboarding.save_state()
	_playtime = float(payload.get("playtime", _playtime))

	var report:= SaveCompatibility.reconcile(engine, str(payload.get("game_version", "")), true)

	_announce_ntr_route()
	GalleryCollectionScript.synchronize(engine, saves)
	AchievementsScript.bump("saves_loaded")
	AchievementsScript.evaluate(engine)

	for open_view in app_views.values():
		if open_view is Control and is_instance_valid(open_view) and open_view.has_method("clear_rewind"):
			open_view.call("clear_rewind")
	_refresh_all_views()
	# The loaded game is now on screen; leave the automatic resume as preserved.
	_loading_slot = false
	_save_pending = false
	_save_timer = 0.0
	_sync_owned_revisions()
	if SaveCompatibility.is_noteworthy(report):
		_announce_restore(report)
	else:
		_report_saves(TextCatalog.ui_text("saves.loaded", "Game loaded."))

func _notify_lobby_offer() -> void:
	if engine == null: return
	_notify({
		"title": LobbyNarrativeScript.guard_name(engine),
		"body": PackageShiftStateScript.text("packages.guard.offer_notice", "A job offer from the building security is waiting in Messages."),
		"app_id": "messages",
		"thread": LobbyNarrativeScript.THREAD_ID,
	})

func _on_day_completed(day_id: String) -> void:
	if LobbyNarrativeScript.on_day_completed(engine, day_id): _notify_lobby_offer()
	var opened:= SaveCompatibility.open_next_day(engine)
	if opened.is_empty(): return
	_notify({
		"title": TextCatalog.ui_text("saves.new_day_title", "New day"),
		"body": repository.day_title(opened),
		"app_id": "messages",
	})

func _announce_restore(report: Dictionary) -> void:
	_startup_report = {}
	var new_day:= str(report.get("new_day", ""))
	if not new_day.is_empty():
		_notify({
			"title": TextCatalog.ui_text("saves.new_day_title", "New day"),
			"body": TextCatalog.ui_text("saves.new_day_body", "%s is available. Your game continues right where you left it.") % repository.day_title(new_day),
			"app_id": "messages",
		})
		return
	var repaired: Array = report.get("repaired_threads", [])
	if not repaired.is_empty():
		_notify({
			"title": TextCatalog.ui_text("saves.repaired_title", "Save carried over"),
			"body": TextCatalog.ui_text("saves.repaired_body", "%d conversation(s) were repositioned after the content update.") % repaired.size(),
			"app_id": "saves",
		})
		return
	var added: Array = report.get("added_threads", [])
	if not added.is_empty():
		_notify({
			"title": TextCatalog.ui_text("saves.updated_title", "Content added"),
			"body": TextCatalog.ui_text("saves.updated_body", "This version brings new conversations."),
			"app_id": "messages",
		})

func _report_saves(message: String) -> void:
	var view: Variant = app_views.get("saves")
	if view is SavesView and is_instance_valid(view):
		view.report(message)
	_notify({
		"title": OsAppCatalog.title("saves"),
		"body": message,
		"app_id": "saves",
	})

func _refresh_view(app_id: String) -> void:
	var view: Variant = app_views.get(app_id)
	if view is Control and is_instance_valid(view) and view.has_method("refresh"):
		view.call("refresh")

func _refresh_all_views() -> void:
	for id in app_views.keys():
		var view: Variant = app_views[id]
		if view is Control and is_instance_valid(view) and view.has_method("refresh"):
			view.call("refresh")
	if shell != null and is_instance_valid(shell): shell.refresh()

	if desktop_surface != null and is_instance_valid(desktop_surface):
		desktop_surface.apply_widget_state()

func _on_slot_save_requested(slot_id: String) -> void:
	if _write_slot(slot_id):
		AchievementsScript.bump("saves_manual")
		_report_saves(TextCatalog.ui_text("saves.saved_slot", "Game saved."))
	else:
		_report_saves(TextCatalog.ui_text("saves.write_failed", "The save could not be written."))

func _on_slot_delete_requested(slot_id: String) -> void:
	saves.erase(slot_id)
	_report_saves(TextCatalog.ui_text("saves.deleted", "Save deleted."))

func _on_slot_rename_requested(slot_id: String, label: String) -> void:
	saves.set_label(slot_id, label)
	_report_saves(TextCatalog.ui_text("saves.renamed", "Save renamed."))

func _unhandled_key_input(event: InputEvent) -> void:
	var key:= event as InputEventKey
	if key == null or not key.pressed or key.echo or engine == null: return
	var handled:= true
	match key.keycode:
		KEY_F5: _quick_save()
		KEY_F9: _quick_load()
		KEY_F6: _open_app("saves")
		KEY_S:
			if key.ctrl_pressed or key.meta_pressed: _quick_save()
			else: handled = false
		_: handled = false
	if handled: get_viewport().set_input_as_handled()

func _quit_cleanly() -> void:

	if not _wiped: _write_slot(SaveRepositoryScript.AUTO_SLOT)
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: _quit_cleanly()

func _exit_tree() -> void:
	for key in ["ec_story_engine", "ec_phone_mode", "ec_ui_preferences", "ec_notification_sink", "ec_nova_hint", "ec_repair_story", "ec_chaos"]:
		if Engine.has_meta(key): Engine.remove_meta(key)

func _show_fatal_error(message: String) -> void:
	var label:= Label.new();label.text = message;label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER;add_child(label)

func _on_quest_due(_quest_id: String, thread_id: String) -> void:
	if _rewinding: return
	var booked_steps: Array = repository.get_block(engine.thread_block(thread_id))
	if not booked_steps.is_empty() and str((booked_steps[0] as Dictionary).get("kind", "")) == "vn_scene":
		_auto_vn_threads[thread_id] = true
	_notify({
		"title": engine.get_profile_name(_quest_character(thread_id)),
		"body": TextCatalog.ui_text("quests.notify_body", "New message"),
		"app_id": "messages",
	})

func _quest_character(thread_id: String) -> String:
	for quest in repository.quests:
		for step in quest.get("steps", []):
			if str(step.get("thread", "")) == thread_id:
				return str(quest.get("character", ""))
	return thread_id

func _on_quest_started(thread_id: String, _block_id: String) -> void:
	_open_app("messages")
	var view: Variant = app_views.get("messages")
	if view is Control and is_instance_valid(view) and view.has_method("open_thread"):
		view.call_deferred("open_thread", thread_id)


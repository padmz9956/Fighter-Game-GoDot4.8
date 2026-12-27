extends Control
## Storybook intro cutscene shown at launch, before the main menu.
## Five still illustrations are shown like pages of a giant scroll. The scroll
## rolls up into view, then each new page slides up from below. Each page can be
## skipped on its own, or the whole cutscene can be skipped at once.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const MUSIC_TRACK := "intro"

# ---- Timing (seconds) ---------------------------------------------------------
const OPEN_TIME := 1.5       # page 1 rolls up into view
const ROLL_TIME := 0.7       # each next page slides up from below
const OUTRO_TIME := 0.6      # fade out to the main menu
const PAGE_HOLD := 5.0       # reading time per page
const LAST_PAGE_HOLD := 5.6  # the last page stays a little longer
const TEXT_DELAY := 0.25     # text fades in after the page starts to arrive
const TEXT_FADE := 0.45

# ---- Scroll frame -------------------------------------------------------------
const ROD_H := 26.0
const CAPTION_RECT := Rect2(110.0, 540.0, 1060.0, 116.0)

# Caption text uses "\n" to set its two display lines. Keep each line under the
# 960 px caption width (CAPTION_RECT width minus 100 px of side padding).
const PAGES := [
	{
		"image": preload("res://assets/intro/01_forged.jpg"),
		"kicker": "EONS AGO",
		"title": "FORGED IN FIRE",
		"text": "Eons ago, ancient fighting gods and warlords forged a single scroll.\nThey hammered their fury into its ink, then flung it across the ages.",
	},
	{
		"image": preload("res://assets/intro/02_prophecy.jpg"),
		"kicker": "THE PROPHECY",
		"title": "THE VISION BURNS",
		"text": "The ink had barely dried when the scroll blazed with a vision:\na roaring tournament to summon fighters from every corner of the world.",
	},
	{
		"image": preload("res://assets/intro/03_world.jpg"),
		"kicker": "THE CALL",
		"title": "CHAMPIONS OF THE WORLD",
		"text": "From neon harbors to mountain temples, champions answered the call.\nEach brought a new power, a new dream, and a fire that would not fade.",
	},
	{
		"image": preload("res://assets/intro/04_dimensions.jpg"),
		"kicker": "THE RIFT",
		"title": "BEYOND TIME AND SPACE",
		"text": "Then the scroll tore the sky open. Warriors poured through gates of light\nfrom other timelines and dimensions, hungry for the final prize.",
	},
	{
		"image": preload("res://assets/intro/05_arena.jpg"),
		"kicker": "THE CHALLENGE",
		"title": "THE GODS AWAIT",
		"text": "On thrones above the roaring crowd, the ancient gods seek one perfect fighter:\none who can challenge them and join their ranks. The tournament begins!",
	},
]

var page: int = 0
var page_age: float = 0.0
var mode: String = "open"       # open, hold, roll, outro
var phase_t: float = 0.0
var finished: bool = false
var navigate_on_finish: bool = true   # tests turn this off to stay in the scene


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if GameState.should_skip_intro():
		# The story has played before and the Settings option is on: go straight to the menu.
		finished = true
		mode = "skipped"
		call_deferred("_finish_skipped")
		return
	# The cutscene has its own theme; the main menu switches to the menu track.
	AudioDirector.play_music(MUSIC_TRACK, false, 0.9)
	queue_redraw()


func _finish_skipped() -> void:
	if navigate_on_finish:
		GameState.goto_scene(MENU_SCENE)


func _hold_for(idx: int) -> float:
	return LAST_PAGE_HOLD if idx >= PAGES.size() - 1 else PAGE_HOLD


func _ease_out(p: float) -> float:
	return 1.0 - pow(1.0 - p, 3.0)


func _ease_in_out(p: float) -> float:
	return p * p * (3.0 - 2.0 * p)


func _process(delta: float) -> void:
	if finished:
		return
	var dt: float = minf(delta, 0.05)
	match mode:
		"open":
			phase_t += dt
			page_age += dt
			if phase_t >= OPEN_TIME:
				mode = "hold"
				phase_t = 0.0
		"hold":
			phase_t += dt
			page_age += dt
			if phase_t >= _hold_for(page):
				phase_t = 0.0
				if page >= PAGES.size() - 1:
					mode = "outro"
					AudioDirector.stop_music(OUTRO_TIME)
				else:
					mode = "roll"
					AudioDirector.sfx("whoosh_long", 0.62, -9.0)
		"roll":
			phase_t += dt
			page_age += dt
			if phase_t >= ROLL_TIME:
				page += 1
				page_age = phase_t
				phase_t = 0.0
				mode = "hold"
		"outro":
			phase_t += dt
			if phase_t >= OUTRO_TIME:
				_finish()
				return
	queue_redraw()


func _key_is(event: InputEventKey, kc: int) -> bool:
	# Match the physical key position (US layout) only, like the menu and select screens.
	var phys := int(event.physical_keycode)
	if phys != 0:
		return phys == kc
	return int(event.keycode) == kc


func _unhandled_input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return
		if _key_is(event, KEY_ESCAPE):
			_skip_all()
		elif _key_is(event, KEY_ENTER) or _key_is(event, KEY_KP_ENTER) or _key_is(event, KEY_SPACE):
			_next_page()
	elif event is InputEventJoypadButton:
		if not event.pressed:
			return
		if event.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]:
			_skip_all()
		elif event.button_index == JOY_BUTTON_A:
			_next_page()
	elif event is InputEventMouseButton:
		if not event.pressed:
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			_next_page()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_skip_all()


func _next_page() -> void:
	if finished:
		return
	if page >= PAGES.size() - 1:
		AudioDirector.sfx("ui_confirm", 1.0, -3.0)
		_finish()
		return
	page += 1
	mode = "hold"
	phase_t = 0.0
	# Start fully readable so a skipped page does not fade its caption in again.
	page_age = TEXT_DELAY + TEXT_FADE
	AudioDirector.sfx("ui_move", 1.0, -7.0)


func _skip_all() -> void:
	if finished:
		return
	AudioDirector.sfx("ui_back", 1.0, -4.0)
	_finish()


func _finish() -> void:
	if finished:
		return
	finished = true
	if navigate_on_finish:
		# Remember that the story has been shown, so later launches can skip it.
		GameState.mark_intro_seen()
		GameState.goto_scene(MENU_SCENE)


# ----------------------------------------------------------------------------
# Drawing
# ----------------------------------------------------------------------------
func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, GameData.VIEW_W, GameData.VIEW_H), GameData.COL_BG_DARK)
	if mode == "open":
		var po := _ease_out(clampf(phase_t / OPEN_TIME, 0.0, 1.0))
		_draw_page(0, (1.0 - po) * GameData.VIEW_H, page_age)
	elif mode == "hold":
		_draw_page(page, 0.0, page_age)
	elif mode == "roll":
		var pr := _ease_in_out(clampf(phase_t / ROLL_TIME, 0.0, 1.0))
		_draw_page(page, -pr * GameData.VIEW_H, page_age)
		_draw_page(mini(page + 1, PAGES.size() - 1), (1.0 - pr) * GameData.VIEW_H, phase_t)
	elif mode == "outro":
		_draw_page(page, 0.0, page_age)
		draw_rect(Rect2(0.0, 0.0, GameData.VIEW_W, GameData.VIEW_H), Color(0.02, 0.02, 0.05, clampf(phase_t / OUTRO_TIME, 0.0, 1.0)))
	if not finished:
		_draw_hint()


func _draw_page(idx: int, y_off: float, age: float) -> void:
	var p: Dictionary = PAGES[idx]
	var tex: Texture2D = p["image"]
	var frac := clampf(age / (OPEN_TIME + PAGE_HOLD + ROLL_TIME), 0.0, 1.0)
	# Slow push-in and a gentle sideways drift keep the still image alive.
	var zoom := 1.07 + 0.055 * frac
	var pan_x := (8.0 + 8.0 * frac) * (1.0 if idx % 2 == 0 else -1.0) * (frac - 0.3)
	var img_ar := float(tex.get_width()) / float(tex.get_height())
	var w := maxf(GameData.VIEW_W, GameData.VIEW_H * img_ar) * zoom
	var h := w / img_ar
	var cx := GameData.VIEW_W * 0.5 + pan_x
	var cy := GameData.VIEW_H * 0.5 - 6.0 * frac
	draw_texture_rect(tex, Rect2(cx - w * 0.5, y_off + cy - h * 0.5, w, h), false)
	# Readability shading for the header and caption.
	UIKit.gradient_v(self, Rect2(0.0, y_off, GameData.VIEW_W, 170.0), Color(0.02, 0.02, 0.06, 0.82), Color(0.02, 0.02, 0.06, 0.0))
	UIKit.gradient_v(self, Rect2(0.0, y_off + 370.0, GameData.VIEW_W, 350.0), Color(0.02, 0.02, 0.06, 0.0), Color(0.02, 0.02, 0.06, 0.9))
	UIKit.vignette(self, Rect2(0.0, y_off, GameData.VIEW_W, GameData.VIEW_H), 0.55)
	_draw_rods(y_off)
	var ta := clampf((age - TEXT_DELAY) / TEXT_FADE, 0.0, 1.0)
	if ta > 0.001:
		_draw_header(p, idx, y_off, ta)
		_draw_caption(p, y_off, ta)
	_draw_pips(y_off, idx)


func _draw_rods(y_off: float) -> void:
	# Wooden rollers and parchment lips turn each illustration into a scroll page.
	for top in [true, false]:
		var ry := y_off if top else y_off + GameData.VIEW_H - ROD_H
		if top:
			UIKit.gradient_v(self, Rect2(0.0, ry + ROD_H, GameData.VIEW_W, 16.0), Color(0.0, 0.0, 0.0, 0.45), Color(0.0, 0.0, 0.0, 0.0))
		else:
			UIKit.gradient_v(self, Rect2(0.0, ry - 16.0, GameData.VIEW_W, 16.0), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.45))
		draw_rect(Rect2(0.0, ry + (ROD_H - 8.0 if top else 0.0), GameData.VIEW_W, 8.0), Color("ead9ad"))
		var bar_y := ry if top else ry + 8.0
		var bar_h := ROD_H - 8.0
		draw_rect(Rect2(0.0, bar_y, GameData.VIEW_W, bar_h), Color("2a1a12"))
		draw_rect(Rect2(0.0, bar_y + 3.0, GameData.VIEW_W, 4.0), Color("6f4326"))
		draw_rect(Rect2(0.0, bar_y + bar_h - 3.0, GameData.VIEW_W, 3.0), Color("140c0a"))
		UIKit.round_rect(self, Rect2(-8.0, ry - 2.0, 42.0, ROD_H + 4.0), Color("d9a441"), 7, Color("100d1c"), 2)
		UIKit.round_rect(self, Rect2(GameData.VIEW_W - 34.0, ry - 2.0, 42.0, ROD_H + 4.0), Color("d9a441"), 7, Color("100d1c"), 2)
		UIKit.diamond(self, Vector2(GameData.VIEW_W * 0.5, ry + ROD_H * 0.5), 7.0, 6.0, Color("ffd23f"), Color("100d1c"), 2.0)


func _draw_header(p: Dictionary, idx: int, y_off: float, alpha: float) -> void:
	var ink := Color(GameData.COL_INK, alpha)
	var gold := Color(GameData.COL_GOLD, alpha)
	UIKit.slanted_rect(self, Rect2(64.0, y_off + 50.0, 34.0, 7.0), Color(GameData.COL_ORANGE, alpha), 3.0)
	UIKit.text(self, GameData.FONT_UI, Vector2(110.0, y_off + 61.0), str(p["kicker"]), 16, gold, 4, ink)
	UIKit.text(self, GameData.FONT_DISPLAY, Vector2(62.0, y_off + 124.0), str(p["title"]), 62, Color(GameData.COL_CREAM, alpha), 10, ink, 3)
	var num := "%02d / %02d" % [idx + 1, PAGES.size()]
	UIKit.text_r(self, GameData.FONT_UI, 1216.0, y_off + 104.0, num, 18, Color(GameData.COL_CREAM, alpha * 0.88), 4, ink)


func _draw_caption(p: Dictionary, y_off: float, alpha: float) -> void:
	var r := Rect2(CAPTION_RECT.position.x, y_off + CAPTION_RECT.position.y, CAPTION_RECT.size.x, CAPTION_RECT.size.y)
	UIKit.round_rect(self, Rect2(r.position.x + 5.0, r.position.y + 7.0, r.size.x, r.size.y), Color(0.0, 0.0, 0.0, 0.4 * alpha), 10)
	UIKit.round_rect(self, r, Color(0.96, 0.89, 0.74, 0.95 * alpha), 8, Color(0.36, 0.22, 0.10, alpha), 3)
	# Small scroll dowels on both ends of the parchment strip.
	UIKit.round_rect(self, Rect2(r.position.x - 16.0, r.position.y - 8.0, 22.0, r.size.y + 16.0), Color(0.17, 0.10, 0.07, alpha), 7, Color(0.85, 0.64, 0.26, alpha), 2)
	UIKit.round_rect(self, Rect2(r.end.x - 6.0, r.position.y - 8.0, 22.0, r.size.y + 16.0), Color(0.17, 0.10, 0.07, alpha), 7, Color(0.85, 0.64, 0.26, alpha), 2)
	UIKit.diamond(self, Vector2(r.position.x + 34.0, r.position.y + r.size.y * 0.5), 6.0, 6.0, Color(GameData.COL_ORANGE, alpha))
	UIKit.wrap_text(self, GameData.FONT_UI, Vector2(r.position.x + 56.0, r.position.y + 46.0), str(p["text"]), 22, Color(0.16, 0.10, 0.06, alpha), r.size.x - 100.0, 1.35)


func _draw_pips(y_off: float, active_idx: int) -> void:
	var cy := y_off + GameData.VIEW_H - ROD_H * 0.5
	for i in PAGES.size():
		var c := Vector2(GameData.VIEW_W * 0.5 + (float(i) - float(PAGES.size() - 1) * 0.5) * 26.0, cy)
		if i == active_idx:
			UIKit.diamond(self, c, 7.0, 6.0, Color("ffd23f"), Color("100d1c"), 2.0)
		else:
			UIKit.diamond(self, c, 4.5, 4.0, Color("d8c598"), Color("100d1c"), 1.5)


func _hint_text() -> String:
	var last := page >= PAGES.size() - 1 and mode in ["hold", "outro"]
	var action := "CONTINUE" if last else "NEXT PAGE"
	return "ENTER / SPACE / CLICK — %s     ESC — SKIP ALL" % action


func _draw_hint() -> void:
	var hint := _hint_text()
	var fsize := 14
	var w := UIKit.text_w(GameData.FONT_UI, hint, fsize) + 44.0
	var r := Rect2(GameData.VIEW_W - 46.0 - w, 26.0, w, 34.0)
	UIKit.round_rect(self, r, Color(0.04, 0.05, 0.12, 0.8), 6, Color(GameData.COL_GOLD, 0.7), 2)
	UIKit.text_c(self, GameData.FONT_UI, r.position.x + r.size.x * 0.5, r.position.y + 23.0, hint, fsize, Color(GameData.COL_GOLD, 0.96), 3, GameData.COL_INK)

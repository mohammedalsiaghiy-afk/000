extends Node
## Autoload: settings, translations (English / Arabic), input map, audio buses.

signal changed

const PATH := "user://settings.cfg"

var data := {
	"lang": "ar", "master": 0.8, "music": 0.5, "sfx": 0.8,
	"quality": 1, "fov": 75.0, "sens": 1.0,
	"invert_y": false, "show_fps": false, "vibration": true,
}

const T := {
	"TITLE": ["City Swinger", "متأرجح المدينة"],
	"SUBTITLE": ["A rooftop story", "حكاية فوق الأسطح"],
	"PLAY": ["Play", "ابدأ اللعب"],
	"SETTINGS": ["Settings", "الإعدادات"],
	"QUIT": ["Quit", "خروج"],
	"BACK": ["Back", "رجوع"],
	"PAUSED": ["Paused", "متوقف مؤقتًا"],
	"RESUME": ["Resume", "متابعة"],
	"MAIN_MENU": ["Main menu", "القائمة الرئيسية"],
	"LANGUAGE": ["Language", "اللغة"],
	"MASTER": ["Master volume", "الصوت العام"],
	"MUSIC": ["Music", "الموسيقى"],
	"SFX": ["Sound effects", "المؤثرات"],
	"QUALITY": ["Graphics quality", "جودة الرسوم"],
	"Q_LOW": ["Low", "منخفضة"],
	"Q_MED": ["Medium", "متوسطة"],
	"Q_HIGH": ["High", "عالية"],
	"FOV": ["Field of view", "زاوية الرؤية"],
	"SENS": ["Camera sensitivity", "حساسية الكاميرا"],
	"INVERT_Y": ["Invert vertical look", "عكس النظر العمودي"],
	"SHOW_FPS": ["Show FPS", "إظهار الإطارات"],
	"VIBRATION": ["Vibration", "الاهتزاز"],
	"KMH": ["km/h", "كم/س"],
	"METER": ["m", "م"],
	"SWING": ["SWING", "تأرجح"],
	"JUMP": ["JUMP", "قفز"],
	"NO_ANCHOR": ["No building in range", "لا يوجد مبنى في المتناول"],
	"STORY_0": ["The storm cut the power. Only the rooftops still glow. Hold SWING in the air near tall buildings.", "قطعت العاصفة الكهرباء. الأسطح وحدها ما زالت مضيئة. اضغط مطولًا على «تأرجح» وأنت في الجو قرب الأبراج العالية."],
	"STORY_1": ["The signal is weak. Someone needs help beyond the rings.", "الإشارة ضعيفة. أحدهم يحتاج المساعدة خلف الحلقات."],
	"STORY_2": ["Good. The tower is across the river. Don't fall in.", "جيد. البرج عبر النهر. احذر من السقوط فيه."],
	"M1_TITLE": ["First light", "أول ضوء"],
	"M1_DESC": ["Swing to the glowing beacon on the rooftop.", "تأرجح نحو المنارة المضيئة فوق السطح."],
	"M2_TITLE": ["Through the rings", "عبر الحلقات"],
	"RINGS_LEFT": ["Rings left: %d", "الحلقات المتبقية: %d"],
	"M3_TITLE": ["Across the river", "عبر النهر"],
	"M3_DESC": ["Cross the river and reach the signal tower.", "اعبر النهر ووصل إلى برج الإشارة."],
	"STORY_3": ["Each rooftop orb is a power cell. Collect them all.", "كل كرة فوق السطح خلية طاقة. اجمعها كلها."],
	"ORBS_TITLE": ["Lights on the roofs", "أضواء الأسطح"],
	"ORBS_LEFT": ["Orbs left: %d", "الكرات المتبقية: %d"],
	"STORY_4": ["The generator is failing. Move fast!", "المولّد على وشك الانهيار. أسرع!"],
	"M5_TITLE": ["Beat the clock", "سباق مع الزمن"],
	"TIMER_DESC": ["Reach the beacon in %d s", "صل إلى المنارة خلال %d ثانية"],
	"TIME_UP": ["Time's up. Try again.", "انتهى الوقت. حاول مرة أخرى."],
	"STORY_5": ["Last step: the main generator sits on the tallest tower.", "الخطوة الأخيرة: المولّد الرئيسي فوق أعلى برج."],
	"M6_TITLE": ["Restore the power", "أعد الكهرباء"],
	"M6_DESC": ["Reach the central generator tower.", "اصعد إلى برج المولّد المركزي."],
	"STORY_6": ["Power restored. The city lights up again. To be continued...", "عادت الكهرباء. أضاءت المدينة من جديد. يتبع..."],
	"DONE": ["Part one complete", "اكتمل الجزء الأول"],
	"ALL_DONE": ["You reached the tower. More missions are coming.", "وصلت إلى البرج. المزيد من المهام قادم."],
}

func _ready() -> void:
	_load()
	_build_translations()
	_setup_input()
	_setup_buses()
	apply()

func _build_translations() -> void:
	var en := Translation.new()
	en.locale = "en"
	var ar := Translation.new()
	ar.locale = "ar"
	for key in T:
		en.add_message(key, T[key][0])
		ar.add_message(key, T[key][1])
	TranslationServer.add_translation(en)
	TranslationServer.add_translation(ar)

func _load() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		for k in data:
			data[k] = cf.get_value("s", k, data[k])

func _save() -> void:
	var cf := ConfigFile.new()
	for k in data:
		cf.set_value("s", k, data[k])
	cf.save(PATH)

func set_value(key: String, value: Variant) -> void:
	data[key] = value
	apply()
	_save()
	changed.emit()

func apply() -> void:
	TranslationServer.set_locale(data["lang"])
	_bus_vol("Master", data["master"])
	_bus_vol("Music", data["music"])
	_bus_vol("SFX", data["sfx"])
	var vp := get_tree().root
	var q: int = data["quality"]
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	vp.scaling_3d_scale = [0.7, 0.85, 1.0][q]

func _bus_vol(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))

func _setup_buses() -> void:
	for n in ["Music", "SFX"]:
		if AudioServer.get_bus_index(n) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, n)
			AudioServer.set_bus_send(i, "Master")

func _setup_input() -> void:
	_act("forward", [KEY_W, KEY_UP])
	_act("back", [KEY_S, KEY_DOWN])
	_act("left", [KEY_A, KEY_LEFT])
	_act("right", [KEY_D, KEY_RIGHT])
	_act("jump", [KEY_SPACE])
	_act("sprint", [KEY_SHIFT])
	_act("swing", [KEY_E])
	_act("pause", [KEY_ESCAPE])
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("swing", ev)

func _act(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)

func vibrate(ms: int) -> void:
	if data["vibration"] and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)

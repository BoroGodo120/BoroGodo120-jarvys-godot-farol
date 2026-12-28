extends Node2D
var estado = 0
var score = 0
var vidas = 3
var nivel = 1
var player_pos = Vector2(250, 480)
var player_vel = Vector2.ZERO
var player_no_chao = false
var boss_hp = 100
var boss_max_hp = 100
var boss_pos = Vector2(2100, 380)
var camera_x = 0.0
var anim_timer = 0.0
var touch_esq = false
var touch_dir = false
var touch_pulo = false
var active_touches = {}
var particulas = []
var inimigos = [
	{"pos": Vector2(700, 520), "tipo": 1, "vel": 2.0, "dir": 1},
	{"pos": Vector2(1100, 420), "tipo": 2, "vel": 3.0, "dir": -1},
	{"pos": Vector2(1650, 320), "tipo": 1, "vel": 2.5, "dir": 1},
	{"pos": Vector2(1900, 420), "tipo": 2, "vel": 2.2, "dir": 1}
]
var checkpoints = [Vector2(250, 480), Vector2(900, 350), Vector2(1500, 250)]
var checkpoint_atual = 0
var dialogos_tutorial = [
	"Bem-vindo ao Farol das Mares!",
	"Use os botoes < e > para se mover com cuidado.",
	"Pule sobre os inimigos vermelhos para avancar.",
	"Ative os checkpoints verdes para salvar o progresso.",
	"Derrote o Guardiao no fim da rota para vencer!"
]
var tutorial_idx = 0
var screen_shake = 0.0
var floating_texts = []
func _ready():
	setup_audio_procedural()
	set_process_input(true)
	gerar_particulas_iniciais()
func setup_audio_procedural():
	var player = $AudioStreamPlayer
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = 22050
	generator.buffer_length = 0.8
	player.stream = generator
	player.play()
	var playback = player.get_stream_playback()
	for i in range(4410):
		if playback.can_push_buffer(1):
			playback.push_frame(Vector2.ZERO)
func gerar_particulas_iniciais():
	for i in range(50):
		particulas.append({
			"pos": Vector2(randf() * 2800, randf() * 720),
			"vel": Vector2(randf() * 50 - 25, randf() * -40 - 10),
			"vida": randf() * 2.5 + 1.0,
			"cor": Color(0.7, 0.9, 1.0, randf() * 0.6 + 0.2)
		})
func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			active_touches[event.index] = event.position
			tratar_toque_inicio(event.position)
		else:
			active_touches.erase(event.index)
			tratar_toque_fim()
	elif event is InputEventScreenDrag:
		active_touches[event.index] = event.position
func tratar_toque_inicio(pos):
	var vp = get_viewport_rect().size
	if estado == 0:
		if pos.x > vp.x / 2 - 180 and pos.x < vp.x / 2 + 180:
			if pos.y > 320 and pos.y < 400:
				estado = 2
			elif pos.y > 430 and pos.y < 510:
				estado = 1
				tutorial_idx = 0
			elif pos.y > 540 and pos.y < 620:
				get_tree().quit()
	elif estado == 1:
		if pos.x > vp.x / 2 - 150 and pos.x < vp.x / 2 + 150 and pos.y > 520 and pos.y < 600:
			tutorial_idx += 1
			if tutorial_idx >= dialogos_tutorial.size():
				estado = 0
	elif estado == 3:
		if pos.x > vp.x / 2 - 180 and pos.x < vp.x / 2 + 180:
			if pos.y > 320 and pos.y < 400:
				estado = 2
			elif pos.y > 430 and pos.y < 510:
				resetar_jogo()
				estado = 0
	elif estado == 4 or estado == 5:
		resetar_jogo()
		estado = 0
func tratar_toque_fim():
	pass
func resetar_jogo():
	score = 0
	vidas = 3
	checkpoint_atual = 0
	player_pos = checkpoints[0]
	player_vel = Vector2.ZERO
	boss_hp = boss_max_hp
	floating_texts.clear()
func adicionar_texto_flutuante(texto, pos):
	floating_texts.append({"texto": texto, "pos": pos, "tempo": 1.2})
func _process(delta):
	anim_timer += delta
	var vp = get_viewport_rect().size
	if screen_shake > 0:
		screen_shake -= delta
	for p in particulas:
		p["pos"] += p["vel"] * delta
		p["vida"] -= delta
		if p["vida"] <= 0:
			p["pos"] = Vector2(camera_x + randf() * vp.x, randf() * vp.y)
			p["vida"] = randf() * 2.5 + 1.0
			p["vel"] = Vector2(randf() * 50 - 25, randf() * -40 - 10)
	for ft in floating_texts:
		ft["pos"].y -= 25.0 * delta
		ft["tempo"] -= delta
	floating_texts = floating_texts.filter(func(x): return x["tempo"] > 0)
	if estado == 2:
		touch_esq = false
		touch_dir = false
		touch_pulo = false
		for idx in active_touches:
			var p = active_touches[idx]
			if p.x > vp.x - 90 and p.y < 90:
				estado = 3
				active_touches.clear()
				break
			if p.x < vp.x * 0.35:
				if p.y > vp.y - 200:
					touch_esq = true
			elif p.x > vp.x * 0.35 and p.x < vp.x * 0.65:
				if p.y > vp.y - 200:
					touch_pulo = true
			else:
				if p.y > vp.y - 200:
					touch_dir = true
		var move_speed = 340.0
		if touch_esq:
			player_vel.x = -move_speed
		elif touch_dir:
			player_vel.x = move_speed
		else:
			player_vel.x *= 0.85
		player_vel.y += 1050.0 * delta
		if touch_pulo and player_no_chao:
			player_vel.y = -580.0
			player_no_chao = false
			adicionar_texto_flutuante("PULO!", player_pos + Vector2(0, -40))
		player_pos += player_vel * delta
		var chao_y = 560.0
		if player_pos.y >= chao_y:
			player_pos.y = chao_y
			player_vel.y = 0
			player_no_chao = true
		player_pos.x = clamp(player_pos.x, 50, 2750)
		camera_x = lerp(camera_x, player_pos.x - vp.x / 2.0, 0.1)
		camera_x = clamp(camera_x, 0, 2800 - vp.x)
		for inim in inimigos:
			inim["pos"].x += inim["vel"] * inim["dir"] * delta * 55
			if inim["pos"].x < inim["pos"].x - 180 or inim["pos"].x > inim["pos"].x + 180:
				inim["dir"] *= -1
			if abs(player_pos.x - inim["pos"].x) < 38 and abs(player_pos.y - inim["pos"].y) < 38:
				if player_vel.y > 0 and player_pos.y < inim["pos"].y:
					player_vel.y = -450
					score += 300
					iv_inimigo_derrotado(inim)
					adicionar_texto_flutuante("+300", inim["pos"])
				else:
					vidas -= 1
					score = max(0, score - 150)
					screen_shake = 0.3
					player_pos = checkpoints[checkpoint_atual]
					player_vel = Vector2.ZERO
					var player = $AudioStreamPlayer
					if vidas <= 0:
						estado = 4
		for i in range(checkpoints.size()):
			if abs(player_pos.x - checkpoints[i].x) < 45 and checkpoint_atual < i:
				checkpoint_atual = i
				score += 500
				adicionar_texto_flutuante("CHECKPOINT! +500", checkpoints[i])
		if player_pos.x > 2200:
			if abs(player_pos.x - boss_pos.x) < 60:
				if player_vel.y > 0:
					boss_hp -= 15
					player_vel.y = -500
					screen_shake = 0.2
					score += 200
					adicionar_texto_flutuante("-15 BOSS!", boss_pos)
					if boss_hp <= 0:
						estado = 5
						score += 2000
				else:
					vidas -= 1
					player_pos = checkpoints[checkpoint_atual]
					if vidas <= 0:
						estado = 4
	queue_redraw()
func iv_inimigo_derrotado(inim):
	inim["pos"] = Vector2(-999, -999)
func _draw():
	var vp = get_viewport_rect().size
	var shake_offset = Vector2(randf() * screen_shake * 20 - 10, randf() * screen_shake * 20 - 10) if screen_shake > 0 else Vector2.ZERO
	
	draw_rect(Rect2(camera_x + shake_offset.x, shake_offset.y, vp.x, vp.y), Color(0.04, 0.07, 0.16))
	for p in particulas:
		draw_circle(p["pos"], 2.8, p["cor"])
	draw_rect(Rect2(camera_x + shake_offset.x, 570 + shake_offset.y, vp.x + 300, 150), Color(0.1, 0.32, 0.18))
	draw_rect(Rect2(850 - camera_x + shake_offset.x, 430 + shake_offset.y, 220, 22), Color(0.28, 0.48, 0.38))
	draw_rect(Rect2(1500 - camera_x + shake_offset.x, 340 + shake_offset.y, 240, 22), Color(0.28, 0.48, 0.38))
	draw_rect(Rect2(2000 - camera_x + shake_offset.x, 260 + shake_offset.y, 200, 22), Color(0.28, 0.48, 0.38))
	for inim in inimigos:
		var screen_x = inim["pos"].x - camera_x + shake_offset.x
		if screen_x >= -60 and screen_x <= vp.x + 60:
			draw_rect(Rect2(screen_x - 20, inim["pos"].y - 28 + shake_offset.y, 40, 36), Color(0.92, 0.22, 0.22))
			draw_circle(Vector2(screen_x, inim["pos"].y - 32 + shake_offset.y), 10, Color(1, 0.5, 0.5))
	for i in range(checkpoints.size()):
		var cx = checkpoints[i].x - camera_x + shake_offset.x
		if cx >= -60 and cx <= vp.x + 60:
			draw_rect(Rect2(cx - 12, 510 + shake_offset.y, 24, 60), Color(0.18, 0.82, 0.38))
			draw_circle(Vector2(cx, 510 + shake_offset.y), 14, Color(0.5, 1.0, 0.6))
	if camera_x > 1200:
		var bx = boss_pos.x - camera_x + shake_offset.x
		var by = boss_pos.y + shake_offset.y
		draw_rect(Rect2(bx - 35, by - 50, 70, 100), Color(0.75, 0.1, 0.45))
		draw_rect(Rect2(bx - 45, by - 75, 90, 12), Color(0.2, 0.2, 0.2))
		draw_rect(Rect2(bx - 45, by - 75, 90 * (float(boss_hp) / boss_max_hp), 12), Color(0.95, 0.15, 0.15))
		draw_string(ThemeDB.fallback_font, Vector2(bx - 30, by - 85), "GUARDIAO", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1,1,1))
	var px = player_pos.x - camera_x + shake_offset.x
	var py = player_pos.y + shake_offset.y
	var oscila = sin(anim_timer * 14.0) * 5.0 if abs(player_vel.x) > 10 else 0.0
	draw_circle(Vector2(px, py - 38), 13, Color(1.0, 0.88, 0.75))
	draw_rect(Rect2(px - 10, py - 25, 20, 26), Color(0.08, 0.48, 0.85))
	draw_rect(Rect2(px - 9 + oscila, py + 1, 7, 18), Color(0.05, 0.22, 0.45))
	draw_rect(Rect2(px + 2 - oscila, py + 1, 7, 18), Color(0.05, 0.22, 0.45))
	for ft in floating_texts:
		var fpos = ft["pos"] - Vector2(camera_x, 0) + shake_offset
		draw_string(ThemeDB.fallback_font, fpos, ft["texto"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 0.2))
	if estado == 2 or estado == 3:
		draw_string(ThemeDB.fallback_font, Vector2(35, 50), "VIDAS: " + str(vidas), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1,1,1))
		draw_string(ThemeDB.fallback_font, Vector2(250, 50), "SCORE: " + str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1,1,1))
		draw_rect(Rect2(30, vp.y - 140, 96, 96), Color(0.18, 0.18, 0.25, 0.65))
		draw_string(ThemeDB.fallback_font, Vector2(62, vp.y - 75), "<", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1,1,1))
		draw_rect(Rect2(142, vp.y - 140, 96, 96), Color(0.18, 0.18, 0.25, 0.65))
		draw_string(ThemeDB.fallback_font, Vector2(165, vp.y - 82), "PULO", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1,1,1))
		draw_rect(Rect2(254, vp.y - 140, 96, 96), Color(0.18, 0.18, 0.25, 0.65))
		draw_string(ThemeDB.fallback_font, Vector2(286, vp.y - 75), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1,1,1))
		draw_rect(Rect2(vp.x - 85, 20, 65, 55), Color(0.25, 0.25, 0.35, 0.75))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x - 63, 56), "||", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1,1,1))
	if estado == 0:
		draw_rect(Rect2(0, 0, vp.x, vp.y), Color(0, 0, 0, 0.88))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 210, 180), "FAROL DAS MARES", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(0.85, 0.92, 1.0))
		draw_rect(Rect2(vp.x / 2 - 160, 320, 320, 75), Color(0.18, 0.58, 0.28))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 55, 368), "JOGAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1,1,1))
		draw_rect(Rect2(vp.x / 2 - 160, 430, 320, 75), Color(0.18, 0.38, 0.68))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 95, 478), "COMO JOGAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1,1,1))
		draw_rect(Rect2(vp.x / 2 - 160, 540, 320, 75), Color(0.68, 0.22, 0.22))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 45, 588), "SAIR", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1,1,1))
	if estado == 1:
		draw_rect(Rect2(0, 0, vp.x, vp.y), Color(0, 0, 0, 0.92))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 160, 150), "COMO JOGAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(1,1,1))
		var texto_tut = dialogos_tutorial[tutorial_idx]
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 350, 280), texto_tut, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1))
		draw_rect(Rect2(vp.x / 2 - 160, 520, 320, 75), Color(0.28, 0.58, 0.78))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 60, 568), "PROXIMO", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1,1,1))
	if estado == 3:
		draw_rect(Rect2(0, 0, vp.x, vp.y), Color(0, 0, 0, 0.82))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 110, 200), "PAUSA", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1,1,1))
		draw_rect(Rect2(vp.x / 2 - 160, 320, 320, 75), Color(0.18, 0.58, 0.28))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 85, 368), "CONTINUAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1,1,1))
		draw_rect(Rect2(vp.x / 2 - 160, 430, 320, 75), Color(0.68, 0.22, 0.22))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 65, 478), "MENU", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1,1,1))
	if estado == 4:
		draw_rect(Rect2(0, 0, vp.x, vp.y), Color(0.25, 0.02, 0.02, 0.9))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 170, 260), "GAME OVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color(1,0.25,0.25))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 200, 360), "Toque em qualquer lugar para retornar ao menu", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1,1,1))
	if estado == 5:
		draw_rect(Rect2(0, 0, vp.x, vp.y), Color(0.02, 0.22, 0.32, 0.9))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 180, 240), "VOCE VENCEU!", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color(0.2,1,0.5))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 130, 320), "Score Final: " + str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1,1,1))
		draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2 - 200, 400), "Toque em qualquer lugar para retornar ao menu", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1,1,1))

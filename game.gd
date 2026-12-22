extends Node2D

const L = preload("res://levels.gd")
const M = preload("res://model.gd")
const Hands = preload("res://hands.gd")
const INK = Color("091424")
const PANEL = Color("12243a")
const WHITE = Color("e6f5ff")
const DIM = Color("91a9c2")
const MINT = Color("5df4ca")
const GOLD = Color("ffce69")
const RED = Color("ff8395")
const PALETTE = [MINT,GOLD,Color("ab9aff"),RED,Color("6ac6ff")]
const BUTTONS = [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_START,JOY_BUTTON_Y,JOY_BUTTON_B,JOY_BUTTON_BACK]
const KEYS = [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_ENTER,KEY_R,KEY_E,KEY_Q,KEY_ESCAPE,KEY_Y,KEY_B,KEY_TAB]
var level = 0
var batch
var sample_index
var ports
var choices
var cursor
var moves
var won
var trace
var matches
var lit = []
var revealed
var beam_x
var clock = 0.0
var flash = 0.0
var next_log = 15
var session = Time.get_unix_time_from_system()
const LOG_PATH = "user://sessions.jsonl"
var returning = false
var mode = "campaign"
var visits = {}
var board
var attempt
var submission
var profile = ConfigFile.new()
var tones = []
var scale_tones = []
var player = AudioStreamPlayer.new()
var hand
# A check lights its cases one by one. Only the show waits; the result is known at once.
var parade = -1.0
var parade_stop = 0
const STEP = 0.07

var window_icon: Texture2D

func icon(path: String) -> Texture2D:
	# Running directly from a source archive skips the editor import.
	if FileAccess.file_exists(path + ".import"):
		return load(path)
	return ImageTexture.create_from_image(Image.load_from_file(path))

func _ready():
	if DisplayServer.get_name() != "headless":
		window_icon = icon("res://icon-32.png")
		DisplayServer.set_icon(window_icon.get_image())
	add_child(player)
	player.stream = AudioStreamPolyphonic.new()
	player.play()
	tones = [196,330,440,554,660,880,990,1320].map(func(hz): return tone(hz,16))
	scale_tones = [0,2,4,7,9,12,14,16,19,21,24,26].map(func(step): return tone(330*pow(2,step/12.0),9))
	var status = profile.load("user://best.cfg")
	if status != OK and status != ERR_FILE_NOT_FOUND:
		push_error("Cannot load personal scores")
	returning = solved(L.INDUCTION)
	read_history()
	if profile.get_value("progress","opened",false):
		resume_campaign()
	else:
		hand = Hands.new(self,Hands.OPENING)

func tone(hz,decay):
	var data = PackedByteArray()
	for i in 12000:
		var t = i/32000.0
		var note = sin(TAU*hz*t)+0.3*sin(TAU*hz*2*t)
		data.append(int(65*note*exp(-decay*t)*min(1,t*300)*min(1,(0.375-t)*50)) & 255)
	var sound = AudioStreamWAV.new()
	sound.mix_rate = 32000
	sound.data = data
	return sound

func leave_hand():
	var opening = hand.beats==Hands.OPENING
	hand = null
	if opening:
		profile.set_value("progress","opened",true)
		# Scores on the remade boards count runs instead of edits.
		for n in L.ORBIT:
			var key = str(n)
			if profile.has_section_key("best",key):
				profile.set_value("legacy_edits",key,profile.get_value("best",key))
				profile.erase_section_key("best",key)
		save_profile()
		resume_campaign()

func score():
	return submission if level<L.ORBIT else moves

func save_profile():
	if profile.save("user://best.cfg") != OK:
		push_error("Cannot save progress")

func resume_campaign():
	mode = "campaign"
	var saved = profile.get_value("progress","next",0)
	level = saved if saved is int and saved>=0 and saved<L.TITLES.size() else 0
	enter()

# Before wiring induction, do it once more by hand.
func enter():
	begin()
	if level==L.INDUCTION and not solved(level):
		hand = Hands.new(self,Hands.INTERLUDE)

func solved(n):
	return profile.has_section_key("best",str(n)) or profile.has_section_key("legacy_edits",str(n))

func read_history():
	if not FileAccess.file_exists(LOG_PATH):
		return
	var file = FileAccess.open(LOG_PATH,FileAccess.READ)
	while file and file.get_position()<file.get_length():
		var row = JSON.parse_string(file.get_line())
		if not row is Dictionary or row.get("event")!="attempt" or not row.has("level"):
			continue
		var id = row.get("board","stage-%d"%int(row.level))
		visits[id] = visits.get(id,0)+1

func log_event(event):
	var file = FileAccess.open(LOG_PATH,FileAccess.READ_WRITE if FileAccess.file_exists(LOG_PATH) else FileAccess.WRITE)
	if not file:
		push_error("Cannot open session log")
		return
	file.seek_end()
	if hand:
		file.store_line(JSON.stringify({"session":session,"seconds":clock,"event":event,"hand":hand.kind,"turn":hand.turn+1,"slips":hand.slips}))
		return
	file.store_line(JSON.stringify({"session":session,"seconds":clock,"level":level+1,"event":event,"edits":moves,"case":sample_index+1,
		"board":board,"visit":visits[board],"attempt":attempt,"submission":submission,
		"mode":mode}))

func begin(retry=false):
	if retry:
		attempt += 1
		if level<L.ORBIT:
			unrun()
	else:
		var fresh = mode=="fresh"
		batch = L.fresh_induction() if fresh else L.cases(level)
		board = "stage-%d"%(level+1)
		revealed = false
		if fresh or level>=7:
			board = JSON.stringify(batch)
			while fresh and visits.has(board):
				batch = L.fresh_induction()
				board = JSON.stringify(batch)
		visits[board] = visits.get(board,0)+1
		attempt = 1
	submission = 0
	beam_x = null
	if level>=L.RELAY:
		ports = [0,0,0,0,0] if level in [L.RESIDUAL,L.FINAL] else [0,0,0,0]
		cursor = 0
	elif level==L.ORBIT:
		ports = [0,0]
	else:
		choices = L.FRESH_CHOICES if mode=="fresh" else L.CHOICES[level]
		ports = []
		for options in choices:
			ports.append(options[0])
		cursor = stops()[0]
	moves = 0
	won = false
	sample_index = 0
	flash = 0
	parade = -1.0
	refresh()
	log_event("retry" if retry else "attempt")

func stops():
	return range(6).filter(func(i): return choices[i].size()>1)

# Options lie where they are on the board: places side by side, rows stacked.
const PLACES = [M.TWO,M.BACK,M.SLOT]
const CURTAIN = [M.PAST,M.THROUGH,M.OPEN]
const STACKED = [M.SLOT,M.TOKEN,M.TAG,M.TRACE]

func layout(port):
	for order in [PLACES,CURTAIN,STACKED]:
		if choices[port].all(func(option): return option in order):
			return order.filter(func(option): return option in choices[port])

func places_back(option):
	return maxi(0,[M.SLOT,M.BACK,M.TWO].find(option))

func sideways(port):
	return layout(port)[0] in [M.TWO,M.BACK,M.PAST]

func point(action):
	var order = layout(cursor)
	var at = order.find(ports[cursor])
	var next = clampi(at+(1 if action in [1,3] else -1),0,order.size()-1)
	if (action<2)!=sideways(cursor) or next==at:
		ping(0)
		return
	ports[cursor] = order[next]
	moves += 1
	unrun()
	refresh()
	ping(2+next)

# What a run showed holds only for the wiring that was run.
func unrun():
	revealed = false
	hush()

func hush():
	flash = 0.0
	parade = -1.0

func visible_count():
	return batch.size() if revealed or level<L.ORBIT else 1

func evaluate(sample):
	if level==L.FINAL:
		return M.translate(sample.source,sample.cycle,sample.prompt,ports)
	if level==L.DECODER:
		return L.decoder_pass(sample,ports)
	if level==L.CROSS:
		return L.cross_pass(sample,ports)
	if level==L.ENCODER:
		return L.encoder_pass(sample,ports)
	if level==L.STACK:
		return M.stack(sample.inputs,sample.fitted,ports)
	if level==L.DETECTOR:
		return M.detect(sample.inputs,ports.slice(0,3),-ports[3])
	if level in [L.RELAY,L.RESIDUAL]:
		return L.project(sample,ports)
	return M.steer(sample,ports) if level==L.ORBIT else M.run(sample,ports)

func refresh():
	lit = []
	for i in visible_count():
		var sample = batch[i]
		var result = evaluate(sample)
		if i==sample_index:
			trace = result
		lit.append(L.hit(sample,result))
	matches = lit.count(true)

func ping(i):
	sound(tones[i])

func sing(i):
	sound(scale_tones[i])

func sound(stream):
	if player.playing:
		player.get_stream_playback().play_stream(stream,0,-8)

func _input(event):
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventJoypadButton or event is InputEventKey:
		pad = event is InputEventJoypadButton
	var action = -1
	if event is InputEventJoypadButton:
		action = BUTTONS.find(event.button_index)
	if event is InputEventKey:
		action = KEYS.find(event.keycode)
	if action < 0:
		return
	if action == 8:
		log_event("exit")
		get_tree().quit()
	elif hand:
		if action==11:
			log_event("skip")
			leave_hand()
		else:
			hand.press(action)
			if hand.done:
				leave_hand()
	elif action==4 and parading():
		march(parade_stop*STEP+STEP)
	elif mode!="campaign" and (action==11 or (won and action==4)):
		resume_campaign()
		ping(3)
	elif returning and action in [9,10]:
		mode = "fresh" if action==9 else "classic"
		level = L.INDUCTION
		begin()
		ping(3)
	elif action == 5:
		begin(true)
		ping(1)
	elif action in [6,7] and revealed:
		sample_index = posmod(sample_index+(1 if action == 6 else -1),batch.size())
		refresh()
		ping(2)
	elif won:
		if level>=L.RELAY and action==1:
			begin()
			ping(3)
		elif action == 4:
			level = (level+1)%L.TITLES.size()
			enter()
			ping(3)
	elif level>=L.RELAY and action<4:
		if action>=2:
			cursor = posmod(cursor+(1 if action==3 else -1),ports.size())
			ping(1)
		else:
			var low = 0 if (level==L.RESIDUAL and cursor==4) or (level==L.FINAL and cursor==1) or level==L.DETECTOR or (level==L.DECODER and cursor==0) else -1
			var high = 2 if level==L.DETECTOR and cursor==3 else 1
			var next = clampi(ports[cursor]+action*2-1,low,high)
			if next!=ports[cursor]:
				ports[cursor] = next
				moves += 1
				hush()
				refresh()
				ping(6 if matches==visible_count() else 2+cursor)
	elif level==L.ORBIT and action<4:
		var pair = 0 if action<2 else 1
		var step = 1 if action in [1,2] else -1
		var adjusted = clampi(ports[pair]+step,-3,3)
		if adjusted!=ports[pair]:
			ports[pair] = adjusted
			moves += 1
			hush()
			refresh()
			ping(6 if matches==visible_count() else adjusted+3)
	elif action<4:
		point(action)
	elif action==4 and level<L.ORBIT and cursor!=stops()[-1]:
		cursor = stops()[stops().find(cursor)+1]
		ping(3)
	elif action == 4:
		submission += 1
		revealed = true
		refresh()
		won = matches == batch.size()
		flash = 1.0
		parade = 0.0
		parade_stop = batch.size()
		if won:
			var key = str(level)
			profile.set_value("best",key,min(score(),profile.get_value("best",key,99999)))
			if mode=="campaign":
				profile.set_value("progress","next",(level+1)%L.TITLES.size())
			save_profile()
			log_event("solved")
		else:
			while L.hit(batch[sample_index],trace):
				sample_index = (sample_index+1)%batch.size()
				refresh()
			parade_stop = lit.find(false)
			if level<L.ORBIT:
				cursor = stops()[0]
			log_event("miss")

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		log_event("exit")

func _process(delta):
	clock += delta
	if hand:
		hand.tick(delta)
		if hand.done:
			leave_hand()
	elif parading():
		march(delta)
	else:
		flash = max(0,flash-delta)
	if clock >= next_log:
		log_event("time")
		next_log += 15
	queue_redraw()

func parading():
	return parade>=0 and parade<(parade_stop+1)*STEP

func march(delta):
	var before = int(parade/STEP)
	parade += delta
	for i in range(before,mini(int(parade/STEP),parade_stop+1)):
		if i<parade_stop:
			sing(i%scale_tones.size())
		elif won:
			for k in [5,7,9]:
				sing(k)
		else:
			ping(0)

func box(x,y,w,h,color):
	draw_rect(Rect2(x,y,w,h),color)

func label(x,y,s,size=20,color=WHITE,center=false):
	var font = ThemeDB.fallback_font
	var offset = font.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2 if center else 0
	draw_string(font,Vector2(x-offset,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func gem(x,y,s,r=23):
	var color = PALETTE["ABCDE".find(s)] if s in "ABCDE" else DIM
	var points = PackedVector2Array()
	for i in 6:
		points.append(Vector2(x,y)+Vector2.from_angle(i*TAU/6)*r)
	draw_colored_polygon(points,color)
	draw_colored_polygon([points[3],points[4],points[5],points[0],Vector2(x,y)],Color(1,1,1,0.24))
	label(x,y+r*0.33,s,int(r),INK,true)

func scarab(at,size=1.5):
	draw_set_transform(at,0,Vector2.ONE*size)
	for side in [-1,1]:
		for i in [-1,0,1]:
			draw_line(Vector2(0,i*5),Vector2(side*15,i*8+2*sin(clock*14+i*2+side)),GOLD,2,true)
	draw_circle(Vector2(0,-10),6,GOLD,true,-1,true)
	for side in [-1,1]:
		draw_colored_polygon([Vector2(side,-8),Vector2(side*9,-6),Vector2(side*11,4),Vector2(side*6,13),Vector2(side,15)],
			MINT if side==1 else Color("39b2c8"))
	draw_set_transform(Vector2.ZERO)

func key_hint(at,text):
	box(at.x-20,at.y-20,40,40,WHITE if fmod(clock,1.0)<0.6 else MINT)
	label(at.x,at.y+9,text,24,INK,true)

# Buttons are named for the device last used.
var pad = not Input.get_connected_joypads().is_empty()

func keys_for(text):
	if pad:
		return text
	for pair in [["LB  RB","Q  E"],["A  ","Enter  "],["X  ","R  "],["Back  ","Tab  "],["Start  ","Esc  "]]:
		text = text.replace(pair[0],pair[1])
	return text

func arch(from,to,lift):
	var line = PackedVector2Array()
	for k in 33:
		line.append(from.bezier_interpolate(from-Vector2(0,lift),to-Vector2(0,lift),to,k/32.0))
	return line

func beam(from,to,lift):
	draw_polyline(arch(from,to,lift),Color(MINT,0.8),4,true)

func _draw():
	box(0,0,1280,720,INK)
	if window_icon:
		draw_texture(window_icon,Vector2(39,29))
	label(91,53,"JEWEL BEETLE",23,MINT)
	if hand:
		hand.draw()
		label(994,53,keys_for("Back   Skip          Start   Quit"),18,DIM)
		return
	var stride = 518.0/L.TITLES.size()
	for i in L.TITLES.size():
		box(310+i*stride,40,stride-8,8,MINT if i<level or (i==level and won) else (GOLD if i==level else PANEL))
	# Show a score only once the player has made one.
	if won or level>=4:
		label(842,51,"%s  %02d     PAR  %02d     BEST  %s"%["RUNS" if level<L.ORBIT else "EDITS",score(),L.PAR[level],profile.get_value("best",str(level),"—")],21,GOLD)
	box(36,82,1208,2,PANEL)
	var title = L.TITLES[level]
	if mode!="campaign":
		title = "Fresh induction" if mode=="fresh" else "Classic induction"
	label(38,130,"%02d   %s"%[level+1,title],33)
	label(431,128,L.NAMES[level] if named() else L.GOALS[level],23,WHITE if named() else DIM)
	var sample = batch[sample_index]
	var count = 0 if sample is Dictionary else sample[0].length()
	var probe = null if sample is Dictionary else sample[2]
	var spacing = 730.0/count if count else 0
	box(36,156,850,333,PANEL)
	box(902,156,342,333,PANEL)
	if level==L.FINAL:
		draw_final(sample)
	elif level==L.DECODER:
		draw_decoder(sample)
	elif level==L.CROSS:
		draw_cross(sample)
	elif level==L.ENCODER:
		draw_encoder(sample)
	elif level==L.STACK:
		draw_stack(sample)
	elif level==L.DETECTOR:
		draw_detector(sample)
	elif level in [L.RELAY,L.RESIDUAL]:
		draw_relay(sample,spacing,probe)
	elif level==L.ORBIT:
		draw_orbit(sample,spacing,probe)
	else:
		draw_ports_board(sample,count,spacing,probe)
	draw_lamps()
	if level<L.RELAY:
		label(993,239,"BROUGHT",17,DIM,true)
		label(1150,239,"WANTED",17,DIM,true)
		if concluding():
			gem(993,295,M.symbol(trace[0]),44)
		else:
			draw_circle(Vector2(993,295),42,DIM,false,3,true)
		gem(1150,295,sample[3],44)
		var mass = trace[0]["ABCDE".find(sample[3])]
		var tint = MINT if L.hit(sample,trace) else GOLD
		if shares() and concluding():
			box(928,363,289,10,INK)
			box(928,363,289*mass,10,tint)
			label(1073,406,"%.1f%%   /   98%% required"%(mass*100),20,tint,true)
	var action = "Run" if level>=L.ORBIT or cursor==stops()[-1] else "Next stop"
	if won:
		action = "Next" if level+1<L.TITLES.size() else "Replay"
	var call = "A    "+action
	if won:
		call = "A    Next  /  "+L.TITLES[level+1] if level+1<L.TITLES.size() else "A    Complete!   Replay"
		if level>=L.RELAY:
			action = "New lap" if level+1==L.TITLES.size() else "Next"
			call = "A   "+action+"     →   New deal"
		if mode!="campaign":
			action = "Resume"
			call = "A    Resume campaign"
	var show = won
	var missed = flash>0 and not won
	if parading():
		call = "Running"
		show = false
		missed = false
	elif missed:
		call = "%d of %d lit"%[matches,batch.size()]
	var ready = not won and not missed and revealed and matches==batch.size()
	box(913,428,320,50,MINT if show else RED if missed else Color(MINT,0.35+0.15*sin(clock*6)) if ready else INK)
	label(1073,460,keys_for(call),20,INK if show or missed else WHITE,true)
	if level>=L.RELAY:
		label(38,653,keys_for("↑ ↓   Row      ← →   Adjust      A   %s      X   Retry      %sStart   Quit"%[action,"LB  RB   Case      " if revealed else ""]),22)
	elif level==L.ORBIT:
		draw_controls(action)
	else:
		draw_ports(action)
	if (level or named()) and level<=L.INDUCTION and mode=="campaign" and not returning:
		draw_equation()
	if returning:
		var hint = "Y   Fresh induction       B   Classic induction"
		if mode!="campaign":
			hint += "       Back   Resume campaign"
		label(38,699,keys_for(hint),22,MINT)
	if won and flash>0 and not parading():
		for i in 48:
			var t = 1-flash
			var pos = Vector2(1073,430)+Vector2.from_angle(i*2.4)*(80+i*5)*t+Vector2(0,160*t*t)
			draw_circle(pos,5*flash,PALETTE[i%5])

# Portions of the board wait until the board that needs them.
func open_ports():
	if level>L.INDUCTION or mode!="campaign":
		return range(6)
	return range(6).filter(func(i): return range(level+1).any(func(n): return L.CHOICES[n][i].size()>1))

func shares():
	return level>=4 or (level==3 and won)

func named():
	return won and mode=="campaign" and level<L.NAMES.size() and not parading()

# The beetle reports what it brings at the last stop, and after a run.
func concluding():
	return level>=L.ORBIT or revealed or cursor==stops()[-1]

const PLAIN = {0:"Trace copies",2:"Looks for",3:"Looks along",4:"Brings back",5:"May see"}

func port_name(i):
	var fresh = mode=="campaign" and i in PLAIN and level<=L.INDUCTION and range(level).all(func(n): return L.CHOICES[n][i].size()==1)
	return PLAIN[i] if fresh and not named() else ["Q1 · Trace","V1 · Trace","Query","Key","Value","Mask"][i]

func draw_ports(action):
	var shown = open_ports()
	var width = 1208.0/maxi(shown.size(),4)
	for at in shown.size():
		var i = shown[at]
		var x = 36+at*width
		var focus = cursor==i and not won
		var active = choices[i].size()>1
		box(x,517,width-6,102,GOLD if focus else PANEL)
		label(x+16,548,port_name(i),20,INK if focus else DIM)
		label(x+16,594,M.LABELS[ports[i]],26,INK if focus else (WHITE if active else DIM))
		if active:
			label(x+width-50,580,"↔" if sideways(i) else "↕",26,INK if focus else MINT)
	var hints = "" if won else "← →   Point       " if sideways(cursor) else "↑ ↓   Point       "
	hints += "A   %s       X   Reset       "%action
	if revealed:
		hints += "LB  RB   Row       "
	label(38,654,keys_for(hints+"Start   Quit"),22,WHITE)

# Mark the choices of the current stop on the board itself.
func draw_stop(tops,start,spacing,probe,best,count):
	var glow = Color(WHITE,0.6+0.35*sin(clock*6))
	if cursor==5:
		var edge = start+{M.PAST:probe-0.5,M.THROUGH:probe+0.5,M.OPEN:count-0.5}[ports[5]]*spacing
		box(edge,206,start+(count-0.5)*spacing-edge,270,Color(INK,0.6))
		draw_line(Vector2(edge,206),Vector2(edge,476),glow,5)
		return
	var column = probe if cursor==2 else best
	for option in layout(cursor):
		var chosen = option==ports[cursor]
		var tint = glow if chosen else Color(DIM,0.5)
		var wide = 4 if chosen else 1
		var y = tops.get(option,214)
		if cursor==3:
			var tall = 30 if option==M.SLOT else 92 if tops[M.TOKEN]>270 else 60
			draw_rect(Rect2(start-spacing/2+4,y-tall/2.0,count*spacing-8,tall),tint,false,wide)
			continue
		var back = places_back(option)
		if cursor==0:
			y = tops[ports[1]]
		if cursor==1:
			back = places_back(ports[0])
		if back<=column:
			draw_circle(Vector2(start+(column-back)*spacing,y),44 if tops[M.TOKEN]>270 else 32,tint,false,wide,true)

# One light per row the wiring must serve. Hollow ones stay unseen until the first run.
func draw_lamps():
	var gap = 290.0/batch.size()
	for i in batch.size():
		var at = Vector2(928+gap*(i+0.5),190)
		var known = revealed and i<lit.size() and not (parading() and i>=int(parade/STEP))
		if known:
			draw_circle(at,8,MINT if lit[i] else RED.darkened(0.35),true,-1,true)
		else:
			draw_circle(at,7,DIM,false,2,true)
		if i==sample_index:
			draw_circle(at,12,WHITE,false,2,true)

# The paper's equation fills in as the player earns each part.
func draw_equation():
	var x = 38.0
	for part in L.EQUATION:
		var earned = level>part[1] or (level==part[1] and named())
		label(x,699,part[0],24,MINT if earned else Color(DIM,0.35))
		x += ThemeDB.fallback_font.get_string_size(part[0],HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+9
	if won and not parading():
		label(x+40,699,"Next     "+L.GOALS[level+1],20,GOLD)

func draw_ports_board(sample,count,spacing,probe):
	var tracing = level>=L.INDUCTION
	var early = level<4 and mode=="campaign"
	var tops = {M.TOKEN:285,M.TAG:395} if early else {M.TOKEN:262,M.TAG:332,M.TRACE:400}
	var token = 36 if early else 25
	var tag = 30 if early else 21
	label(48,tops[M.TOKEN]+7,"TOKEN",19)
	label(48,tops[M.TAG]+7,"TAG",19)
	if tracing:
		label(48,407,"TRACE",19)
	if shares():
		label(48,458,"SHARE",19,MINT)
	var start = 145+spacing/2
	var origin = Vector2(start+probe*spacing,196)
	var best = trace[1].find(trace[1].max())
	for i in count:
		var x = start+i*spacing
		var w = trace[1][i]
		var hidden = M.masked(ports[5],probe,i)
		if i==probe:
			box(x-39,206,78,270,Color(GOLD,0.13))
		if w>0.5:
			box(x-37,206,74,270,Color(MINT,0.10))
		if w>0.01:
			draw_polyline(arch(origin,Vector2(x,196),30),Color(MINT,0.35+w*0.63),2+w*3,true)
		if not early:
			label(x,221,"Q · %d"%(i+1) if i==probe else str(i+1),17,GOLD if i==probe else DIM,true)
		gem(x,tops[M.TOKEN],sample[0][i],token)
		gem(x,tops[M.TAG],sample[1][i],tag)
		if tracing:
			gem(x,tops[M.TRACE],M.symbol(trace[2][i][M.TRACE]),20)
		if hidden and level>=4:
			label(x,458,"×",22,DIM,true)
		elif shares():
			label(x,458,"%d%%"%round(w*100),20,MINT if w>0.01 else DIM,true)
	var back = places_back(ports[2])
	draw_arc(Vector2(origin.x-back*spacing,tops.get(ports[2],214)),token+6 if ports[2] in tops else 18,0,TAU,40,GOLD,3,true)
	if not won:
		draw_stop(tops,start,spacing,probe,best,count)
	if trace[1][best]<=0.5:
		return
	var column = start+best*spacing
	draw_arc(Vector2(column,tops.get(ports[3],214)),token+6 if ports[3] in tops else 18,0,TAU,40,MINT,3,true)
	if ports[3]==M.TRACE:
		var from = best-places_back(ports[0])
		if from>=0:
			var src = Vector2(start+from*spacing,tops[ports[1]])
			var dst = Vector2(column,tops[M.TRACE])
			var direction = src.direction_to(dst)
			src += direction*24
			dst -= direction*24
			draw_line(src,dst,GOLD,3,true)
			draw_circle(src.lerp(dst,fmod(clock,1)),6,GOLD)
	if not concluding():
		return
	# The beetle fetches what the value setting names and carries it home.
	var trip = fmod(clock*0.8,1.0)
	var path = arch(Vector2(column,196),origin,30)
	var at = Vector2(column,tops[ports[4]]).lerp(path[0],trip/0.35) if trip<0.35 else path[int((trip-0.35)/0.65*32)]
	gem(at.x,at.y,M.symbol(trace[2][best][ports[4]]),15)
	scarab(at-Vector2(0,22),1.0)

func needle(center,v,pair,r,color):
	var d = M.PHASE+2*pair
	var tip = center+Vector2(v[d],-v[d+1])*r
	draw_line(center,tip,color,3,true)
	draw_circle(tip,4,color,true,-1,true)

func draw_orbit(sample,spacing,probe):
	var start = 145+spacing/2
	var origin = Vector2(start+probe*spacing,178)
	var peak = start+trace[1].find(trace[1].max())*spacing
	if beam_x==null:
		beam_x = peak
	beam_x = lerpf(beam_x,peak,1-exp(-16*get_process_delta_time()))
	var end = Vector2(beam_x,178)
	var path = arch(origin,end,21)
	draw_polyline(path,GOLD,3,true)
	draw_circle(path[int(fmod(clock*1.6,1)*32)],6,WHITE)
	label(52,244,"TOKEN",19)
	label(52,315,"FAST",19,MINT)
	label(52,387,"SLOW",19,PALETTE[4])
	label(52,460,"WEIGHT",19)
	for i in sample[0].length():
		var x = start+i*spacing
		var w = trace[1][i]
		if i==probe:
			box(x-40,182,80,299,Color(GOLD,0.12))
		box(x-39,211,78,270,Color(MINT,w*0.13))
		label(x,203,"Q" if i==probe else str(i+1),20,GOLD if i==probe else DIM,true)
		gem(x,237,sample[0][i],26)
		for pair in 2:
			var center = Vector2(x,308+72*pair)
			draw_arc(center,28,0,TAU,48,INK,4,true)
			needle(center,trace[3],pair,27,GOLD)
			needle(center,trace[2][i][M.SLOT],pair,18,MINT if pair==0 else PALETTE[4])
		box(x-34,426,68,7,INK)
		box(x-34,426,w*68,7,MINT)
		label(x,461,"%d%%"%round(w*100),20,MINT if w>0.01 else DIM,true)
	if trace[1].max()>0.5:
		draw_arc(Vector2(beam_x,237),32+2*sin(clock*6),0,TAU,48,MINT,4,true)

func draw_controls(action):
	for pair in 2:
		var x = 36+pair*608
		box(x,508,600,104,PANEL)
		label(x+20,548,["← →   FAST","↓ ↑   SLOW"][pair],24,MINT if pair==0 else PALETTE[4])
		label(x+20,586,"%.1f rad / slot"%M.RATES[pair],19,DIM)
		for step in range(-3,4):
			var cx = x+380+step*55
			var active = ports[pair]==step
			if active:
				draw_circle(Vector2(cx,560),25,GOLD,true,-1,true)
			label(cx,568,"%+d"%step if step else "0",21,INK if active else WHITE,true)
	label(38,653,keys_for("Align gold Q with both key hands.     A   %s     X   Retry     %sStart   Quit"%[action,"LB  RB   Case     " if revealed else ""]),21)

func projected_gem(x,y,row,r):
	var first = M.symbol(trace[1][0][0])
	var second = M.symbol(trace[1][1][0])
	if ports[2+row]==0 and first!=second:
		gem(x-20,y,first,20)
		gem(x+20,y,second,20)
	else:
		gem(x,y,M.symbol(trace[0][row]),r)

func draw_relay(sample,spacing,probe):
	var start = 145+spacing/2
	box(start+probe*spacing-40,162,80,318,Color(GOLD,0.12))
	for i in sample[0].length():
		label(start+i*spacing,197,"Q" if i==probe else str(i+1),21,GOLD if i==probe else DIM,true)
	label(948,235,"OUT",17,DIM,true)
	label(1042,235,"GOAL",17,DIM,true)
	label(1159,235,"Need 98%",17,DIM,true)
	for h in 2:
		var tint = [MINT,PALETTE[4]][h]
		var y = 263+136*h
		var focus = cursor==h and not won
		var weights = trace[1][h][1]
		box(42,y-51,110,104,GOLD if focus else INK)
		label(97,y-16,["H1 Token","H2 Tag"][h],19,INK if focus else tint,true)
		label(97,y+26,"← %+d →"%ports[h] if ports[h] else "← 0 →",22,INK if focus else WHITE,true)
		for i in weights.size():
			var x = start+i*spacing
			gem(x,y,sample[h][i],29)
			box(x-34,y+46,68,7,INK)
			box(x-34,y+46,68*weights[i],7,tint)
			if weights[i]>0.5:
				draw_arc(Vector2(x,y),36+2*sin(clock*6),0,TAU,48,tint,4,true)
		var out = trace[0][h]
		var target = sample[3][h]
		var mass = out["ABCDE".find(target)]
		var cy = 270+h*61 if level==L.RESIDUAL else 286+h*91
		var radius = 29 if level==L.RESIDUAL else 35
		projected_gem(948,cy,h,radius)
		gem(1042,cy,target,radius)
		box(1100,cy+17,118,7,INK)
		box(1100,cy+17,118*mass,7,MINT if mass>=0.98 else GOLD)
		label(1159,cy+2,"%.1f%%"%(100*mass),24,MINT if mass>=0.98 else GOLD,true)
		var py = (503 if level==L.RESIDUAL else 531)+56*h
		var active = cursor==h+2 and not won
		box(36,py-25,1208,50,PANEL)
		box(36,py-25,200,50,GOLD if active else PANEL)
		label(136,py+8,"Project  %d"%(h+1),22,INK if active else WHITE,true)
		for source in 2:
			var x = 300+source*285
			var color = [MINT,PALETTE[4]][source]
			var weight = L.MIX[ports[2+h]+1][source]
			label(x,py+8,"%.1f × H%d"%[weight,source+1],23,color if weight else DIM,true)
			gem(x+94,py,M.symbol(trace[1][source][0]),23)
			var a = Vector2(x+125,py)
			var b = a+Vector2(78,0)
			draw_line(a,b,color if weight else INK,2+weight*4)
			if weight:
				draw_circle(a.lerp(b,fmod(clock*1.6,1)),5,WHITE)
		label(523,py+8,"+",24)
		label(818,py+8,"=",24)
		projected_gem(881,py,h,25)
		label(1081,py+8,"← H1     Mix     H2 →",23,GOLD if active else DIM,true)

	if level==L.RESIDUAL:
		draw_skip(sample,start+probe*spacing)

func draw_skip(sample,qx):
	var connected = ports[4]==1
	var token = sample[0][sample[2]]
	var tint = MINT if connected else RED
	var focus = cursor==4 and not won
	box(36,588,1208,39,INK)
	box(36,588,295,39,GOLD if focus else INK)
	label(183,615,"Residual   ← Cut   Restore →",21,INK if focus else WHITE,true)
	var start = Vector2(qx,299)
	var corner = Vector2(qx,331)
	var bend = Vector2(885,331)
	var end = Vector2(916,392)
	draw_line(start,corner,tint,4)
	if connected:
		draw_polyline([corner,bend,Vector2(bend.x,end.y),end],tint,4)
		gem(corner.lerp(bend,fmod(clock*0.8,1)).x,331,token,17)
	else:
		draw_dashed_line(corner,bend,RED,3,9)
		draw_dashed_line(bend,Vector2(bend.x,end.y),RED,3,9)
		label(900,401,"×",32,RED,true)
	label(565,615,"Q  +  projected update" if connected else "Skip cut    /    Lost Q token  "+token,22,tint,true)
	label(1060,615,"Residual  /  "+("ON" if connected else "OFF"),21,tint,true)
	gem(948,392,M.symbol(trace[0][2]),29)
	gem(1042,392,sample[3][2],29)
	label(1159,400,"Q kept" if connected else "Lost "+token,22,tint,true)

func draw_detector(sample):
	for row in 4:
		var y = 195+row*59
		var active = cursor==row
		if active:
			box(44,y-26,834,52,Color("233e52"))
			box(44,y-26,5,52,GOLD)
		if row<3:
			gem(87,y,"ABC"[row],22)
			label(160,y+8,"× %d"%ports[row],24,GOLD if active else WHITE,true)
		else:
			label(56,y+8,"Threshold  %d"%ports[3],19,GOLD if active else WHITE)
		if active:
			label(207,y+7,"◀ ▶",16,GOLD,true)
	label(65,454,"Fire",23)
	label(156,454,"Goal",23,DIM)
	var errors = 0
	for i in sample.inputs.size():
		var x = 270+i*81
		for d in 3:
			var y = 195+d*59
			if sample.inputs[i][d]:
				if ports[d]:
					box(x-2,y,4,345-y,PALETTE[d].darkened(0.45))
					draw_circle(Vector2(x,y+fmod(clock*96,345-y)),4,WHITE)
				gem(x,y,"ABC"[d],20)
			else:
				draw_circle(Vector2(x,y),6,INK)
		var score = int(trace[1][i])
		label(x,380,"%+d"%score,24,MINT if score>0 else DIM,true)
		var fire = trace[0][i]>0
		var target = sample.targets[i]
		var color = MINT if fire==target else RED
		if fire!=target:
			errors += 1
		if target:
			draw_circle(Vector2(x,446),31,GOLD,false,3,true)
		draw_circle(Vector2(x,446),20+2*sin(clock*6) if fire else 7,color if fire or target else INK,true,-1,true)
		if fire:
			label(x,453,int(trace[0][i]),20,INK,true)
	label(1073,240,"RETRY  ·  SAME PAIR" if attempt>1 else "REQUIRED PAIR",19,DIM,true)
	var gx = 1030
	for d in 3:
		if sample.required & (1<<d):
			gem(gx,296,"ABC"[d],34)
			gx += 86
	label(1073,305,"+",28,WHITE,true)
	label(1073,373,"%d / 8 columns"%(8-errors),26,RED if errors else MINT,true)
	label(1073,405,"Gold rings mark targets",19,GOLD,true)
	box(36,508,1208,104,PANEL)
	label(60,550,"Fire above threshold",23,MINT)
	label(60,586,"Sum = wired clues + bias     •     Bias = −threshold",21)
	label(625,550,"Feed-forward",23,MINT)
	label(625,586,"Fire = 2 × ReLU(sum)     •     ReLU keeps only positives",21)

func draw_stack(sample):
	label(60,192,"BLOCK",18,DIM)
	label(365,192,"MISSING STEP",18,DIM,true)
	label(558,192,"MEAN",18,DIM,true)
	label(678,192,"SPREAD",18,DIM,true)
	label(800,192,"TOKENS",18,DIM,true)
	var names = ["Center","Off","Scale"]
	for i in 4:
		var y = 235+69*i
		if i==cursor:
			box(44,y-30,834,60,Color("233e52"))
			box(44,y-30,5,60,GOLD)
		var color = GOLD if i==cursor else WHITE
		label(60,y+7,["1   Attention +","1   Feed-fwd +","2   Attention +","2   Feed-fwd +"][i],20)
		for step in range(-1,2):
			var x = 365+step*89
			var selected = step==ports[i]
			if selected:
				box(x-42,y-19,84,38,color)
			label(x,y+7,names[step+1],19,INK if selected else DIM,true)
		var stats = M.moments(trace[i].output[0])
		for d in 2:
			var ok = abs(stats[d]-d)<0.001
			label(558+120*d,y+8,"%.2f"%(float(d) if ok else stats[d]),23,MINT if ok else RED,true)
		for j in 3:
			var ok = L.stable(trace[i].output[j])
			var x = 765+35*j
			draw_circle(Vector2(x,y),14 if ok else 9,MINT if ok else RED)
			if ok:
				label(x,y+6,"✓",17,INK,true)
			if j==0:
				draw_circle(Vector2(x,y),16,WHITE,false,2,true)
		if i<3:
			box(222,y+8,3,51,DIM)
			draw_circle(Vector2(223,y+8+fmod(clock*80,51)),5,GOLD)
	label(1073,234,"TOKEN 1   /   LAYER NORM",19,WHITE,true)
	var stage = trace[cursor]
	var peak = 1.0
	for row in [stage.sums[0],stage.output[0]]:
		for value in row:
			peak = maxf(peak,abs(value))
	box(923,324,300,2,DIM)
	for i in 4:
		for j in 2:
			var row = stage.sums[0] if j==0 else stage.output[0]
			var h = 72*row[i]/peak
			box(943+i*72+j*21,325-maxf(h,0),18,abs(h),[GOLD,MINT][j])
	label(996,415,"Sum",19,GOLD,true)
	label(1140,415,"Output",19,MINT,true)
	box(36,508,1208,104,PANEL)
	var raw = M.moments(stage.sums[0])
	label(60,548,"Center",23,GOLD)
	label(60,585,"Subtract sum’s mean   %.2f"%raw[0],21)
	label(443,548,"Scale",23,GOLD)
	label(443,585,"Divide by sum’s spread   %.2f"%raw[1],21)
	label(850,548,"One step missing per row",23,MINT)
	label(850,585,"Each token uses its own sum",21)

func draw_encoder(sample):
	var wires = L.encoder_wiring(ports)
	var q = sample.probe
	var qx = 302+76*q
	var weights = trace.attention[q]
	var channels = [sample.tokens,sample.tags]
	var blocked = ""
	box(qx-34,166,68,312,Color("413c34"))
	for row in 2:
		label(55,204+row*59,["TOKEN","TAG"][row],19,DIM)
		for i in weights.size():
			gem(302+76*i,197+row*59,channels[row][i],25)
	for row in wires.size():
		var y = 310+row*47
		var active = cursor==row and not won
		box(46,y-22,208,43,GOLD if active else INK)
		label(54,y+7,["Query","Key","Value","Mask"][row],19,INK if active else DIM)
		label(183,y+7,M.LABELS[wires[row]],19,INK if active else WHITE,true)
		if active:
			if ports[row]>-1:
				label(128,y+7,"←",18,INK,true)
			if ports[row]<1:
				label(239,y+7,"→",18,INK,true)
		if row<3:
			for i in weights.size():
				var symbol = channels[wires[row]][i] if wires[row]!=M.SLOT else str(i+1)
				var tint = GOLD if row==0 and i==q else MINT if row>0 and weights[i]>0.01 else DIM
				label(302+76*i,y+7,symbol,22,tint,true)
	box(36,506,1208,105,PANEL)
	label(55,557,"ENCODER",20,GOLD)
	label(55,586,"Self-attention",19,DIM)
	for i in weights.size():
		var x = 302+76*i
		var mass = weights[i]
		if M.masked(wires[3],q,i):
			if M.SLOT not in wires and channels[wires[0]][q]==channels[wires[1]][i] and channels[wires[2]][i] in sample.targets:
				blocked = channels[wires[2]][i]
				draw_circle(Vector2(x,404),19,RED,false,3,true)
			label(x,461,"×",33,RED,true)
			continue
		var color = MINT if mass>0.01 else DIM
		label(x,459,"%.0f%%"%(100*mass),21,color,true)
		box(x-30,469,60,7,INK)
		box(x-30,469,60*mass,7,color)
		if mass>0.01:
			var start = Vector2(x,488)
			var end = Vector2(qx,558)
			draw_line(start,end,Color("387e79"),2+5*mass,true)
			var pos = start.lerp(end,fmod(clock,1.0))
			if wires[2]==M.SLOT:
				draw_circle(pos,6,MINT)
			else:
				gem(pos.x,pos.y,channels[wires[2]][i],17)
	draw_circle(Vector2(qx,558),26,GOLD)
	label(qx,567,"Q",26,INK,true)
	label(1073,552,"Both signals ready" if L.hit(sample,trace) else "Need both signals",21,MINT if L.hit(sample,trace) else GOLD,true)
	if won:
		label(1073,586,"Par met!" if moves==L.PAR[level] else keys_for("X   Retry for par"),21,GOLD,true)
	elif blocked!="" and not L.hit(sample,trace):
		label(1073,586,"%s blocks %s"%[M.LABELS[wires[3]],blocked],21,RED,true)
	else:
		label(1073,586,"49% each to unlock",19,DIM,true)
	label(1073,237,"DECODER INPUT  /  Q",20,WHITE,true)
	for i in 2:
		var x = 1001+144*i
		var target = sample.targets[i]
		var mass = trace.memory[q]["ABCDE".find(target)]
		var color = MINT if mass>=L.SHARE else RED
		gem(x,290,target,32)
		box(x-60,343,120,10,INK)
		box(x-60,343,120*mass,10,color)
		label(x,390,"%.2f%%"%(100*mass),22,color,true)

func draw_cross(sample):
	label(56,192,"DECODER   /   QUERY",20,DIM)
	label(434,192,"ENCODER",20,DIM)
	label(650,192,"WEIGHT",18,DIM,true)
	label(744,192,"KEY",18,DIM,true)
	label(832,192,"VALUE",18,DIM,true)
	for j in trace.memory.size():
		var y = 236+55*j
		var mass = trace.steps[cursor].weights[j]
		if mass>0.01:
			box(594,y-24,277,48,Color("254850"))
		label(650,y+7,"%.1f%%"%(100*mass),19,MINT if mass>0.01 else DIM,true)
		gem(744,y,M.symbol(trace.memory[j][0]))
		gem(832,y,M.symbol(trace.memory[j][1]))
	label(975,232,"OUTPUT",18,DIM,true)
	label(1068,232,"SHARE",18,DIM,true)
	label(1160,232,"TARGET",19,DIM,true)
	for i in trace.steps.size():
		var step = trace.steps[i]
		var y = 248+66*i
		var active = cursor==i
		var tint = GOLD if active else DIM
		box(48,y-29,256,58,GOLD if active else INK)
		label(69,y+7,i+1,21,INK if active else WHITE,true)
		label(185,y+7,["←","½","→"][ports[i]+1],23,INK if active else DIM,true)
		for side in 2:
			var x = 122+127*side
			if ports[i]==2*side-1:
				draw_circle(Vector2(x,y),27,WHITE,false,3,true)
			gem(x,y,[sample.left,sample.right][side][i])
		for j in step.weights.size():
			var mass = step.weights[j]
			if mass<0.01:
				continue
			var start = Vector2(305,y)
			var end = Vector2(594,236+55*j)
			draw_line(start,end,tint if active else Color("43607c"),2+3*mass,true)
			if active:
				var pos = end.lerp(start,fmod(clock,1.0))
				gem(pos.x,pos.y,M.symbol(trace.memory[j][1]),17)
		var target = sample.targets[i]
		var mass = step.output["ABCDE".find(target)]
		var color = MINT if mass>=0.98 else RED
		var oy = 267+43*i
		label(935,oy+7,i+1,19,tint,true)
		gem(985,oy,M.symbol(step.output),21)
		label(1068,oy+7,"%.1f%%"%(100*mass),19,color,true)
		gem(1160,oy,target,21)
		draw_circle(Vector2(1207,oy),6,color)
	box(36,506,1208,105,PANEL)
	label(59,548,"CROSS-ATTENTION    /    STEP %d"%(cursor+1),21,GOLD)
	label(59,585,"Choose a query with ← →    •    ½ blends both queries",21)
	var peak = trace.steps[cursor].weights.find(trace.steps[cursor].weights.max())
	if won:
		label(908,566,"All 24 routed!   •   "+("Par met" if moves==L.PAR[level] else keys_for("X   Retry for par")),24,MINT,true)
	elif ports[cursor]==0:
		label(908,566,"Split signal",25,GOLD,true)
	else:
		label(908,566,"Query %s   →   Key %s   →   Value %s"%[M.symbol(trace.steps[cursor].query),
			M.symbol(trace.memory[peak][0]),M.symbol(trace.memory[peak][1])],23,MINT,true)

func draw_decoder(sample):
	var phase = fmod(clock,4.0)
	var step = int(phase)
	var tape = sample.prompt+trace.tokens
	label(58,195,"SELF-ATTENTION    /    STEP %d"%[step+1],21,GOLD)
	label(501,195,"Read one slot back from Q",20,DIM)
	for i in 6:
		var x = 230+i*112
		var y = 261
		var tint = MINT if i==step else GOLD if i==step+1 else DIM
		if i<=step+1:
			gem(x,y,tape[i],29)
			label(x,326,"%.1f%%"%(100*trace.steps[step].weights[i]),19,tint,true)
		else:
			label(x,y+7,"×" if ports[0] else "LEAK",22,DIM if ports[0] else RED,true)
		if i==step+1:
			draw_circle(Vector2(x,y),34,GOLD,false,3,true)
			label(x+46,y+7,"Q",20,GOLD,true)
		if i<2:
			continue
		var ok = trace.tokens[i-2]==sample.targets[i-2]
		if i==step+2:
			box(x-44,343,88,131,Color("28415a"))
		gem(x,377,trace.tokens[i-2],26)
		label(x+37,418,"=" if ok else "≠",23,MINT if ok else RED,true)
		box(x-24,408,48,4,MINT if ok else RED)
		gem(x,446,sample.targets[i-2],24)
	label(58,269,"INPUT",21)
	label(58,326,"WEIGHT",19,DIM)
	label(58,384,"GENERATED",19)
	label(58,453,"TARGET",19,DIM)
	label(286,385,"2 seeds",20,DIM,true)
	label(286,451,"then feed back ↑",18,DIM,true)
	gem(454+112*step,333-45*(phase-step),trace.tokens[step],17)
	for i in 4:
		var y = 236+i*51
		var active = cursor==i and not won
		box(919,y-23,308,46,GOLD if active else INK)
		var tint = INK if active else WHITE
		if i==0:
			label(934,y+7,"Mask",21,tint)
			label(1123,y+7,"← Through Q" if ports[0] else "Open →",21,tint,true)
		else:
			gem(957,y,"ABC"[i-1],21)
			label(1003,y+7,"→",22,tint,true)
			for j in 3:
				var x = 1053+68*j
				if ports[i]+1==j:
					box(x-25,y-21,50,42,WHITE if active else GOLD)
					label(x,y+8,"ABC"[sample.routes[i-1][j]],24,INK,true)
				else:
					label(x,y+7,"ABC"[sample.routes[i-1][j]],20,tint,true)
	box(36,506,1208,105,PANEL)
	label(58,546,"OUTPUT PROJECTION   /   STEP %d"%(step+1),20,GOLD)
	for i in 3:
		label(58+147*i,583,"%s   %.3f"%["ABC"[i],trace.steps[step].logits[i]],22,WHITE)
	if won:
		label(545,550,"6/6 passed   •   24 letters woven",28,MINT)
		label(545,585,"Par met!   →   New deal" if moves==L.PAR[level] else keys_for("X   Retry for par"),22)
	else:
		var sealed = trace.leak==0.0
		label(545,548,"Future blocked" if sealed else "Replay leaks   •   Mask slots after Q",23,DIM if sealed else RED)
		label(545,584,"Route each input letter to its output.",22)

func draw_final(sample):
	var goal = L.oracle(sample)
	var phase = fmod(clock,4.0)
	var step = int(phase)
	var now = trace.steps[step]
	var peak = now.cross.max()
	var tape = sample.prompt+trace.tokens
	var target_row = goal.steps[step].cross.find(goal.steps[step].cross.max())
	label(56,194,"ENCODER",21,GOLD)
	label(476,194,"DECODER   /   STEP %d"%(step+1),21,GOLD)
	for i in 4:
		var y = 238+i*62
		if now.cross[i]==peak:
			box(49,y-27,382,54,Color("28415a"))
			var wire = PackedVector2Array([Vector2(431,y),Vector2(450,y),Vector2(450,403),Vector2(598+69*step,403)])
			draw_polyline(wire,Color(GOLD,peak),3,true)
			draw_circle(wire[2].lerp(wire[3],phase-step),4,GOLD)
		if i==target_row:
			draw_rect(Rect2(49,y-27,382,54),MINT,false,2)
		gem(81,y,sample.source[i])
		gem(151,y,sample.cycle[i])
		label(209,y+7,"→",24,DIM,true)
		var values = trace.memory[i].slice(8)
		for j in 4:
			var tint = PALETTE[j]
			var x = 254+j*46
			box(x-14,y+6-14*maxf(0,values[j]),28,14*maxf(0,values[j])+2,tint)
			box(x-15,y+5-14*maxf(0,goal.memory[i][8+j]),30,2,WHITE)
			label(x,y+24,"ABCD"[j],18,tint,true)
	label(81,474,"Key",18,DIM,true)
	label(151,474,"Tag",18,DIM,true)
	label(323,474,"Memory",19,DIM,true)
	for i in 6:
		var x = 496+i*69
		if i<=step+1:
			gem(x,242,tape[i],24)
			label(x,294,"%.0f%%"%(100*now.self_weights[i]),19,MINT,true)
		else:
			label(x,249,"×" if ports[1] else "Leak",20,DIM if ports[1] else RED,true)
		if i<2:
			continue
		if i==step+2:
			box(x-30,312,60,157,Color("28415a"))
			gem(x,331-60*(phase-step),trace.tokens[step],16)
		gem(x,357,trace.tokens[i-2],25)
		box(x-21,393,42,4,MINT if trace.tokens[i-2]==goal.tokens[i-2] else RED)
		gem(x,433,goal.tokens[i-2],25)
	label(474,365,"OUT",21)
	label(474,441,"GOAL",21,DIM)
	var options = [["Key→Tag","Even","Tag→Key"],["","Open","Causal"],["Back 1","Flat","Here"],["Key","Flat","Tag"],["−1","Same","+1"]]
	for i in 5:
		var y = 228+i*43
		var focus = cursor==i and not won
		var tint = INK if focus else WHITE
		box(917,y-20,311,40,GOLD if focus else INK)
		label(929,y+7,["Head mix","Mask","Self","Cross","Shift"][i],20,tint)
		label(1143,y+7,options[i][ports[i]+1],19,tint,true)
		if focus:
			label(1064,y+7,"◀" if ports[i]>(0 if i==1 else -1) else "",18,tint)
			label(1204,y+7,"▶" if ports[i]<1 else "",18,tint)
	box(36,506,1208,105,PANEL)
	label(55,544,"LOGITS   /   STEP %d"%(step+1),20,GOLD)
	for i in 4:
		label(55+i*120,585,"%s  %.2f"%["ABCD"[i],now.logits[i]],20,PALETTE[i])
	var clues = ["Head mix   /   Match bars to white marks.",
		"Mask   /   Seal the future on replay.","Self   /   Read one slot back from the last input.",
		"Cross   /   Route the blue row to the mint outline.","Shift   /   Rotate around ABCD to the goal."]
	var feedback = first_difference(goal)
	label(542,544,feedback if not won else "24 letters verified   •   Both stacks match",23,MINT if won or feedback=="Both stacks match" else GOLD)
	var victory = "Par met!   →   New deal" if moves==L.PAR[level] else keys_for("X   Retry for par")
	label(542,584,victory if won else clues[cursor],21)

func first_difference(goal):
	if not L.Ref.agrees(trace.memory,goal.memory):
		return "Encoder memory differs"
	if trace.leak>0:
		return "Mask leaks future tokens on replay"
	for i in goal.steps.size():
		var actual = trace.steps[i]
		var target = goal.steps[i]
		if not L.Ref.agrees(actual.state,target.state):
			return "Decoder history differs"
		if not L.Ref.agrees(actual.cross,target.cross):
			return "Cross-attention differs"
		if not L.Ref.agrees(actual.logits,target.logits):
			return "Output projection differs"
	return "Both stacks match"

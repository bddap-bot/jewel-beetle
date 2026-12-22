extends RefCounted

# The player aims by hand what the boards later aim by wiring.
const WORDS = [["Dr Zorp met Luma Finch . Dr","Zorp"],["paid Luma","Finch"]]
const NEXT = [["A B C A B","C"],["","A"],["","B"],["","C"],["E D A","B"],["E","D"]]
const RECALL = [["E A D B C A","D"],["E","A"],["B","C"]]
const OPENING = [["words",WORDS],["next",NEXT],["flood",[]]]
const INTERLUDE = [["recall",RECALL]]
const TITLES = {"words":"You are the language model. Pick the next word.",
	"next":"Same job, words hidden. What comes next?",
	"recall":"Last time this gem came by, what followed it?",
	"flood":"Half the trick is finding the same gem."}
const WINDOW = 10
const CROWD = 24
const TAKE = 0.3
const BEAT = 0.13

var g
var beats
var beat = -1
var kind
var rounds
var turn
var row
var answer
var aim
var slips
var caught
var waiting
var peak = 0
var pause
var played = 0.0
var scroll = 0.0
var spill = 0.0
var fly = {}
var moved = false
var taken = false
var done = false
var crowd = RandomNumberGenerator.new()

func _init(game,list):
	g = game
	beats = list
	crowd.seed = 5
	next_beat()

func next_beat():
	beat += 1
	pause = 0.0
	if beat==beats.size():
		done = true
		return
	kind = beats[beat][0]
	rounds = beats[beat][1]
	turn = 0
	row = []
	caught = []
	waiting = 1
	fly = {}
	deal()

func deal():
	slips = 0
	if kind=="flood":
		row = []
		var letters = ["A","B","C","D","E"]
		while letters:
			row.append(letters.pop_at(crowd.randi_range(0,letters.size()-1)))
		answer = row[crowd.randi_range(0,3)]
	else:
		row += Array(rounds[turn][0].split(" ",false))
		answer = rounds[turn][1]
	# In a growing row, holding still keeps the same distance back.
	# That works until the pattern breaks.
	if kind=="flood" or turn==0:
		aim = row.size()-1

func first():
	return maxi(0,row.size()-WINDOW)

func overwhelmed():
	return kind=="flood" and peak>=CROWD/2

func press(action):
	if pause>0:
		if action==4 and played>0.5:
			next_beat()
	elif action<2:
		var before = aim
		aim = clampi(aim+action*2-1,first(),row.size()-1)
		moved = true
		g.ping(1 if aim!=before else 0)
	elif action==2 and overwhelmed():
		next_beat()
		g.ping(6)
	elif action==4:
		take()

func take():
	var symbol = row[aim]
	var right = symbol==answer
	taken = true
	fly = {"from":spot(aim),"to":socket(),"symbol":symbol,"right":right,"age":0.0}
	g.log_event("catch" if right else "slip")
	if not right:
		slips += 1
		g.ping(0)
		return
	caught.append(symbol)
	g.sing(note(symbol))
	turn += 1
	if kind=="flood":
		waiting = maxi(1,waiting-1)
		deal()
		return
	if row.size()>=WINDOW:
		scroll = 1.0
	row.append(symbol)
	aim += 1
	if turn==rounds.size():
		pause = 1.0+BEAT*row.size() if kind=="next" else 3.5 if kind=="words" else 1.5
		played = 0.0
	else:
		deal()
	aim = maxi(aim,first())

func tick(delta):
	scroll *= exp(-12*delta)
	if fly:
		fly.age += delta
		if fly.age>TAKE+(0.0 if fly.right else 0.4):
			fly = {}
	if kind=="flood":
		spill += delta
		# Quicker hands meet a quicker crowd.
		var gap = maxf(0.2,0.7-0.1*caught.size())
		if spill>gap:
			spill -= gap
			waiting = mini(CROWD,waiting+1)
			peak = maxi(peak,waiting)
	if pause>0:
		var before = ringing()
		played += delta
		if ringing()!=before and ringing()<row.size():
			g.sing(note(row[ringing()]))
		if played>pause:
			next_beat()

# The finished row plays back as a tune.
func ringing():
	return int((played-0.4)/BEAT) if pause>0 and kind=="next" and played>=0.4 else -1

func note(symbol):
	return caught.size() if kind=="words" else "ABCDE".find(symbol)

func spacing():
	return 138.0 if kind=="flood" else 108.0

func spot(i):
	var left = 640-spacing()*mini(row.size(),WINDOW)/2.0
	return Vector2(left+(i-first()+scroll)*spacing(),300 if kind=="flood" else 350)

func socket():
	return spot(row.size())+Vector2(0,130 if kind=="flood" else 0)

func token(at,symbol,r):
	if kind!="words":
		g.gem(at.x,at.y,symbol,r)
	elif r<20:
		g.draw_circle(at,13,g.MINT,true,-1,true)
	else:
		g.box(at.x-50,at.y-28,100,56,g.PANEL.lightened(0.12))
		g.label(at.x,at.y+9,symbol,25,g.WHITE,true)

func draw():
	var title = TITLES[kind]
	if overwhelmed():
		title = "Too many. Wire the beetle to look by itself."
	elif pause>0 and kind=="words":
		title = "A language model writes like this, one word at a time."
	g.label(640,155 if kind=="flood" else 190,title,34,g.WHITE,true)
	for i in rounds.size():
		var at = Vector2(640+(i-(rounds.size()-1)/2.0)*46,620)
		if i<caught.size():
			token(at,caught[i],17)
		else:
			g.draw_circle(at,13,g.PANEL.lightened(0.12),false,3,true)
	var flood = kind=="flood"
	var radius = 44 if flood else 38
	var asker = spot(row.size() if flood else row.size()-1)
	if pause<=0:
		g.box(asker.x-spacing()*0.47,asker.y-62,spacing()*0.94,254 if flood else 124,Color(g.GOLD,0.13))
	for i in range(first(),row.size()):
		var landing = fly and fly.right and not flood and i==row.size()-1-dealt_since() and fly.age<TAKE
		if not landing:
			var up = 14 if i==ringing() else 0
			token(spot(i)-Vector2(0,up),row[i],radius+up*0.4)
	if pause<=0:
		draw_question(asker,radius,flood)
	draw_flight()

# Gems dealt after the caught one, which is still in the air.
func dealt_since():
	return 0 if turn==rounds.size() else rounds[turn][0].split(" ",false).size()

func draw_question(asker,radius,flood):
	var goal = socket()
	g.draw_circle(goal,radius-2+2*sin(g.clock*5),g.GOLD,false,3,true)
	if flood:
		token(asker,answer,radius)
		g.draw_arc(asker,radius+9,0,TAU,48,g.GOLD,3,true)
		draw_crowd()
	else:
		g.label(goal.x,goal.y+13,"?",36,g.GOLD,true)
		hint(radius)
	var lift = Vector2(0,-radius-12)
	g.beam(asker+lift,spot(aim)+lift,46)
	g.scarab(spot(aim)+lift)
	var under = spot(aim)+Vector2(0,radius+38)
	if not moved:
		g.key_hint(under-Vector2(26,0),"◀")
		g.key_hint(under+Vector2(26,0),"▶")
	elif not taken:
		g.key_hint(under,"A" if g.pad else "↵")

# After two slips, where the last gem was seen before.
func twin_of_last():
	return -1 if slips<2 else row.rfind(row[-1],row.size()-2)

func hint(radius):
	var last = row.size()-1
	var twin = twin_of_last()
	if twin<0:
		return
	for i in [last,twin]:
		g.draw_arc(spot(i),radius+8+3*sin(g.clock*8),0,TAU,48,g.GOLD,4,true)
	if slips>2:
		var from = spot(twin)+Vector2(0,radius+16)
		var to = spot(twin+1)+Vector2(0,radius+16)
		g.draw_line(from,to,g.GOLD,4,true)
		g.draw_circle(from.lerp(to,fmod(g.clock*1.5,1)),7,g.GOLD)

func draw_flight():
	if not fly:
		return
	var t = smoothstep(0,TAKE,fly.age)
	var up = Vector2(0,-120)
	var at = fly.from.bezier_interpolate(fly.from+up,fly.to+up,fly.to,t)
	var fall = maxf(0,fly.age-TAKE)
	at.y += 900*fall*fall
	token(at,fly.symbol,34)
	if fly.age<TAKE:
		g.scarab(at-Vector2(0,40))
	else:
		g.draw_arc(at,40,0,TAU,40,Color(g.RED,maxf(0,1-fall*2.4)),4,true)

func draw_crowd():
	for i in waiting-1:
		var at = Vector2(116+(i%6)*190,540+int(i/6.0)*34)
		for j in 5:
			g.gem(at.x+j*21,at.y,"ABCDE"[(i*3+j*(1+i%4))%5],9)
		g.draw_circle(at+Vector2(112,0),10,g.GOLD,false,2,true)
	if overwhelmed():
		g.key_hint(Vector2(640,205),"▲")

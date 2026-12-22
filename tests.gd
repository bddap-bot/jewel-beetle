extends SceneTree

const M = preload("res://model.gd")
const L = preload("res://levels.gd")
const Hands = preload("res://hands.gd")

func _init():
	seed(117770)
	assert(not L.passes(L.cases(7),[M.SLOT,M.TAG,M.TOKEN,M.TOKEN,M.TOKEN,M.OPEN]))
	seed(27)
	var x = M.rows("ABCDA","BCDEA")
	for mask in [M.PAST,M.THROUGH,M.OPEN]:
		for i in x.size():
			var actual = M.head(x,i,x[i][M.TOKEN],M.TAG,M.TOKEN,mask)
			var limit = [i,i+1,x.size()][mask-M.PAST]
			var ref = M.unit(-1)
			for j in limit:
				ref[j] = exp(9.0) if "ABCDA"[i]=="BCDEA"[j] else 1.0
			var z = ref.reduce(func(a,b): return a+b)
			for j in M.D:
				var expected = ref[j]/z if z else 0.0
				if j==4:
					expected = 0.0
				if j==0 and z:
					expected += ref[4]/z
				assert(abs(actual[0][j]-expected)<1e-10)
				if j<x.size():
					assert(abs(actual[1][j]-(ref[j]/z if z else 0.0))<1e-10)
	print("Reference matches all query rows and masks")
	for n in 8:
		var batch = L.cases(n)
		var wins = L.every(L.CHOICES[n]).filter(func(p): return L.passes(batch,p))
		assert(wins and wins.all(func(p): return p.slice(0,5)==circuit(n).slice(0,5)))
		assert(n==7 or wins.size()==1)
		print("Stage ",n+1," circuits that pass ",wins.size())
	for i in 32:
		var batch = L.cases(7)
		var wiring = circuit(7)
		for sample in batch:
			var first = sample[0].find(sample[0][sample[2]])
			assert(first<sample[2] and sample[1][first+1]==sample[3])
			var result = M.run(sample,wiring)
			assert(result[2][0][M.TRACE].max()==0)
			for j in range(1,result[2].size()):
				assert(result[2][j][M.TRACE]["ABCDE".find(sample[0][j-1])]>0.99)
		assert(L.passes(batch,wiring))
		assert(not L.passes(batch,[M.SLOT,M.TOKEN,M.TOKEN,M.TRACE,M.TAG,M.PAST]))
	for i in 8:
		var batch = L.fresh_induction()
		for sample in batch:
			var at = sample[0].find(sample[0][sample[2]])
			assert(at<4 and sample[3]==sample[0][at+1])
		assert(L.every(L.FRESH_CHOICES).filter(func(p): return L.passes(batch,p))==[circuit(L.INDUCTION)])
	test_orbit()
	test_relay()
	test_residual()
	test_detector()
	test_stack()
	test_encoder()
	test_cross()
	test_decoder()
	test_final()
	test_curve()
	call_deferred("test_return")
	create_timer(0.4).timeout.connect(quit)
	print("256 unseen successor tags recovered")

func circuit(n):
	return L.SOLVED[n] if n<L.SOLVED.size() else [M.BACK,M.TOKEN,M.TOKEN,M.TRACE,M.TAG,M.PAST]

# Point each stop at its answer, then run.
func wire(game,answer):
	for i in game.stops():
		assert(game.cursor==i)
		var order = game.layout(i)
		var steps = order.find(answer[i])-order.find(game.ports[i])
		for k in abs(steps):
			press(game,("R" if steps>0 else "L") if game.sideways(i) else ("D" if steps>0 else "U"))
		press(game,"A")

func test_return():
	if OS.get_environment("JEWEL_TEST")!="1":
		push_error("Run ./build with isolated test data")
		return
	var game = test_opening(launch())
	assert(game.level==0 and not game.hand)
	assert(not game.revealed and not game.named())
	press(game,"DLR")
	assert(game.ports[2]==M.TAG and game.moves==0)
	wire(game,L.SOLVED[0])
	assert(game.won and game.matches==L.ROWS)
	press(game,"A")
	game.free()
	game = launch()
	assert(game.level==1 and not game.hand and not game.returning)
	press(game,"Y")
	assert(game.level==1 and game.mode=="campaign")
	press(game,"A")
	assert(not game.won and game.parade_stop==game.lit.find(false))
	assert(game.parading())
	send(game,"A")
	assert(not game.parading() and game.submission==1)
	assert(game.revealed)
	press(game,"D")
	assert(not game.revealed and game.moves==1 and game.flash==0)
	var at = game.sample_index
	press(game,"E")
	assert(game.sample_index==at)
	press(game,"UAX")
	assert(not game.revealed)
	while game.level<L.ORBIT:
		if game.level==L.INDUCTION:
			assert(game.hand.kind=="recall")
			by_hand(game)
			by_hand(game)
			by_hand(game)
			game.hand.tick(5)
			game._process(0)
			assert(not game.hand and game.layout(0)==[M.TWO,M.BACK,M.SLOT])
		wire(game,circuit(game.level))
		assert(game.won and game.submission==1 and game.score()==L.PAR[game.level])
		press(game,"A")
	assert(game.level==L.ORBIT)
	game.free()
	game = launch()
	assert(game.returning and game.level==L.ORBIT)
	press(game,"B")
	game.free()
	game = launch()
	press(game,"BY")
	var original = game.batch
	assert(game.mode=="fresh" and original!=L.cases(L.INDUCTION))
	press(game,"AAAAX")
	wire(game,circuit(L.INDUCTION))
	assert(game.won and game.batch==original)
	press(game,"Y")
	assert(game.batch!=original)
	press(game,"AAAA")
	wire(game,circuit(L.INDUCTION))
	assert(game.won and game.parading())
	send(game,"A")
	assert(game.mode=="fresh" and not game.parading())
	press(game,"A")
	assert(game.level==L.ORBIT and game.mode=="campaign")
	game.free()
	var log_file = FileAccess.open("user://sessions.jsonl",FileAccess.READ)
	var outcomes = []
	while log_file.get_position()<log_file.get_length():
		var row = JSON.parse_string(log_file.get_line())
		if row.has("hand"):
			continue
		if row.mode=="classic":
			outcomes.append(int(row.visit))
		if row.mode=="fresh" and row.event in ["miss","solved"]:
			outcomes.append([row.event,int(row.attempt),int(row.submission),row.board==JSON.stringify(original)])
	assert(outcomes==[2,3,["miss",1,1,true],["solved",2,1,true],["miss",1,1,false],["solved",1,2,false]])
	print("Return, replay, retry and resubmission distinguished")
	game = launch()
	assert(game.level==L.ORBIT)
	var deal = game.batch
	press(game,"ELLLDD")
	assert(game.sample_index==0 and not game.revealed and game.matches==1)
	press(game,"A")
	assert(not game.won and game.revealed and game.sample_index==1)
	send(game,"R")
	assert(not game.parading() and game.flash==0)
	press(game,"E")
	assert(game.sample_index==2)
	press(game,"XLLDDA")
	assert(game.batch==deal and game.won and game.matches==6)
	assert(game.profile.get_value("best",str(L.ORBIT))==4)
	press(game,"A")
	assert(game.level==L.RELAY)
	deal = game.batch
	press(game,"E")
	assert(not game.revealed and game.sample_index==0)
	press(game,"A")
	assert(game.revealed and not game.won)
	press(game,"E")
	assert(game.sample_index==1)
	press(game,"X")
	assert(game.batch==deal and game.moves==0)
	var answer = relay_answer(deal[0])
	for i in 4:
		press(game,"L" if answer[i]<0 else "R")
		press(game,"D")
	press(game,"A")
	assert(game.won and game.matches==6 and game.profile.get_value("best",str(L.RELAY))==4)
	press(game,"R")
	assert(game.level==L.RELAY and game.batch!=deal and not game.revealed and game.moves==0)
	answer = relay_answer(game.batch[0])
	for step in answer:
		press(game,"LD" if step<0 else "RD")
	var target = game.batch[5][3]
	game.batch[5][3] = ("B" if target[0]=="A" else "A")+target[1]
	press(game,"A")
	assert(not game.won and game.matches==5 and game.sample_index==5)
	game.batch[5][3] = target
	press(game,"AA")
	assert(game.level==L.RESIDUAL)
	deal = game.batch
	for step in relay_answer(deal[0]):
		press(game,"LD" if step<0 else "RD")
	press(game,"A")
	assert(not game.won and game.matches==0 and game.moves==4)
	press(game,"R")
	assert(game.matches==6)
	press(game,"LA")
	assert(not game.won and game.matches==0)
	press(game,"X")
	assert(game.batch==deal and game.revealed)
	for step in relay_answer(deal[0]):
		press(game,"LD" if step<0 else "RD")
	var goal = deal[5][3]
	deal[5][3] = goal.left(2)+("B" if goal[2]=="A" else "A")
	press(game,"RA")
	assert(not game.won and game.matches==5 and game.sample_index==5)
	deal[5][3] = goal
	press(game,"A")
	assert(game.won and game.profile.get_value("best",str(L.RESIDUAL))==5)
	press(game,"R")
	assert(game.batch!=deal and not game.revealed and game.level==L.RESIDUAL)
	for step in relay_answer(game.batch[0]):
		press(game,"LD" if step<0 else "RD")
	press(game,"RAA")
	assert(game.level==L.DETECTOR and not game.revealed)
	deal = game.batch
	press(game,"RDRDRDRRR")
	assert(game.ports==[1,1,1,2] and game.moves==5)
	assert(game.matches==1)
	press(game,"A")
	assert(not game.won and game.matches==1 and game.sample_index==1)
	press(game,"X")
	assert(game.batch==deal)
	press(game,detector_answer(5 if deal[0].required==3 else 3)+"A")
	assert(not game.won and game.matches==1)
	var hidden = deal[game.sample_index]
	var false_alarm = false
	for i in 8:
		if game.trace[0][i]>0 and not hidden.targets[i]:
			false_alarm = true
	assert(false_alarm)
	press(game,"X")
	press(game,detector_answer(deal[0].required))
	var targets = deal[5].targets
	targets[0] = not targets[0]
	press(game,"A")
	assert(not game.won and game.matches==5 and game.sample_index==5)
	targets[0] = not targets[0]
	press(game,"A")
	assert(game.won and game.profile.get_value("best",str(L.DETECTOR))==3)
	press(game,"R")
	assert(game.batch!=deal and not game.revealed)
	press(game,detector_answer(game.batch[0].required)+"AA")
	assert(game.level==L.STACK and not game.revealed)
	deal = game.batch
	var solution = ""
	for step in deal[0].fitted:
		solution += "RD" if step==-1 else "LD"
	press(game,solution.left(6)+"A")
	assert(not game.won and game.matches==0)
	press(game,"X")
	assert(game.batch==deal)
	press(game,solution)
	var last = deal[5].inputs
	deal[5].inputs = [[1.0,1.0,1.0,1.0],[2.0,2.0,2.0,2.0],[3.0,3.0,3.0,3.0]]
	press(game,"A")
	assert(not game.won and game.matches==5 and game.sample_index==5)
	deal[5].inputs = last
	press(game,"A")
	assert(game.won and game.profile.get_value("best",str(L.STACK))==4)
	check_stack(deal[5],game.ports,game.trace)
	press(game,"R")
	assert(game.batch!=deal and not game.revealed)
	for step in game.batch[0].fitted:
		press(game,"RD" if step==-1 else "LD")
	press(game,"AA")
	assert(game.level==L.ENCODER and not game.revealed)
	deal = game.batch
	var path = encoder_answer(deal[0])
	press(game,path.left(6)+"A")
	assert(not game.won and game.matches==0)
	press(game,"X")
	assert(game.batch==deal)
	press(game,path)
	var tokens = deal[5].tokens
	deal[5].tokens = "AAAAAAAA"
	press(game,"A")
	assert(not game.won and game.matches==5 and game.sample_index==5)
	deal[5].tokens = tokens
	press(game,"A")
	assert(game.won and game.profile.get_value("best",str(L.ENCODER))==4)
	press(game,"R")
	assert(game.batch!=deal and not game.revealed)
	press(game,encoder_answer(game.batch[0])+"AA")
	assert(game.level==L.CROSS and not game.revealed)
	deal = game.batch
	path = cross_answer(deal[0])
	press(game,path.left(6)+"A")
	assert(not game.won and game.matches==0)
	press(game,"X"+path)
	var query_left = deal[5].left
	var query_right = deal[5].right
	deal[5].left = query_right
	deal[5].right = query_left
	press(game,"A")
	assert(not game.won and game.matches==5 and game.sample_index==5)
	deal[5].left = query_left
	deal[5].right = query_right
	press(game,"A")
	assert(game.won and game.profile.get_value("best",str(L.CROSS))==4)
	press(game,"R")
	assert(game.batch!=deal and not game.revealed)
	press(game,cross_answer(game.batch[0])+"AA")
	assert(game.level==L.DECODER and not game.revealed)
	deal = game.batch
	path = decoder_answer(deal[0])
	press(game,path.substr(1)+"A")
	assert(game.trace.tokens==deal[0].targets and not game.won and game.matches==0)
	var original_sequence = deal[5].targets
	deal[5].targets = "AAAA"
	press(game,"DRA")
	assert(not game.won and game.matches==5 and game.sample_index==5)
	deal[5].targets = original_sequence
	press(game,"A")
	assert(game.won and game.profile.get_value("best",str(L.DECODER))==4)
	press(game,"R")
	assert(not game.revealed)
	press(game,decoder_answer(game.batch[0])+"AA")
	assert(game.level==L.FINAL and not game.revealed)
	path = final_answer(game.batch[0])
	press(game,path.erase(2,1)+"A")
	assert(not game.won and game.matches==0)
	press(game,"X"+path)
	game.batch[5].shift *= -1
	press(game,"A")
	assert(not game.won and game.matches==5 and game.sample_index==5)
	game.batch[5].shift *= -1
	press(game,"A")
	assert(game.won and game.matches==6 and game.moves==5)
	press(game,"R")
	assert(not game.revealed)
	press(game,final_answer(game.batch[0])+"AA")
	assert(game.level==0)
	game.free()
	print("Campaign, steering miss, retry, best and lap verified")

func launch():
	var game = preload("res://game.gd").new()
	root.add_child(game)
	return game

func by_hand(game):
	var hand = game.hand
	var to = hand.row.rfind(hand.answer)
	while hand.aim!=to:
		press(game,"L" if hand.aim>to else "R")
	press(game,"A")

func test_opening(game):
	var hand = game.hand
	assert(hand.kind=="words" and not game.returning)
	press(game,"LLLLLLLLL")
	assert(hand.aim==0)
	press(game,"A")
	assert(hand.slips==1 and hand.turn==0 and hand.caught.is_empty() and hand.twin_of_last()<0)
	press(game,"A")
	assert(hand.row[hand.twin_of_last()+1]==hand.answer)
	by_hand(game)
	by_hand(game)
	assert(hand.pause>0 and hand.caught==["Zorp","Finch"])
	hand.tick(5)
	assert(hand.kind=="next")
	press(game,"LLAAAA")
	assert(hand.turn==4 and hand.slips==0)
	press(game,"A")
	assert(hand.turn==4 and hand.slips==1)
	for i in 2:
		by_hand(game)
	hand.tick(9)
	assert(hand.kind=="flood" and not hand.overwhelmed())
	press(game,"U")
	assert(not hand.done)
	for i in 3:
		by_hand(game)
	assert(not hand.overwhelmed())
	for i in 30:
		hand.tick(0.3)
	assert(hand.overwhelmed())
	hand.press(2)
	assert(hand.done)
	game.free()
	# Quitting halfway starts the opening again. Back leaves it for good.
	var again = launch()
	assert(again.hand.kind=="words")
	press(again,"K")
	assert(not again.hand)
	# Old edits must not compete with runs on the remade boards.
	for place in [0,2,12]:
		again.profile.erase_section_key("progress","opened")
		again.profile.set_value("progress","next",place)
		again.profile.set_value("best","0",1)
		if place==12:
			again.profile.set_value("best",str(L.INDUCTION),2)
			again.profile.set_value("best",str(L.RELAY),4)
			again.profile.set_value("best",str(L.ORBIT),4)
		again.save_profile()
		if place==12:
			# A restored profile may have no local attempt history.
			assert(DirAccess.rename_absolute("user://sessions.jsonl","user://before_restore.jsonl")==OK)
		again.free()
		again = launch()
		press(again,"K")
		assert(again.level==place and again.returning==(place==12))
		assert(again.profile.get_value("legacy_edits","0")==1 and not again.profile.has_section_key("best","0"))
		again.free()
		again = launch()
		assert(not again.hand and again.level==place)
		if place==0:
			press(again,"A")
			wire(again,L.SOLVED[0])
			assert(again.won and again.profile.get_value("best","0")==2)
			assert(again.profile.get_value("legacy_edits","0")==1)
		if place==12:
			assert(again.profile.get_value("best",str(L.ORBIT))==4)
			assert(again.profile.get_value("legacy_edits",str(L.INDUCTION))==2)
			assert(not again.profile.has_section_key("best",str(L.INDUCTION)))
			assert(again.returning and again.profile.get_value("best",str(L.RELAY))==4)
		again.profile.erase_section("legacy_edits")
	again.profile.erase_section("best")
	again.profile.set_value("progress","next",0)
	again.save_profile()
	again.free()
	game = launch()
	assert(not game.hand and game.level==0)
	return game

# Every stage adds at most one control, and every hand turn has one answer.
func test_curve():
	var known = []
	for n in L.CHOICES.size():
		var added = 0
		for i in 6:
			if L.CHOICES[n][i].size()>1 and i not in known:
				known.append(i)
				added += 1
		assert(added<=1)
	for n in L.SOLVED.size():
		var batch = L.cases(n)
		assert(L.NAMES.size()==L.SOLVED.size() and batch.size()==L.ROWS and batch==L.cases(n) and L.passes(batch,L.SOLVED[n]))
		var start = L.CHOICES[n].map(func(options): return options[0])
		var wirings = L.every(L.CHOICES[n])
		var fits = func(sample): return wirings.filter(func(p): return L.hit(sample,M.run(sample,p))).size()
		assert(not L.hit(batch[0],M.run(batch[0],start)))
		if n in [4,5]:
			var open = batch.filter(func(sample): return not L.hit(sample,M.run(sample,start)))
			assert(fits.call(batch[0])>1 and fits.call(batch[0])==open.map(fits).max())
	for part in [["Q",0],["V",1],["K",2]]:
		assert(part in L.EQUATION and L.NAMES[part[1]].ends_with(", "+part[0]+"."))
	for rounds in [Hands.WORDS,Hands.NEXT,Hands.RECALL]:
		var row = []
		for round in rounds:
			row += Array(round[0].split(" ",false))
			var nexts = range(row.size()-1).filter(func(i): return row[i]==row[-1]).map(func(i): return row[i+1])
			assert(nexts and nexts.all(func(symbol): return symbol==round[1]))
			row.append(round[1])
	print("One new control per stage, one answer per hand turn")

# Lets the lights of the last run finish first.
func press(game,keys):
	for key in keys:
		if game.parading():
			game.march(9)
		send(game,key)

func send(game,keys):
	for key in keys:
		var event = InputEventJoypadButton.new()
		event.button_index = {"K":JOY_BUTTON_BACK,"Y":JOY_BUTTON_Y,"B":JOY_BUTTON_B,"A":JOY_BUTTON_A,"X":JOY_BUTTON_X,
			"L":JOY_BUTTON_DPAD_LEFT,"E":JOY_BUTTON_RIGHT_SHOULDER,"U":JOY_BUTTON_DPAD_UP,"D":JOY_BUTTON_DPAD_DOWN,"R":JOY_BUTTON_DPAD_RIGHT}[key]
		event.pressed = true
		game._input(event)

func test_orbit():
	var seen = {}
	for deal in 16:
		var batch = L.cases(L.ORBIT)
		for sample in batch:
			var tokens = sample[0]
			var probe = sample[2]
			assert(tokens[probe-2]==sample[3])
			seen[tokens] = true
			for fast in range(-3,4):
				for slow in range(-3,4):
					var result = M.steer(sample,[fast,slow])
					var weights = []
					var total = 0.0
					for j in tokens.length():
						var score = cos(probe+fast-j)+cos(0.6*(probe+slow-j))
						weights.append(exp(9.0*score))
						total += weights[j]
					var output = M.unit(-1)
					for j in tokens.length():
						var w = weights[j]/total
						assert(abs(result[1][j]-w)<1e-10)
						output["ABCDE".find(tokens[j])] += w
					for d in M.D:
						assert(abs(result[0][d]-output[d])<1e-10)
		for fast in range(-3,4):
			for slow in range(-3,4):
				var solves = batch.all(func(sample): return L.hit(sample,M.steer(sample,[fast,slow])))
				assert(solves==(fast==-2 and slow==-2))
				if solves:
					assert(abs(fast)+abs(slow)==L.PAR[L.ORBIT])
	assert(seen.size()>80)
	print("49 rotations checked against cosine reference on ",seen.size()," sequences. Unique solution at par 4")

func relay_answer(sample):
	var first = sample[3][0]
	var token_first = sample[0][sample[2]-1]==first or sample[0][sample[2]+1]==first
	var offset = -1 if sample[0][sample[2]-1] in sample[3] else 1
	return [offset,-offset,-1,1] if token_first else [offset,-offset,1,-1]

func test_relay():
	var boundary = [[0.98,0.02],[0.02,0.98]]
	var sample_goal = ["","","","AB"]
	assert(L.hit(sample_goal,[boundary]))
	for row in 2:
		boundary[row][row] = 0.979
		assert(not L.hit(sample_goal,[boundary]))
		boundary[row][row] = 0.98
	var solutions = {}
	for deal in 16:
		var batch = L.cases(L.RELAY)
		var answer = relay_answer(batch[0])
		solutions[str(answer)] = true
		assert(answer==relay_answer(batch[1]))
		for a in range(-1,2):
			for b in range(-1,2):
				for u in range(-1,2):
					for v in range(-1,2):
						var ports = [a,b,u,v]
						var solves = true
						for sample in batch:
							var result = L.project(sample,ports)
							check_projection(sample,ports,result)
							if not L.hit(sample,result):
								solves = false
						assert(solves==(ports==answer))
						if solves:
							assert(abs(a)+abs(b)+abs(u)+abs(v)==L.PAR[L.RELAY])
	assert(solutions.size()==4)
	print("Split relay: 81 settings on 96 cases, both heads required, four solutions across deals at par 4")

func check_projection(sample,ports,result):
	var values = []
	for h in 2:
		var raw = []
		var total = 0.0
		for j in sample[h].length():
			var delta = sample[2]+ports[h]-j
			raw.append(exp(9*(cos(delta)+cos(0.6*delta))))
			total += raw[j]
		var value = M.unit(-1)
		for j in raw.size():
			assert(abs(result[1][h][1][j]-raw[j]/total)<1e-10)
			value["ABCDE".find(sample[h][j])] += raw[j]/total
		for d in 16:
			assert(abs(result[1][h][0][d]-value[d])<1e-10)
		values.append(value)
	for row in 2:
		for d in 16:
			var left = values[0][d]
			var right = values[1][d]
			var expected = [left,(left+right)/2,right][ports[row+2]+1]
			assert(abs(result[0][row][d]-expected)<1e-10)

func test_residual():
	var input = [M.unit(1),M.unit(3),M.unit(0)]
	var update = [M.unit(1),M.unit(2),M.unit(0)]
	var sum = M.residual(input,update)
	assert(sum[0][1]==2 and sum[1][2]==1 and sum[1][3]==1 and sum[2][0]==2)
	assert(input[0][1]==1 and update[0][1]==1)
	for deal in 8:
		var batch = L.cases(L.RESIDUAL)
		var answer = relay_answer(batch[0])+[1]
		for index in 162:
			var ports = []
			var code = index
			for row in 4:
				ports.append(code%3-1)
				code = floori(code/3.0)
			ports.append(code)
			var solves = true
			for sample in batch:
				var result = L.project(sample,ports)
				check_projection(sample,ports,result)
				var token = sample[0][sample[2]]
				assert(sample[3][2]==token)
				for d in M.D:
					assert(result[0][2][d]==(code if d=="ABCDE".find(token) else 0))
				if not L.hit(sample,result):
					solves = false
			assert(solves==(ports==answer))
			if solves:
				assert(ports.reduce(func(total,n): return total+abs(n),0)==L.PAR[L.RESIDUAL])
	print("Lifeline: 162 wirings on 48 cases, only the full residual solves each deal at par 5")

func detector_answer(required):
	return {3:"RDRDDR",5:"RDDRDR",6:"DRDRDR"}[required]

func test_detector():
	var pairs = []
	for trial in 16:
		var batch = L.cases(L.DETECTOR)
		assert(batch.size()==6)
		var sequences = []
		for sample in batch.slice(1):
			assert(sample.inputs not in sequences)
			sequences.append(sample.inputs)
			for mask in 8:
				assert([mask%2,(mask/2)%2,(mask/4)%2] in sample.inputs)
		var pair = batch[0].required
		if pair not in pairs:
			pairs.append(pair)
		var winners = 0
		for a in 2:
			for b in 2:
				for c in 2:
					for threshold in 3:
						var solved = true
						for sample in batch:
							var result = M.detect(sample.inputs,[a,b,c],-threshold)
							var correct = true
							for i in 8:
								var x = sample.inputs[i]
								var total = a*x[0]+b*x[1]+c*x[2]
								var expected = (total-threshold)*2 if total>threshold else 0
								var target = {3:x[0]*x[1],5:x[0]*x[2],6:x[1]*x[2]}[pair]==1
								assert(sample.targets[i]==target)
								assert(result[1][i]==total-threshold and result[0][i]==expected)
								if (expected>0)!=target:
									correct = false
							assert(L.hit(sample,result)==correct)
							if not correct:
								solved = false
						if solved:
							assert(a+2*b+4*c==pair and threshold==1)
							assert(a+b+c+threshold==L.PAR[L.DETECTOR])
							winners += 1
		assert(winners==1)
	assert(pairs.size()==3)
	print("Spark gap: all 24 settings on 96 sequences, one solution per deal at par 3")

func test_stack():
	assert(L.stable([-0.9995,1.0005]))
	assert(not L.stable([-0.998,1.002]))
	assert(not L.stable([-1.002,1.002]))
	var layouts = []
	var sample0 = L.cases(L.STACK)[0]
	var answer = sample0.fitted.map(func(op): return -op)
	var complete = M.stack(sample0.inputs,sample0.fitted,answer)
	assert(not L.hit(sample0,complete.slice(0,3)))
	complete[3].output.pop_back()
	assert(not L.hit(sample0,complete))
	for trial in 8:
		var batch = L.cases(L.STACK)
		if batch[0].fitted not in layouts:
			layouts.append(batch[0].fitted)
		assert(batch.size()==6)
		var seen = []
		for sample in batch:
			assert(sample.inputs not in seen and sample.fitted==batch[0].fitted)
			seen.append(sample.inputs)
		var wins = 0
		for code in 81:
			var ports = [code%3-1,code/3%3-1,code/9%3-1,code/27-1]
			var solved = true
			for sample in batch:
				var actual = M.stack(sample.inputs,sample.fitted,ports)
				check_stack(sample,ports,actual)
				if not L.hit(sample,actual):
					solved = false
			if solved:
				wins += 1
				assert(4-ports.count(0)==L.PAR[L.STACK])
				for i in 4:
					assert(ports[i]==-batch[0].fitted[i])
					for j in 3:
						var broken = M.stack(batch[0].inputs,batch[0].fitted,ports)
						broken[i].output[j][0] += 0.2
						assert(not L.hit(batch[0],broken))
		assert(wins==1)
	assert(layouts.size()>1)
	print("Steady pulse: all 81 settings on 48 sequences, one solution per deal at par 4")

func check_stack(sample,ports,actual):
	var state = sample.inputs
	assert(actual.size()==4)
	for layer in 4:
		var next = []
		for x in state:
			var weights = []
			for key in state:
				weights.append((x[0]*key[0]+x[1]*key[1]+x[2]*key[2]+x[3]*key[3])/2.0)
			var peak = weights.max()
			var w = weights.map(func(a): return exp(a-peak))
			var sum = []
			var j = next.size()
			for d in 4:
				var value = (w[0]*state[0][d]+w[1]*state[1][d]+w[2]*state[2][d])/(w[0]+w[1]+w[2])
				var update = 1+2*value if layer in [0,2] else 1+x[d]+abs(x[d])
				assert(abs(update-actual[layer].update[j][d])<1e-8)
				sum.append(x[d]+update)
				assert(abs(sum[d]-actual[layer].sums[j][d])<1e-8)
			var mean = (sum[0]+sum[1]+sum[2]+sum[3])/4.0
			# Population variance from all unordered pairwise differences.
			var variance = 0.0
			for a in 4:
				for b in a:
					variance += pow(sum[a]-sum[b],2)/16.0
			var row = []
			for d in 4:
				var y = sum[d]
				for op in [sample.fitted[layer],ports[layer]]:
					if op==-1:
						y -= mean
				for op in [sample.fitted[layer],ports[layer]]:
					if op==1:
						y /= sqrt(variance+0.00001)
				assert(abs(y-actual[layer].output[j][d])<1e-8)
				row.append(y)
			next.append(row)
		state = next

func encoder_answer(sample):
	var key = sample.tokens[sample.probe]
	var left = sample.tags.find(key)
	var right = sample.tags.rfind(key)
	if left>=0 and left<sample.probe and right>sample.probe and sample.tags.count(key)==2:
		if [sample.tokens[left],sample.tokens[right]]==sample.targets:
			return "LDRDLDR"
	return "RDLDRDR"

func test_encoder():
	seed(24)
	var distances = [[],[]]
	var layouts = []
	for trial in 8:
		var batch = L.cases(L.ENCODER)
		var answer = encoder_answer(batch[0])
		if answer not in layouts:
			layouts.append(answer)
		assert(batch.size()==6)
		var probes = []
		for sample in batch:
			assert(sample.probe not in probes)
			probes.append(sample.probe)
			var values = sample.tokens if answer[0]=="L" else sample.tags
			var keys = sample.tags if answer[0]=="L" else sample.tokens
			var match_key = values[sample.probe]
			assert(keys.count(match_key)==2)
			var left = keys.find(match_key)
			var right = keys.rfind(match_key)
			assert(left<sample.probe and sample.probe<right)
			distances[0].append(sample.probe-left)
			distances[1].append(right-sample.probe)
			assert(sample.targets==[values[left],values[right]] and values[left]!=values[right])
		var wins = 0
		var previews = 0
		for code in 81:
			var ports = [code%3-1,code/3%3-1,code/9%3-1,code/27-1]
			var solved = true
			for sample in batch:
				var actual = L.encoder_pass(sample,ports)
				check_encoder(sample,ports,actual)
				if sample==batch[0] and L.hit(sample,actual):
					previews += 1
				if not L.hit(sample,actual):
					solved = false
			if solved:
				wins += 1
				assert(4-ports.count(0)==L.PAR[L.ENCODER])
				var sample = batch[0]
				var result = L.encoder_pass(sample,ports)
				for target in sample.targets:
					var d = "ABCDE".find(target)
					result.memory[sample.probe][d] = 0.4899
					assert(not L.hit(sample,result))
					result.memory[sample.probe][d] = 0.49
					assert(L.hit(sample,result))
		assert(wins==1 and previews==1)
	assert(layouts.size()==2)
	for offsets in distances:
		assert(offsets.min()<offsets.max())
	print("Twin currents: 81 wirings on 48 sources, all rows verified, one solution per deal at par 4")

func check_encoder(sample,p,actual):
	var channels = [sample.tokens,"",sample.tags]
	assert(actual.memory.size()==8 and actual.attention.size()==8)
	for i in 8:
		var weights = []
		var total = 0.0
		for j in 8:
			var dot = 0.0
			if p[0]==0 and p[1]==0:
				dot = cos(i-j)+cos(0.6*(i-j))
			elif p[0]!=0 and p[1]!=0:
				dot = float(channels[p[0]+1][i]==channels[p[1]+1][j])
			var weight = exp(9*dot) if p[3]==1 or j<i or (p[3]==0 and j==i) else 0.0
			weights.append(weight)
			total += weight
		var expected = []
		expected.resize(16)
		expected.fill(0.0)
		for j in 8:
			var mass = weights[j]/total if total else 0.0
			assert(abs(actual.attention[i][j]-mass)<1e-9)
			if p[2]==0:
				for k in 2:
					var angle = j*[1.0,0.6][k]
					expected[5+2*k] += mass*cos(angle)
					expected[6+2*k] += mass*sin(angle)
			else:
				expected["ABCDE".find(channels[p[2]+1][j])] += mass
		for d in 16:
			assert(abs(actual.memory[i][d]-expected[d])<1e-9)

func cross_answer(sample):
	var path = ""
	for i in 4:
		var slot = sample.keys_in.find(sample.left[i])
		var value = sample.tags[sample.keys_in.find(sample.tags[slot])]
		path += "LD" if value==sample.targets[i] else "RD"
	return path

func test_cross():
	var paths = []
	for deal in 8:
		var batch = L.cases(L.CROSS)
		var answer = cross_answer(batch[0])
		paths.append(answer)
		var sources = [[],[],[],[]]
		for sample in batch:
			assert(cross_answer(sample)==answer)
			var winners = 0
			for code in 81:
				var ports = []
				for i in 4:
					ports.append(int(code/pow(3,i))%3-1)
				var actual = L.cross_pass(sample,ports)
				check_cross(sample,ports,actual)
				if not L.hit(sample,actual):
					continue
				winners += 1
				var target = "ABCDE".find(sample.targets[3])
				actual.steps[3].output[target] = 0.979
				assert(not L.hit(sample,actual))
				actual.steps[3].output[target] = 0.98
				assert(L.hit(sample,actual))
				assert(4-ports.count(0)==L.PAR[L.CROSS])
				var used = []
				for i in 4:
					var weights = actual.steps[i].weights
					var slot = weights.find(weights.max())
					assert(slot not in used)
					used.append(slot)
					sources[i].append(slot)
			assert(winners==1)
		for slots in sources:
			for slot in 5:
				assert(slot in slots)
	assert(paths.count(paths[0])<paths.size())
	print("Switchboard: 81 settings on 48 cases, four distinct sources, unique par 4")

func check_cross(sample,ports,actual):
	# The encoder has one matching key per row, with logit 9 against four zeros.
	var z = exp(9.0)+4.0
	for i in 4:
		var weights = []
		var total = 0.0
		for key in sample.keys_in:
			var score = 0.0
			if sample.left[i]==key:
				score += 4.5*(1-ports[i])
			if sample.right[i]==key:
				score += 4.5*(1+ports[i])
			weights.append(exp(score))
			total += exp(score)
		var expected = M.unit(-1)
		for j in 5:
			var w = weights[j]/total
			assert(abs(w-actual.steps[i].weights[j])<1e-9)
			for k in 5:
				var inner = exp(9.0) if sample.tags[j]==sample.keys_in[k] else 1.0
				expected["ABCDE".find(sample.tags[k])] += w*inner/z
		for d in 16:
			assert(abs(expected[d]-actual.steps[i].output[d])<1e-9)

func decoder_answer(sample):
	var path = "R"
	var inputs = sample.prompt+sample.targets
	for i in 3:
		var target = sample.targets[inputs.find("ABC"[i])]
		path += "DL" if sample.routes[i][0]=="ABC".find(target) else "DR"
	return path

func test_decoder():
	var open_mass = 0.0
	for i in 4:
		var total = 0.0
		var future = 0.0
		for j in 6:
			var score = exp(9.0*(cos(j-i)+cos(0.6*(j-i))))
			total += score
			if j>i+1:
				future += score
		open_mass += future/total
	var answers = {}
	for deal in 8:
		var batch = L.cases(L.DECODER)
		var prompts = {}
		for sample in batch:
			prompts[sample.prompt] = true
		assert(prompts.size()==6)
		answers[decoder_answer(batch[0])] = true
		var winners = 0
		for code in 54:
			var ports = [code%2,code/2%3-1,code/6%3-1,code/18-1]
			var passed = 0
			for sample in batch:
				var actual = L.decoder_pass(sample,ports)
				var tape = sample.prompt
				for i in 4:
					var step = actual.steps[i]
					var scores = []
					var total = 0.0
					for j in tape.length():
						var delta = j-i
						var w = exp(9.0*(cos(delta)+cos(0.6*delta)))
						scores.append(w)
						total += w
					var logits = [0.0,0.0,0.0]
					for j in tape.length():
						var d = "ABC".find(tape[j])
						logits[sample.routes[d][1+ports[d+1]]] += scores[j]/total
						assert(abs(step.weights[j]-scores[j]/total)<1e-9)
					for d in 3:
						assert(abs(step.logits[d]-logits[d])<1e-9)
					tape += "ABC"[logits.find(logits.max())]
				assert(actual.tokens==tape.substr(2))
				assert(actual.leak==0.0 if ports[0] else abs(actual.leak-open_mass)<1e-13)
				if L.hit(sample,actual):
					passed += 1
			if passed:
				assert(passed==6 and ports.count(0)==0 and L.PAR[L.DECODER]==4)
				winners += 1
		assert(winners==1)
	assert(answers.size()>1)
	for sample in L.cases(L.DECODER):
		var tape = sample.prompt+sample.targets
		for i in range(1,5):
			var prefix = tape.left(i+1)
			var expected = M.predict(M.rows(prefix,prefix),i,M.THROUGH,[1,2,0])
			var exposed = false
			for suffix in ["AAAA","BBBB","CCCC"]:
				var changed = prefix+suffix
				var x = M.rows(changed,changed)
				var actual = M.predict(x,i,M.THROUGH,[1,2,0])
				assert(actual.logits==expected.logits and actual.token==expected.token)
				for j in range(i+1,x.size()):
					assert(actual.weights[j]==0.0)
				if M.predict(x,i,M.OPEN,[1,2,0]).logits!=expected.logits:
					exposed = true
			assert(exposed)
	print("Echo loom: 54 wirings on 48 cases, unique par 4, masked logits invariant under suffix changes")

func final_answer(sample):
	return ("R" if sample.mix>0 else "L")+"DRDLD"+("R" if sample.key>0 else "L")+"D"+("R" if sample.shift>0 else "L")

func test_final():
	var answers = {}
	var leak = 0.0
	for q in range(1,5):
		var total = 0.0
		var future = 0.0
		for j in 6:
			var delta = q-1-j
			var weight = exp(9*(cos(delta)+cos(0.6*delta)))
			total += weight
			if j>q:
				future += weight
		leak += future/total
	for deal in 8:
		var batch = L.cases(L.FINAL)
		var sample = batch[0]
		var goal = L.oracle(sample)
		answers[final_answer(sample)] = true
		var prompts = {}
		for item in batch:
			prompts[item.prompt] = true
			assert(final_answer(item)==final_answer(sample))
		assert(prompts.size()==6)
		var solutions = 0
		for index in 162:
			var ports = [index%3-1,int(index/3)%2,int(index/6)%3-1,int(index/18)%3-1,int(index/54)-1]
			var result = M.translate(sample.source,sample.cycle,sample.prompt,ports)
			if L.hit(sample,result):
				solutions += 1
				assert(ports==[sample.mix,1,-1,sample.key,sample.shift])
				assert(ports.count(0)==0 and L.PAR[L.FINAL]==5)
		assert(solutions==1)
		for item in batch:
			var ports = [item.mix,1,-1,item.key,item.shift]
			var result = M.translate(item.source,item.cycle,item.prompt,ports)
			assert(L.hit(item,result))
			for i in 4:
				var prefix = (item.prompt+result.tokens).left(i+2)
				for suffix in ["AAAA","BBBB","CCCC","DDDD"]:
					var tape = prefix+suffix.left(4-i)
					var replay = M.translate_step(M.rows(tape,tape),i+1,result.memory,ports)
					assert(replay.logits==result.steps[i].logits)
			ports[1] = 0
			var open = M.translate(item.source,item.cycle,item.prompt,ports)
			assert(open.tokens==result.tokens and abs(open.leak-leak)<1e-12 and not L.hit(item,open))
			var a = item.prompt+"AAAA"
			var b = item.prompt+"BBBB"
			assert(M.translate_step(M.rows(a,a),1,result.memory,ports).logits!=M.translate_step(M.rows(b,b),1,result.memory,ports).logits)
		for field in ["forward","reverse"]:
			var fake = goal.duplicate(true)
			fake[field].attention[0][1] += 0.01
			assert(not L.hit(sample,fake))
		var altered = goal.duplicate(true)
		altered.tokens = ""
		assert(not L.hit(sample,altered))
		altered = goal.duplicate(true)
		altered.steps[0].token = ""
		assert(not L.hit(sample,altered))
		for field in ["states","memory"]:
			var fake = goal.duplicate(true)
			fake[field][2][3] += 0.01
			assert(not L.hit(sample,fake))
		for field in ["self_weights","state","cross","merged","output","logits"]:
			var fake = goal.duplicate(true)
			fake.steps[3][field][0] += 0.01
			assert(not L.hit(sample,fake))
	assert(answers.size()>1)
	print("Full circuit: unique par 5 among 162 wirings per preview, 48 oracle matches and suffix checks")

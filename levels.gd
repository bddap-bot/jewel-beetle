extends RefCounted

const M = preload("res://model.gd")
const T = M.TOKEN
const G = M.TAG
const S = M.SLOT
const B = M.BACK
const D = M.TWO
const R = M.TRACE
const P = M.PAST
const C = M.THROUGH
const O = M.OPEN
const ORBIT = 8
const RELAY = 9
const RESIDUAL = 10
const DETECTOR = 11
const STACK = 12
const FINAL = 16
const Ref = preload("res://reference.gd")
const DECODER = 15
const CROSS = 14
const ENCODER = 13
const ENCODER_WIRES = [[T,S,G],[T,S,G],[T,S,G],[P,C,O]]
const SHARE = 0.49
const MIX = [[1.0,0.0],[0.5,0.5],[0.0,1.0]]
const TITLES = ["First contact","Cargo swap","Find the mark","Echo chamber","Future leak","Delay line","Induction","Black box","Twin orbit","Split relay","Lifeline","Spark gap","Steady pulse","Twin currents","Switchboard","Echo loom","Full circuit"]
# Each goal states the problem and leaves the setting to the player.
const GOALS = ["It looks for the wrong gem.","It finds the match and brings back the wrong gem.",
	"The match now hangs in the tag row.","Every stop is wrong. Set all three.",
	"It finds itself, and gems yet to come.","No match to find. Take the gem two places back.",
	"What followed this gem last time? You did this one by hand.","Everything is loose. Bring the tag of what came next.",
	"Pull the token two slots left of Q on every deal.",
	"Aim at opposite neighbors of Q. Project the clues into target order.",
	"Keep Q’s token when you add the two projected clues.",
	"Fire wherever both marked clues appear, even with an extra clue.",
	"Restore mean 0 and spread 1 after every addition.",
	"Encode both target letters at Q. Give each at least 49%.",
	"Match each decoder query to a key. Deliver 98% per target.",
	"Weave four outputs from two seeds. Block all future reads.",
	"Wire both stacks. Match all four letters and every activation."]
const CHOICES = [
	[[S],[T],[G,T],[T],[T],[P]],
	[[S],[T],[T],[T],[T,G],[P]],
	[[S],[T],[G,T],[T,G],[T],[P]],
	[[S],[T],[T,G],[G,T],[T,G],[P]],
	[[S],[T],[T],[T],[T,G],[O,C,P]],
	[[S],[T],[S,B,D],[T,S],[G,T],[P]],
	[[S,D,B],[T],[T],[T,G,R],[T],[P]],
	[[S,B,D],[G,T],[G,T,S],[G,T,S,R],[T,G],[O,C,P]]
]
# Boards before Twin orbit count runs, not edits.
const PAR = [1,1,1,1,1,1,1,1,4,4,5,3,4,4,4,4,5]
const DATA = [
	[["BACDA","DCEAB",4,"A"]],
	[["CEADC","BAEDD",4,"B"],["DBACB","ECAAD",4,"C"]],
	[["BACED","EDBAC",4,"A"],["CBDEA","BDEAC",4,"E"]],
	[["CABED","EDABC",4,"E"],["EDCBA","BEADC",4,"A"]],
	[["BCDAABA","EDAEBBA",4,"E"],["DEABCBA","DABCEAE",5,"C"]],
	[["BDAECE","CBAABD",4,"A"],["ABCEDD","BAABBA",5,"E"],["DEBDC","ACBDC",3,"E"]],
	[["CABDEC","DBCEAD",5,"A"],["EBDACB","DCABEE",5,"D"],["BCDEAD","CEBBCC",5,"E"]]
]

const SOLVED = [[S,T,T,T,T,P],[S,T,T,T,G,P],[S,T,T,G,T,P],[S,T,G,T,G,P],[S,T,T,T,G,P],[S,T,D,S,T,P],[B,T,T,R,T,P]]
const ROWS = 12
# Said once the player has used the thing it names.
const NAMES = ["What it looks for is the query, Q.","What it brings back is the value, V.",
	"What it matches against is the key, K.","Match scores become shares of 100%. That is softmax.",
	"Closed columns are masked. That completes attention.","A place can be a query too.",
	"One look writes the trace, the next reads it: induction."]
const EQUATION = [["softmax",3],["(",3],["Q",0],["K",2],["ᵀ",2],["/ √d",3],["+ mask",4],[")",3],["V",1]]

# A few made rows force the right wiring. Random ones show it holds anywhere.
static func grown(n):
	var rng = RandomNumberGenerator.new()
	rng.seed = n
	var batch = DATA[n].duplicate()
	var width = batch[0][0].length()
	while batch.size()<ROWS:
		var text = ["",""]
		for i in width*2:
			text[i%2] += "ABCDE"[rng.randi_range(0,4)]
		var sample = text+[rng.randi_range(2,width-1),""]
		sample[3] = M.symbol(M.run(sample,SOLVED[n])[0])
		if sample[3]!="·" and sample not in batch and hit(sample,M.run(sample,SOLVED[n])):
			batch.append(sample)
	if n>3:
		lead_with_a_trap(n,batch)
	return batch

# Open on the row that the most wrong wirings also solve, so a lucky fit
# meets its counterexample in the run.
static func lead_with_a_trap(n,batch):
	var start = CHOICES[n].map(func(options): return options[0])
	var wirings = every(CHOICES[n])
	var most = -1
	var lead = 0
	for i in batch.size():
		if hit(batch[i],M.run(batch[i],start)):
			continue
		var fits = wirings.filter(func(p): return hit(batch[i],M.run(batch[i],p))).size()
		if fits>most:
			most = fits
			lead = i
	batch.push_front(batch.pop_at(lead))

static func every(choices):
	var wirings = [[]]
	for options in choices:
		var longer = []
		for p in wirings:
			for option in options:
				longer.append(p+[option])
		wirings = longer
	return wirings

static func orbit_cases():
	var batch = []
	for probe in [2,4,7,3,6,5]:
		var letters = ["A","B","C","D","E"]
		letters.shuffle()
		var target = letters.pop_back()
		var tokens = ""
		for i in 8:
			tokens += target if i==probe-2 else letters.pick_random()
		batch.append([tokens,"AAAAAAAA",probe,target])
	return batch

static func relay_cases():
	var batch = []
	var offset = [-1,1].pick_random()
	var swap = randi()%2
	for probe in [3,1,6,4,2,5]:
		var letters = ["A","B","C","D","E"]
		letters.shuffle()
		var tokens = ""
		var tags = ""
		for i in 8:
			tokens += letters.pick_random()
			tags += letters.pick_random()
		# Disambiguate the four neighbors in both preview and transfer.
		if probe in [3,1]:
			tokens = tokens.substr(0,probe-1)+letters[0]+letters[1]+letters[2]+tokens.substr(probe+2)
			tags = tags.substr(0,probe-1)+letters[3]+letters[1]+letters[4]+tags.substr(probe+2)
		var clues = [tokens[probe+offset],tags[probe-offset]]
		batch.append([tokens,tags,probe,clues[swap]+clues[1-swap]])
	return batch

static func detector_cases():
	var batch = []
	var seen = []
	var required = [3,5,6].pick_random()
	for i in 6:
		var masks = [7,0,1,2,4,0,7,0] if i==0 else range(8)
		masks.shuffle()
		while masks in seen:
			masks.shuffle()
		seen.append(masks)
		var inputs = []
		var targets = []
		for mask in masks:
			inputs.append([mask&1,(mask>>1)&1,(mask>>2)&1])
			targets.append((mask&required)==required)
		batch.append({"inputs":inputs,"required":required,"targets":targets})
	return batch

static func stack_cases():
	var fitted = [-1,-1,1,1]
	fitted.shuffle()
	var batch = []
	for i in 6:
		var inputs = []
		for token in 3:
			var row = [0.0,randf(),1.0,randf_range(2.0,4.0)]
			row.shuffle()
			inputs.append(row)
		batch.append({"inputs":inputs,"fitted":fitted})
	return batch

static func encoder_cases():
	var batch = []
	var swap = randi()%2
	for probe in [3,1,6,2,5,4]:
		var letters = ["A","B","C","D","E"]
		letters.shuffle()
		var left = randi_range(0,probe-1)
		var right = randi_range(probe+1,7)
		# The two target letters also appear as keys. Give them different
		# values so reversing query and key cannot collect both decoys.
		var decoys = [[2,1],[3,4],[1,4],[4,1],[1,0],[4,0]]
		decoys.shuffle()
		var keys = ""
		var values = ""
		for i in 8:
			if i in [left,right]:
				keys += letters[0]
				values += letters[2] if i==left else letters[3]
			else:
				var pair = decoys.pop_back()
				keys += letters[pair[0]]
				values += letters[0] if i==probe else letters[pair[1]]
		var channels = [values,keys]
		batch.append({"tokens":channels[swap],"tags":channels[1-swap],"probe":probe,"targets":[values[left],values[right]]})
	return batch

static func encoder_wiring(ports):
	var wires = []
	for i in ENCODER_WIRES.size():
		wires.append(ENCODER_WIRES[i][ports[i]+1])
	return wires

static func encoder_pass(sample,ports):
	var w = encoder_wiring(ports)
	return M.encode(M.rows(sample.tokens,sample.tags),w[0],w[1],w[2],w[3])

static func cross_cases():
	var batch = []
	var route = [-1,-1,1,1]
	route.shuffle()
	var slots = range(5)
	slots.shuffle()
	for shift in 6:
		var keys = ["A","B","C","D","E"]
		keys.shuffle()
		var cycle = range(5)
		cycle.shuffle()
		var tags = keys.duplicate()
		for j in 5:
			tags[cycle[j]] = keys[cycle[(j+1)%5]]
		var left = ""
		var right = ""
		var targets = ""
		for i in 4:
			var slot = (slots[i]+shift)%5
			var wanted = keys[slot]
			var other = keys[(slot+randi_range(1,4))%5]
			left += wanted if route[i]<0 else other
			right += wanted if route[i]>0 else other
			# Each encoder row reads the tag at the slot named by its own tag.
			targets += tags[keys.find(tags[slot])]
		batch.append({"keys_in":"".join(keys),"tags":"".join(tags),"left":left,"right":right,"targets":targets})
	return batch

static func cross_pass(sample,ports):
	return M.cross_attention(M.rows(sample.keys_in,sample.tags),M.rows(sample.left,sample.right),
		ports.map(func(port): return MIX[port+1]))

static func cases(n):
	if n==FINAL:
		return final_cases()
	if n==DECODER:
		return decoder_cases()
	if n==CROSS:
		return cross_cases()
	if n==ENCODER:
		return encoder_cases()
	if n==STACK:
		return stack_cases()
	if n==DETECTOR:
		return detector_cases()
	if n in [RELAY,RESIDUAL]:
		var batch = relay_cases()
		if n==RESIDUAL:
			for sample in batch:
				sample[3] += sample[0][sample[2]]
		return batch
	if n==ORBIT:
		return orbit_cases()
	if n < DATA.size():
		return grown(n)
	var batch = []
	for i in 8:
		var letters = ["A","B","C","D","E"]
		letters.shuffle()
		var tokens = "".join(letters)
		var at = i%4
		tokens += tokens[at] + tokens[(at+3)%5] + tokens[at]
		# The first four preserve all equalities under relabeling so a lucky draw cannot let a wrong wiring pass.
		var tags = ""
		if i<4:
			for index in [[1,3,2,0,4],[3,2,4,1,0],[2,0,4,1,3],[0,4,1,3,2]][i]:
				tags += letters[index]
		else:
			letters.shuffle()
			tags = "".join(letters)
		tags += tokens.substr(0,3)
		batch.append([tokens,tags,5,tags[at+1]])
	return batch

const INDUCTION = 6
const FRESH_CHOICES = [[D,B,S],[T],[T,G],[G,R,T],[T,G],[P]]

static func fresh_induction():
	var batch = []
	for at in [3,0,2,1]:
		var letters = ["A","B","C","D","E"]
		letters.shuffle()
		var tokens = "".join(letters)
		var tags = tokens.substr(2)+tokens.substr(0,2)
		# Vary the probe tag offset to rule out a second lookup via tags.
		var offset = 3 if at%2 else 4
		batch.append([tokens+tokens[at],tags+tokens[(at+offset)%5],5,tokens[at+1]])
	return batch

static func project(sample,ports):
	var result = M.parallel(sample,ports.slice(0,2),[MIX[ports[2]+1],MIX[ports[3]+1]])
	if ports.size()==5:
		var token = M.unit("ABCDE".find(sample[0][sample[2]]))
		result[0].append(M.unit(-1))
		if ports[4]==1:
			result[0] = M.residual([M.unit(-1),M.unit(-1),token],result[0])
	return result

static func hit(sample,result):
	if sample is Dictionary and sample.has("cycle"):
		return result.leak==0 and Ref.agrees(result,oracle(sample))
	if sample is Dictionary and sample.has("prompt"):
		return result.tokens==sample.targets and result.leak==0.0
	if sample is Dictionary and sample.has("keys_in"):
		for i in sample.targets.length():
			if result.steps[i].output["ABCDE".find(sample.targets[i])]<0.98:
				return false
		return true
	if sample is Dictionary and sample.has("probe"):
		var row = result.memory[sample.probe]
		for target in sample.targets:
			if row["ABCDE".find(target)]<SHARE:
				return false
		return true
	if sample is Dictionary and sample.has("fitted"):
		if result.size()!=sample.fitted.size():
			return false
		for stage in result:
			if stage.output.size()!=sample.inputs.size():
				return false
			for row in stage.output:
				if not stable(row):
					return false
		return true
	if sample is Dictionary:
		for i in sample.targets.size():
			if (result[0][i]>0)!=sample.targets[i]:
				return false
		return true
	if sample[3].length()>1:
		for row in sample[3].length():
			if result[0][row]["ABCDE".find(sample[3][row])]<0.98:
				return false
		return true
	return result[0]["ABCDE".find(sample[3])] >= 0.98

static func passes(batch,p):
	for sample in batch:
		if not hit(sample,M.run(sample,p)):
			return false
	return true

static func stable(row):
	var stats = M.moments(row)
	return abs(stats[0])<0.001 and abs(stats[1]-1.0)<0.001

static func decoder_cases():
	var prompts = ["AB","AC","BA","BC","CA","CB"]
	prompts.shuffle()
	var shift = randi_range(1,2)
	var routes = []
	for i in 3:
		var sides = [(i+1)%3,(i+2)%3]
		sides.shuffle()
		routes.append([sides[0],i,sides[1]])
	var batch = []
	for prompt in prompts:
		var targets = ""
		for letter in prompt:
			targets += "ABC"[("ABC".find(letter)+shift)%3]
		for letter in targets.left(2):
			targets += "ABC"[("ABC".find(letter)+shift)%3]
		batch.append({"prompt":prompt,"routes":routes,"targets":targets})
	return batch

static func decoder_pass(sample,ports):
	var projection = []
	for i in 3:
		projection.append(sample.routes[i][ports[i+1]+1])
	return M.generate(sample.prompt,4,C if ports[0] else O,projection)

static func final_cases():
	var batch = []
	var mix = [-1,1].pick_random()
	var key = [-1,1].pick_random()
	var shift = [-1,1].pick_random()
	var prompts = ["AB","BC","CD","DA","AC","BD"]
	prompts.shuffle()
	var letters = ["A","B","C","D"]
	letters.shuffle()
	for prompt in prompts:
		var cycle = letters.duplicate()
		cycle.shuffle()
		var keys = letters.duplicate()
		keys.shuffle()
		var tags = ""
		for k in keys:
			tags += cycle[(cycle.find(k)+1)%4]
		batch.append({"source":"".join(keys),"cycle":tags,"prompt":letters["ABCD".find(prompt[0])]+letters["ABCD".find(prompt[1])],
			"mix":mix,"key":key,"shift":shift})
	return batch

static func oracle(sample):
	return Ref.run(sample.source,sample.cycle,sample.prompt,sample.mix,sample.key,sample.shift)

extends RefCounted

# Scalar oracle for the final board. Source keys and tags are permutations.
const ABC = "ABCD"

static func norm(values):
	var total = 0.0
	var squares = 0.0
	for x in values:
		total += x
		squares += x*x
	var mean = total/12
	var scale = sqrt(squares/12-mean*mean+0.00001)
	return values.map(func(x): return (x-mean)/scale)

static func block(values):
	return norm(values.map(func(x): return 3*x if x>0 else x))

static func lookup(queries,keys,values):
	var rows = []
	var weights = []
	for q in queries:
		var probs = []
		var vector = []
		for j in 16:
			vector.append(0.0)
		for j in 4:
			var p = (exp(9) if q==keys[j] else 1.0)/(exp(9)+3)
			vector[ABC.find(values[j])] += p
			probs.append(p)
		rows.append(vector)
		weights.append(probs)
	return {"memory":rows,"attention":weights}

static func run(keys,tags,prompt,mix,key_bank,shift):
	var f = lookup(tags,keys,tags)
	var r = lookup(keys,tags,keys)
	var states = []
	var memory = []
	for i in 4:
		var row = []
		for d in 4:
			row.append(float(keys[i]==ABC[d]))
		for d in 4:
			row.append(float(tags[i]==ABC[d]))
		for d in 4:
			var major = f.memory[i][d] if mix>0 else r.memory[i][d]
			row.append((2*major+f.memory[i][d]+r.memory[i][d])/4)
		states.append(norm(row))
		memory.append(block(states[i]))
	var steps = []
	var tape = prompt
	for i in range(1,5):
		var weights = []
		var total = 0.0
		for j in i+1:
			var delta = j-i+1
			var w = exp(9*(cos(delta)+cos(0.6*delta)))
			total += w
			weights.append(w)
		var input = [0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0]
		input[ABC.find(tape[i])] = 1.0
		for j in i+1:
			weights[j] /= total
			input[4+ABC.find(tape[j])] += weights[j]
		var state = norm(input)
		var cross = []
		total = 0.0
		for row in memory:
			var score = 0.0
			for d in 4:
				score += state[4+d]*row[d if key_bank<0 else d+4]
			cross.append(exp(score))
			total += exp(score)
		var merged = state.duplicate()
		for j in 4:
			cross[j] /= total
			for d in range(8,12):
				merged[d] += memory[j][d]*cross[j]
		merged = norm(merged)
		var output = block(merged)
		var logits = [0,0,0,0]
		var winner = 0
		for d in 4:
			logits[(d+shift+4)%4] = output[d+8]
		for d in 4:
			if logits[d]>logits[winner]:
				winner = d
		tape += ABC[winner]
		steps.append({"self_weights":weights,"state":state,"cross":cross,"merged":merged,
			"output":output,"logits":logits,"token":ABC[winner]})
	return {"forward":f,"reverse":r,"states":states,"memory":memory,"steps":steps,
		"tokens":tape.substr(2),"leak":0.0}

static func agrees(actual,expected):
	if expected is float:
		return (actual is float or actual is int) and abs(actual-expected)<1e-8
	if expected is Dictionary or expected is Array:
		if typeof(actual)!=typeof(expected) or actual.size()!=expected.size():
			return false
		for k in expected.keys() if expected is Dictionary else range(expected.size()):
			if expected is Dictionary and not actual.has(k):
				return false
			if not agrees(actual[k],expected[k]):
				return false
		return true
	return actual==expected

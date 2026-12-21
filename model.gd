extends RefCounted

const D = 16
const LABELS = ["Token","Tag","Slot","Slot − 1","Slot − 2","Trace","Past","Through","Open"]
enum { TOKEN, TAG, SLOT, BACK, TWO, TRACE, PAST, THROUGH, OPEN }

static func unit(i):
	var v = Array()
	v.resize(D)
	v.fill(0.0)
	if i >= 0:
		v[i] = 1
	return v

const RATES = [1.0,0.6]
const PHASE = 5

static func position_key(i):
	var key = unit(-1)
	for pair in RATES.size():
		var angle = i*RATES[pair]
		key[PHASE+2*pair] = cos(angle)
		key[PHASE+2*pair+1] = sin(angle)
	return key

static func rotate_key(key,steps):
	var q = key.duplicate()
	for pair in RATES.size():
		var d = PHASE+2*pair
		var angle = steps[pair]*RATES[pair]
		q[d] = key[d]*cos(angle)-key[d+1]*sin(angle)
		q[d+1] = key[d]*sin(angle)+key[d+1]*cos(angle)
	return q

static func rows(tokens, tags):
	var result = []
	for i in tokens.length():
		var key = position_key(i)
		result.append([unit("ABCDE".find(tokens[i])),unit("ABCDE".find(tags[i])),
			key,rotate_key(key,[-1,-1]) if i else unit(-1),
			rotate_key(key,[-2,-2]) if i>=2 else unit(-1)])
	return result

static func masked(mask,i,j):
	return (mask == PAST and j >= i) or (mask == THROUGH and j > i)

static func head(x, i, q, k, v, mask, gain_squared=36.0):
	var w = []
	var peak = -INF
	for j in x.size():
		var score = 0.0
		for d in q.size():
			score += q[d]*x[j][k][d]
		score *= gain_squared/sqrt(q.size())
		if masked(mask,i,j):
			score = -INF
		w.append(score)
		peak = max(peak,score)
	var total = 0.0
	for j in w.size():
		w[j] = exp(w[j]-peak) if peak != -INF else 0.0
		total += w[j]
	var out = []
	out.resize(q.size())
	out.fill(0.0)
	if total:
		for j in w.size():
			w[j] /= total
			for d in q.size():
				out[d] += w[j]*x[j][v][d]
	return [out,w]

static func steer(case,steps):
	var x = rows(case[0],case[1])
	var probe = case[2]
	var query = rotate_key(x[probe][SLOT],steps)
	var result = head(x,probe,query,SLOT,TOKEN,OPEN)
	return [result[0],result[1],x,query]

static func run(case, p):
	var x = rows(case[0],case[1])
	for j in x.size():
		x[j].append(head(x,j,x[j][p[0]],SLOT,p[1],THROUGH)[0] if x[j][p[0]] != unit(-1) else unit(-1))
	var result = head(x,case[2],x[case[2]][p[2]],p[3],p[4],p[5])
	return [result[0],result[1],x]

static func symbol(v):
	var hi = v.max()
	return "ABCDE"[v.find(hi)] if hi > 0.5 and v.find(hi)<5 else "·"

static func parallel(case,offsets,projection):
	var x = rows(case[0],case[1])
	var probe = case[2]
	var heads = []
	for h in 2:
		var query = rotate_key(x[probe][SLOT],[offsets[h],offsets[h]])
		heads.append(head(x,probe,query,SLOT,[TOKEN,TAG][h],OPEN))
	var output = []
	for weights in projection:
		var channel = []
		for d in D:
			channel.append(weights[0]*heads[0][0][d]+weights[1]*heads[1][0][d])
		output.append(channel)
	return [output,heads]

static func residual(input,update):
	var output = update.duplicate(true)
	for row in input.size():
		for d in input[row].size():
			output[row][d] += input[row][d]
	return output

static func detect(inputs,weights,bias):
	var sums = []
	var output = []
	for clues in inputs:
		var total = float(bias)
		for d in weights.size():
			total += clues[d]*weights[d]
		sums.append(total)
		output.append(2.0*maxf(0.0,total))
	return [output,sums]

static func moments(row):
	var mean = row.reduce(func(a,b): return a+b)/float(row.size())
	var variance = 0.0
	for value in row:
		var delta = value-mean
		variance += delta*delta
	return [mean,sqrt(variance/row.size())]

# Both controls use statistics of the original sum. A duplicate
# correction subtracts its mean twice or divides by its spread twice.
static func normalize(row,fitted,patch):
	var stats = moments(row)
	var scale = sqrt(stats[1]*stats[1]+1e-5)
	var output = []
	var steps = [fitted,patch]
	for value in row:
		output.append((value-steps.count(-1)*stats[0])/pow(scale,steps.count(1)))
	return output

static func stack(inputs,fitted,ports):
	var stages = []
	var state = inputs
	for i in ports.size():
		var update = []
		if i%2==0:
			var keys = state.map(func(row): return [row])
			for j in state.size():
				var context = head(keys,j,state[j],0,0,OPEN,1.0)[0]
				update.append(context.map(func(x): return 2.0*x+1.0))
		else:
			for row in state:
				update.append(row.map(func(x): return 2.0*maxf(0,x)+1.0))
		var sums = residual(state,update)
		state = []
		for row in sums:
			state.append(normalize(row,fitted[i],ports[i]))
		stages.append({"update":update,"sums":sums,"output":state})
	return stages

static func encode(source,query,key,value,mask):
	var memory = []
	var attention = []
	for i in source.size():
		var result = head(source,i,source[i][query],key,value,mask)
		memory.append(result[0])
		attention.append(result[1])
	return {"memory":memory,"attention":attention}

static func cross_attention(source,decoder,mixes):
	var context = encode(source,TAG,TOKEN,TAG,OPEN).memory
	var memory = []
	for j in source.size():
		memory.append([source[j][TOKEN],context[j]])
	var steps = []
	for i in decoder.size():
		var q = unit(-1)
		for d in D:
			q[d] = mixes[i][0]*decoder[i][TOKEN][d]+mixes[i][1]*decoder[i][TAG][d]
		var result = head(memory,i,q,0,1,OPEN)
		steps.append({"query":q,"weights":result[1],"output":result[0]})
	return {"memory":memory,"steps":steps}

static func predict(x,i,mask,projection):
	var result = head(x,i,x[i][BACK],SLOT,TOKEN,mask)
	var logits = [0.0,0.0,0.0]
	for d in projection.size():
		logits[projection[d]] += result[0][d]
	return {"weights":result[1],"logits":logits,"token":"ABC"[logits.find(logits.max())]}

static func generate(prompt,count,mask,projection):
	var tokens = prompt
	var steps = []
	for i in count:
		var step = predict(rows(tokens,tokens),tokens.length()-1,mask,projection)
		tokens += step.token
		steps.append(step)
	# Replay with the completed tape to expose any path from a future input.
	var tape = rows(tokens,tokens)
	var leak = 0.0
	for i in count:
		var at = prompt.length()-1+i
		var replay = predict(tape,at,mask,projection)
		for j in range(at+1,tape.size()):
			leak += replay.weights[j]
	return {"steps":steps,"tokens":tokens.substr(prompt.length()),"leak":leak}

# Three banks of four channels: identity, tag (decoder history), context.
static func add_norm(row,update):
	return normalize(residual([row],[update])[0],-1,1)

static func feed(row):
	return add_norm(row,row.map(func(x): return 2.0*maxf(x,0.0)+1.0))

static func memory_bank(source,mix):
	var forward = encode(source,TAG,TOKEN,TAG,OPEN)
	var reverse = encode(source,TOKEN,TAG,TOKEN,OPEN)
	var states = []
	var memory = []
	for j in source.size():
		var input = source[j][TOKEN].slice(0,4)+source[j][TAG].slice(0,4)
		var context = []
		for d in 4:
			context.append((0.5+mix*0.25)*forward.memory[j][d]+(0.5-mix*0.25)*reverse.memory[j][d])
		var state = add_norm(input+[0,0,0,0],[0,0,0,0,0,0,0,0]+context)
		states.append(state)
		memory.append(feed(state))
	return {"forward":forward,"reverse":reverse,"states":states,"memory":memory}

static func translate_step(tape,i,memory,ports):
	var query = tape[i][BACK if ports[2]<0 else SLOT] if ports[2] else unit(-1)
	var history = head(tape,i,query,SLOT,TOKEN,THROUGH if ports[1] else OPEN)
	var state = add_norm(tape[i][TOKEN].slice(0,4)+[0,0,0,0,0,0,0,0],
		[0,0,0,0]+history[0].slice(0,4)+[0,0,0,0])
	var bank = []
	for row in memory:
		var key = row.slice(0,4) if ports[3]<0 else row.slice(4,8) if ports[3]>0 else [0,0,0,0]
		bank.append([key,row.slice(8)])
	var cross = head(bank,i,state.slice(4,8),0,1,OPEN,2.0)
	var merged = add_norm(state,[0,0,0,0,0,0,0,0]+cross[0])
	var output = feed(merged)
	var logits = []
	for d in 4:
		logits.append(output[8+posmod(d-ports[4],4)])
	return {"self_weights":history[1],"state":state,"cross":cross[1],"merged":merged,
		"output":output,"logits":logits,"token":"ABCD"[logits.find(logits.max())]}

static func translate(keys,tags,prompt,ports):
	var result = memory_bank(rows(keys,tags),ports[0])
	var tape = prompt
	result.steps = []
	for i in 4:
		var step = translate_step(rows(tape,tape),i+1,result.memory,ports)
		result.steps.append(step)
		tape += step.token
	result.tokens = tape.substr(2)
	result.leak = 0.0
	var full = rows(tape,tape)
	for i in 4:
		var replay = translate_step(full,i+1,result.memory,ports)
		for j in range(i+2,6):
			result.leak += replay.self_weights[j]
	return result

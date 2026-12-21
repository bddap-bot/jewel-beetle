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

static func head(x, i, q, k, v, mask):
	var w = []
	var peak = -INF
	for j in x.size():
		var score = 0.0
		for d in D:
			score += q[d]*x[j][k][d]
		score *= 36.0/sqrt(D)
		if masked(mask,i,j):
			score = -INF
		w.append(score)
		peak = max(peak,score)
	var total = 0.0
	for j in w.size():
		w[j] = exp(w[j]-peak) if peak != -INF else 0.0
		total += w[j]
	var out = unit(-1)
	if total:
		for j in w.size():
			w[j] /= total
			for d in D:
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
		for d in D:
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

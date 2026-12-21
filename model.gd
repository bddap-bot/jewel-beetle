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

static func rows(tokens, tags):
	var result = []
	for i in tokens.length():
		result.append([unit("ABCDE".find(tokens[i])),unit("ABCDE".find(tags[i])),
			unit(5+i),unit(4+i) if i else unit(-1),unit(3+i) if i>=2 else unit(-1)])
	return result

static func masked(mask,i,j):
	return (mask == PAST and j >= i) or (mask == THROUGH and j > i)

static func head(x, i, q, k, v, mask):
	var w = []
	var peak = -INF
	for j in x.size():
		var score = 0.0
		for d in D:
			score += x[i][q][d]*x[j][k][d]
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

static func run(case, p):
	var x = rows(case[0],case[1])
	for j in x.size():
		x[j].append(head(x,j,p[0],SLOT,p[1],THROUGH)[0] if x[j][p[0]].max() else unit(-1))
	var result = head(x,case[2],p[2],p[3],p[4],p[5])
	return [result[0],result[1],x]

static func symbol(v):
	var hi = v.max()
	return "ABCDE"[v.find(hi)] if hi > 0.5 and v.find(hi)<5 else "·"

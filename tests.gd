extends SceneTree

const M = preload("res://model.gd")
const L = preload("res://levels.gd")

func _init():
	seed(117770)
	assert(not L.passes(L.cases(7),[M.SLOT,M.TAG,M.TOKEN,M.TOKEN,M.TOKEN,M.OPEN]))
	seed(27)
	var x = M.rows("ABCDA","BCDEA")
	for mask in [M.PAST,M.THROUGH,M.OPEN]:
		for i in x.size():
			var actual = M.head(x,i,M.TOKEN,M.TAG,M.TOKEN,mask)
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
		if n==7:
			assert(cheapest(n,batch.slice(0,4),[],0)==L.PAR[n])
		assert(cheapest(n,batch,[],0)==L.PAR[n])
		print("Stage ",n+1," minimum edits ",L.PAR[n])
	for i in 32:
		var batch = L.cases(7)
		var circuit = [M.BACK,M.TOKEN,M.TOKEN,M.TRACE,M.TAG,M.PAST]
		for sample in batch:
			var first = sample[0].find(sample[0][sample[2]])
			assert(first<sample[2] and sample[1][first+1]==sample[3])
			var result = M.run(sample,circuit)
			assert(result[2][0][M.TRACE].max()==0)
			for j in range(1,result[2].size()):
				assert(result[2][j][M.TRACE]["ABCDE".find(sample[0][j-1])]>0.99)
		assert(L.passes(batch,circuit))
		assert(not L.passes(batch,[M.SLOT,M.TOKEN,M.TOKEN,M.TRACE,M.TAG,M.PAST]))
	print("256 unseen successor tags recovered")
	quit()

func cheapest(n,batch,p,cost):
	if p.size()==6:
		return cost if L.passes(batch,p) else INF
	var options = L.CHOICES[n][p.size()]
	var best = INF
	for i in options.size():
		best = min(best,cheapest(n,batch,p+[options[i]],cost+min(i,options.size()-i)))
	return best

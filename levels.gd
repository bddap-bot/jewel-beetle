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
const TITLES = ["First contact","Cargo swap","Find the mark","Echo chamber","Future leak","Delay line","Induction","Black box","Twin orbit"]
const GOALS = ["Match the probe token to a past token.","Return the tag on the matching token.",
	"Find the token marked with the probe token.","Use the probe tag to find a past token. Read its tag.",
	"Read the prior match’s tag. Cut out self and future.","Read the token two slots back at every probe.",
	"Copy what followed this token last time.","Return the tag of the earlier match’s successor.",
	"Pull the token two slots left of Q on every deal."]
const CHOICES = [
	[[S],[T],[G,T],[T],[T],[P]],
	[[S],[T],[T],[T],[T,G],[P]],
	[[S],[T],[G,T,S],[T,G],[T,G],[P]],
	[[S],[T],[T,G,S],[G,T],[T,G],[P]],
	[[S],[T],[G,T],[T,G],[T,G],[O,C,P]],
	[[S],[T],[S,B,D,T],[T,S,G],[G,T],[C,P]],
	[[S,D,B],[T],[T,G],[T,G,R],[T,G],[P]],
	[[S,B,D],[G,T],[G,T,S],[G,T,S,R],[T,G],[O,C,P]]
]
const PAR = [1,1,2,3,3,4,2,6,4]
const DATA = [
	[["BACDA","DCEAB",4,"A"]],
	[["CEADC","BAEDD",4,"B"],["DBACB","ECAAD",4,"C"]],
	[["BACED","EDBAC",4,"A"],["CBDEA","BDEAC",4,"E"]],
	[["CABED","EDABC",4,"E"],["EDCBA","BEADC",4,"A"]],
	[["BCDAABA","EDAEBBA",4,"E"],["DEABCBA","DABCEAE",5,"C"]],
	[["BDAECE","CBAABD",4,"A"],["ABCEDD","BAABBA",5,"E"],["DEBDC","ACBDC",3,"E"]],
	[["CABDEC","DBCEAD",5,"A"],["EBDACB","DCABEE",5,"D"],["BCDEAD","CEBBCC",5,"E"]]
]

static func orbit_cases():
	var batch = []
	for probe in [4,2,7,3,6,5]:
		var letters = ["A","B","C","D","E"]
		letters.shuffle()
		var target = letters.pop_back()
		var tokens = ""
		for i in 8:
			tokens += target if i==probe-2 else letters.pick_random()
		batch.append([tokens,"AAAAAAAA",probe,target])
	return batch

static func cases(n):
	if n==ORBIT:
		return orbit_cases()
	if n < DATA.size():
		return DATA[n]
	var batch = []
	for i in 8:
		var letters = ["A","B","C","D","E"]
		letters.shuffle()
		var tokens = "".join(letters)
		var at = i%4
		tokens += tokens[at] + tokens[(at+3)%5] + tokens[at]
		# The first four preserve all equalities under relabeling so a lucky draw cannot lower par.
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

static func hit(sample,result):
	return result[0]["ABCDE".find(sample[3])] >= 0.98

static func passes(batch,p):
	for sample in batch:
		if not hit(sample,M.run(sample,p)):
			return false
	return true

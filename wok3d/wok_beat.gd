extends RefCounted
# Both cooks release on the same clock. A second throw can charge in flight.
const CENTER=.34
const GOLD=.043
const RECOVERY=.083
static func power(hold):
	return 1.-smoothstep(.115,.42,absf(hold-CENTER))
static func gold(hold):
	return absf(hold-CENTER)<=GOLD
static func flight(force):
	return .51+.34*force

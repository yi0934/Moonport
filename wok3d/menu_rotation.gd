extends RefCounted

# Balance the apprentice's window separately. After Chen leaves, compare all
# player tickets together. Never edit a ticket that's already on the counter.
var l
var rng=RandomNumberGenerator.new()
var lanes=[]

func _init(line):
	l=line

func reset():
	rng.seed=l.random.randi()
	lanes.clear()
	for i in 2:
		lanes.append({"counts":[0,0],"uses":{},"last":-1,"previous":[],"pairs":[],"served":[0,0],"eaten":[],"last_main":-1})

func lane_index(seat):
	return 0 if l.s.mentor.player_slot(seat) else 1

func remember(seat,dish):
	var lane=lanes[lane_index(seat)]
	lane.last=int(dish[2])
	lane.counts[lane.last]+=1
	lane.previous=dish[3].duplicate()
	lane.pairs.append([dish[2],lane.previous])
	if lane.pairs.size()>4:lane.pairs.pop_front()
	for k in dish[3]:lane.uses[k]=lane.uses.get(k,0)+1

func served(dish):
	var lane=lanes[0]
	lane.served[int(dish[2])]+=1
	lane.eaten=dish[3].duplicate()
	lane.last_main=int(dish[2])

# Guided service offers a change of pace among equally patient diners.
# A customer who could leave in the next cooking cycle takes priority.
func priority(guest):
	var lane=lanes[0]
	if guest.left<=31.:return guest.left-100.
	var dish=l.order_for(guest.id)
	var cost=guest.left
	if int(dish[2])==lane.last_main:cost+=14.
	if dish[3].any(func(k):return k in lane.eaten):cost+=12.
	return cost

func plan(seat,dish,kind,light):
	var lane_id=lane_index(seat)
	var lane=lanes[lane_id]
	var waiting=[0,0]
	var on_display={}
	for guest in l.guests:
		if lane_index(guest.seat)!=lane_id:continue
		var other=l.order_for(guest.id)
		waiting[int(other[2])]+=1
		for k in other[3]:on_display[k]=on_display.get(k,0)+1
	if not kind:
		# Break ties in favour of a different staple. Account for the
		# player's actual choices without filling every seat with one food.
		var bias=lane.counts[0]-lane.counts[1]
		if not l.s.mentor.split_shift():
			bias+=clampi(lane.served[0]-lane.served[1],-2,2)
			bias+=2*(waiting[0]-waiting[1])
		if light and lane.last_main>=0 and waiting[1-lane.last_main]<=waiting[lane.last_main]+1:
			dish[2]=lane.last_main==0
		elif bias==0:
			if lane.last>=0:dish[2]=lane.last==0
		else:dish[2]=bias>0
	var n=1 if light or kind else maxi(1,dish[3].size())
	var options=l.career.stock.duplicate()
	dish[3].clear()
	# A one-item basket still permits the original egg-only house special.
	if options.size()==1 and not kind and not light and lane.pairs.size()>=2:
		if not lane.previous.is_empty() and not lane.pairs[-2][1].is_empty():return
	for j in mini(n,options.size()):
		var best=-1
		var lowest=INF
		for side in options:
			var cost=lane.uses.get(side,0)*3.+rng.randf()
			if side in lane.previous:cost+=12.
			if side in lane.eaten:cost+=32. if light else 10.
			cost+=5.*on_display.get(side,0)
			if cost<lowest:
				best=side
				lowest=cost
		dish[3].append(best)
		options.erase(best)
	# Two independent alternations can cycle through just two dishes.
	# Break the tie once, then catch up on the other staple next time.
	if not kind and not light and lane.counts[0]==lane.counts[1] and waiting[0]==waiting[1] and options.size()>=1:
		if [dish[2],dish[3]] in lane.pairs and [not dish[2],dish[3]] not in lane.pairs:
			dish[2]=not dish[2]

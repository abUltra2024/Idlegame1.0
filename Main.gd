extends Control
const SAVE = "user://empire_v12.json"
const NAMES = ["Auto Clicker","Street Vendor","Small Shop","Workshop","Factory","Shopping Centre","Bank","Technology Company","Oil Refinery","Space Agency","Lunar Mining Base","Quantum Corporation","Intergalactic Empire"]
const BASE = [15.0,100.0,1100.0,12000.0,130000.0,1400000.0,20000000.0,330000000.0,5100000000.0,75000000000.0,1e12,14e12,170e12]
const CPS = [0.1,1.0,8.0,47.0,260.0,1400.0,7800.0,44000.0,260000.0,1600000.0,1e7,65e6,430e6]
const MILESTONES = [10,25,50,100]
var lifetime = 0.0
var prestige = 0
var points = 0
var skill_points = 0
var clicks = 0
var ascensions = 0
var skills = [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
var perks = []
var earned = []
var skill_buttons: Array[Button] = []
var perk_buttons: Array[Button] = []
var achievement_labels: Array[Label] = []
var ascend_button: Button
var prestige_label: Label
var skill_label: Label
const SKILLS = ["Power Tap","Critical Strike","Rapid Growth","Midas Touch","Master Clicker","Limitless Power","Efficiency","Automation","Mass Production","Industrial Titan","Business Synergy","Limitless Production","Smart Investor","Time Keeper","Golden Fortune","Empire Master","Lucky Streak","Limitless Wealth"]
const CAPS = [25,25,25,10,50,0,25,25,25,10,50,0,25,25,25,10,50,0]
const BONUS = ["+10% tap","+1% critical chance","+5% tap","+0.5x critical reward","+20% tap","+5% tap","+5% production","0.5% cheaper","+10% production","+25% production","+2% production per distinct business","+5% production","+2% global","+1h offline","+10% golden reward","+10% global","+1% event frequency","+2% global"]
const PERKS = ["A New Beginning","Inheritance","Golden Touch","Time Is Money","Lucky Empire","Business Connections","Industrial Revolution","Generational Wealth","Golden Age","Eternal Empire"]
const PERK_COST = [1,3,5,10,15,25,50,100,250,1000]
const ACH = ["First Fortune","Millionaire","Trillionaire","Finger Workout","Touch of Gold","Business Is Booming","Corporate Overlord","Death and Taxes","Here We Go Again","A Fresh Start","Knowledge Is Power","Jack of All Trades","Unlimited Potential","Too Big to Fail","Beyond Infinity"]
var coins = 0.0
var owned = []
var tiers = []
var tap_level = 0
var global_level = 0
var bulk = 1
var elapsed = 0.0
var event_clock = 45.0
var event_left = 0.0
var balance: Label
var income: Label
var status: Label
var golden: Button
var buildings: Array[Button] = []
var upgrades: Array[Button] = []
var tap_upgrade: Button
var global_upgrade: Button
func rate() -> float:
	var total = 0.0
	for i in range(NAMES.size()):
		total += owned[i] * CPS[i] * pow(2.0, tiers[i])
	var distinct = 0
	for n in owned:
		if n > 0: distinct += 1
	return total * pow(1.25, global_level) * multiplier() * (1.0+0.05*skills[6]+0.1*skills[8]+0.25*skills[9]+0.02*skills[10]*distinct+0.05*skills[11]) * (2.0 if 6 in perks else 1.0)
func power() -> float:
	return pow(2.0,tap_level)*multiplier()*(1.0+0.1*skills[0]+0.05*skills[2]+0.2*skills[4]+0.05*skills[5])*(2.0 if 2 in perks else 1.0)
func price(i: int) -> float:
	var total = 0.0
	for j in range(bulk):
		total += ceil(BASE[i] * pow(1.15,owned[i]+j))
	return ceil(total*(1.0-0.005*skills[7])*(0.95 if 5 in perks else 1.0))
func fmt(n: float) -> String:
	var units = ["","K","M","B","T","Qa","Qi","Sx","Sp","Oc","No","Dc"]
	var i = 0
	while n >= 1000 and i < units.size()-1:
		n /= 1000.0
		i += 1
	if n >= 1000:
		return "%.2e" % n
	return ("%.0f" % floor(n)) if i == 0 else ("%.2f%s" % [n,units[i]])
func button(parent: Node, caption: String, action: Callable, h: int = 56) -> Button:
	var b = Button.new()
	b.text = caption
	b.custom_minimum_size.y = h
	b.pressed.connect(action)
	parent.add_child(b)
	return b
func _ready():
	owned.resize(NAMES.size())
	owned.fill(0)
	tiers.resize(NAMES.size())
	tiers.fill(0)
	load_game()
	var bg = ColorRect.new()
	bg.color = Color("101827")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,16)
	var box = VBoxContainer.new()
	margin.add_child(box)
	var heading = Label.new()
	heading.text = "IDLE EMPIRE  •  V1.2"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	balance = Label.new()
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	balance.add_theme_font_size_override("font_size",36)
	balance.add_theme_color_override("font_color",Color("facc69"))
	box.add_child(balance)
	income = Label.new()
	income.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(income)
	button(box,"TAP TO EARN",tap_coin,110)
	golden = button(box,"GOLDEN COIN — CLAIM BONUS",claim,48)
	golden.hide()
	status = Label.new()
	status.text = "Build your empire!"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(status)
	var row = HBoxContainer.new()
	box.add_child(row)
	for amount in [1,10,100]:
		var b = button(row,"Buy x%d" % amount,set_bulk.bind(amount),42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(tabs)
	var shop = make_tab(tabs,"Businesses")
	var lab = make_tab(tabs,"Upgrades")
	tap_upgrade = button(lab,"",buy_tap,76)
	global_upgrade = button(lab,"",buy_global,76)
	for i in range(NAMES.size()):
		buildings.append(button(shop,"",buy.bind(i),76))
		upgrades.append(button(lab,"",buy_tier.bind(i),76))
	var pt = make_tab(tabs,"Prestige")
	prestige_label = Label.new()
	pt.add_child(prestige_label)
	ascend_button = button(pt,"Ascend",ask_ascend)
	for i in range(PERKS.size()):
		perk_buttons.append(button(pt,"",buy_perk.bind(i)))
	var st = make_tab(tabs,"Skills")
	skill_label = Label.new()
	st.add_child(skill_label)
	for i in range(SKILLS.size()):
		if i%6 == 0:
			var label = Label.new()
			label.text = ["CLICKING","BUILDINGS","ECONOMY"][int(i/6)]
			st.add_child(label)
		skill_buttons.append(button(st,"",buy_skill.bind(i),76))
	var at = make_tab(tabs,"Awards")
	for name in ACH:
		var label = Label.new()
		label.custom_minimum_size.y = 48
		at.add_child(label)
		achievement_labels.append(label)
	refresh()
func make_tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll = ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return list
func set_bulk(n: int):
	bulk = n
	refresh()
func tap_coin():
	clicks += 1
	earn(power()*(2.0+0.5*skills[3] if randf()<0.01*skills[1] else 1.0))
	refresh()
func buy(i: int):
	var p = price(i)
	if coins >= p:
		coins -= p
		owned[i] += bulk
		refresh()
		save_game()
func tap_cost() -> float:
	return 100.0 * pow(5.0,tap_level)
func global_cost() -> float:
	return 1000.0 * pow(6.0,global_level)
func tier_cost(i: int) -> float:
	return BASE[i] * 10.0 * pow(5.0,tiers[i])
func buy_tap():
	if coins >= tap_cost():
		coins -= tap_cost()
		tap_level += 1
		refresh()
		save_game()
func buy_global():
	if coins >= global_cost():
		coins -= global_cost()
		global_level += 1
		refresh()
		save_game()
func buy_tier(i: int):
	if tiers[i] < 4 and owned[i] >= MILESTONES[tiers[i]] and coins >= tier_cost(i):
		coins -= tier_cost(i)
		tiers[i] += 1
		refresh()
		save_game()
func claim():
	if event_left > 0:
		var reward = maxf(25.0,rate()*60.0)
		reward *= (1.0+0.1*skills[14])*(3.0 if 8 in perks else 1.0)
		earn(reward)
		status.text = "Bonus: +" + fmt(reward)
		event_left = 0
		golden.hide()
		refresh()
		save_game()
func _process(delta: float):
	earn(rate()*delta)
	event_clock -= delta
	if event_clock <= 0:
		event_clock = randf_range(60,120)/(1.0+0.01*skills[16]+(0.25 if 4 in perks else 0.0))
		event_left = 12
		golden.show()
	if event_left > 0:
		event_left -= delta
		if event_left <= 0:
			golden.hide()
	elapsed += delta
	if elapsed >= 1:
		elapsed = 0
		refresh()
		save_game()
func multiplier() -> float:
	return (1.0+0.01*prestige)*(1.0+0.02*skills[12]+0.1*skills[15]+0.02*skills[17])*(2.0 if 9 in perks else 1.0)*(1.0+0.005*earned.size())
func earn(amount: float):
	coins += amount
	lifetime += amount
func available() -> int:
	return maxi(0,int(floor(pow(lifetime/1e12,1.0/3.0)+0.000000001))-prestige)
func ask_ascend():
	var d = ConfirmationDialog.new()
	d.dialog_text = "Reset coins, buildings and ordinary upgrades for %d permanent points?" % available()
	add_child(d)
	d.confirmed.connect(ascend)
	d.popup_centered()
func ascend():
	var n = available()
	if n <= 0: return
	prestige += n
	points += n
	skill_points += n
	ascensions += 1
	coins = 1e6 if 7 in perks else (1000.0 if 1 in perks else 0.0)
	owned.fill(0)
	tiers.fill(0)
	tap_level = 0
	global_level = 0
	refresh()
	save_game()
func skill_cost(i: int) -> int:
	return int(ceil(3.0*pow(1.2,mini(skills[i],150))))
func skill_open(i: int) -> bool:
	return i%6 == 0 or skills[i-1] >= (CAPS[i-1] if i%6 == 5 else 5)
func buy_skill(i: int):
	var c = skill_cost(i)
	if skill_open(i) and skill_points >= c and (CAPS[i]==0 or skills[i]<CAPS[i]):
		skill_points -= c
		skills[i] += 1
		refresh()
		save_game()
func buy_perk(i: int):
	if i not in perks and points >= PERK_COST[i] and (i==0 or 0 in perks):
		points -= PERK_COST[i]
		perks.append(i)
		refresh()
		save_game()
func check_awards():
	var count = 0
	for n in owned: count += n
	var checks = [lifetime>=1000,lifetime>=1e6,lifetime>=1e12,clicks>=1000,clicks>=100000,count>=100,count>=1000,ascensions>=1,ascensions>=10,prestige>=100,skills.max()>0,skills[0]>0 and skills[6]>0 and skills[12]>0,skills[5]>0 or skills[11]>0 or skills[17]>0,rate()>=1e12,prestige>=1000000]
	for i in range(checks.size()):
		if checks[i] and i not in earned:
			earned.append(i)
			if earned.size()%10==0: skill_points += 5
		achievement_labels[i].text = ("★ " if i in earned else "🔒 ")+ACH[i]
		achievement_labels[i].modulate = Color("facc69") if i in earned else Color("9ca3af")
func refresh():
	check_awards()
	prestige_label.text = "Prestige: %d | Points: %d" % [prestige,points]
	ascend_button.text = "Ascend for %d points" % available()
	ascend_button.disabled = available()<=0
	skill_label.text = "Skill points: %d" % skill_points
	for i in range(SKILLS.size()):
		skill_buttons[i].text = "%s • Lv %d/%s\n%s | Cost %d" % [SKILLS[i],skills[i],str(CAPS[i]) if CAPS[i]>0 else "∞",BONUS[i],skill_cost(i)]
		skill_buttons[i].disabled = not skill_open(i) or skill_points<skill_cost(i) or (CAPS[i]>0 and skills[i]>=CAPS[i])
	for i in range(PERKS.size()):
		perk_buttons[i].text = PERKS[i]+(" — Owned" if i in perks else " — %d points" % PERK_COST[i])
		perk_buttons[i].disabled = i in perks or points<PERK_COST[i] or (i!=0 and 0 not in perks)
	balance.text = fmt(coins)+" coins"
	income.text = "+%.2f/sec  |  +%s/tap" % [rate(),fmt(power())] if rate()<1000 else "+%s/sec  |  +%s/tap" % [fmt(rate()),fmt(power())]
	tap_upgrade.text = "Stronger taps • x2\nCost: "+fmt(tap_cost())
	tap_upgrade.disabled = coins < tap_cost()
	global_upgrade.text = "Empire boost • x1.25\nCost: "+fmt(global_cost())
	global_upgrade.disabled = coins < global_cost()
	for i in range(NAMES.size()):
		var p = price(i)
		buildings[i].text = "%s (%d)\nBuy x%d: %s | %.2f/sec each" % [NAMES[i],owned[i],bulk,fmt(p),CPS[i]*pow(2.0,tiers[i])]
		buildings[i].disabled = coins < p
		if tiers[i] >= 4:
			upgrades[i].text = NAMES[i]+" — MAX"
			upgrades[i].disabled = true
		else:
			var need = MILESTONES[tiers[i]]
			upgrades[i].text = "%s • x2 production\nOwn %d | Cost: %s" % [NAMES[i],need,fmt(tier_cost(i))]
			upgrades[i].disabled = owned[i]<need or coins<tier_cost(i)
func save_game():
	var f = FileAccess.open(SAVE,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"lifetime":lifetime,"prestige":prestige,"points":points,"skill_points":skill_points,"clicks":clicks,"ascensions":ascensions,"skills":skills,"perks":perks,"earned":earned,"coins":coins,"owned":owned,"tiers":tiers,"tap":tap_level,"global":global_level,"time":Time.get_unix_time_from_system()}))
func load_game():
	if not FileAccess.file_exists(SAVE):
		return
	var f = FileAccess.open(SAVE,FileAccess.READ)
	if not f:
		return
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary and d.get("owned",[]) is Array and d.get("tiers",[]) is Array and d["owned"].size()==NAMES.size() and d["tiers"].size()==NAMES.size():
		for i in range(NAMES.size()):
			owned[i] = maxi(0,int(d["owned"][i]))
			tiers[i] = clampi(int(d["tiers"][i]),0,4)
		tap_level = maxi(0,int(d.get("tap",0)))
		global_level = maxi(0,int(d.get("global",0)))
		coins = maxf(0,float(d.get("coins",0)))
		lifetime = float(d.get("lifetime",coins))
		prestige = int(d.get("prestige",0))
		points = int(d.get("points",0))
		skill_points = int(d.get("skill_points",0))
		clicks = int(d.get("clicks",0))
		ascensions = int(d.get("ascensions",0))
		for i in range(skills.size()): skills[i] = int(d.get("skills",skills)[i])
		perks = d.get("perks",[])
		earned = d.get("earned",[])
		earn(rate()*clampf(Time.get_unix_time_from_system()-float(d.get("time",0)),0,3600.0*((24 if 3 in perks else 8)+skills[13])))
func _notification(what: int):
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if owned.size()==NAMES.size():
			save_game()

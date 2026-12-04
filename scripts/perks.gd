extends RefCounted
## tier: 0 ordinary, 1 rare, 2 very rare; max ranks and optional prerequisites.
const DATA = [
	["drones","Репликация",0,11,""],
	["fire","Ускоритель ядра",0,5,""],
	["damage","Плазма ядра",0,6,""],
	["shield","Регенерация",0,6,""],
	["magnet","Притяжение",0,5,""],
	["speed","Форсаж",0,5,""],
	["drone_power","Боевые матрицы",0,4,""],
	["drone_rate","Синхронизация роя",0,4,""],
	["recovery","Аварийный контур",0,3,""],
	["collector","Обогащение",0,3,""],
	["chain","Резонанс",1,3,""],
	["missiles","Ракетный модуль",1,4,""],
	["lightning","Грозовой контур",1,4,""],
	["piercing","Ионный пробой",1,3,""],
	["repair","Ремонтный дрон",1,3,""],
	["missile_damage","Боеголовки",1,3,"missiles"],
	["missile_rate","Ракетный конвейер",1,3,"missiles"],
	["lightning_range","Проводимость",1,3,"lightning"],
	["lightning_rate","Грозовой генератор",1,3,"lightning"],
	["cryo","Криоплазма",1,3,""],
	["aegis","Эгида",2,3,""],
	["pulse","Нова",2,3,""],
	["orbit","Перехватчик",2,3,""],
	["armor","Композитный корпус",2,3,""],
]
const LABELS = ["ОБЫЧНЫЙ","РЕДКИЙ","ОЧЕНЬ РЕДКИЙ"]
const BG = [Color("#123c68"),Color("#492568"),Color("#702a3b")]
const EDGE = [Color("#70baff"),Color("#c79bff"),Color("#ff8b99")]

func offer(game, rng: RandomNumberGenerator) -> Array:
	var pools = [[],[],[]]
	for spec in DATA:
		if game.rank(spec[0]) >= spec[3]: continue
		if spec[4]!="" and game.rank(spec[4])==0: continue
		pools[spec[2]].append(spec)
	var result = []
	while result.size()<3:
		var weights = [70,25,5]
		var total = 0
		for i in range(3):
			if pools[i].is_empty(): weights[i]=0
			total += weights[i]
		if total==0: break
		var draw = rng.randi_range(1,total)
		var tier = 0
		while draw>weights[tier]:
			draw -= weights[tier]
			tier += 1
		var spec = pools[tier].pop_at(rng.randi_range(0,pools[tier].size()-1))
		result.append({"id":spec[0],"title":spec[1],"tier":tier,"max":spec[3]})
	return result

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
# max=0 means repeatable; extra columns: minimum level and prerequisite rank.
# The original 24 rows remain unchanged for save compatibility.
const EVOLUTION = [
	["core_mastery","Мастерство ядра",0,0,"damage",35,6],
	["swarm_mastery","Мастерство роя",0,0,"drone_power",35,4],
	["missile_mastery","Мастерство ракет",1,0,"missiles",45,2],
	["storm_mastery","Мастерство грозы",1,0,"lightning",45,2],
	["nova_mastery","Мастерство новы",1,0,"pulse",45,1],
	["hull_mastery","Закалка корпуса",0,0,"shield",35,3],
	["energy_mastery","Энергетическая сеть",0,0,"",70,0],
	["repair_mastery","Наноремонт",0,0,"repair",45,1],
	["rail","Рельсотрон",1,4,"",12,0],
	["rail_power","Ускоритель рельсотрона",1,5,"rail",16,1],
	["rail_rate","Импульсный накопитель",1,3,"rail",20,1],
	["blast","Осколочные ракеты",1,4,"missiles",15,1],
	["pulse_range","Расширенная нова",1,3,"pulse",15,1],
	["frost_time","Вечная мерзлота",0,3,"cryo",15,1],
	["shield_cycle","Быстрая эгида",2,3,"aegis",18,1],
	["repair_boost","Ремонтный комплекс",1,3,"repair",18,1],
	["intercept_range","Защитная сеть",1,3,"orbit",18,1],
	["focus","Прицельный контур",2,3,"drone_power",20,2],
	["arc_missile","Грозовые ракеты",3,1,"missiles",25,3],
	["ice_burst","Ледяная катастрофа",3,1,"cryo",25,3],
	["rail_evolution","Сингулярный луч",3,1,"rail",28,4],
	["storm_evolution","Сверхпроводник",3,1,"lightning",28,4],
	["nova_evolution","Сверхновая",3,1,"pulse",28,3],
	["swarm_evolution","Коллективный разум",3,1,"drones",30,8],
]
const ALL = DATA + EVOLUTION
const LABELS = ["ОБЫЧНЫЙ","РЕДКИЙ","ОЧЕНЬ РЕДКИЙ","ЛЕГЕНДАРНЫЙ"]
const BG = [Color("#123c68"),Color("#492568"),Color("#702a3b"),Color("#62441b")]
const EDGE = [Color("#70baff"),Color("#c79bff"),Color("#ff8b99"),Color("#ffdb78")]

func eligible(game,spec: Array) -> bool:
	if spec[3]>0 and game.rank(spec[0])>=spec[3]: return false
	if spec.size()>5 and game.level<int(spec[5]): return false
	if spec[4]!="" and game.rank(spec[4])<(int(spec[6]) if spec.size()>6 else 1): return false
	if spec[0]=="arc_missile" and game.rank("lightning")<1: return false
	# Guaranteed escape from the original max-rank wall even on migrated runs.
	return true

func offer(game,rng: RandomNumberGenerator) -> Array:
	var pools=[[],[],[],[]]
	for spec in ALL:
		if eligible(game,spec): pools[spec[2]].append(spec)
	var result=[]
	while result.size()<3:
		var weights=[68,24,6,2] if game.level>=25 else [70,25,5,0]
		var total=0
		for i in range(4):
			if pools[i].is_empty(): weights[i]=0
			total+=weights[i]
		if total==0: break
		var draw=rng.randi_range(1,total)
		var tier=0
		while draw>weights[tier]:
			draw-=weights[tier]
			tier+=1
		var spec=pools[tier].pop_at(rng.randi_range(0,pools[tier].size()-1))
		result.append({"id":spec[0],"title":spec[1],"tier":tier,"max":spec[3]})
	return result

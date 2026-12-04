extends RefCounted
## Relics are automatic, persistent run rewards, not additional level purchases.
const RELICS=[
	["Осколок Призмы","core",0.06],
	["Семя Матриарха","swarm",0.06],
	["Печать Обелиска","rail",0.12],
	["Кристалл Криостража","frost",0.15],
	["Ядро Сингулярности","storm",0.10],
	["Пепел Феникса","repair",1.0],
	["Сердце Полипа","hull",2.0],
	["Магнитный полюс","magnet",0.10],
	["Молот Кузнеца","missile",0.10],
	["Око Тени","focus",0.05],
	["Громовой разряд","storm",0.12],
	["Живая жеода","xp",0.05],
	["Клык Левиафана","nova",0.12],
	["Парус Скитальца","speed",0.04],
	["Зеркало отражений","shield",0.06],
	["Память Королевы","swarm",0.08],
	["Лента Авроры","rail",0.15],
	["Уголь Саламандры","missile",0.12],
	["Печать Архонта","nova",0.15],
	["Пески Эона","all",0.05],
]
static func relic_bonus(g,stat: String) -> float:
	var result=0.0
	for i in range(RELICS.size()):
		if RELICS[i][1]==stat or (RELICS[i][1]=="all" and stat in ["core","swarm","rail","storm","missile","nova"]):
			result+=g.rank("relic_%d"%i)*float(RELICS[i][2])
	return result

static func award(g,variant: int) -> void:
	var id="relic_%d"%variant
	g.ranks[id]=g.rank(id)+1

static func mastery(n: int) -> float:
	# Gradual unbounded power; no exponential multiplication of each rank.
	return 1.0+0.14*n+0.001*n*n

static func enemy_scale(sector: int,phase: int) -> float:
	var late=maxf(0,sector-9)
	return 1.0+mini(sector,5)*0.38+maxf(0,sector-5)*0.12+phase*0.06+late*0.10+late*late*0.008

static func xp_scale(sector: int) -> float:
	return 1.0+maxf(0,sector-5)*0.07

static func description(variant: int) -> String:
	var row=RELICS[variant]
	var labels={"core":"Урон ядра","swarm":"Урон роя","rail":"Урон луча","frost":"Длительность заморозки","storm":"Урон молний","repair":"Ремонт за цикл","hull":"Максимум корпуса","magnet":"Радиус притяжения","missile":"Урон ракет","focus":"Урон дронов по боссу","xp":"Опыт","nova":"Урон новы","speed":"Скорость (до +50%)","shield":"Восстановление Эгиды","all":"Мощность всего оружия"}
	return "%s: +%d%s"%[labels[row[1]],int(row[2]) if row[1] in ["hull","repair"] else roundi(row[2]*100),"" if row[1] in ["hull","repair"] else "%"]

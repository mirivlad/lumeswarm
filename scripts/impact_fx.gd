extends RefCounted
## Purely cosmetic particles, shock fronts and electric arcs. No gameplay RNG.
const LIMIT=36
const SMOKE=preload("res://assets/backgrounds/glow.png")
var effects: Array[Dictionary]=[]
var serial=0
var time=0.0

func reset() -> void:
	effects.clear()
	serial=0

func add(kind: String,p: Vector2,r: float,c: Color,duration: float=0.8,extra: Dictionary={}) -> void:
	if effects.size()>=LIMIT: effects.pop_front()
	serial+=1
	var e={"kind":kind,"p":p,"r":r,"c":c,"age":0.0,"duration":duration,"seed":serial}
	e.merge(extra,true)
	effects.append(e)

func advance(dt: float) -> void:
	time+=dt
	for i in range(effects.size()-1,-1,-1):
		effects[i].age+=dt
		if effects[i].age>=effects[i].duration: effects.remove_at(i)

func glow(canvas: Node2D,p: Vector2,r: float,c: Color) -> void:
	if r<=0.1: return
	canvas.draw_texture_rect(SMOKE,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,c)

func hash_wave(seed_: float,i: int) -> float:
	return sin(seed_*12.9898+float(i)*78.233)*0.65+sin(seed_*2.71+float(i)*19.31)*0.35

func bolt_points(a: Vector2,b: Vector2,seed_: float,amplitude: float=12.0) -> PackedVector2Array:
	var pts=PackedVector2Array([a])
	var dist=a.distance_to(b)
	var n=clampi(int(dist/15),4,32)
	var normal=(b-a).normalized().orthogonal()
	for i in range(1,n):
		var t=float(i)/n
		pts.append(a.lerp(b,t)+normal*hash_wave(seed_,i)*amplitude*sin(t*PI))
	pts.append(b)
	return pts

func electric(canvas: Node2D,a: Vector2,b: Vector2,c: Color,age: float,seed_: float,opacity: float=1.0,width: float=2.5) -> void:
	if a.distance_squared_to(b)<1: return
	var flicker=floor(age*25)
	var pts=bolt_points(a,b,seed_+flicker,clampf(a.distance_to(b)*0.12,8,24))
	canvas.draw_polyline(pts,Color(c,opacity*0.16),width*7,true)
	canvas.draw_polyline(pts,Color(c,opacity*0.65),width*3,true)
	canvas.draw_polyline(pts,Color(Color.WHITE.lerp(c,0.18),opacity),width,true)
	for j in range(2,pts.size()-1,4):
		var start=pts[j]
		var endpoint=start+(b-a).normalized().rotated((1 if j%3==0 else -1)*1.0)* (18+absf(hash_wave(seed_,j))*32)
		var branch=bolt_points(start,endpoint,seed_+j+flicker,8)
		canvas.draw_polyline(branch,Color(c,opacity*0.35),5,true)
		canvas.draw_polyline(branch,Color(Color.WHITE.lerp(c,0.35),opacity*0.75),1.2,true)
	glow(canvas,b,20+6*sin(age*30),Color(c,opacity*0.6))

func laser(canvas: Node2D,a: Vector2,b: Vector2,c: Color,width: float,age: float,opacity: float) -> void:
	var w=width*(0.8+0.2*sin(age*39))
	canvas.draw_line(a,b,Color(c,opacity*0.11),w*4,true)
	canvas.draw_line(a,b,Color(c,opacity*0.32),w*2.2,true)
	canvas.draw_line(a,b,Color(c,opacity*0.88),w,true)
	canvas.draw_line(a,b,Color(1,0.98,0.91,opacity),maxf(2,w*0.35),true)
	glow(canvas,a,w*3.3,Color(c,opacity*0.75))
	# Electric fringes follow the beam, never affect collision.
	var normal=(b-a).normalized().orthogonal()
	var end=a.lerp(b,0.85)
	for side in [-1,1]:
		var offset=normal*w*0.55*side
		var pts=bolt_points(a+offset,end+offset,side+floor(age*23),w*0.7)
		canvas.draw_polyline(pts,Color(c,opacity*0.62),1.6,true)

func explosion(canvas: Node2D,e: Dictionary,t: float) -> void:
	var p: Vector2=e.p
	var r: float=e.r
	var c: Color=e.c
	var f=1.0-t
	var front=r*(0.15+0.95*(1-pow(f,2)))
	# Multiple drifting smoke puffs, behind the luminous front.
	for i in range(7):
		var a=TAU*i/7+e.seed*0.91
		var q=p+Vector2.from_angle(a)*r*(0.14+t*0.5)+Vector2(0,20*t)
		glow(canvas,q,r*(0.28+t*0.42),Color(0.35,0.33,0.38,0.42*sin(t*PI)*f))
	glow(canvas,p,r*(0.55+t*0.45),Color(c,f*f*0.8))
	if t<0.24: glow(canvas,p,r*0.85,Color(1,0.98,0.84,0.92*(1-t/0.24)))
	canvas.draw_arc(p,front,0,TAU,48,Color(c,f*0.85),2+f*4,true)
	if t<0.55: canvas.draw_arc(p,front*0.72,0,TAU,36,Color(1,0.88,0.60,f*0.65),2,true)
	for i in range(18):
		var a=TAU*i/18+e.seed*0.37
		var direction=Vector2.from_angle(a+hash_wave(e.seed,i)*0.18)
		var q=p+direction*r*(0.14+t*(0.65+0.5*absf(hash_wave(e.seed,i))))
		canvas.draw_line(q,q-direction*(5+14*f),Color(c,f*0.78),1.5+f*1.6,true)
		canvas.draw_circle(q,1.3+f,Color(1,0.95,0.75,f))

func draw(canvas: Node2D) -> void:
	for e in effects:
		var t=clampf(e.age/e.duration,0,1)
		var f=1.0-t
		var p: Vector2=e.p
		var c: Color=e.c
		var r: float=e.r
		match e.kind:
			"explosion","impact","mine":
				explosion(canvas,e,t)
				if e.kind=="mine" and t<0.5:
					for i in range(5):
						electric(canvas,p,p+Vector2.from_angle(i*TAU/5+e.seed)*r*0.85,c,e.age,e.seed+i,f*0.7,1.8)
			"gravity":
				glow(canvas,p,r*1.15,Color(c,f*0.5))
				canvas.draw_circle(p,r*0.25,Color(0.025,0.012,0.07,f*0.95))
				for i in range(4):
					var a=e.age*4+i*TAU/4
					canvas.draw_arc(p,r*(0.3+i*0.18),a,a+PI*1.4,40,Color(c,f*0.72),2.5,true)
				for i in range(16):
					var a=i*TAU/16+e.age*2.4
					var q=p+Vector2.from_angle(a)*r*(1.0-fposmod(t*1.8+i*0.17,0.85))
					canvas.draw_line(q,q+Vector2.from_angle(a)*14,Color(c,f*0.75),2,true)
				canvas.draw_arc(p,r,0,TAU,48,Color(c,f*0.7),2,true)
			"wall":
				for span in [Vector2(0,p.x-r),Vector2(p.x+r,480)]:
					if span.y<=span.x: continue
					var a=Vector2(span.x,p.y)
					var b=Vector2(span.y,p.y)
					canvas.draw_rect(Rect2(a-Vector2(0,22),Vector2(span.y-span.x,44)),Color(c,f*0.17))
					laser(canvas,a,b,c,16,e.age,f)
					electric(canvas,a,b,c,e.age,e.seed,f*0.85,2.4)
					for i in range(4):
						var q=a.lerp(b,(i+0.5)/4)+Vector2(0,17+t*24)
						glow(canvas,q,24,Color(0.4,0.3,0.4,sin(t*PI)*0.35))
			"sweep","dash":
				var a=p
				var b=Vector2(p.x,854)
				if e.kind=="sweep":
					laser(canvas,a,b,c,r*0.75,e.age,f)
					electric(canvas,a,b,c,e.age,e.seed,f,2.7)
				else:
					for i in range(5):
						var x=p.x+(i-2)*r*0.38
						var y=lerpf(p.y,854,clampf(t*1.8+i*0.06,0,1))
						canvas.draw_line(Vector2(x,y),Vector2(x,maxf(p.y,y-180*f)),Color(c,f*0.63),4,true)
						glow(canvas,Vector2(x,y),r*0.65,Color(c,f*0.4))
			"charge":
				glow(canvas,p,r,Color(c,f*0.6))
				canvas.draw_arc(p,r*(0.5+t*0.5),0,TAU,36,Color(c,f*0.8),2.5,true)

extends RefCounted

# 以 60 格高的人物為基準，在同一格點上組合衣料、關節和手持物。
const Gait = preload("res://主角步態.gd")
const PALETTE := {
	"#": "291f24", "x": "443035", "r": "6f4140", "R": "a65745", "o": "c57b53",
	"p": "985849", "s": "ce8862", "S": "ecb582", "L": "ffce98",
	"d": "352b2a", "b": "594037", "B": "845744", "t": "a8754e", "T": "c7985f", "y": "ead194",
	"g": "353c35", "h": "4a5849", "m": "65725a", "M": "87906c", "v": "afb088",
	"u": "2d303a", "n": "434955", "a": "5c6b76", "A": "819190", "W": "d3c4a4",
	"w": "a9987f", "l": "88715f", "k": "56463e", "e": "f0deb6"
}

const HEAD := [
	".......########....",
	".....##BBBBbbbb#...",
	"...##BttBBBBbbbB#..",
	"..#BtttBBBbbbbbbB#.",
	".#BBtBBBbbbBBbbbB#.",
	".#BBBBbbbbBBbBbBb#.",
	"#BbBBbbbbBBbBBbBb#.",
	"#bbbBbbbbbBBSsbSb#.",
	"#bbbbbbbbBBSsSSSs#.",
	"#bbdbbbbbbSsSxxSS#.",
	".#bdxbbBBbsSSSSSs#.",
	".#ddbpSSbbpSSS#Ss#.",
	".#ddbspsbxsSSL#SSp#",
	"..#dbbssxpSSSSSSSS#",
	"..#ddbbxppSSsssSp#.",
	"...#ddbxpsSSSSSSs#.",
	"....##bpssSSSpps#..",
	".....#ppppssSSSs#..",
	".....#psssppppp#...",
	".....#psSSps###....",
	".....#pssSs#......."
]
const KERCHIEF := [
	".......#######......",
	".....##RooRRRR#.....",
	"...##RoooRRRrRR#....",
	"..#RoooRoRRrrrRr#...",
	".#RoRRRRRRrrRRrr#...",
	".#RRRRRrrrRRrxx#....",
	"#RRRRrrrRRrx#.......",
	"#RRrrooRrrx#........",
	"#RrrRRrrrx#.........",
	"#rrrrrrrx#..........",
	".#rrrRrr#...........",
	".#rxrRx#............",
	"#RRr#xx#............",
	"#rrx#rR#............",
	".#r##RR#............",
	".##.#rrr#...........",
	"....#rrx#...........",
	".....#xx#...........",
	"......##............"
]
const STRAW := [
	"............########...........",
	"..........##yyyyyTTT##.........",
	".........#TyTyTTTTTttt#........",
	"........#TyTyyTTTtTTttB#.......",
	"........#yTyTTTTttTttBB#.......",
	".......#TTTTTTTtTttttBB#.......",
	".......#BBttttttttttBBB#.......",
	"......#rrBBbbbbbbbbbbrxx#......",
	".....#TrrrxxxxxxxrrrrrBTt#.....",
	"...##TyyTTTTTTTTTTTTTTTttt##...",
	".##yyTTyTTTTTttTTTtTTtTttttt##.",
	"#TTyTTtTTtTTttTTttttttttBBBBBB#",
	".#tttTTTTTTTTTTTTtttttBBBBBB##.",
	"..###BBBBBBBBBbbbbbbbbbbb###...",
	".....####ddddddddd#######......"
]
const HAIR := [
	"........###..##.....",
	"......##hhg##gg##...",
	"....#hhhgggghggdg#..",
	"...#hhmmhhgggggggd#.",
	"..#hmhhmhggggghggdg#",
	"..#hhghggghhgggdddg#",
	".#hhggggghgggddgdg#.",
	".#hgggghggggddg#g#..",
	".#gggghggggddg#.#...",
	".#ggggggdgddg#......",
	"..#ggdgdgddgg#......",
	"..#gdgd#dd#g#.......",
	".#gdgd#..#dg#.......",
	".#dgd#...#d#........",
	"..#dg#....#.........",
	"..#dd#..............",
	"...#d#..............",
	"....#..............."
]
const BUCKET := [
	"....#######....",
	"..##wwllklk##..",
	".#lkdddddddbk#.",
	"#wbdddddddddbb#",
	"#Twwlllllllklk#",
	"#BkttBtBBbBBbb#",
	"#wWWwwwwlllkkk#",
	".#TtBTtBttbBb#.",
	".#TtBTtBttbBb#.",
	".#ttBTtBttbBb#.",
	".#ttBttBtbbBb#.",
	".#lwwwwllllkk#.",
	"..#bBbbbBbbd#..",
	"...#########..."
]
const PACK := [
	"...#######....",
	"..#BTTtttb#...",
	"..#t#ddd#b#...",
	".##B#####B##..",
	"#tttTTtttBBB#.",
	"#TyyyTTTTttB#.",
	"#tyyTTTTttBB#.",
	"#tTTtttttBBb#.",
	"#BttBBbbBbbb#.",
	"#bbbkTTkbbbx#.",
	"#BBbkTTkbbbB#.",
	"#tBBbxxbbBbB#.",
	"#tttBbbBBbBB#.",
	"#tTtBbbBtBbb#.",
	"#TttBbbBtBbb#.",
	"#tttBbbBBBbb#.",
	".#BBBBbBbbb#..",
	"..#########..."
]
var body: CanvasItem
var job: String
var face: Texture2D
var cap: Texture2D
var item: Texture2D
var palette := {}


func prepare(canvas: CanvasItem, kind: String) -> void:
	body = canvas
	job = kind
	for key in PALETTE:
		palette[key] = Color(PALETTE[key])
	if kind == "過橋":
		palette["h"] = Color("4b5045")
		palette["m"] = Color("747665")
	var rows := HEAD.duplicate()
	if kind == "理菜":
		rows[10] = ".#bdxbbBBbsSxxxss#."
		rows[11] = ".#ddbpSSbbpSSS#Ssp#"
		rows[12] = ".#ddbspsbxpSsS#SSS#"
		rows[13] = "..#dbbssxpSspssSSS#"
		rows[14] = "..#ddbbxpppBBbbbp#."
		rows[15] = "...#ddbxbpBBbxxBb#."
		rows[16] = "....##pbbBBBbbbBx#."
		rows[17] = ".....#psbbBbbbbb#.."
		rows[18] = ".....#pssbbbxbb#..."
		rows[19] = ".....#pssSs#b##...."
		palette["B"] = Color("865f49")
	elif kind == "取水":
		rows[9] = "#rrrrbbbbbssSbbSs#."
		rows[11] = ".#ddbpSSbxsSSx#ssp#"
		rows[12] = ".#ddbspsbxsSL##SSs#"
		rows[13] = "..#dbbssxpSSsssSS#."
		rows[14] = "..#ddbbxpsSsssSSp#."
		rows[15] = "...#ddbxpsSSSsrS#.."
		rows[16] = "....##bpssSSSSSp#.."
		rows[17] = ".....#ppppssssx#..."
	face = _sprite(rows)
	match job:
		"取水":
			cap = _sprite(KERCHIEF)
			item = _sprite(BUCKET)
		"理菜":
			cap = _sprite(STRAW)
		"過橋":
			cap = _sprite(HAIR)
			item = _sprite(PACK)


func _sprite(rows: Array) -> Texture2D:
	var img := Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key != ".":
				img.set_pixel(x,y,palette[key])
	return ImageTexture.create_from_image(img)


func _box(x: float, y: float, w: float, h: float, key: String) -> void:
	body.draw_rect(Rect2(roundf(x),roundf(y),w,h),palette[key])


func _stroke(a: Vector2, b: Vector2, key: String, width: float) -> void:
	body.draw_line(a.round(),b.round(),palette[key],width)


func _boot(hip: Vector2, foot: Vector2, far_leg: bool, lift: float) -> void:
	var knee := hip.lerp(foot,.48)+Vector2(3.+lift*2,0)
	for part in [[hip,knee],[knee,foot]]:
		_stroke(part[0],part[1],"#",7)
		_stroke(part[0],part[1],"d" if far_leg else "k",5)
	_stroke(knee+Vector2(-1,1),foot,"b" if far_leg else "B",2)
	_box(foot.x-3,foot.y-2,7,5,"#")
	_box(foot.x,foot.y,7,3,"#")
	_box(foot.x-2,foot.y-1,5,3,"b")
	_box(foot.x+1,foot.y,4,1,"B")


func _arm(shoulder: Vector2, hand: Vector2, far_arm: bool) -> void:
	var elbow := shoulder.lerp(hand,.54)+Vector2(-2,2)
	_box(shoulder.x-3,shoulder.y-2,6,5,"k")
	_stroke(shoulder,elbow,"#",8)
	_stroke(elbow,hand,"#",6)
	_stroke(shoulder,elbow,"k" if far_arm else "w",6)
	_stroke(elbow,hand,"p" if far_arm else "s",4)
	if not far_arm:
		_stroke(shoulder-Vector2(1,0),elbow-Vector2(1,1),"W",2)
	_box(elbow.x-3,elbow.y-2,7,3,"l" if far_arm else "W")
	if not far_arm:
		_box(elbow.x-3,elbow.y-2,2,3,"w")
		_box(elbow.x,elbow.y,3,1,"l")
	_box(hand.x-2,hand.y-1,5,5,"x")
	_box(hand.x-1,hand.y-1,4,4,"p" if far_arm else "s")
	_box(hand.x,hand.y,3,1,"S")


func _clothes(shoulder: Vector2, waist: Vector2, wave: float) -> void:
	var water := job == "取水"
	var cloak := job == "過橋"
	var dark := "u" if water else ("g" if cloak else "b")
	var mid := "n" if water else ("h" if cloak else "B")
	var lit := "a" if water else ("m" if cloak else "t")
	_stroke(shoulder,waist,"#",15)
	_stroke(shoulder,waist,mid,13)
	_stroke(shoulder+Vector2(4,0),waist+Vector2(5,0),lit,3)
	_stroke(shoulder-Vector2(5,0),waist-Vector2(5,0),dark,4)
	_stroke(shoulder+Vector2(-5,0),shoulder+Vector2(4,0),lit,4)
	var length := 12 if water else (7 if cloak else 3)
	for y in range(-3,length):
		var f := float(y+3)/(length+3)
		var x := waist.x-maxf(0,2+wave)*f
		var w := 7.+f*(3 if water else 1)
		_box(x-w-1,waist.y+y,roundf(2*w)+2,1,"#")
		if y+1 == length: continue
		_box(x-w,waist.y+y,roundf(2*w),1,dark)
		_box(x-w*.66,waist.y+y,roundf(w*.66),1,mid)
		_box(x-w*.4,waist.y+y,2,1,lit)
		if y>0 and y<length-2:
			_box(x-w*.66,waist.y+y,1,1,dark)
		_box(x+2,waist.y+y,roundf(w-3),1,"w" if water else mid)
		if water:
			_box(x+w-3,waist.y+y,2,1,"W")
			if y==length-3:
				_box(x-w+1,waist.y+y,roundf(w),1,"a")
				_box(x+2,waist.y+y,roundf(w-3),1,"l")
	_box(waist.x-7,waist.y-4,15,3,"b")
	_box(waist.x+4,waist.y-4,2,2,"T")
	if cloak:
		_stroke(shoulder-Vector2(7,0),shoulder+Vector2(7,2),"g",8)
		_stroke(shoulder-Vector2(7,0),shoulder+Vector2(7,2),"m",5)
		_stroke(shoulder+Vector2(-5,-1),shoulder+Vector2(6,1),"M",1.5)
		body.draw_texture(item,(shoulder+Vector2(-16,-3)).round())
		_stroke(shoulder+Vector2(-2,-1),waist+Vector2(5,-3),"t",2)
	elif water:
		_stroke(shoulder-Vector2(4,3),shoulder+Vector2(5,1),"W",3)
	else:
		_stroke(shoulder-Vector2(4,3),shoulder+Vector2(6,-1),"r",4)
		_stroke(shoulder-Vector2(4,3),shoulder+Vector2(4,-2),"o",1)


func render(direction: int, gait: Gait, time: float, closed: bool, work: float, filled: bool, index: int) -> void:
	var water := job == "取水"
	var farmer := job == "理菜"
	var reach := smoothstep(.1,.38,work)*(1.-smoothstep(.65,.92,work))
	var bend := reach*(1.0 if farmer else (.53 if water else .04))
	var pick := sin(work*TAU*3.)*reach
	var wave := cos(gait.phase)*gait.weight
	var rise := Gait.foot_lift(gait.phase)*gait.weight
	var lift := gait.body_shift().y*1.4
	var breathe := sin(time*1.83)*.57
	var waist := Vector2(-2.-2.*bend,37.+lift+6.*bend)
	var shoulder := waist + Vector2(1.+bend*10.,-13.+bend*5.+breathe)
	var head := shoulder + Vector2(-9.+3.*bend,-21.+pick)
	var far_foot := Vector2(2.-wave*7.,54.-maxf(0,-rise)*4.)
	var foot := Vector2(-5.+wave*7.,55.-maxf(0,rise)*4.)
	body.draw_set_transform(Vector2(0,23),0.,Vector2(1.,.27))
	body.draw_circle(Vector2.ZERO,15,Color("241d1e87"))
	body.draw_set_transform(Vector2(0,-34),0.,Vector2(direction,1))
	_boot(waist+Vector2(1,0),far_foot,true,maxf(0,-rise))
	_boot(waist,foot,false,maxf(0,rise))
	var swing := cos(gait.phase-.24)*gait.weight*5.
	var palm := shoulder + Vector2(2.-swing,15.-absf(swing)*.26)
	_arm(shoulder+Vector2(4,0),shoulder+Vector2(6.+swing+reach*6.,14.-bend*3.),true)
	_clothes(shoulder,waist,wave)
	body.draw_texture(face,head.round())
	if closed: _box(head.x+13,head.y+11,3,3,"S")
	if closed: _box(head.x+14,head.y+13,2,1,"b")
	if water:
		body.draw_texture(cap,(head+Vector2(-2,-1)).round())
		palm = shoulder+Vector2(6.-swing*.32+reach*8.,11.-reach*(12. if index == 0 else 5.))
		var rim := (palm+Vector2(2.-wave*2.,6.)).round()
		_stroke(palm,rim+Vector2(-6,3),"d",2)
		_stroke(palm,rim+Vector2(6,3),"d",2)
		body.draw_texture(item,rim-Vector2(7,0))
		if filled:
			_box(rim.x-4,rim.y+2,9,2,"a")
			_box(rim.x-2,rim.y+2,4,1,"A")
	elif farmer:
		body.draw_texture(cap,(head+Vector2(-6,-4)).round())
		palm += Vector2(reach*9.,-reach*11.+pick*2.8)
		var blade := palm+Vector2(8.,4.+pick*2.)
		_stroke(palm-Vector2(4,2),blade,"d",3)
		_stroke(palm-Vector2(4,3),blade+Vector2.UP,"t",1.5)
		_stroke(blade,blade+Vector2(-2,5),"u",4)
		_stroke(blade,blade+Vector2(-2,4),"A",2)
		if pick>.65:
			_box(blade.x+5,blade.y+2,2,2,"b")
			_box(blade.x+8,blade.y,1,1,"l")
	else:
		body.draw_texture(cap,(head+Vector2(-1,-1)).round())
		if index == 0:
			palm = palm.lerp(shoulder+Vector2(5,4),reach)
		else:
			palm = palm.lerp(head+Vector2(18,9),reach)
	_arm(shoulder-Vector2(1,0),palm,false)
	body.draw_set_transform(Vector2.ZERO)

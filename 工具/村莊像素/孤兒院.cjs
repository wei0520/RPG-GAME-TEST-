// 與外庭座標重合。主門 (834,352)，煙囪 (185,36)，東翼南牆 y566。
module.exports=({init,part,rect,oval,line,box,poly,rand,one,timber,wall,arch,shingles,beam,sprig,ivy,png})=>{
init(1672,596)
function facade(x,y,w,h){
 part('院牆'+x)
 rect(x,y,w,h,18)
 rect(x+3,y,w-6,h-40,20)
 for(let i=0;i<w/2;i++){
  let u=rand(x+5,x+w-18),v=rand(y+5,y+h-46)
  rect(u,v,rand(3,13),one(1,2,3),one(19,21))
 }
 wall(x,y+h-39,w,39,32,13,()=>19)
 timber(x,y+h-49,w,10)
 rect(x,y,w,16,18)
 rect(x,y+16,w,7,20)
 for(let u of [x+2,x+w-15])timber(u,y,13,h-36)
 timber(x,y,w,10,3)
}
function light(x,y){
 part('院窗'+x)
 box(x-36,y-6,75,88,19)
 timber(x-34,y-4,68,81,3)
 rect(x-28,y+3,56,67,1)
 for(let a of [-24,4])for(let b of [6,38]){
 let u=x+a,v=y+b
 rect(u,v,21,28,10)
 poly(11,u,v+20,u+20,v+2,u+20,v+23,u,v+26)
 rect(u+1,v+23,19,4,12)
 rect(u+3,v+4,2,13,13)
 line(u,v+15,u+20,v+15,3,2)
 line(u+10,v,u+10,v+27,3,2)
 }
 for(let d of [-1,1]){
 let u=x+(d<0?-58:35)
 timber(u,y,23,72,4)
 for(let j of [10,53]){rect(u,y+j,23,6,2);rect(u+2,y+j,18,1,5)}
 for(let j of [6,14])rect(u+j,y+2,1,66,3)
 }
 timber(x-42,y+74,84,10,5)
 rect(x-36,y+84,77,3,18)
}
function gable(x,y,r){
 poly(18,x-r,y+r,x,y,x+r,y+r)
 poly(20,x-r+20,y+r-6,x,y+15,x+r-20,y+r-6)
 for(let d of [-1,1]){
 beam(x,y,x+d*r,y+r,14,4)
 beam(x,y-5,x+d*r,y+r-5,7,26)
 beam(x+4*d,y+r-10,x+d*r*.42,y+r*.45,8,3)
 }
 timber(x-6,y+8,12,r)
 timber(x-r,y+r,r*2,14,4)
}
facade(8,183,1656,169)
for(let x of [76,422,733,935,1131,1413,1620]){
 part('承柱'+x)
 for(let d of [-1,1])beam(x,247,x+d*46,200,9)
 timber(x-6,193,13,122)
}
for(let x of [271,594,1058,1507])light(x,219)
part('西坡')
shingles(0,65,1672,9,15,0,27,24)
timber(0,54,1672,12,26)
timber(0,198,1672,12,3)
part('煙道')
wall(158,40,55,79,25,13,()=>19)
wall(152,31,67,14,35,14,()=>20)
rect(161,30,47,3,1)
for(let x of [111,432,1590]){
 part('頂窗'+x)
 rect(x-36,119,72,45,3)
 rect(x-29,122,58,34,11)
 for(let i=-21;i<26;i+=14)rect(x+i,122,4,35,2)
 gable(x,77,44)
 timber(x-43,157,86,8)
}
part('拱門')
arch(834,270,57,21,15,20)
for(let x of [756,891])wall(x,270,21,78,21,19,()=>19)
oval(834,270,57,57,1)
rect(777,270,114,81,1)
for(let i=-51;i<51;i+=9){
 let y=271-Math.floor(Math.sqrt(52**2-(Math.abs(i+4)+4)**2))
 timber(834+i,y,10,349-y,4)
}
rect(832,219,4,129,1)
for(let d of [-1,1]){
 for(let y of [269,324]){
 let x=d<0?780:856
 rect(x,y,32,6,1);rect(x+1,y+1,30,2,11)
 for(let i of [4,25])rect(x+i,y+2,2,2,14)}
 let x=834+12*d
 oval(x,299,6,7,1);oval(x,298,5,6,6);oval(x,298,3,4,2)
}
gable(834,74,104)
oval(834,137,19,19,2);oval(834,137,15,15,10)
for(let d of [-1,1])line(823,137+10*d,845,137-10*d,4,3)
for(let x of [741,927]){
 timber(x-10,185,20,161)
 wall(x-15,319,30,30,30,15,()=>20)
 beam(x,230,x+(x<834?42:-42),186,11)
}
rect(834,183,2,22,2)
box(824,201,22,24,1);rect(828,205,14,15,44);rect(830,207,9,11,46);rect(834,205,2,15,3)
for(let i=0;i<4;i++){
 let x=746-i*9,y=346+14*i
 wall(x,y,176+i*18,15,56,15,()=>19)
 rect(x+1,y,174+i*18,6,21)
 rect(x+1,y+5,174+i*18,1,22)
}
part('東翼')
facade(1154,395,225,171)
light(1266,432)
part('翼瓦')
shingles(1131,148,135,18,15,-1,27,23)
shingles(1266,13,135,18,15,1,26,23)
timber(1260,12,12,271,26)
gable(1266,267,135)
oval(1266,349,24,24,2);oval(1266,349,20,20,10)
for(let i=-12;i<17;i+=8)rect(1266+i,334,3,31,3)
for(let x of [114,121,454,466,477,968,1618,1628,1633]){
 part('藤'+x);ivy(x,202,rand(7,25))
}
for(let [x,y] of [[25,352],[90,352],[193,352],[363,352],[697,352],[970,352],[1396,352],[1580,352],[1169,566],[1331,566],[1370,566]]){
 part('牆根'+x)
 for(let i=0;i<7;i++)sprig(x+rand(-26,22),y+rand(-5,6),10)
}
png('孤兒院')
init(276,428)
// 兩三塊大踏石並排，從門階逐漸收窄到山道的第一階。
const rows=[[66,82,57],[114,81],[38,99,53],[74,91],[103,63],[49,87,36],[83,72],[48,109],[92,51],[31,71,49],[59,83],[89,46],[55,76],[41,84]]
let y=7
for(let [j,widths] of rows.entries()){
 part('石徑'+j)
 let x=136-Math.round(widths.reduce((u,v)=>u+v,0)*.5)+rand(-8,8)-j
 for(let [i,w] of widths.entries()){
 part('踏石'+j+'-'+i)
 let v=y+rand(-3,2),h=rand(22,28),k=one(19,20,20,20,21)
 let a=rand(4,13),b=rand(4,10)
 for(let d of [3,0]){
 poly(d?17:k,x,v+8+d,x+a,v+d,x+w-b,v+2+d,x+w,v+7+d,x+w-2,v+h-6+d,x+w-b-4,v+h+d,x+9,v+h-1+d,x+1,v+h-b+d)
 }
 line(x+a,v+1,x+w-b,v+3,k+1)
 rect(x+11,v+h-4,w*.47,2,k-1)
 for(let n=0;n<5;n++)rect(x+rand(6,w-10),v+rand(6,h-7),rand(2,6),2,one(k-1,k+1))
 if(i===0&&j%3===2)sprig(x+3,v+h,8)
 if(i===widths.length-1&&j%4===1)sprig(x+w-5,v+h,6)
 x+=w+2
 }
 y+=30
}
png('院前踏石')
}

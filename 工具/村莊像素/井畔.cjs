module.exports = ({init,part,get,put,rect,oval,line,box,poly,rand,one,rn,dot,timber,brick,wall,shingles,beam,sprig,ivy,png})=>{
// 南牆與腳底為局部 y=0。門、窗、煙囪軸心依兩份建築格局定位。
function roof(name,c,y,W,H,wood=false){
 const x=c-W/2, n=Math.floor(H/15),step=H/n
 part(name+'檐下')
 timber(x+9,y+H-8,W-18,20,4)
 for(let a=x+18;a<x+W-17;a+=52){timber(a,y+H-6,10,24);dot(a+4,y+H+10,11)}
 let left=20
 poly(1,x,y+H+4,x+left,y,x+W-left,y,x+W,y+H+4)
 for(let j=n-1;j>=0;j--){
 part(name+'瓦'+j)
 let u=Math.round(x+left*(1-j/n)),b=2*c-u,v=Math.round(y+j*step)
 let i=0
 while(u<b-4){
 let a=(i==0&&j%2)?12:rand(18,27)
 if(b-u-a<11)a=b-u
 let y0=v+Math.round(2*Math.sin((u-x)/W*Math.PI*1.3)+Math.cos(j*.7+u/77))
 let d=Math.round(step)+3+one(-1,0,0,0,1),base=wood?20:27
 let k=base+one(-1,0,0,0,1)+(j===0?1:0)
 box(u-2,y0-1,a+4,d+3,wood?3:24);box(u-1,y0+1,a+1,d-1,k-1)
 box(u,y0+2,a-2,d-4,k)
 rect(u+1,y0+d-4,a-5,one(1,1,2),k+1)
 rect(u+3,y0+2,a-6,2,k-1)
 if(wood){
 for(let z=0;z<3;z++){let q=u+rand(1,a-4);rect(q,y0+rand(2,6),1,rand(3,9),one(k-1,k+1))}
 }else if(rn()<.28){
 let t=u+rand(3,a-5);line(t,y0+d-2,t+2,y0+d-6,k-1)
 rect(t-2,y0+d-3,3,1,k-1)}
 u+=a;i++
 }}
 part(name+'簷口')
 for(let side of [-1,1]){
 let z=c+side*W/2
 for(let j=-6;j<=6;j++)line(z+j-side*left,y,z+j,y+H+3,Math.abs(j)==6?1:j<-3?6:j<2?4:3)
 }
 for(let j=0;j<9;j++)line(x-6,y+H+j,c+W/2+6,y+H+j,[1,6,5,4,4,4,3,2,1][j])
 for(let i=x-2;i<x+W-20;i+=rand(22,54)){rect(i,y+H+4,rand(6,18),1,3);dot(i+6,y+H+2,10)}
 for(let u=x+left-9;u<x+W-left+8;u+=21){
 let width=Math.min(22,x+W-left+9-u)
 box(u,y-5,width,12,2)
 box(u+1,y-4,width-2,9,wood?5:27)
 rect(u+2,y-4,width-5,2,wood?7:29)
 }
}
function chimney(name,x,y){
 part(name+'煙道')
 wall(x-22,y,44,84,22,12,()=>20)
 rect(x+16,y,6,79,18)
 rect(x-23,y+12,46,3,17)
 brick(x-26,y+4,52,12,21)
 box(x-26,y,52,9,18);box(x-24,y,48,7,22);box(x-18,y+1,35,4,16)
}
function door(name,x,stone){
 part(name+'門框')
 for(let s of [-1,1]){
 if(stone)for(let i=0;i<7;i++)brick(x+(s<0?-51:34),-126+i*18,17,18,21)
 else timber(x+(s<0?-50:33),-132,17,133,4)
 }
 if(stone)brick(x-54,-137,108,18,21)
 else timber(x-56,-138,112,16,5)
 box(x-35,-120,70,121,1)
 for(let j=0;j<6;j++){
 let u=x-32+j*11,k=one(4,4,5,5)
 rect(u,-114,10,109,k);rect(u,-113,2,93,k+1)
 rect(u,-114,10,7,3)
 for(let i=0;i<4;i++)rect(u+rand(2,7),rand(-105,-37),1,rand(5,23),one(3,4,6))
 }
 if(!stone)beam(x-28,-21,x+22,-96,10,5)
 for(let v of [-102,-24]){
 let a=stone?x-31:x-6
 box(a,v,39,8,1,1);rect(a+1,v+1,36,4,9);rect(a+2,v+1,30,1,12)
 dot(a+5,v+3,12);dot(a+31,v+3,11)}
 let a=x+(stone?21:-21)
 oval(a,-55,6,8,1);oval(a,-55,4,6,10);oval(a,-55,2,4,3);dot(a-1,-58,14)
 brick(x-45,-6,90,13,20)
 rect(x-28,-5,47,2,22)
}
function windowPane(name,x,lit){
 part(name+'窗框')
 box(x-43,-121,86,68,1)
 for(let i=0;i<3;i++){
 let u=x-37+i*26
 for(let j=0;j<53;j++)for(let q=0;q<23;q++){
 let k=lit?[4,5,6,7,45][Math.floor(j/11)]:[24,25,26,27,11][Math.floor(j/11)]
 let l=(q+j)%22,m=(j+66-q)%22
 put(u+q,-113+j,l<2||m<2?3:l==2&&q<18?k==45?46:k+1:k)}
 }
 timber(x-42,-90,84,6)
 timber(x-46,-127,92,11,5)
 brick(x-50,-60,100,12,22)
 rect(x-43,-48,86,4,18)
 if(!lit)for(let s of [-1,1]){
 let z=x+(s<0?-66:42)
 timber(z,-117,24,59,4);for(let y of [-112,-71]){timber(z-1,y,26,8);dot(z+7,y+3,11)}
 }
}
function cottage(east){
 const name=east?'東屋':'西屋',x=east?161:144,doorX=east?-73:68,pane=east?73:-65
 init(east?414:344,east?391:363,east?207:172,east?379:350)
 part(name+'牆腳')
 wall(-x,-173,2*x,173,29,16,(_,v)=>v< -141?18:v> -27?19:20)
 if(east){
 rect(-x,-171,x*2,128,22)
 part(name+'灰泥')
 for(let i=0;i<100;i++){
 let u=rand(-147,144),v=rand(-159,-52)
 rect(u,v,rand(3,10),2,21);rect(u+2,v-1,rand(2,5),1,21)}
 for(let a of [-156,-9,138])timber(a,-180,17,182)
 beam(-139,-95,-90,-160,15,4);beam(77,-163,140,-101,14,4)
 timber(-161,-51,322,13,4);rect(-155,-151,308,9,19)
 }else{
 for(let v=-141;v<-3;v+=21)for(let a of [-144,119])brick(a,v,24,20,21)
 timber(-144,-157,288,15,4)
 }
 door(name,doorX,!east);windowPane(name,pane,east)
 let top=east?-300:-265
 chimney(name,east?89:-89,top-53)
 roof(name,0,top,east?376:318,east?131:105,east)
 if(!east){
 part('西屋常春藤')
 for(let [a,n] of [[-119,6],[-112,4],[2,12],[12,15],[23,7],[41,4],[57,3],[127,5]])ivy(a,-157,n)
 part('西屋補瓦')
 for(let [a,b] of [[-96,-241],[-100,-188],[-11,-183],[7,-185],[62,-219]])for(let j=0;j<16;j++)rect(a+rand(-9,9),b+rand(-4,3),rand(2,5),rand(1,3),one(33,34,35))
 }else{
 part('東屋花箱')
 timber(28,-46,93,16,5)
 for(let a of [37,106])timber(a,-44,7,21,4)
 for(let i=0;i<21;i++){
 let a=rand(33,113),v=rand(-58,-44)
 box(a-5,v,10,6,one(33,34,35));rect(a-4,v,5,2,36);if(i%3==0)rect(a,v-2,3,3,one(23,7,15))}
 }
 part(name+'牆根草')
 for(let a of [-x+6,x-9,pane-27,doorX+48])sprig(a,-1,11)
 png(name)
}
// 井沿做成橢圓的三層砌石，轆轤與繩索位於開口的後半部。
init(172,202,75,188)
part('水井石砌')
for(let j=0;j<3;j++){
 let y=-15-j*15
 for(let i=0;i<16;i++)oval(0,y-i,54,16,i<2?16:18)
 for(let i=0;i<10;i++){
 let a=i*Math.PI/10-j%2*.14,b=a+.285,k=one(19,20,20,21)
 let u=Math.cos(a)*53,v=Math.sin(a)*15+y,m=Math.cos(b)*53,n=Math.sin(b)*15+y
 poly(k-1,u,v-14,m,n-14,m,n,u,v)
 poly(k,u-1,v-13,m+1,n-13,m+1,n-3,u-1,v-2)
 line(u-2,v-13,m+1,n-13,k+1)
 }}
oval(0,-59,55,18,1);oval(0,-60,54,18,22);oval(0,-60,41,13,17);oval(0,-57,39,10,24)
for(let i=0;i<14;i++){let a=i*Math.PI/7;line(41*Math.cos(a),-60+13*Math.sin(a),54*Math.cos(a),-60+18*Math.sin(a),18,2)}
rect(-25,-53,23,1,27);rect(2,-54,11,1,10)
part('井柱')
for(let a of [-48,38]){timber(a,-143,11,89);dot(a+4,-65,12)}
timber(-53,-109,111,10,5)
for(let i=-13;i<15;i+=3){rect(i,-112,3,17,5);rect(i,-112,2,14,22);rect(i,-111,2,3,23)}
rect(-2,-102,4,55,4);rect(-1,-101,2,53,22)
rect(54,-106,5,23,1);rect(55,-106,2,21,12);timber(52,-90,15,7)
roof('井',0,-170,123,34,true)
part('井桶')
box(36,-30,31,32,1);rect(38,-26,27,25,5)
for(let u=39;u<65;u+=5)rect(u,-26,2,24,u>52?4:6)
for(let y of [-20,-9]){rect(36,y,31,4,9);rect(38,y,21,1,13)}
oval(51,-28,15,5,1);oval(51,-28,12,3,4);rect(44,-28,12,1,11)
line(39,-26,49,-42,10,2);line(50,-42,64,-26,10,2)
sprig(-47,-2,6)
png('井畔水井')

cottage(false);cottage(true)

// 踏面較亮，鼻口向前突出，立面上半部留深褐色的遮光帶。
// 每階放整片或兩片石板，中央踏磨處與兩側的缺口不等寬。
init(188,232,94,0)
const steps=[
 [3, 21, 62, 64,-23], [24,23,65,63], [47,24,65,68,32],
 [71,21,67,68,-44], [92,26,70,69], [118,25,70,73,16],
 [143,27,73,74], [170,24,76,74,-31], [194,29,78,79,46]]
for(const [j,[y,h,L,R,seam]] of steps.entries()){
 const nose=y+Math.round(h*.54)
 part('石階/'+j)
 // 一級的連續投影，橫縫向兩側陷入泥土。
 box(-L-2,y,L+R+3,h+3,17)
 const cuts=seam===undefined?[-L,R]:[-L,seam,R]
 for(let b=1;b<cuts.length;b++){
  part('石階/'+j+'石板'+b)
  let a=cuts[b-1],end=cuts[b],w=end-a,k=one(20,21,21,21)
  let lip=nose+rand(-1,1), drop=rand(1,2)
  for(let i=a;i<end;i++){
   let wear=Math.round(1.1*Math.sin(i*.076+j))+(Math.abs(i)<24?1:0)
   let chip=(Math.abs(i-a-2)<3?2:0)+(Math.abs(i-end+3)<3?1:0)
   let n=lip-chip+(wear>1?1:0)
   let foot=y+h-1-(i<a+3||i>=end-2?1:0)
   if(i===a)continue
   rect(i,y+1,1,foot-y-1,18)
   rect(i,n+5,1,Math.max(1,foot-n-5),i<a+6||i>end-7?18:19)
   rect(i,n,1,3,17)
   rect(i,n+3,1,2,18)
   rect(i,y+1,1,n-y-1,k)
   rect(i,y+1,1,drop+1,19)
   rect(i,n-2,1,2,wear>0?22:21)
   if(wear>=1&&chip===0)put(i,n-1,23)
   if(Math.abs(i)<24&&wear>=1)put(i,n-3,22)
  }
  for(let m=0;m<w/12;m++){
   let x=rand(a+4,end-10),v=rand(y+4,nose-4)
   rect(x,v,rand(2,7),1,one(20,20,22))
   if(m%2===0)rect(x,nose+rand(5,8),rand(3,7),1,one(18,20))
  }
  let u=rand(a+4,end-10)
  if(j===1 || j===7&&b===1 || j===5&&b===2) {
    const edge=j===1?u+2:end-9
    poly(19,edge-1,lip,edge+2,lip-4,edge+5,lip-3,edge+10,lip)
    line(edge,lip-2,edge+3,lip-4,22)
    line(edge+2,lip-4,edge+1,lip-6,18)
    line(edge+1,lip-6,edge-4,lip-8,18)
    rect(edge+2,lip,5,1,18)
  }else if(j!==3){
    const width=rand(3,7)
    rect(u,lip-2,width,2,19)
    rect(u+1,lip-3,width-2,1,20)
    rect(u+2,lip-4,width,1,22)
  }
 }
 for(let sign of [-1,1]){
  part('階側苔痕'+j+'/'+sign)
  let edge=sign>0?R:-L
  let run=one(5,6,10,14,22)
  for(let d=0;d<run;d++){
    let u=edge+sign*rand(-run,4),v=y+rand(0,6)
    box(u,v,rand(3,7),rand(2,5),one(33,34,35),1)
    if(d%3===0)rect(u,v-1,3,1,36)
    if(d%4===1)rect(u,nose+3,3,rand(2,6),34)
  }
  if((j+sign+1)%3===0)sprig(edge+sign*3,y+17,10,35)
 }
}
part('階腳')
for(let i=0;i<32;i++){
 let x=rand(-77,77), y=rand(222,227)
 box(x,y,rand(2,6),3,one(18,19,20,21),1)
}
png("坡道石階")

// 每個岩塊以一個頂面、背光斷面和數條有轉折的裂隙構成。所有尺寸直接在最終網格落筆。
// 岩面和民宅同用一套暖灰石色，最深色只給裂縫和腳底。
const rockTone=[17,18,19,20,21,22,23,23,17]
function stone(k){return k>=8&&k<=16?rockTone[k-8]:k}
function crag(key,x,y,w,h,k=11,moss=0){
 part(key+'斷面')
 const lean=rand(-17,19)*.01
 function point(u,v){return [x+Math.round((u+lean*v)*w),y-Math.round(v*h)]}
 function face(c,...p){let a=[];for(let i=0;i<p.length;i+=2)a.push(...point(p[i],p[i+1]));poly(stone(c),...a)}
 function seam(c,d,...p){for(let i=0;i<p.length-2;i+=2)line(...point(p[i],p[i+1]),...point(p[i+2],p[i+3]),stone(c),d)}
 let a=rand(-33,-10)*.01,b=rand(13,32)*.01,ledge=rand(58,83)*.01
 face(9,-.52,.09,-.49,.34,-.43,.41,-.39,.68,-.35,.71,-.32,.87,a,.99,b,.96,.4,.77,.44,.56,.49,.51,.52,.05,.23,-.01,-.22,.01)
 face(k-2,-.50,.11,-.44,.45,-.31,.86,a,.98,b,.93,.42,.7,.48,.42,.5,.07,.19,.025,-.23,.05)
 face(9,.1,.075,.21,.28,.16,.61,b,.89,.42,.70,.46,.22,.45,.07)
 face(k-1,-.48,.15,-.38,.5,-.29,.85,a,.98,b,.93,.13,ledge,.17,.47,.07,.24,-.17,.13,-.39,.25)
 face(k,-.36,.4,-.27,.82,a,.97,b,.93,.15,ledge,-.04,ledge-.04,-.17,ledge-.21)
 face(12,-.31,.85,a,1,b,.96,.19,ledge+.04,-.04,ledge,-.18,ledge+.05)
 seam(13,1,-.26,.89,a,.99,b,.96)
 seam(k,2,-.34,.51,-.25,.8,-.11,.81)
 face(k-1,.25,.72,.38,.65,.41,.45,.33,.46)
 if(h>42){
 part(key+'條紋')
// 近側的缺角露出淺色新石，層理順著斜面走。每道層理由不同的斷口起筆。
let shift=rand(-10,10)*.01
face(11,-.34,.49,-.24,.80,-.15,.78,-.24,.57)
face(13,-.31,.84,a,.99,.08,.96,-.11,.91)
face(12,.04,.70,.14,.75,.12,.68,.025,.63)
face(9,.26,.52,.36,.58,.43,.3,.39,.21)
face(9,-.38,.18,-.29,.32,.04,.23,.10,.20,-.07,.12)
seam(12,1,-.43,.34,-.33,.51,-.28,.68)
seam(13,1,-.21,.76,-.12,.78,.01,.77)
for (let i=0;i<Math.round(w*.18);i++){
 let [u,v]=point(rand(-33,22)*.01,rand(23,92)*.01)
 let old=get(u,v)
 if(old<18||old>22)continue
 let l=rand(2,6),c=old+one(-1,1)
 rect(u,v,l,1,c);rect(u+1,v-1,l-1,1,c)
 if(i%4==1)rect(u+3,v-2,3,1,c)}
part(key+'裂隙')
 // 石層依走向剝落，裂縫沿斷面轉向，迎光側露出碎邊。
 const dir=one(-1,1), z=rand(-13,9)*.01+shift
 const tier=rand(39,61)*.01
 seam(12,1,z,.87,z+dir*.05,.71,z+dir*.015,tier+.06,z+dir*.13,tier)
 seam(9,1,z+.01,.86,z+.01+dir*.05,.71,z+.01+dir*.015,tier+.06,z+.01+dir*.13,tier)
 seam(8,1,z+dir*.13,tier,z+dir*.14,tier-.055,z+dir*.095,tier-.15)
 if(rn()>.35)seam(9,1,z+dir*.018,tier+.06,z-dir*.11,tier+.025,z-dir*.16,tier-.03)
 if(rn()>.52)seam(10,2,-.35,.36,-.21,.39,-.18,.34,-.07,.35)
 if(w>85){
  seam(9,2,.24,.13,.22,.27,.28,.32,.31,.45)
  seam(12,1,.21,.28,.27,.34,.30,.45)
  seam(10,1,-.19,.8,-.24,.69,-.224,.65,-.29,.51)
 }
 for(let j=0;j<Math.floor(w*.14);j++){
 let [u,v]=point(rand(-32,26)*.01,rand(23,86)*.01),c=get(u,v)
 if(c>=18&&c<=21)rect(u,v,rand(2,6),rand(1,3),c-1)}
 }
 if(moss&&w>19){
  part(key+'地衣')
  const mx=rand(-23,9)*.01
  for(let j=0;j<(w>68?3:1);j++){
   let [a,b]=point(mx+j*.095,.90-j*.075)
   for(let i=0;i<Math.min(w*.38,32);i++){
    let u=a+rand(-11,7),v=b+rand(-5,6)
    if(get(u,v)<17)continue
    let l=rand(2,7),t=rand(2,4)
    box(u,v,l,t,one(33,34,34,35),1)
    if(i%3===1)rect(u+1,v,l-1,1,one(35,36))
   }
  }
  if(moss>1)sprig(...point(mx,.93),7,35)
 }
}
function bank(key,x,y,W,H,layout,bareness){
 for(let [i,[u,z,r,d]] of layout.entries()){
 let q=key+'/'+i
 crag(q,x+Math.round(u*W),y-Math.floor(z*H),Math.round(r*W),Math.round(d*H),i%3?11:12,bareness?(i===2?1:0):[1,2,0,0,1,0,0,1][i%8])}
 for(let j=0;j<W/54;j++){
 part(key+'碎石位置'+j)
 let a=x+Math.round(rand(-41,41)*W/100),d=rand(1,9),r=rand(13,27)
 crag(key+'岩屑'+j,a,y+d,r,Math.round(r*.52),11,0)
 }
 part(key+'岩腳')
 for(let j=0;j<W/46;j++){
 let a=Math.round(x+rand(-42,42)*W/100)
 let v=y+rand(1,7)
 if(j%2===0)sprig(a,v,10,35)
 else {let q=rand(7,17);box(a,v-5,q,6,18);box(a+1,v-6,q-2,4,19);rect(a+2,v-6,3,1,21)}
 }}
const ridges=[
 [[-.31,.02,.3,.76],[-.08,.06,.34,.97],[.19,.04,.36,.66],[.377,0,.21,.34],[-.39,0,.18,.34],[-.22,0,.2,.52],[.03,0,.28,.4],[.21,0,.15,.22]],
 [[-.32,0,.28,.49],[-.08,.08,.32,.72],[.13,0,.35,.97],[.35,0,.24,.76],[-.387,0,.18,.19],[-.14,0,.21,.38],[.09,0,.26,.28],[.391,0,.17,.29]],
 [[-.29,0,.33,.82],[.09,.04,.36,.59],[.33,.04,.26,.74],[-.38,0,.16,.33],[-.08,0,.2,.78],[.13,0,.21,.43],[.36,0,.22,.29]],
 [[-.37,0,.2,.51],[-.205,.05,.26,.76],[.11,.06,.43,.84],[.39,0,.18,.48],[-.27,0,.2,.3],[.05,0,.3,.45],[.20,0,.21,.26]]]
for(let [name,tall,sizes] of [['崖壁',true,[288,352,416,496,576,672]],['苔岩',false,[112,160,208,272,328,376,432]]]){
 const pitch=tall?752:496,rise=tall?320:160
 init(pitch*4,rise*sizes.length)
 sizes.forEach((w,j)=>ridges.forEach((r,i)=>{
 let q=name+j+'-'+i
 bank(q,pitch*(i+.5),(j+1)*rise-13,w,Math.round(w*(tall?[.40,.37,.43,.35]:[.26,.32,.24,.28])[i]),r,i===3)
 }))
 png(name)
}
init(1600,108)
// 階左是覆苔大石，階右是被沖散的小碎石。中央 188 格保留給石階。
for(const [i,[x,y,w,h,moss]] of [
 [46,89,63,24,0],[81,92,27,13,1],[139,65,42,18,0],
 [297,87,88,28,1],[350,92,35,15,0],[384,56,30,12,0],
 [525,78,52,23,1],[565,68,87,47,1],[615,82,114,72,2],
 [570,86,39,21,0],[652,88,51,25,0],[680,92,21,13,1],
 [926,89,45,24,0],[953,93,25,13,1],[1008,60,58,17,1],
 [1071,84,84,25,0],[1112,87,45,17,1],[1147,82,19,9,0],
 [1293,82,62,43,2],[1326,89,35,14,0],[1474,75,118,33,1],[1529,87,37,24,0]
].entries())crag('坡石'+i,x,y,w,h,i%3?11:12,moss)
part('階口荒草')
for(let [x,y,n] of [[210,45,10],[321,76,5],[469,58,17],[524,61,25],[621,93,8],[687,68,13],[982,83,8],[1073,84,16],[1262,44,14],[1332,76,7]]){
 for(let i=0;i<n;i++){
 let a=x+rand(-45,33),b=y+rand(-9,7),t=rand(-11,7),l=rand(6,19)
 line(a,b,a+t,b-l,34,2);line(a,b,a+t,b-l-1,36)
 if(i%6===0)sprig(a,b,11,35)
 }}
png('階旁碎岩')
init(336,78)
for(let i=0;i<3;i++){
 const x=56+i*112
 crag('溪石'+i,x,61,57,[32,39,27][i],12,i%2)
 crag('溪石小'+i,x-29,62,21,15,11,0);sprig(x+25,63,9);sprig(x-19,64,5)}
png('溪石')

}

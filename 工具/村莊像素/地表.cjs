// 原創地表圖塊及村道樹木。草葉、苔斑、土脊繪在同一個像素格上。
const fs=require('fs'),z=require('zlib'),path=require('path')
const colors=(`22232a 30292c 413336 58443d 765744 99734f b99060 d7b77b
22292d 2c3937 38493d 4b5a40 646d45 83874d ab9e5b c7b96e d6c97b ead996
344339 425346 4e5c4a 5c674e 697352 797e56 85895d 9f9963 b4a465 c1ae6e
665246 7c6554 8d735f 998065 a88f70 b49b79 c3a882 d3b78e dfc699 e9d3a5
383036 584d44 75624d 9b8966 bdb080 d2c69e f1dcad 904e39 b26940 cc8451`).split(/\s+/).map(v=>parseInt(v,16))
let mask=null,seed=18323
function part(name){seed=2166136261;for(const c of name)seed=Math.imul(seed^c.charCodeAt(0),16777619)>>>0}
const rn=()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296)
const rand=(a,b)=>Math.floor(rn()*(b-a+1))+a, one=(...a)=>a[Math.floor(rn()*a.length)]
let w,h,ox,oy,A
function init(W,H,x=0,y=0){w=W;h=H;ox=x;oy=y;A=new Int16Array(w*h).fill(-1)}
function put(x,y,k){x=Math.round(x)+ox;y=Math.round(y)+oy;if(x>=0&&y>=0&&x<w&&y<h)A[y*w+x]=k}
function get(x,y){return A[(Math.round(y)+oy)*w+Math.round(x)+ox]??-1}
function rect(x,y,W,H,k){for(let j=0;j<H;j++)for(let i=0;i<W;i++)put(x+i,y+j,k)}
function line(x,y,u,v,k,d=1){let n=Math.max(Math.abs(x-u),Math.abs(y-v),1);for(let i=0;i<=n;i++)rect(x+(u-x)*i/n,y+(v-y)*i/n,d,d,k)}
function poly(k,...ar){
let yy=ar.filter((_,i)=>i%2),n=ar.length
for(let y=Math.ceil(Math.min(...yy));y<Math.max(...yy);y++){let cross=[]
for(let i=0;i<n;i+=2){let j=(i+2)%n,a=ar[i+1],b=ar[j+1];if((y>=a)!=(y>=b))cross.push(ar[i]+(ar[j]-ar[i])*(y-a)/(b-a))}
cross.sort((a,b)=>a-b);for(let j=0;j<cross.length;j+=2)for(let x=Math.round(cross[j]);x<Math.round(cross[j+1]);x++)put(x,y,k)}}
function oval(x,y,a,b,k){for(let i=-b;i<=b;i++){let m=Math.round(a*Math.sqrt(1-(i/b)**2));rect(x-m,y+i,2*m+1,1,k)}}
function box(x,y,a,b,k,c=2){rect(x+c,y,a-2*c,b,k);rect(x,y+c,a,b-2*c,k);if(c>1)rect(x+1,y+1,a-2,b-2,k)}
function png(name){
let u=n=>{let b=Buffer.alloc(4);b.writeUInt32BE(n>>>0);return b}
let tag=(s,data)=>{let a=Buffer.concat([Buffer.from(s),data]);return Buffer.concat([u(data.length),a,u(z.crc32(a))])}
let raw=Buffer.alloc((w*4+1)*h)
for(let j=0;j<h;j++)for(let i=0;i<w;i++){let k=A[j*w+i];if(k>=0){if(k>=48)throw Error(k);raw.writeUInt32BE((colors[k]*256+(mask?mask[j*w+i]:255))>>>0,j*(4*w+1)+4*i+1)}}
fs.writeFileSync(name+'.png',Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),tag('IHDR',Buffer.concat([u(w),u(h),Buffer.from([8,6,0,0,0])])),tag('IDAT',z.deflateSync(raw,{level:9})),tag('IEND',Buffer.alloc(0))]));console.log(name,w,h,new Set(A.filter(n=>n>=0)).size)}

// 場景座標上的無縫色塊。大形定出草坡，小形只咬開邊界。
function field(nx,ny){
 let vals=Array.from({length:nx*ny},()=>rn()-.5)
 return (x,y)=>{
 let a=x*nx/w+nx,b=y*ny/h+ny,i=Math.floor(a),j=Math.floor(b)
 let u=a-i,v=b-j
 u=u*u*(3-2*u);v=v*v*(3-2*v)
 let p=(X,Y)=>vals[X%nx+nx*(Y%ny)]
 return ((1-u)*p(i,j)+u*p(i+1,j))*(1-v)+((1-u)*p(i,j+1)+u*p(i+1,j+1))*v
 }}
const clamp=(x,l,h)=>Math.max(l,Math.min(x,h))
// 土坡大色面按兩格一筆落色，葉尖和石縫仍以一格收邊。
function plane(fn,x,y){return fn(x&~1,y&~1)}
function tile(x,y,k){put((x+w)%w,(y+h)%h,k)}
function tone(x,y){return get((x+w)%w,(y+h)%h)}
function dash(x,y,a,k){for(let i=0;i<a;i++)tile(x+i,y,k)}
function tuft(x,y,k,t){
 let shapes=[['....+....','...+o..+.','o..o..o..','.o.o.o...','..ooxx...'],['......+..','..+..+...','..o.+..+.','.oo.o.o..','..oxxo...'],['.+......','..o..+..','+.o.+...','.ooo..+.','..xooo..'],['...+..','..+.+.','o.o.o.','.oxo..'],['.o..+..','..o+...','..xo..+','...oxo.'],['.......+','..+...+.','..o..o..','..o.oo.o','...xoo..']]
 let shape=shapes[t%shapes.length]
 let sign=one(-1,1)
 for(let r=0;r<shape.length;r++)for(let i=0;i<shape[r].length;i++){
 let c=shape[r][i]
 if(c!=='.')tile(x+sign*i,y+r-shape.length,c=='+'?k+2:c=='o'?k+1:k-1)}
}
seed = 18323 // 坡草主色
init(1280,768)
let rolls=field(6,7),meadow=field(14,19),bumps=field(42,65),cut=field(105,129),glints=field(193,283)
for(let y=0;y<h;y++)for(let x=0;x<w;x++){
 let u=(x+2*w+2*Math.round(plane(bumps,x,y)*18))%w
 let v=(y+2*h+2*Math.round(plane(cut,x,y)*6))%h
 let s=plane(rolls,u,v)*2.42+plane(meadow,u,v)*1.23+plane(bumps,x,y)*.65+plane(cut,x,y)*.34+plane(glints,x,y)*.18
 put(x,y,clamp(22+Math.round(s),19,25))
}
seed = 2854614621 // 短草
// 石縫間低矮的草脊、少數新芽、風倒的長草
for(let i=0;i<830;i++){
 let x=rand(0,w-1),y=rand(0,h-1),k=tone(x,y)
 if(k<19||k>25||meadow(x,y)<-.16&&rn()<.7)continue
 let n=one(1,2,2,3,5)
 for(let a=0;a<n;a++){
 let u=x+rand(-15,15),v=y+rand(-7,7)
 let dir=one(1,-1),r=rand(2,8)
 dash(u,v,r+1,k-1);dash(u+dir,v-1,r,k+1)
 if(a>0)dash(u+dir,v-2,Math.max(2,r-2),k+1)}
 if(i%2===0)for(let a=0;a<n;a++)tuft(x+rand(-13,15),y+rand(-4,6),k,rand(0,5))
}
seed = 362513697 // 新芽
for(let i=0;i<55;i++){
 let x=rand(0,w-1),y=rand(0,h-1),k=clamp(tone(x,y),19,24)
 for(let a=0;a<rand(4,9);a++){
 let u=x+rand(-22,21),v=y+rand(-8,8)
 dash(u,v,6,k-2);dash(u-1,v-1,4,k+1);dash(u+3,v-2,3,k+1)
 dash(u+2,v-3,3,k+2);dash(u+3,v-4,2,k+3)
 }}
// 草坡上的三種草束，最亮的葉尖只落在外緣。
part("坡草/捲葉")
const blades=[
 ["         +","    +   ++","   **  ** ","    ** ** ","  ** ***  ","   -----  "],
 [" +        "," **    +  ","  **  ++  ","  ****    ","   **   **","   -----  "],
 ["     +    ","   ++     ","   *   ++ ","** *  **  "," *** **   ","  ----    "]
]
for(let j=0;j<170;j++){
 let x=rand(0,w-1),y=rand(0,h-1),k=clamp(tone(x,y),20,24)
 if(meadow(x,y)<-.14)continue
 let mirror=one(1,-1)
 for(let n=0;n<one(2,3,5);n++){
  const shape=one(...blades),u=x+rand(-15,15),v=y+rand(-8,6)
  for(let row=0;row<shape.length;row++)for(let i=0;i<shape[row].length;i++){
   const c=shape[row][i]
   if(c!==' ')tile(u+i*mirror,v+row,k+(c==='-'?-2:c==='+'?3:1))
  }
 }
}
png('坡草')
seed = 1902968135 // 土層色階
init(1024,768)
let dust=field(13,15),press=field(28,52),nick=field(80,132),scuff=field(167,230)
mask=new Uint8Array(w*h)
for(let y=0;y<h;y++)for(let x=0;x<w;x++){
 let s=plane(rolls,x,y)*1.15+plane(dust,x,y)*1.36+plane(press,x,y)*.88+plane(nick,x,y)*.46+plane(scuff,x,y)*.18
 put(x,y,clamp(33+Math.round(s),31,35))
 // 只用 alpha 儲存土岸侵蝕程度。道路本身為不透明像素
 let v=meadow(x,y)*.43+bumps(x,y)*.61+cut(x,y)*.53+glints(x,y)*.31
 mask[y*w+x]=clamp(Math.round(128+v*216),10,245)
}
seed = 1625059878 // 土脊
for(let i=0;i<385;i++){
 let x=rand(0,w-1),y=rand(0,h-1),k=clamp(tone(x,y),31,34)
 if(dust(x,y)<-.1&&i%2===0)continue
 for(let j=0;j<one(1,2,3,4,5);j++){
 let u=x+rand(-18,18),v=y+rand(-9,9),d=rand(3,12)
 dash(u,v,d,k-1);dash(u+1,v+1,d-2,k+1)
 if(d>6)dash(u+2,v+2,d-5,k+1)
 if(d>8)dash(u+3,v-1,4,k-1)
 }
 if(i%4===0)for(let j=0;j<rand(1,4);j++){
 let u=x+rand(-10,12),v=y+rand(-6,5)
 dash(u,v,4,30);dash(u+1,v-1,4,32);dash(u+1,v-2,2,36)}
}
png('夯土')
mask=null

// 分叉榆樹，根部固定在 (0,0)。先排骨架，再從背側陰影向樹冠前緣疊葉。
// 用成組的折線和亮邊畫葉，葉底留短暗邊。形狀由枝上位置決定，不消耗種子。
function leaf(x,y,k,size=1,flip=1){
 const u=Math.round(x),v=Math.round(y)
 const r=Math.max(3,Math.round(size*6))
 const m=(Math.abs(u+v*3)%5)
 const band=(a,b,n,c)=>rect(flip<0?u-a-n+1:u+a,v+b,n,1,c)
 const shadow=Math.max(8,k-1)
 if(m===0||m===3){
  // 斜生的小葉，脈端和陰面錯開一格。
  const steps=Math.max(3,r-1)
  for(let i=0;i<steps;i++){
   const start=-r+2*i, rise=Math.floor(i*.76)
   const span=i===0||i===steps-1?3:5
   rect(flip<0?u-start-span+1:u+start,v+1-rise,span,2,k)
   band(start,3-rise,span-1,shadow)
   if(i>0)band(start,-rise,span-1,k+1)
   if(i===steps-2&&r>=6)band(start,-rise-1,3,k+2)
  }
 }else{
  band(-r+2,2,r+1,shadow)
  band(-r+1,1,r+Math.round(r*.65),k)
  band(-r,0,r*2-1,k)
  band(-r+2,-1,2*r-3,k)
  band(-r+3,-2,r+1,k+(m===2?0:1))
  if(size>.83)band(-r+4,-3,r-1,k+1)
  if(m===1||m===4)band(-r+1,-1,r-2,k+1)
  if(size>.94&&m===1)band(-r+4,-3,r-3,k+2)
  if(m===2)band(1,-1,r-3,k+1)
 }
}
function mass(x,y,a,b,t,sun=1){
 // 大塊不對稱枝葉，左上放亮，細小剪影只聚在分枝前緣
 let c=rn()*7, top=[],border=[]
 for(let j=0;j<28;j++){
 let u=Math.PI*j/14,dx=a*Math.cos(u),dy=b*Math.sin(u)
 let l=1+rn()*.16+Math.sin(u*5+c)*.13+Math.cos(u*3)*.09
 border.push(x+dx*l,y+dy*l-.21*dx)
 top.push(x+dx*l*.84-2,y+dy*l*.73-b*.24-.19*dx)}
 poly(Math.max(8,t-2),...border)
 poly(t-1,...top)
 // 光落在葉簇肩部，留下不規則的連片亮面。
 if(sun&&b>14)poly(t,x-a*.77,y-b*.15,x-a*.49,y-b*.58,x-a*.08,y-b*.72,x+a*.43,y-b*.48,x+a*.29,y-b*.26,x-a*.21,y-b*.31,x-a*.41,y-b*.14)
 for(let j=0;j<28;j++){
 let u=border[2*j],v=border[2*j+1]
 for(let k=0;k<rand(1,3);k++)leaf(u+rand(-5,5),v+rand(-4,4),j<14?t-2:t-1,rn()*.77+.48,one(1,-1))}
 for(let j=0;j<Math.floor(a*b*.024);j++){
 let u=rand(-a,a),v=rand(-b,b)
 if((u/a)**2+(v/b)**2>.90)continue
 let tone=t-1+(v<0?1:0)+(sun&&v< -b*.5&&u<a*.3?1:0)
 let m=one(0,0,0,-1)
 let dx=x+u,dy=y+v-.19*u
 for(let i=0;i<one(2,3,4);i++)leaf(dx+rand(-7,7),dy+rand(-3,3),Math.min(15,Math.max(8,tone+m)),rn()*.64+.68,one(-1,1))
 }
 for(let j=0;j<Math.floor(a/8);j++){
 let u=rand(-a,Math.round(a*.6)),v=-b*Math.sqrt(Math.max(0,1-(u/a)**2))
 let l=clamp(t+sun,10,15)
 for(let i=0;i<3;i++)leaf(x+u+i*4,y+v+rand(-3,5)-.2*u,l-(i%2),.7,1)
 }
}
seed = 2335367744 // 榆樹底葉
init(400,352,188,337)
for(let a of [[-86,-204,49,29,10],[-11,-219,77,43,10],[85,-173,54,31,10],[124,-143,38,21,10],[-131,-173,32,25,10],[-57,-150,30,20,10],[60,-132,34,17,10]])mass(...a,0)
oakWood('岔路榆樹',0,0,364,336,5)
seed = 1841660519 // 前景葉簇
for(let a of [
[-72,-227,51,28,11],[-26,-263,51,34,12],[31,-277,54,34,12],[78,-257,32,21,11],[71,-226,56,35,11],
[-127,-198,34,22,12],[-93,-222,36,27,12],[-50,-237,39,24,13],[6,-288,36,20,13],
[42,-252,47,23,12],[111,-206,46,30,12],[142,-176,37,20,11],[153,-190,20,14,12],
[-32,-208,35,21,11],[1,-226,41,20,12],[66,-195,44,25,11],[81,-209,31,16,12],
[-117,-167,49,24,11],[-146,-173,31,15,12],[-156,-140,20,13,11],[-81,-185,34,17,12],[-73,-175,20,15,11],
[-10,-171,32,14,10],[23,-189,33,17,11],[127,-144,41,20,11],[154,-136,16,12,10],
[91,-157,29,19,12],[38,-153,33,16,11],[67,-137,21,14,10],
[-122,-138,27,14,11],[-83,-139,27,14,12]])mass(...a)
png('岔路榆樹')
function bushes(name,arr,berry=0){
 init(220,124,110,113)
 for(let p of arr)mass(...p)
 for(let i=0;i<38;i++){
 let x=rand(-78,78),y=rand(-62,-14)
 if(get(x,y)<10||get(x,y)>14)continue
 if(berry===1){rect(x,y,3,3,3);rect(x,y,3,2,45);put(x,y,47);rect(x+4,y+1,2,2,46)}
 else if(berry===2){leaf(x,y,15,.52);put(x,y,43)}
 }
 for(let j=0;j<5;j++){
 let u=rand(-67,51),v=rand(-9,0)
 for(let t=0;t<rand(3,6);t++)tuft(u+rand(-9,9),v+rand(-3,1),one(10,11,12),rand(0,5))
}
png(name)
}
seed = 86468067 // 野莓叢
bushes('野莓叢',[[-57,-24,31,20,10],[-8,-28,46,23,10],[41,-26,32,24,10],[76,-19,21,14,11],[-20,-54,38,28,12],[17,-50,26,23,11],[44,-37,24,19,12],[-42,-28,28,18,11],[6,-23,24,15,11]],1)
seed = 2144213335 // 低黃荊
bushes('低黃荊',[[-54,-16,31,12,10],[-4,-20,46,21,11],[41,-24,34,21,11],[76,-11,16,9,10],[-67,-26,21,14,11],[-31,-40,27,15,11],[22,-43,31,17,12],[56,-29,25,13,11],[-17,-14,33,10,11]],2)
seed = 1043793867 // 高灌叢
bushes('高灌叢',[[-36,-25,39,22,10],[4,-35,38,27,11],[58,-16,29,12,10],[-25,-56,39,22,11],[13,-74,29,21,12],[39,-48,27,17,11],[-40,-31,26,17,12],[22,-30,30,21,11],[60,-23,18,13,11]])

// 透明底九宮格，岩石與花叢各保留當地草地底色
init(240,192)
mask=new Uint8Array(w*h)
function grassBase(x,y,n){
 for(let j=0;j<n;j++){
 let a=x+rand(-22,18),b=y+rand(-3,3)
 tuft(a,b,one(10,11,12,13),rand(0,5))
 if(j%4==0)leaf(a,b-3,one(11,12),.73)
 }}
function rock(x,y,r,t){
 function face(k,...pts){poly(k,...pts.map((n,i)=>(i%2?y:x)+Math.round(n*r)))}
 face(1,-1,-.1,-.83,-.54,-.44,-.84,.33,-.97,.78,-.78,1,-.35,.91,-.08,.14,.07,-.68,.09)
 face(39,-.95,-.1,-.76,-.52,-.39,-.8,.36,-.89,.83,-.65,.96,-.28,.60,-.07,-.67,.01)
 face(40,-.90,-.17,-.68,-.62,.03,-.76,.71,-.61,.51,-.45,-.17,-.44,-.38,-.14)
 face(41,-.8,-.4,-.4,-.81,.33,-.9,.71,-.69,.31,-.61,.18,-.46,-.39,-.54)
 face(42,-.66,-.57,-.27,-.85,.23,-.9,-.18,-.76)
 face(38,-.27,0,.01,-.32,.55,-.39,.31,-.16,.42,-.02)
 if(t==1)face(39,.14,-.85,-.1,-.55,.05,-.52,-.30,-.22,-.11,-.5,-.20,-.59)
 if(t==2)face(11,-.79,-.59,-.43,-.83,.23,-.86,.16,-.6,-.3,-.57,-.16,-.47,-.45,-.41)
 for(let i=0;i<r*.4;i++){let u=x+rand(-r,r),v=y-rand(2,Math.round(.85*r));if(get(u,v)>=39)rect(u,v,rand(1,3),1,one(40,41))}
}
for(let i=0;i<3;i++){
seed = [933014702,1451373753,1715089732][i] // 石塊
 let x=40+80*i,y=49
 oval(x+4,y-1,25,5,0)
 if(i==0){rock(x,y,18,1);rock(x+16,y,7);rock(x-21,y,5)}
 if(i==1){rock(x-6,y,13,2);rock(x+8,y,9,1);rock(x+19,y,5)}
 if(i==2){rock(x+4,y,16,2);rock(x-14,y,9,1);rock(x-23,y+2,4)}
 grassBase(x,y+3,10)
 for(let j=0;j<12;j++){
 let u=x+one(-1,1)*rand(12,24),v=y+rand(-4,2)
 line(u,v,u+6,v-11,10);line(u+1,v-1,u+5,v-9,13)
 }}
function blossom(x,y,r,k){
 let h=rand(9,22),a=x+rand(-6,6),b=y-h
 line(x,y,a,b,10,2);line(x,y,a,b,13)
 leaf(x-2,y-6,11,.66);leaf(x+3,y-4,12,.55)
 line(a-r-1,b+1,a+r+1,b+1,11,1)
 for(let [u,v] of [[-1,0],[1,0],[0,1],[0,-1]])rect(a+u*r-1,b+v*r-1,r+1,r,k)
 rect(a-1,b-1,2,2,one(15,16,47));put(a,b-1,16)
}
for(let row of [1,2])for(let i=0;i<3;i++){
seed = [822376445,900877065,3913187373,1020724683,2805868853,3761872844][(row-1)*3+i] // 花簇
 let x=40+80*i,y=row*64+51
 oval(x,y-2,23,5,0)
 for(let j=0;j<18;j++){
 let u=x+rand(-19,17),v=y+rand(-4,1),l=rand(-9,8),h=rand(5,18)
 line(u,v,u+l,v-h,10,2);line(u,v,u+l,v-h,one(12,13))
 }
 let count=row===1?[5,9,4][i]:[12,9,15][i]
 for(let j=0;j<count;j++){
 let u=x+rand(-21,21),v=y+rand(-6,1)-(i==2?Math.round((u-x)*.35):0)
 blossom(u,v,row===2?rand(1,2):2,one(42,43,43,44))
 }
 grassBase(x,y,16)
}
for(let i in A)mask[i]=A[i]===0?74:255
png('路旁花石')
mask=null

// 主幹由根頸一路延伸至樹冠內。控制點為橫向位置、離地高度與半徑，
// 以 400 格高的橡樹為底稿。各樹種有自己的承重曲線與分叉位置。
function oakWood(key,x,y,W,H,style){
 const old=style===4, sx=W/420, sy=H/400
 const weight=Math.max(.66,Math.sqrt(sx*sy))*(old?1.12:1)
 const profiles=[
  [[0,8,37],[3,31,30],[12,64,26],[15,92,26],[12,116,30],[1,147,23],[-26,181,15],[-35,233,6]],
  [[0,8,37],[-2,37,31],[-16,59,29],[-19,83,28],[-17,97,30],[6,137,24],[42,169,16],[63,235,7]],
  [[0,8,34],[6,32,29],[21,59,26],[25,81,27],[27,106,29],[18,141,21],[-9,185,16],[-35,243,7]],
  [[0,8,38],[-12,42,31],[-13,62,30],[-23,87,29],[-20,103,30],[-2,129,28],[21,177,17],[24,225,8]],
  [[1,10,40],[-7,31,35],[-6,56,32],[1,77,33],[14,101,31],[19,121,28],[29,155,20],[44,173,16],[58,235,9]],
  [[0,9,37],[-11,30,30],[-18,62,25],[-17,90,27],[-12,112,29],[6,142,22],[10,171,17],[0,233,8]]
 ]
 const body=profiles[style], [cx,cy]=body[3]
 // 沿折線掃過有厚度的筆尖。先取整條枝幹的外緣，再在連續的木紋上分光暗。
 function stroke(nodes,shade=0,root=false){
  const pts=nodes.map(([u,v,r])=>{
   if(root)u*=1+(u<0?-.11:.13)*Math.sin(style*2.2)
   return [u*sx,-v*sy,r*weight]
  })
  let left=0,right=0,top=0,bottom=0
  for(const [u,v,r] of pts){
   left=Math.min(left,Math.floor(u-r));right=Math.max(right,Math.ceil(u+r))
   top=Math.min(top,Math.floor(v-r));bottom=Math.max(bottom,Math.ceil(v+r))
  }
  const stride=right-left+1, depth=new Float32Array(stride*(bottom-top+1)).fill(2)
  const tone=new Int8Array(depth.length)
  for(let i=1;i<pts.length;i++){
   const [ax,ay,r0]=pts[i-1], [bx,by,r1]=pts[i], dx=bx-ax,dy=by-ay
   const len=Math.hypot(dx,dy),r=Math.max(r0,r1)
   const minU=Math.max(left,Math.floor(Math.min(ax,bx)-r)),maxU=Math.min(right,Math.ceil(Math.max(ax,bx)+r))
   const minV=Math.max(top,Math.floor(Math.min(ay,by)-r)),maxV=Math.min(bottom,Math.ceil(Math.max(ay,by)+r))
   for(let v=minV;v<=maxV;v++)for(let u=minU;u<=maxU;u++){
    let t=Math.min(1,Math.max(0,((u-ax)*dx+(v-ay)*dy)/(len*len)))
    let a=u-ax-t*dx,b=v-ay-t*dy,R=r0+(r1-r0)*t
    let d=Math.hypot(a,b)/R,n=(v-top)*stride+u-left
    if(d>1||d>=depth[n]||v>Math.round((root?5:1)*sy))continue
    let light=-(a*.76+b*.64)/R
    let along=(i+t)*2.8, q=(dy*a-dx*b)/len
    let grain=q*.58+1.06*Math.sin(q*.16+along*.7)+.48*Math.sin(along*1.85+q*.23)
    let bark=Math.cos(grain)+.52*Math.sin(grain*2.1+along*.41)+.53*Math.cos(along*3.3+q*.64)
    let k=light<-.47?2:light<-.07?3:light<.51?4:5
    if(bark<-.70)k--
    if(bark>1.04&&light>.05)k++
    if(v<(-143+15*Math.sin(u*.09)+q*.62+bark*5)*sy)k--
    if(!root&&v>-9*sy)k--
    depth[n]=d
    let prev=get(x+u,y+v)
    let edge=R*(1-d)<1.25, tint=edge?1:Math.min(6,Math.max(1,k+shade))
    if(prev>0 && prev<8 && nodes!==body && i===1){
      let blend=Math.min(1,Math.max(0,(t-.18+bark*.12)*1.38))
      tint=Math.round(prev+(tint-prev)*blend)
    }
    tone[n]=tint
   }
  }
  for(let i=0;i<tone.length;i++)if(tone[i])put(x+left+i%stride,y+top+Math.floor(i/stride),tone[i])
 }
 // 背後是短枝，兩側向外展開的枝杈延伸至最低的葉叢深處。
 const L=style===1||style===3?-18:0, R=style===2?19:0
 stroke([[cx,cy,19],[cx-17,128,14],[cx-15,166,11],[-44,201,8],[-63,251,4]],-1)
 stroke([[cx,cy,21],[-28+L,122,18],[-66+L,146,13],[-86+L,173,10],[-113,210,5],[-135,240,2]],-1)
 stroke([[-52+L,140,12],[-83+L,151,9],[-106,155,8],[-132,178,5],[-153,212,2]],-1)
 stroke([[-92+L,151,7],[-112,181,5],[-106,224,3]],-1)
 stroke([[cx,cy,20],[39+R,124,19],[66+R,141,15],[99,148,11],[121,172,7],[132,213,3]])
 stroke([[82+R*.5,144,9],[85,174,7],[111,210,4],[115,232,2]],-1)
 if(style===1||style===4||style===5){
  stroke([[82,145,9],[104,146,8],[116,154,7],[130,156,6],[142,165,5],[145,178,4],[159,202,2]],-1)
  stroke([[117,154,5],[126,165,4],[125,187,2]],-1)
 }
 stroke(body)
 // 扭轉的前枝和樹瘤順著主幹弧度吃進去，根頸多段伏地，留草叢遮蓋尾端。
 const [, ,rad]=body[2],bx=body[2][0]
 stroke([[bx-4,52,12],[cx+2,cy,17],[28+R,117,17],[49+R,134,15],[74+R,144,11],[100,149,8],[120,180,4],[132,213,2]])
 stroke([[bx+3,48,9],[cx-6,cy+1,12],[-31+L,121,11],[-59+L,142,7],[-90,164,4],[-111,214,1]])
 const a=body[1][0]
 stroke([[bx+10,54,17],[a+23,28,16],[a+36,18,13],[54,14,10],[67,7,6],[80,6,3]],-1,true)
 stroke([[a-16,40,14],[-36,26,13],[-48,19,12],[-67,15,7],[-75,10,4]],-1,true)
 stroke([[cx-9,cy+12,8],[bx-8,60,12],[a-10,32,11],[-23,23,11],[-32,11,9],[-49,6,7],[-58,2,3]],0,true)
 stroke([[cx+7,cy-5,10],[bx+3,48,14],[a+5,25,14],[12,15,12],[24,6,9],[32,4,5]],0,true)
 stroke([[a+2,27,9],[a-7,18,10],[-9,7,8],[-17,2,5]],-1,true)
 // 斷續的樹皮凹槽只留在木質部，幹底覆少量苔。
 part(key+'樹皮')
 for(let n=0;n<390;n++){
  const m=rand(-103,103),h=rand(3,165)
  const tilt=(h<39?-1:h>92?1:.31)*Math.sign(m-4)
  const width=rand(1,3), len=rand(2,9), lit=one(1,-1,-1)
  for(let j=0;j<len;j++){
   let u=x+Math.round((m+j*tilt+.66*Math.sin(j*.83))*sx),v=y-Math.round((h+j)*sy)
   for(let a=0;a<width-(j>len*.64?1:0);a++){
    let k=get(u+a,v)
    if(k>=2&&k<=5)put(u+a,v,k+lit)
   }
  }
 }
 if(old||style===2){
   const u=x+Math.round((bx-rad*.65)*sx), v=y-Math.round(65*sy)
   for(let j=-12;j<=13;j++){
    let w=Math.round(6*weight*Math.sqrt(1-(j/13)**2)),p=u+Math.round(j*.23)
    line(p-w,v+j,p+w,v+j,3)
    line(p-w,v+j,p-w+2,v+j,j<-5?6:5)
    if(j>-8&&j<7)line(p-1,v+j,p+Math.floor(w*.43),v+j,1)
   }
 }
 part(key+'根際')
 for(const n of [-74,-58,-35,-21,5,34,53,69]){
  let u=x+Math.round(n*sx),v=y+rand(-3,1)
  if(n!=5) for(let j=0;j<6;j++)leaf(u+rand(-6,6),v-rand(1,9),one(10,10,11,12),.65)
  for(let j=0;j<5;j++) {
   let p=u+rand(-7,7),q=v+rand(-3,3)
   rect(p,q,rand(2,5),1,one(10,11,12))
   if(j<3)tuft(p,q,one(10,11,12),rand(2,6))
  }
  leaf(u,v-4,11,.75)
 }
}

require("./村樹.cjs")({init,part,get,put,rect,oval,line,box,poly,rand,one,rn,leaf,mass,oakWood,tuft,png})

// 鐵匠鋪原創像素圖稿，以一格一像素繪製，座標以建築基座為原點
const fs=require('fs'),z=require('zlib'),path=require('path')
const colors=(`1d1c27 2b252c 3c3032 51403b 6a5141 886548 ac8056 d0a069
2c2937 393745 484959 60616d 81817d aba08d c7b69c e4d2ac
27252e 443d3e 5e544e 78695d 948470 b39d81 c8b18f dec288
333037 3e3c43 4c4c54 5e5e66 717177 8c8986 a6a499 c6bfa6
283134 364039 4c563f 646c44 898851 ab9c5c c6ba72 e0d394
693332 944335 bd5733 e07636 f99b41 ffc465 ffe497 fff4cb`).split(/\s+/).map(v=>parseInt(v,16))
let seed=43912
// 按固定部件名獨立播種。既有鐵匠鋪和草地以定稿當時的起始值鎖定。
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
for(let j=0;j<h;j++)for(let i=0;i<w;i++){let k=A[j*w+i];if(k>=0){if(k>=48)throw Error(k);raw.writeUInt32BE((colors[k]*256+255)>>>0,j*(4*w+1)+4*i+1)}}
fs.writeFileSync(name+'.png',Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),tag('IHDR',Buffer.concat([u(w),u(h),Buffer.from([8,6,0,0,0])])),tag('IDAT',z.deflateSync(raw,{level:9})),tag('IEND',Buffer.alloc(0))]));console.log(name,w,h,new Set(A.filter(n=>n>=0)).size)}
function dot(x,y,k=12){rect(x-1,y-1,4,4,1);rect(x,y,2,2,k);put(x,y,k+1)}
function timber(x,y,a,b,k=4){
let t=b>a
box(x,y,a,b,1);box(x+1,y+1,a-2,b-3,k-1);rect(x+2,y+2,a-4,b-5,k)
if(t){rect(x+2,y+2,2,b-5,k+1);rect(x+a-4,y+2,2,b-4,k-1)}
else {rect(x+2,y+1,a-4,2,k+1);rect(x+2,y+b-5,a-4,2,k-1)}
for(let i=0;i<(a+b)/9;i++){
let u=rand(2,a-4),v=rand(3,b-5)
rect(x+u,y+v,t?1:Math.min(rand(4,23),a-u-2),t?Math.min(rand(5,25),b-v-2):1,one(k-1,k-1,k+1))}
}
function brick(x,y,a,b,k){
let chip=rand(2,4)
box(x,y,a,b,17,2);box(x+1,y+1,a-2,b-3,k-1,chip)
box(x+1,y+1,a-4,b-5,k,chip)
rect(x+3,y+1,rand(3,a-7),one(1,1,2),k+1)
rect(x+1,y+3,1,rand(2,b-6),k+1)
if(rn()<.46){let u=x+rand(4,a-9);rect(u,y+b-6,rand(3,7),2,k-1);rect(u+2,y+b-8,rand(1,4),2,k-1)}
if(rn()<.4){let u=x+rand(3,a-7);rect(u,y+rand(3,6),3,2,k-1)}
}
function wall(x,y,W,H,sz,row,color){
rect(x,y,W,H,17)
for(let j=0;j<H;j+=row){let i=0
while(i<W){let a=rand(sz-7,sz+8)
if(i===0&&j/row%2)a=Math.max(19,a-9)
if(W-i-a<18)a=W-i
let b=Math.min(row,H-j)
brick(x+i,y+j,a,b,Math.max(18,color(i+x,j+y)+one(0,0,0,0,1,-1)));i+=a}}
}
function arch(cx,cy,r,th,n,k){
for(let i=0;i<n;i++){
let a=Math.PI*(1+i/n),b=Math.PI*(1+(i+1)/n),v=(t,s)=>[cx+Math.cos(t)*s,cy+Math.sin(t)*s],R=r+th+(i===n>>1?4:0),q=k+one(0,0,1)
poly(1,...v(a,r),...v(a,R),...v(b,R),...v(b,r))
a+=.015;b-=.015
poly(q-1,...v(a,r+1),...v(a,R-1),...v(b,R-1),...v(b,r+1))
poly(q,...v(a,r+4),...v(a,R-2),...v(b,R-3),...v(b,r+5))
line(...v(a,R-3),...v(b,R-3),q+1,1)
}}
function shingles(x,y,W,rows,rise,slope,k,sz){
let off=i=>Math.round(i*slope)
for(let j=rows-1;j>=0;j--){
let u=0
while(u<W){let a=rand(sz-4,sz+5);if(u===0&&j%2)a=sz>>1;if(W-u-a<10)a=W-u
let drop=one(0,0,0,1,1,-1,2),tone=k+one(-1,0,0,0,0,1)
for(let i=0;i<a;i++){
let l=x+u+i,v=y+j*rise+off(u+i),end=rise+drop-((i==0||i==a-1)?2:i<3||i>a-4?1:0)
for(let t=-5;t<=rise+2;t++)put(l,v+t,
 t>=end?24:i===0?25:t===end-1?25:t===end-2?tone+1:t<=1?tone-1:i===1?tone+1:t<4&&i>a*.68?tone-1:t===end-3&&i<a*.39?tone+1:tone)
}
if(rn()<.36){let p=rand(2,a-5);rect(x+u+p,y+j*rise+off(u+p)+rand(3,rise-5),3,2,tone-1)}
u+=a}
}}
function beam(x,y,u,v,d,c=4){
for(let j=0;j<d;j++)line(x,y+j,u,v+j,j===0||j===d-1?1:j===1?c+1:j>d-5?c-1:c)
}
function sprig(x,y,len,k=34){
for(let i=0;i<len;i++){let a=x+rand(-7,7),b=y+rand(-3,2)
let tip=a+rand(-7,8),top=b-rand(4,17)
line(a,b,tip,top,k-2);line(a+1,b,tip,top,k+one(-1,0,0,1))
if(i%4===0)rect(tip,top-1,2,3,k+2)
}}
function ivy(x,y,n){
for(let i=0;i<n;i++){x+=rand(-3,4);y+=rand(3,6)
let s=i%2?-1:1,t=rand(4,8)
poly(16,x,y-2,x+s*t,y-3,x+s*(t+3),y+1,x+s*(t-3),y+8,x,y+5)
poly(32,x,y-3,x+s*t,y-4,x+s*(t+3),y,x+s*(t-3),y+6,x,y+3)
poly(one(33,34,34,35),x,y-3,x+s*t,y-4,x+s*(t+2),y-1,x+s*(t-2),y+3,x,y+1)
rect(x+(s>0?2:-t),y-4,4,2,one(34,35,36))
}}
init(704,384,320,336)
seed = 43912 // 石屋正牆
wall(-273,-176,340,176,31,16,(x,y)=>y< -145?18:y> -28?19:x< -225?19:20)
seed = 3993636098 // 爐棚背牆
wall(65,-156,202,156,25,13,(x,y)=>18)
rect(-273,-170,339,25,2)
rect(-273,-145,337,6,17)
seed = 3668536746 // 牆角
for(let i=0;i<6;i++){let x=-273+rand(0,13);brick(x,-133+i*22,rand(21,34),22,20)}
seed = 2713416534 // 爐拱
// 火床與石砌風箱
poly(16,72,-156,250,-154,247,-41,76,-41)
wall(86,-143,136,104,26,13,()=>18)
oval(154,-72,58,59,1);rect(96,-72,116,25,1)
arch(154,-73,41,17,11,19)
for(let i=0;i<2;i++){brick(96,-72+i*13,17,13,19);brick(195,-72+i*13,17,13,19)}
oval(154,-72,40,40,0)
rect(114,-72,81,22,0)
for(let i=0;i<4;i++){
let d=[38,34,29,22][i]
oval(154,-72,d,d-3,[1,40,41,42][i])
rect(154-d,-72,d*2,18,[1,40,41,42][i])
}
for(let [x,y,a,b] of [[119,-80,3,2],[125,-91,10,2],[135,-100,9,2],[163,-98,9,3],[179,-85,10,2],[182,-77,8,3]])rect(x,y,a,b,42)
seed = 327727 // 爐火
for(let t=0;t<16;t++){
let x=rand(120,185),top=rand(-95,-77),w=rand(4,8)
poly(one(42,43,43,44),x-w,-57,x-4,top+10,x+4,top,x+3,top+8,x+7,-57)
}
for(let [x,top] of [[126,-79],[135,-84],[144,-78],[151,-94],[161,-82],[172,-87],[178,-75]]){
poly(44,x-8,-60,x-5,top+10,x+3,top,x+2,top+9,x+10,-60)
poly(45,x-7,-61,x+2,top+7,x+6,-61)
poly(46,x-4,-62,x+1,top+13,x+5,-62)}
rect(125,-68,58,5,46)
for(let i=0;i<36;i++){let x=rand(114,189),y=rand(-68,-59);box(x,y,rand(4,9),5,one(40,41,42,45,47),1)}
seed = 2451637503 // 爐磚
// 讓弧形火床只露出爐口，底下另砌兩層熏黑的磚
let saved=seed
wall(88,-48,126,45,26,15,()=>18)
seed=saved
rect(89,-47,123,9,16)
box(84,-60,139,18,1);box(86,-59,135,13,3);rect(89,-59,129,4,5)
rect(111,-59,84,2,43);rect(127,-59,53,2,45)
rect(104,-54,97,4,40);rect(135,-55,43,3,41)
for(let x of [88,109,199,211])rect(x,-54,4,2,19)
seed = 2451637503 // 棚架
// 木柱與棚架
for(let x of [52,241]){timber(x,-167,22,164);brick(x-1,-19,25,19,20);rect(x+2,-120,2,51,5);dot(x+10,-31)}
timber(52,-151,211,15);beam(64,-102,103,-144,15);beam(203,-146,248,-105,16)
for(let y of [-127,-79,-53])rect(240,y,2,rand(9,19),5)
timber(54,-193,18,68);timber(109,-197,14,56)
poly(24,56,-226,275,-157,275,-110,56,-178)
seed = 4023862283 // 棚瓦
shingles(58,-241,219,5,14,.305,26,22)
beam(47,-179,282,-108,14,4)
beam(45,-185,282,-114,8,10)
line(47,-183,282,-112,27)
seed = 4083950513 // 煙囪
wall(115,-305,57,84,24,14,()=>19)
brick(112,-306,64,16,21);rect(120,-307,48,4,17);rect(125,-306,36,2,1)
brick(114,-284,60,9,18)
poly(25,114,-224,172,-224,172,-207,114,-224)

seed = 4247768484 // 屋梁
// 主屋屋面，深色板岩與受風的檐口
timber(-290,-180,360,23)
for(let x of [-273,-207,-138,-33,38]){timber(x,-174,15,33,4);dot(x+6,-148)}
seed = 1514526392 // 屋瓦
shingles(-289,-268,363,6,15,0,27,24)
for(let u=-290;u<74;u++){
 let q=1+Math.round(3*Math.sin(Math.PI*(u+290)/364)+Math.sin((u+185)/36))
 for(let j=-176;j>=-273;j--)put(u,j+q,get(u,j))
}
let seedRoof=seed
for(let [u,v,d] of [[-276,-222,78],[-190,-247,49],[-78,-205,92],[-30,-234,39],[-166,-191,29],[24,-254,42]]){
for(let i=0;i<22;i++){
let a=rand(u,u+d),b=v+rand(-4,3),k=get(a,b)
if(k==27||k==28)rect(a,b,rand(1,5),1,one(26,29))
}}
seed=seedRoof
// 三段修過的瓦面，日照落在左上方
for(let v=-265;v< -179;v++)for(let u=-292;u<74;u++){
 let c=get(u,v)
 if(c<24||c>29)continue
 let shine=(u<(-170-(v+210)*2)&&v<-217)||(u> -74 && u< -6 && v<-240)
 let s=(v+267)%15,t=(u+300+(Math.floor((v+267)/15)%2)*10)%24
 if(c>=26&&c<=28&&s>2&&t<3&&rn()<.6)put(u,v,c+1)
 else if(shine&&c>=26&&c<29&&(s<8||((u+v)%2===0&&s<11)))put(u,v,c+1)
 else if(c==24&&s>6&&t>5)put(u,v,25)
}
seed=seedRoof
beam(-293,-181,76,-181,12,25)
line(-289,-180,74,-180,29,2)
timber(-292,-272,8,102,9);timber(69,-271,10,102,9)
for(let x=-295;x<70;x+=25){
box(x,-274,26,12,24);box(x+1,-273,23,9,27);rect(x+2,-273,21,2,29);rect(x+2,-270,20,2,28)
rect(x+20,-271,2,6,26)}
// 左斜山牆、披瓦與檐下投影
for(let y=-274;y<-168;y++){
 let x=-266-Math.floor((y+274)*.286)
 for(let u=-300;u<x;u++)put(u,y,-1)
 for(let i=0;i<=8;i++)put(x+i,y,[1,25,29,28,27,27,26,24,25][i])
 if((y+267)%16===0)rect(x,y,8,2,25)
}
for(let y=-264;y<-181;y++)for(let x=60;x<75;x++){
 let k=get(x,y);if(k>=24&&k<=29&&x<69)put(x,y,k===24?24:k-1)
}
for(let x=-280;x<71;x++){
 let d=Math.round(1.6*Math.sin((x+240)*.021))+2
 for(let y=-164;y<=-159+d;y++)if(get(x,y)>3)put(x,y,3)
 if(x%28< -25||x%31>28)rect(x,-175,2,4,26)
}
seed = 907600056 // 屋苔
for(let [x,y] of [[-240,-209],[-258,-194],[-249,-188],[-222,-211],[18,-254],[-141,-247],[-135,-247],[-108,-201],[55,-201]]){
for(let i=0;i<23;i++){let j=x+rand(-10,14),v=y+rand(-3,4);rect(j,v,rand(2,5),rand(1,3),one(33,34,34,35))}}
seed = 975025609 // 藤蔓
for(let [x,y,n] of [[-267,-192,26],[-262,-191,16],[-247,-185,9],[-236,-182,6],[-221,-181,3],[-203,-186,4],[-279,-182,8],[-190,-177,3],[-142,-180,6],[-135,-177,10],[-121,-174,4],[25,-179,4],[34,-181,6]])ivy(x,y,n)
seed = 1512882608 // 門拱
// 拱門、手鍛鐵片與獅口式門環
oval(-58,-91,59,59,1);rect(-117,-91,119,94,1)
arch(-58,-90,38,21,11,21)
for(let i=0;i<5;i++){brick(-117,-90+i*18,21,18,20);brick(-20,-90+i*18,21,18,20)}
for(let x=-92;x<=-25;x++){
let top=Math.round(-90-Math.sqrt(34**2-(x+58)**2))
let t=(x+92)%11, k=[4,5,4,5,5,4,4][Math.floor((x+92)/11)]
for(let y=top;y< -4;y++)put(x,y,t===0?2:y<top+6||y> -13?k-1:t===2?k+1:k)
}
for(let i=0;i<17;i++){
let x=rand(-89,-29),y=rand(-95,-26);rect(x,y,1,rand(5,15),one(3,4,6))}
for(let y of [-94,-24]){
rect(-94,y,47,8,1);rect(-93,y+1,43,5,9);rect(-91,y+1,39,1,11)
poly(1,-54,y,-43,y-3,-40,y+3,-46,y+9,-52,y+7);dot(-46,y+3,10)
for(let x of [-89,-80,-64])dot(x,y+3,12)
}
poly(1,-44,-58,-37,-67,-30,-57,-36,-43);dot(-38,-59,22)
for(let i=0;i<24;i++){let t=i*Math.PI/12;let x=-39+6*Math.cos(t),y=-52+7*Math.sin(t);rect(x,y,4,4,1)}
for(let i=0;i<24;i++){let t=i*Math.PI/12;let x=-38+6*Math.cos(t),y=-51+7*Math.sin(t);rect(x,y,2,2,i>12?13:10)}
brick(-103,-7,89,11,21)
rect(-92,-6,61,2,22)
seed = 2323330926 // 百葉窗
// 暖窗，兩側木百葉
box(-217,-128,74,66,17);box(-213,-126,67,62,2)
for(let s of [-1,1]){
let x=s<0?-237:-154
timber(x,-121,31,57)
for(let j=0;j<6;j++)timber(x+2,-119+9*j,27,9,4)
for(let y of [-115,-77]){rect(x,y,31,5,1);dot(x+7,y+1,10)}
}
for(let i=0;i<2;i++){
let x=-202+25*i
rect(x-3,-121,27,58,1)
for(let j=0;j<50;j++)rect(x,-118+j,21,1,[4,5,6,7,45][Math.floor(j/10)])
for(let j=0;j<21;j++)for(let y=0;y<50;y++){
let v=(y+j+4)%15, u=(y-j+45)%15
if(v<2||u<2)put(x+j,-118+y,y>26?4:3)
else if(v===2&&y>8)put(x+j,-118+y,y>24?45:7)}
rect(x,-118,2,51,3);rect(x,-118,22,4,2)}
timber(-205,-93,51,5);brick(-214,-68,70,10,22);rect(-205,-58,55,4,18)
// 輪圈和木作
function wheel(x,y,r){
for(let i=0;i<10;i++){
let t=Math.PI*i/5
line(x-2,y-2,x+Math.cos(t)*(r-1)-2,y+Math.sin(t)*(r-1)-2,1,5)
line(x-1,y-1,x+Math.cos(t)*(r-1)-1,y+Math.sin(t)*(r-1)-1,5,2)}
for(let j=-r-2;j<=r+2;j++)for(let i=-r-2;i<=r+2;i++){
let d=Math.round(Math.hypot(j,i))
if(d>=r-6&&d<=r)put(x+i,y+j,d===r||d===r-6?1:d===r-1?j<0?13:9:d===r-2?3:j<0?6:4)}
oval(x,y,10,10,1);oval(x,y,8,8,5);oval(x,y,6,6,3);oval(x,y,4,4,11);dot(x-1,y-1,13)}
beam(-255,-68,-234,-18,6,4)
seed = 3232127474 // 凳腳
timber(-195,-29,12,29,4);timber(-143,-29,12,29,4)
timber(-192,-17,51,7,4);timber(-200,-37,77,11,5)
rect(-165,-43,25,6,1);rect(-165,-43,24,2,10)
poly(9,-153,-45,-153,-53,-141,-53,-141,-49,-133,-49,-133,-45)
rect(-152,-52,10,2,13)
wheel(-222,-34,36)
seed = 3930949262 // 工具
// 鐵鉗、扁錘、馬蹄鐵
timber(2,-117,50,11,4)
for(let x of [9,25,39])dot(x,-112,14)
for(let s of [-1,1]){
line(9+4*s,-109,9-2*s,-88,1,4);line(9-2*s,-88,9-6*s,-70,1,4)
line(10+4*s,-108,10-2*s,-88,11,1);line(10-2*s,-88,10-6*s,-72,11,1)}
dot(10,-90,12)
rect(30,-108,6,44,1);rect(31,-106,3,40,5)
box(22,-108,24,14,1);rect(24,-106,20,9,9);rect(24,-105,20,2,13);rect(40,-105,4,7,11)
function barrel(x,y){
for(let i=-23;i<=23;i++){
let a=20-Math.floor(i*i*.006)
rect(x-a,y+i,2*a,1,1)
for(let j=-a+2;j<a-1;j++)put(x+j,y+i,(j+37)%7===0?3:j<-15?4:j< -4?6:j<6?5:4)
}
for(let d of [-15,10]){
for(let i=-20;i<=20;i++){let j=y+d-Math.round(i*i*.009);rect(x+i,j,1,7,1);rect(x+i,j+1,1,4,i<-4?11:9);put(x+i,j+1,i<-4?14:12)}
dot(x+9,y+d+2,11)}
oval(x,y-24,20,6,1);oval(x,y-24,18,5,6);oval(x,y-24,16,4,3);rect(x-11,y-25,21,1,2)
}
barrel(24,-24)
seed = 2418294362 // 牆角野草
sprig(-270,-3,17);sprig(-116,-1,8)
seed = 1980447469 // 柴堆
// 柴堆
for(let j=0;j<4;j++)for(let i=0;i<4-j%2;i++){
let x=178+i*18+(j%2)*9,y=-8-j*16+rand(-2,2)
if(j>=2&&i==0)continue
oval(x,y,11,11,1);oval(x,y,9,9,4);oval(x,y-1,8,8,one(5,6,20))
line(x-5,y-5,x+2,y-7,7);line(x-5,y-4,x+2,y-6,7)
oval(x,y,4,4,5);line(x+rand(-6,6),y+7,x,y+1,3)}
// 小木樁擋住滾落的木柴
timber(156,-36,8,37);dot(159,-27,10)
seed = 4154085471 // 招牌
// 招牌
timber(258,-165,103,10,4);beam(261,-104,305,-158,9,4);dot(301,-162,12)
for(let x of [298,346]){rect(x,-165,4,39,1);rect(x,-164,1,39,12);dot(x-1,-161,10)}
box(284,-137,76,58,1,4);box(286,-135,72,54,4,3);box(289,-132,66,48,7,3);box(291,-130,62,44,5,2);box(292,-129,60,42,6,2)
for(let x of [290,350])for(let y of [-131,-89]) dot(x,y,12)
poly(1,296,-115,308,-115,308,-118,345,-118,345,-111,339,-111,332,-106,331,-99,338,-97,338,-94,309,-94,309,-97,316,-100,316,-105,304,-109)
rect(308,-118,37,2,14);line(317,-104,329,-105,9)
line(295,-125,315,-125,7);line(335,-92,346,-92,5);rect(299,-97,9,1,5);rect(346,-121,5,1,7)
// 落日照到的瓦片與煙囪左緣，牆角斜影
for(let j=-291;j< -225;j++)for(let i=115;i<172;i++) {
let k=get(i,j);if(k>=18&&k<=21&&i<129+(j+298)*.1) put(i,j,k+1)
if(k>17&&k<22&&i>157)put(i,j,k-1)}
for(let x=-273;x<=50;x++)for(let y=-145;y<0;y++){
let k=get(x,y)
if(k>=19&&k<22 && ((y> -17+(x%15)*.15)||(y< -112 && x<=-237)||(x>0&&y<-95+x/2))) put(x,y,k-1)
}
// 煙囪石檐、背火面的接縫與積灰
box(113,-310,62,11,18);box(115,-309,57,9,22);box(121,-308,46,7,19);box(126,-307,36,5,1)
rect(114,-300,60,2,21);rect(117,-299,50,1,23)
for(let x=114;x<=171;x++){
 let bottom=-220+Math.round((x-114)*.29)
 for(let y=-224;y<bottom;y++)put(x,y,x<126?19:x>156?17:18)
 put(x,bottom,1)
}
for(let y=-290;y<-220;y++)for(let x=158;x<172;x++){
 let k=get(x,y)
 if(k>=18&&k<=22)put(x,y,k-1)
}
// 牆角冷影、爐前反射、門框與木料明暗
for(let y=-133;y<0;y++)for(let x=-271;x<=261;x++){
 let k=get(x,y)
 if(k==17&&x<=30&&get(x,y-1)>=18&&get(x,y-1)<=22)put(x,y,18)
 if(k==1&&x<38&&get(x-1,y)==1&&get(x+1,y)==1)put(x,y,2)
 if(x<=-245&&y>-61&&k>=18&&k<=21)put(x,y,k-1)
 if(k==5&&x>=-90&&x<=-25&&y<-92)put(x,y,4)
 if(k===4&&x>50&&x<=57&&y>-91)put(x,y,3)
 if(k>=18&&k<=21&&x>=91&&x<=213&&y>-109&&y<-66&&Math.hypot(x-154,y+72)<49)put(x,y,k===18?4:5)
 if(x>233&&x<257&&y>-97&&y< -45&&k===4&&x<=247)put(x,y,5)
}
seed = 211280179 // 木紋
// 掉漆、磨過的門板、桶沿與鐵箍
for(let [x,y,len] of [[-76,-74,22],[-87,-31,5],[-42,-36,9],[-39,-99,17],[-80,-59,6],[-68,-29,9],[-61,-73,12]]){
 rect(x,y,2,len,4);rect(x,y+2,1,Math.round(len/2),5)
}
for(let [x,y] of [[-80,-51],[-91,-20],[-64,-24],[-71,-65],[-54,-58],[-28,-43],[-86,-68]])rect(x,y,1,5,6)
for(let x=-167;x<=-140;x++)put(x,-36,7)
for(let i=0;i<14;i++){let x=rand(7,40);rect(x,rand(-43,-29),1,rand(3,10),one(4,5))}
line(7,-32,23,-30,11);line(9,-32,16,-31,13)
for(let y=-134;y< -85;y++)for(let x=287;x<=355;x++)if(get(x,y)==6&&((y+130)%15===0||x<294||y>-92))put(x,y,5)
seed = 2904277099 // 招牌支架
// 角鐵托住伸出的牌架。爐棚右簷加壓條，藏住瓦口

for(let x=270;x<=281;x++){
 let t= Math.floor((x-270)*.31)
 rect(x,-181+t,1,66,x==270?1:x==271?28:x<275?27:x<279?25:x===281?1:24)
}
beam(262,-111,304,-158,8,4)
timber(258,-165,103,10,4)
for(let x of [268,298,346])dot(x,-162,12)
rect(298,-155,3,18,1);rect(298,-155,1,18,12)
rect(346,-155,3,18,1);rect(346,-155,1,18,12)
seed = 1257182463 // 牆面磨損
// 簷下與牆面局部磨損
for(let [x,y,k] of [[-221,-134,21],[-166,-139,20],[-8,-33,21],[-242,-62,20],[-252,-81,22],[13,-125,20]]){
 for(let i=0;i<6;i++){
 let u=x+rand(-8,6),v=y+rand(-4,5)
 if(get(u,v)>=18&&get(u,v)<23)rect(u,v,rand(1,4),one(1,2),k)}}
line(14,-63,38,-63,18);rect(14,-62,5,2,17)
for(let i=0;i<16;i++){let x=rand(78,233),y=rand(-36,-10);if(get(x,y)===18)rect(x,y,3,1,17)}
// 爐光落在近側梁柱與木柴的上緣
for(let [x,y] of [[180,-43],[198,-58],[216,-56],[233,-55],[190,-40],[206,-40]]){
 for(let i=-7;i<5;i++)for(let j=-9;j<0;j++){
 let v=get(x+i,y+j)
 if(v===7)put(x+i,y+j,44)
 else if(v===5&&i<-3)put(x+i,y+j,6)
 }}
rect(71,-79,2,21,6);rect(71,-63,2,10,7);rect(242,-87,1,29,6)
// 水桶內側、深水及兩道反光
oval(24,-48,15,3,25);rect(13,-48,12,1,27);rect(19,-47,9,1,28);rect(31,-49,4,1,27)
png('石屋與爐棚')
seed = 1811193667 // 砧座
// 鐵砧原點對齊工件
init(100,72,-82,42)
for(let j=0;j<32;j++){
let x=100-Math.round(j*.14),r=61+Math.round(j*.28)
rect(x,-12+j,r,1,1);for(let i=x+2;i<x+r-2;i++)put(i,-12+j,i%8<2?3:i%8===2?6:i>137?4:5)}
oval(130,-10,31,6,1);oval(130,-10,29,5,6)
poly(1,89,-36,108,-36,110,-39,166,-39,166,-25,156,-25,145,-21,142,-14,145,-9,152,-8,152,-4,111,-4,111,-8,119,-10,120,-17,115,-24,101,-27,93,-31)
poly(10,90,-35,111,-35,112,-37,164,-37,164,-28,153,-27,141,-21,139,-14,142,-9,120,-9,123,-17,116,-25,102,-28)
poly(8,103,-30,163,-33,163,-28,148,-25,139,-17,139,-11,133,-11,132,-20,121,-22)
rect(110,-38,55,3,13);rect(111,-38,41,1,15);rect(90,-36,20,1,12);rect(116,-8,31,2,11)
for(let j=-6;j<=20;j++)for(let x=94;x<=168;x++){
 if(get(x,j)>=3&&get(x,j)<=6){
 let r=get(x,j)
 if(x>=144||j>15)put(x,j,Math.max(2,r-1))
 else if(x<110&&x>101&&j<5)put(x,j,Math.min(6,r+1))
 }}
for(let [x,y,len] of [[103,6,5],[118,11,7],[125,4,9],[133,12,6],[156,3,7],[140,5,5]])rect(x,y,1,len,4)
for(let i=-32;i<=32;i++){
 let y=5-Math.floor((i/32)**2*4)
 rect(130+i,y,1,4,2);rect(130+i,y+1,1,2,i<-10?11:i<3?10:9)
}
dot(113,5,12);dot(143,6,10)
line(108,-29,121,-25,11);rect(113,-34,46,1,12)
line(149,-25,139,-20,9)
rect(117,-9,5,2,13);rect(128,-18,1,7,11)
png('鐵砧與木墩')

// 手排鋪石邊緣、碎炭、路草。離開店面逐漸透出原有泥路
seed = 1811193667 // 石徑
init(768,288,320,32)
function patch(x,y,rx,ry,k,t,rough=0){
 for(let j=-ry;j<=ry;j++)for(let i=-rx;i<=rx;i++){
 let d=(i/rx)**2+(j/ry)**2
 let edge=(Math.sin(j*.31+i*.13)+Math.sin(i*.35-j*.15))*.066
 if(d+edge>1)continue
 let p=(1-d-edge)*t
 if((i+j)%2===0&&p>.52&&rn()<p*.74||p>.78&&rn()<p*.20)put(x+i,y+j,rough?one(k,k,k+1):k)
 }}
// 牆下的陰影由場景控制。地上只留貼著木腳的短影和幾片踩實的土。
part('木腳投影')
for(const [x,y,w] of [[-229,0,38],[-175,0,15],[-135,0,13],[24,1,19],[85,18,20],[139,21,31],[209,1,39]]){
 box(x-w,y-3,w*2,5,18)
 rect(x-w+5,y+2,w,1,19)
 rect(x+w-8,y+1,11,2,19)
}
part('砧邊磨痕')
for(const [u,v,r] of [[84,24,17],[120,28,19],[162,30,20],[182,16,12],[-52,23,19],[-6,88,15]]){
 for(let n=0;n<9;n++){
  const a=u+rand(-r,r),t=v+rand(-4,5)
  rect(a,t,rand(3,11),rand(1,2),one(19,20,20,21))
 }
}
function slab(x,y,w,h,k,s=0) {
 let pts=[[-w+rand(3,7),-h],[-5,-h-1],[w-3,-h+1],[w,-h+4],[w-1,h-3],[w-6,h],[-w+6,h-1],[-w,h-5],[-w,-h+3]]
 let coords=(dx,dy,f)=>pts.flatMap(([a,b])=>[x+dx+a*f,y+dy+b*f+s*a])
 poly(k-3,...coords(0,2,1));poly(k-1,...coords(0,0,1));poly(k,...coords(-1,-1,.9))
 for(let i=0;i<2;i++){
 let [a,b]=pts[i],[c,d]=pts[i+1]
 line(a+x,b+y+s*a,c+x-3,d+y+s*c,k+1)}
 for(let i=0;i<5;i++){let u=rand(4-w,w-6);rect(x+u,y+rand(3-h,h-4)+s*u,rand(1,5),1,one(k-1,k-1,k+1))}
}
seed = 2961121330 // 踏石
for(let data of [
[-84,13,19,8,20],[-48,13,16,8,21],[-21,14,11,8,20],
[-93,32,13,8,20,-.16],[-61,32,19,10,21,-.09],[-25,32,16,8,21,-.12],
[-75,52,15,9,21,-.16],[-38,51,20,9,22,-.11],[-8,46,10,7,20,-.25],
[-72,72,9,6,20,-.25],[-45,72,15,8,21,-.24],[-13,66,16,8,21,-.27],
[-22,90,20,8,21,-.26],[10,80,10,6,22,-.35],
[4,102,14,7,22,-.34],[32,103,10,6,21,-.4],[36,126,13,6,21,-.35],
[69,133,8,5,22,-.11]])slab(...data)
line(-46,46,-41,51,19);line(-41,51,-44,54,20)
line(-16,93,-14,91,20);line(-14,91,-15,86,19)
seed = 2979143820 // 碎炭
for(let [x,y,n] of [[117,40,16],[150,33,14],[79,24,24],[54,7,9],[164,50,9],[120,14,10],[230,15,12]]){
for(let i=0;i<n;i++){let u=x+rand(-21,21),v=y+rand(-8,9)
let r=one(1,1,2,3,5)
rect(u,v,r,one(1,2),one(17,18,19))
if(r>=3)rect(u,v-1,r-1,1,one(19,10,11))}}
seed = 2197443289 // 鞋印
for(let [x,y] of [[186,43],[185,60],[201,71],[204,87],[215,102],[217,121]]) {
 let k=y>76?20:19
 for(let j=0;j<9;j++)for(let i=-3;i<3;i++){
 if(j===2||j===3||Math.abs(i)===3&&j%3===0)continue
 if(rn()<.62)put(x+i+j*.32,y+j,k)}
}
seed = 852488521 // 路草
for(let [x,y,L] of [[-271,5,23],[-250,8,13],[-139,3,12],[-128,13,10],[-119,22,7],[-107,35,5],[-93,56,9],[-86,61,3],[-79,81,7],[-67,85,9],[-55,91,3],[-35,131,9],[-2,155,16],[12,157,7],[29,164,4],[58,191,3],[262,6,15],[249,16,9],[240,21,4],[213,83,5],[225,78,4],[222,70,14],[219,69,10],[204,82,6],[284,118,2]]){
 patch(x,y,18,7,34,1.3,true)
 sprig(x,y,L,35)
 for(let i=0;i<4;i++){
 let u=x+rand(-11,9),v=y+rand(-2,2),d=rand(4,10)
 line(u,v,u+d,v-d*.56,33,2);line(u,v-1,u+d,v-d*.56,one(35,36,36,37))
 }}
png('工棚石徑')


// 井旁家具。桶箍和木板共用爐棚材質，透明底下不連帶草皮。
init(48,60,24,56)
part('井畔雨水桶')
barrel(0,-24)
oval(0,-48,15,3,8)
rect(-10,-49,11,1,11)
rect(4,-48,5,1,10)
line(-13,-3,-8,-2,6)
png('雨水桶')

init(108,44,54,40)
for (const x of [-45,36]) {
  part('長椅腳'+x)
  timber(x,-28,10,30,4)
  rect(x+1,-22,8,7,2)
  rect(x+1,-4,8,3,3)
}
part('長椅橫檔')
timber(-39,-19,79,7,3)
part('長椅座面')
timber(-50,-29,100,8,4)
poly(1,-46,-37,48,-37,51,-29,49,-27,-51,-27)
poly(5,-45,-36,47,-36,49,-29,-49,-29)
line(-46,-33,47,-33,3)
line(-45,-36,46,-36,6)
line(-48,-29,46,-29,6)
for(const x of [-40,40]){
  dot(x,-31,2)
  put(x,-32,7)
}
rect(-30,-35,14,1,4)
rect(14,-31,12,1,6)
rect(-15,-29,4,1,4)
rect(32,-28,2,1,3)
png('井邊長椅')

require("./井畔.cjs")({init,part,get,put,rect,oval,line,box,poly,rand,one,rn,dot,timber,brick,wall,shingles,beam,sprig,ivy,png})
require("./孤兒院.cjs")({init,part,get,put,rect,oval,line,box,poly,rand,one,rn,dot,timber,brick,wall,arch,shingles,beam,sprig,ivy,png})
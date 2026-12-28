module.exports = ({init,part,get,put,rect,oval,line,box,poly,rand,one,rn,leaf,mass,oakWood,tuft,png})=>{

// 每株以根頸為錨點，分層畫背葉、木質部、分叉及近葉。枝端伸入葉叢。
// 組合不同主枝，避免靠放大或拉伸樹冠製造樹形。
function oak(key,x,y,W,H,bend,style){
 const sx=t=>Math.round(x+W*t),sy=t=>Math.round(y-H*t)
 function clump(tag,u,v,w,h,k,lit=1){
 part(key+tag)
 mass(sx(u),sy(v),Math.round(w*W),Math.round(h*H),k,lit)}
 let tip=[-.06,.12,-.15,.09,.04][style]
 let top=[.88,.88,.85,.86,.9][style]
 clump('背葉',tip,.66,.23,.14,10,0)
 clump('背左',-.23,.57,.14,.14,10,0)
 clump('背右',.21,.59,.18,.11,10,0)
 oakWood(key,x,y,W,H,style)
 // 分枝連入葉簇。每一枝的葉脈各用一組亂數
 const branches=[
 [tip,top,.157,.078,13],[tip-.086,top-.11,.159,.082,12],[tip+.125,top-.093,.158,.086,12],
 [-.22,.72,.133,.096,12],[.21,.71,.153,.097,11],
 [-.313,.635,.119,.081,12],[.324,.616,.103,.084,12],
 [-.362,.55,.071,.064,11],[.365,.53,.088,.056,11],
 [-.196,.60,.12,.079,11],[.04,.692,.162,.08,12],
 [-.07,.55,.102,.068,11],[.162,.57,.098,.058,12],
 [-.31,.476,.076,.058,11],[.283,.46,.096,.05,10],
 [bend+.035,.431,.089,.048,10],[.16,.442,.047,.033,10]]
 branches.push([-.128,.436,.083,.048,10],[.23,.488,.062,.036,11])
 if(style===0)branches.push([-.13,.825,.165,.09,12],[.195,.808,.103,.061,12],[-.252,.49,.094,.05,12])
 if(style===1)branches.push([-.141,.68,.11,.1,11],[.306,.775,.094,.071,12],[.25,.504,.14,.067,11])
 if(style===2)branches.push([-.265,.806,.116,.08,12],[.24,.51,.127,.053,12],[.355,.41,.085,.043,11])
 if(style===3)branches.push([-.205,.51,.076,.066,12],[-.119,.787,.136,.078,13],[-.241,.663,.102,.067,12],[.288,.568,.112,.068,11])
 if(style===4)branches.push([-.213,.774,.128,.086,12],[.039,.801,.132,.091,13],[.302,.732,.111,.065,12])
 for(let [i,[u,v,w,h,k]] of branches.entries()){
 part(key+'外形'+i)
 const slide=i<3?0:rand(-16,16)*.001
 clump('葉'+i,u+slide,v+rand(-13,13)*.001,w,h,k,i>10?0:1)}
}
init(538,494,247,477)
oak('井畔老橡樹',4,0,452,432,.064,3)
png('井畔老橡樹')
// 按生長形式設計骨架。長枝逐段變細，在分叉前保留同一側的亮面。
function tree(key,x,y,W,H,i){
 const X=a=>Math.round(x+a*W),Y=b=>Math.round(y-b*H)
 function limb(nodes,birch=false){
 for(let j=1;j<nodes.length;j++){
 let [a,b,r]=nodes[j-1],[u,v,s]=nodes[j]
 let dx=X(u)-X(a),dy=Y(v)-Y(b),l=Math.hypot(dx,dy)
 for(let m=0;m<=l;m++){
 let t=m/l,q=Math.round((r+(s-r)*t)*W),xx=X(a)+t*dx,yy=Y(b)+t*dy
 for(let h=-q;h<=q;h++){
 let k=h<=-q+1||h>=q-1?1:h<-.68*q?5:h<-.18*q?4:h>.55*q?2:3
 if(birch&&k>1)k=[0,0,38,39,40,42][k]
 put(xx-h*dy/l,yy+h*dx/l,k)
 }
 }
 }
 }
 part(key+'根')
 for(let d of [-1,1])limb([[0,.11,.032],[d*.033,.02,.026],[d*.073,.007,.01],[d*.114,.003,.003]])
 if(i===0){
 // 山杉：樹梢直立、下層有疏落的水平枝，簇端垂落。
 limb([[0,0,.058],[-.008,.13,.04],[-.014,.25,.032],[.022,.91,.008]])
 for(let j=0;j<9;j++){
 part(key+'輪生'+j)
 let h=.31+j*.081, w=.415-j*.044
 for(let d of [-1,1]){
 let end=d*w*rand(74,108)/100,v=h-rand(6,15)*.01
 limb([[0,h,.012],[end*.72,v,.005],[end,v+.01,.002]])
 for(let m=0;m<12;m++){
 let t=1-m/12,a=X(t*end),b=Y(h+(v-h)*t),r=W*(.018+w*.097),n=H*rand(4,9)*.01
 let k=one(9,10,10,11)+(d<0?1:0)
 poly(k-1,a-r,b+4,a,b-n,a+r,b+4,a+d*r*.7,b+1,a+d*r,b+n*.35,a,b+n*.23,a-d*r*.7,b+n*.46)
 poly(k,a-r,b,a,b-n,a+r*.55,b-n*.24,a,b-n*.4)
 for(let z=0;z<4;z++)line(a,b-n*.7,a+d*rand(4,14),b+rand(-8,5),k+one(0,1),2)
 }
 }
 }
 return
 }
 let pale=i===2
 let branches=pale?
 [[-.27,.52,.13,.081],[-.18,.66,.16,.085],[.1,.58,.123,.088],[.31,.63,.114,.09],[.23,.78,.153,.099],[-.065,.82,.146,.088],[.072,.905,.12,.068]]:
 [[-.32,.47,.115,.09],[-.21,.66,.151,.077],[.01,.706,.155,.107],[.19,.64,.152,.11],[.34,.53,.116,.083],[.02,.55,.16,.092]]
 let base=pale?[-.04,.32,.039]:[.057,.26,.048]
 limb([[0,0,.051],base,[.012,.47,.024],[.078,pale?.84:.635,.009]],pale)
 for(let [j,[a,b,r,s]] of branches.entries()){
 part(key+'叉'+j)
 limb([base,[a*.48,b-.187,.021],[a*.77,b-.134,.012],[a,b,.006]],pale)
 }
 if(pale)for(let j=0;j<16;j++){
 let t=rand(2,30)/100
 rect(X(-t*.125)+rand(-7,1),Y(t),rand(3,8),2,3)}
 for(let [j,[a,b,r,s]] of branches.entries()){
 part(key+'冠'+j)
 if(!pale)for(let n=0;n<22;n++){
 let u=X(a+rand(-92,92)*.01*r),v=Y(b),l=H*rand(10,28)*.01
 let k=one(10,11,12,13)
 for(let z=0;z<l;z+=2){
 let xx=u+Math.sin(z/l*3)*6-z*.06,ww=1+(1-z/l)*7
 rect(xx-ww,v+z,ww*2,3,k-2)
 rect(xx-ww-1,v+z,ww,2,k)
 if(rn()<.3)leaf(xx-ww,v+z,k, .65,-1)
 }
 }
 for(let m=0;m<8;m++){
 let u=a+rand(-65,65)*.01*r,v=b+rand(-60,55)*.01*s
 mass(X(u),Y(v),Math.round(r*W*.56),Math.round(s*H*.64),one(11,12,13)+(v>b?1:0))
 }
 }
}
init(512*4,480*3)
for(let j=0;j<3;j++)for(let i=0;i<4;i++){
 let x=512*i+256,y=j*480+466
 let span=[282,363,450][j],high=[270,344,417][j]
 let height=Math.round(high*[1,.88,.96,.92][i])
 if(i!==1)tree('樹種'+i+'/'+j,x,y,span*[.83,1,.92,.96][i],height,i)
 else oak('村樹'+j+'/'+i,x,y,Math.round(span*[.83,1,.92,.96][i]),height,[.027,-.034,.061,-.06][i],i)
}
png('村道樹冠')

}

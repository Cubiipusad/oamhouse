/* OAM House volume check. Run after Godot --headless --script tools/measure.gd.
   Every dimension in this programme is expressed in game metres, before fit-out. */
'use strict'
const fs = require('node:fs'), path = require('node:path')
const out = path.join(__dirname,'../Edition 03/Space study')
const model = JSON.parse(fs.readFileSync(path.join(out,'layout.json'),'utf8'))
const allotments = [
  [0,"B01",-71.5,-19,-54.5,-8,"A","Behind lift A","Enter via B02 or the data centre. This whole group sits west of the long hall."],
  [0,"B02",-65,-8,-54.5,-3.5,"F","Beside the data centre","Direct access between lift A and the racks. Can join B01."],
  [0,"B03",-54.5,-29,-38.5,-19.75,"A","Behind the data centre","Behind the racks. Connect from Data Centre or the side of Plant. The outside run would need a new perimeter slab."],
  [0,"B04",12.5,-19,16.5,-3.5,"F","Assembly to file archive","A narrow bay beside the circular chamber. It can serve as an entrance to the deep archive strip. B05 needs a link through the rear wall."],
  [0,"B05",12.5,-29,50.5,-19.75,"A","Behind files and storage","A broad rear strip. Connect via B04 or the back of either service room."],
  [0,"B06",50.5,-19,65,-3.5,"F","East of storage","Regular frontage next to lift D. Leave the lift shaft intact."],
  [0,"B07",-48.5,3.5,-18,9.25,"F","West train platform to lift B","Between the basement promenade and rail tunnel. Keep all works on this side of the track."],
  [0,"B08",-12,3.5,-6.5,9.25,"F","West of Assembly station","Small pocket between the central platform and lift B."],
  [0,"B09",6.5,3.5,12,9.25,"F","East of Assembly station","A matching pocket beside the central platform."],
  [0,"B10",18,3.5,48.5,9.25,"F","Lift C to the east platform","A long strip alongside the tunnel. Access can come from any point on the main corridor."],
  [0,"B11",-71.5,3.5,-61.5,9.25,"F","West platform approach","West end of the line, immediately beside the west stair."],
  [0,"B12",61.5,3.5,71.5,9.25,"F","East platform approach","Next to the point where the Garden line leaves the house."],
  [0,"B13",65,-19,71.5,-8,"A","Behind lift D","Joins the north end of B06. Leave the shaft clear."],
  [0,"B14",-71.5,9.25,-65,15.5,"A","Behind the west buffer","Short return off B11 west of the end of the tracks."],
  [1,"G01",-71.5,-19,-59.5,-8,"A","Outside the reading room","A short connecting corridor beside lift A could also serve G02. The reading room looks north. Keep that opening clear."],
  [1,"G02",-65,-8,-59.5,-3.5,"F","Between lift A and the reading room","Direct west promenade frontage. Open the back into G01 for a single L-shaped suite."],
  [1,"G03",-26.5,-19,-14.5,-3.5,"F","Library to atrium","An uninterrupted west-wing bay. Its east wall meets the atrium stair return. The rear can connect to the shop side."],
  [1,"G04",-26,-23,-14.5,-19,"A","In front of the bookshop","A shallow strip at the back of G03. Can be reached from that bay or through the bookshop wall."],
  [1,"G05",14.5,-10.75,26.5,-3.5,"F","Ahead of the café","Opposite lift C and East Waiting Salon. A rear opening could lead to the café."],
  [1,"G06",59.5,-19,71.5,-8,"A","Next to Press Briefing","Connect via G07 or the press suite. Leave space for lift D."],
  [1,"G07",59.5,-8,65,-3.5,"F","Press lobby to lift D","East promenade frontage. Pairs with G06 for an L-shaped suite."],
  [1,"G08",-42.25,3.5,-34.5,20.75,"F","Before Ceremonial Hall","Between the west waiting salon and the ceremonial wall. Keep the planted court beyond the rear wall."],
  [1,"G09",-16.25,8,-10.75,17.5,"A","Behind lift B","An enclosed pocket beside the round reception. Reach it from the west waiting salon or G10."],
  [1,"G10",-16.25,18.5,-7.75,28.75,"F","Across from Security","Opens off the entrance hall behind the current seating wall. The west façade screen sits immediately behind it."],
  [1,"G11",10.75,8,16.25,17.5,"A","Behind lift C","Next to the security office. It could be an internal room off that office or link to the east salon."],
  [1,"G12",34.5,3.5,42.25,20.75,"F","East salon to Keynote Hall","Close to registration. The tall theatre already fills the area beyond this bay."],
  [1,"G13",-71.5,3.5,-67.5,29,"F","West of Ceremonial Hall","Narrow strip immediately before the west stair. A continuous side passage or separate short rooms would fit."],
  [1,"G14",-10.5,10.75,-4,17.5,"A","West of the scan chamber","A blind pocket inside the entrance wall. Connect from G09 or the entrance. The scanner side itself must stay shut."],
  [1,"G15",4,10.75,10.5,17.5,"A","East of the scan chamber","A return off G11. It also backs onto the guard office side of the entrance."],
  [1,"G16",-14.5,-9,-10.75,-3.5,"F","West of the rotunda","Joins G03 at its east end. Keep the passage to the atrium open."],
  [1,"G17",10.75,-9,14.5,-3.5,"F","East of the rotunda","A shallow return at the start of G05."],
  [2,"L01",-71.5,-19,-65.5,-8,"A","Behind lift A","Back of the staff briefing room. Enter through that room or add a small side passage."],
  [2,"L02",-16.5,-9,-3.5,-3.5,"F","West side of gallery link","Between Seminar I and the north gallery bridge. Avoid closing the atrium beyond."],
  [2,"L03",3.5,-9,17.5,-3.5,"F","East side of gallery link","A sister bay on the other side of the bridge, west of Office I."],
  [2,"L04",39.5,-19,65,-3.5,"F","Office II to lift D","Long clear east frontage. Office II windows face north. A group of rooms could open independently to the promenade."],
  [2,"L05",-42.25,13.75,-17.5,33.75,"A","Behind both meeting rooms","The west façade encloses this space above the reflecting pool. Connect it from L06 or by reshaping a meeting room entrance."],
  [2,"L06",-18.5,8,-12,13.75,"A","Behind lift B","Reach from L07 or the side of Meeting I. At its rear this bay can turn west into L05."],
  [2,"L07",-12,3.5,12,17.5,"F","Over reception and the scan room","South of the upper main corridor, below the Members’ Lounge. The entrance roof projects into L09 beyond. A thinner floor build-up is needed above the round ceiling."],
  [2,"L08",12,8,16.5,17.5,"A","Behind lift C","A narrow return linking L07 with the west side of Public Affairs."],
  [2,"L09",-6.75,18.5,6.75,28,"R","Over the tall entrance lobby","The entrance ceiling rises through this floor. Use a raised floor and ramp here. The façade casting occupies the far end."],
  [2,"L10",-16.5,17.5,-7.75,28.75,"A","West side of the entrance roof","Inside the west entrance fin. Approach through L06 or L07."],
  [2,"L11",7.75,17.5,16.5,28.75,"A","Above the guard office","Directly beside Public Affairs. Connect through L08 or the existing department."],
  [2,"L12",-71.5,3.5,-67.5,29,"F","Above G13","A side gallery alongside the double-height hall. The volume inside that hall must stay open."],
  [2,"L13",-17.5,13.75,-12,17.5,"A","West gallery connection","Can link L05, L06, L07 and L10. Reserve part of the strip as a passage if using the full west wing."],
  [2,"L14",65,-19,71.5,-8,"A","Behind lift D","Joins the back of L04. Keep the three side walls of the lift clear."],
  [3,"W01",-71.5,-19,-58.5,-8,"A","Lift A to Treasury","Behind the west shaft. Can extend Treasury or join W02."],
  [3,"W02",-65,-8,-58.5,-3.5,"F","West end of Treasury","Direct access from the Watch promenade. Useful entrance for W01."],
  [3,"W03",-27.5,-8,-11,-3.5,"F","In front of the residence","A shallow strip between Treasury and the WEARD suite. Keep the residence private."],
  [3,"W04",11,-8,27.5,-3.5,"F","In front of World Table","Between the WEARD entrance and boardroom. The rear wall would meet the World Table suite."],
  [3,"W05",47.5,-19,65,-3.5,"F","East of the boardroom","Full depth and a long Watch-only frontage. The east end stops before lift D."],
  [3,"W06",-71.5,3.5,-34.5,29,"F","Over Ceremonial Hall","Largest uninterrupted Watch bay. The ceremonial ceiling ends below this storey. A new slab can bridge it. The western end would need side cladding."],
  [3,"W07",-34.5,19.75,-18.0,33.75,"A","Behind the private temple","Behind the west façade, over L05. Reach through the temple or continue east from W06."],
  [3,"W08",-17.5,8,-12.5,29.25,"A","West side of Members’ Lounge","Behind lift B. A side gallery from the lounge could open to W07."],
  [3,"W09",12.5,8,18.5,29.25,"A","Lounge to Council Chamber","Behind lift C. The chamber is double height. Access from the lounge or the chamber side."],
  [3,"W10",18.5,29.75,42.25,33.75,"A","Behind Council Chamber","A shallow rear strip inside the east screen wall. Could join the chamber with a new side doorway."],
  [3,"W11",-42.25,29,-34.5,33.75,"A","Return behind W06","A corner in the projection of the west façade. Joins W06 and W07."],
  [3,"W12",65,-19,71.5,-8,"A","Behind lift D","The outer corner of W05. No access through the lift shaft."],
  [3,"W13",28.5,-31,46.75,-21.75,"E","North of the boardroom","The north edge sits outside the boardroom wall. This is an extension to the line of the Treasury façade. It needs new supporting structure and cladding."]
]
const top=[0,6.52,11.92,16.80], codes=['B','G','1','2']
const overlap=(a,b)=>a[0]<b[2] && a[1]<b[3] && a[2]>b[0] && a[3]>b[1]
const expand=(a,pad)=>[a[0]-pad,a[1]-pad,a[2]+pad,a[3]+pad]
const rectangles=[], spaces=[]
const add=(floor,id,name,b,t='room')=>rectangles.push({floor,id,name,b,t})
for(let n=0;n<4;n++){
  const base=model.levels[n]
  for(let [key,name,level,v] of model.rooms){
    if(v[5]<=base-.14 || v[4]>=top[n]-.14) continue
    add(n,key,name,v.slice(0,4),n===level?'room':'head')
  }
  add(n,'walk','Promenade',[-72,-3.24,n===1?85:72,3.24],'walk')
  add(n,'stair','West stair',[-88.15,-3.5,-72,3.5])
  model.lifts.forEach((x,i)=>{
    const z=Math.abs(x)>20?-7.72:3.15
    add(n,'lift'+i,'Lift '+'ABCD'[i],[x-2.47,z,x+2.47,z+4.57],'core')
  })
  if(n===0){
    model.stations.forEach((x,i)=>add(n,'station'+i,['West station','Assembly station','East station'][i],[x-6.09,3.21,x+6.09,10.77],'core'))
    add(n,'track','Garden line',[-64.5,9.40,112,16.16],'rail')
    add(n,'unexcavated','Beyond the line',[-72,16.17,72,34.24],'site')
  }
  if(n===1||n===2){
    add(n,'atrium','Atrium',[-14.18,-37.07,14.18,-9.52],n===1?'room':'head')
    if(n===2) add(n,'gallery','Gallery',[-2.98,-9.52,2.98,-3.1],'core')
    if(n===1){
      add(n,'reception','Reception',[-10.31,-10.31,10.31,10.31],'round')
      add(n,'scan','Security',[-3.75,9.5,3.75,18.1])
      add(n,'canopy','Arrival court',[-7.33,28.33,7.33,34.75],'view')
      add(n,'entrance','Entrance',[-7.15,17.8,7.15,28.33])
      for(const s of [-1,1]){
        add(n,'pool'+s,'Planted court',[s<0?-42.63:16.7,21.24,s<0?-16.7:43.43,35.51],'view')
        add(n,'piazza'+s,'Pool return',[s<0?-16.8:7.33,29.18,s<0?-7.33:16.8,31.99],'core')
      }
    }else{
      add(n,'entryRoof','Entrance roof',[-7.15,17.8,7.15,28.34],'raised')
      add(n,'casting','Entrance screen',[-16.9,29.18,16.9,31.91],'core')
      add(n,'planting','Planted roof',[-26.35,-36.18,-14.18,-23.63],'view')
    }
    for(let i=0;i<2;i++){
      let x=i?-57.18:-42.913
      add(n,'support'+i,'Support',[x-.3,-29.1,x+.3,-28.06],'core')
    }
    add(n,'northwest','Reading garden',[-72,-37.07,-26.4,-19.45],'view')
    add(n,'northeast','East garden',[26.61,-37.07,72,-19.45],'view')
    if(n===2) add(n,'eastcourt','Office views',[14.18,-23.18,39.38,-13.55],'view')
    if(n===1) add(n,'cafegarden','Café garden',[14.18,-37.07,26.62,-22.46],'view')
  }
  if(n===3){
    for(const s of [-1,1])add(n,'return'+s,'Sunshade',[s<0?-17.64:12.13,29.5,s<0?-12.13:17.64,34.5],'core')
    add(n,'outside','Roof garden',[-27.89,-37.07,27.89,-26.35],'view')
    add(n,'westterrace','West terrace',[-72,-31.49,-58.4,-19.46],'site')
    add(n,'eastterrace','East terrace',[47.4,-31.49,72,-19.46],'site')
  }
}
for(let [floor,id,x,z,right,bottom,type,name,note] of allotments){
  const b=[x,z,right,bottom], w=right-x,d=bottom-z,a=w*d
  if(w<=0||d<=0) throw Error('Negative area '+id)
  if(type==='F' && z!==3.5 && bottom!==-3.5 && id!=='G10')throw Error('No frontage '+id)
  for(const q of spaces){
    if(q.id===id||q.floor===floor&&overlap(b,q.b))throw Error(id+' overlaps '+q.id)
  }
  for(const q of rectangles){
    if(q.floor!==floor||q.t==='raised'&&type==='R')continue
    const pad=['head','room','round','core'].includes(q.t)?.19:.001
    if(overlap(b,expand(q.b,pad))) throw Error(id+' intersects '+q.id)
  }
  spaces.push({id,floor,type,name,note,b,w,d,a,h:type==='R'?4.0:4.6})
}
/* A coverage pass catches missed room-sized spaces. Each strip is bounded
   by a modelled room, a garden sightline, or the next building return. */
function audit(n){
  let envelope=[[-72,-19.5,72,29.5],[-43,-19.5,43,34.5]]
  if(n===0)envelope=[[-72,-19.5,72,16.5],[-54.5,-29.5,50.5,-19.5]]
  if(n===1)envelope.push([72,-10.5,85,3.5],[-26.5,-35.75,14.25,-19.5],[14,-22.5,26.5,-19.5])
  if(n===2)envelope.push([-43,-19.5,43,34.5])
  if(n===3)envelope.push([-58,-31.5,47,-19.5])
  let masks=rectangles.filter(r=>r.floor===n).map(r=>expand(r.b,.18)).concat(spaces.filter(r=>r.floor===n).map(r=>r.b))
  const holes=[]
  while(true){
    let best=null, area=0, stacks=new Array(314).fill(0)
    for(let j=-74;j<69;j++){
      let z=j/2
      for(let k=0;k<314;k++){
        let x=-72+k/2, cell=[x,z,x+.5,z+.5]
        if(envelope.some(b=>b[0]<=x&&b[1]<=z&&b[2]>=x+.5&&b[3]>=z+.5)&&!masks.some(b=>overlap(cell,b)))stacks[k]++
        else stacks[k]=0
      }
      let stack=[]
      for(let k=0;k<=314;k++){
        let height=stacks[k]||0, left=k
        while(stack.length&&stack[stack.length-1][1]>height){
          let [from,h]=stack.pop(), w=k-from
          if(w>=7&&h>=7&&w*h>area){area=w*h;best=[from/2-72,z+.5-h/2,k/2-72,z+.5]}
          left=from
        }
        if(!stack.length||stack[stack.length-1][1]<height)stack.push([left,height])
      }
    }
    if(!best)break
    masks.push(best);holes.push(best)
  }
  return holes
}
const residual=codes.map((c,i)=>audit(i))
console.log('Unassigned rectangular pockets at least 3.5 m on both axes',JSON.stringify(residual))
const data={names:model.names,levels:model.levels,rectangles,spaces,codes,residual}
if(residual.some(r=>r.length))throw Error("Unmeasured gap in working envelope")
const desc={F:"Hall access",A:"Needs link",R:"Raise floor",E:"Outside wall"}
const shortNames={ceremony:'Ceremonial hall',sanctum:'Private temple',keynote:'Keynote hall',guard:'Guard',waiting1:'West salon',waiting2:'East salon',bookshop:'Books',meeting1:'Meet I',meeting2:'Meet II',office:'WEARD',class1:'Seminar I',class2:'Seminar II',class:'Classroom',press:'Press',training:'Briefing',lounge:'Lounge',wardrobe:'Mirror',atlas:'World table',apartment:'Residence',office1:'Office I',office2:'Office II',plant:'Plant',files:'Archive',assembly:'Assembly',relations:'Public affairs',council:'Council',data:'Data',storage:'Storage',study:'Reading',board:'Boardroom',walk:'',scan:'Scan',entryRoof:'',casting:'',northeast:'North garden',northwest:'Reading garden',eastcourt:'',planting:'Roof garden',cafegarden:'',outside:'Roof garden',westterrace:'',eastterrace:'',unexcavated:'Outside station walls',track:'Garden line',stair:'West stair',atrium:'Grand atrium',pool1:'East pool','pool-1':'West pool',entrance:'Entrance',canopy:'Court',gallery:'',station0:'West',station1:'Centre',station2:'East'}
const num=v=>Number(v.toFixed(1)), area=v=>v.toLocaleString('en-GB',{maximumFractionDigits:1})
const attr=s=>String(s).replaceAll('&','&amp;').replaceAll('"','&quot;').replaceAll('<','&lt;')
const light={paper:'#fffefa',site:'#f5f4ed',room:'#dedcd3',round:'#dedcd3',head:'#cfced0',core:'#bdbab1',walk:'#eee6d5',view:'#eff4ee',rail:'#a9b3ac',ink:'#263c3b',line:'#858580',F:'#aed8cb',A:'#f0d29a',R:'#dac9ed',E:'#e3c1b6',Fedge:'#286358',Aedge:'#976724',Redge:'#805899',Eedge:'#874f45'}
function plan(n,overview=false){
 const v=overview?'-91 -43 207 151':'-91 -42 179 83'
 const signed=overview?'all':'plan'
 const layer=rectangles.filter(q=>q.floor===n)
 let a=['<svg xmlns="http://www.w3.org/2000/svg" viewBox="'+v+'" role="img" aria-label="'+model.names[n]+' floor plan" style="font-family:Segoe UI,Arial,sans-serif" id="'+signed+n+'">']
 const line=(x1,z1,x2,z2,style='')=>a.push('<path d="M'+x1+' '+z1+'L'+x2+' '+z2+'" stroke="'+light.line+'" stroke-width=".1" '+style+'/>')
 const label=(x,z,t,size=1.7,color=light.ink,weight=500,extra='')=>{if(t)a.push('<text x="'+x+'" y="'+z+'" font-size="'+size+'" font-weight="'+weight+'" fill="'+color+'" text-anchor="middle" dominant-baseline="central" '+extra+'>'+attr(t)+'</text>')}
 const box=(x,z,w,d,c,edge,extra='')=>a.push('<rect x="'+x+'" y="'+z+'" width="'+w+'" height="'+d+'" fill="'+c+'" stroke="'+edge+'" stroke-width=".115" '+extra+'/>')
 a.push('<rect x="-91" y="-43" width="207" height="151" fill="'+light.paper+'"/>')
 a.push('<defs><pattern id="h'+signed+n+'" patternUnits="userSpaceOnUse" width="1.12" height="1.12" patternTransform="rotate(34)"><path d="M 0 0 V 1.12" stroke="#737779" stroke-width=".21"/></pattern></defs>')
 for(let x=-80;x<=110;x+=10){
  line(x,-36,x,overview?104:35,'opacity=".27" stroke-dasharray=".26 .51"')
  if(x%20===0&&x!==0)label(x,-39.25,(x<0?'W ':'E ')+Math.abs(x),1.5,'#596a66')
 }
 label(0,-39.25,'N  ↑',1.94,light.ink,700)
 for(let z=-30;z<=(overview?100:30);z+=10)line(-88,z,113,z,'opacity=".27" stroke-dasharray=".26 .51"')
 function block(q){
  const [x,z,r,b]=q.b, w=r-x,d=b-z
  let cx=x+w/2,cz=z+d/2
  const t=q.t
  if(t==='round')a.push('<circle cx="0" cy="0" r="10.31" fill="'+light[t]+'" stroke="'+light.line+'" stroke-width=".15"/>')
  else box(x,z,w,d,light[t]||light.site,t==='view'?'#bdcbbd':light.line)
  if(t==='head')box(x,z,w,d,'url(#h'+signed+n+')','none')
  let txt=shortNames[q.id]??q.name
  if(t==='core'&&q.id.startsWith('lift'))txt=q.id==='lift0'?'A':q.id==='lift1'?'B':q.id==='lift2'?'C':'D'
  if(q.id==='keynote'&&!overview){cx=64;cz=17.5;label(cx,cz+3.35,'Continues south  ↓',1.72)}
  if(q.id==='track')cx=4
  if(q.id==='unexcavated')cx=0
  if(q.id==='stair')cx=-80
  if(q.id==='northeast')cx=52
  if(q.id==='entryRoof'||q.id.startsWith('return')||q.id.startsWith('piazza')||q.id.startsWith('support')||d<2.5)return
  if(q.id==='outside')cz=-31
  let rot=w<8&&txt.length>5&&d>10
  if(txt.length*.852>(rot?d:w)&&txt.length>6&&!rot)txt=txt.split(' ')[0]
  const sz=Math.min(t==='head'?2.12:1.79,((rot?d:w)-.48)*1.79/Math.max(1,txt.length))
  if(sz>=1.42)label(cx,cz,txt,sz,t==='view'||t==='site'?'#62786b':light.ink,t==='head'?600:450,rot?'transform="rotate(-90 '+cx+' '+cz+')"':'')
 }
 const order=['view','site','walk','rail','head','room','raised','core','round']
 for(const t of order)layer.filter(q=>q.t===t).forEach(block)
 label(-40,0,'West promenade',1.59,'#6a614d')
 label(42,0,'East promenade',1.59,'#6a614d')
 for(const s of spaces.filter(l=>l.floor===n)){
  let [x,z,r,b]=s.b
  a.push('<g class="plot" data-id="'+s.id+'"><title>'+attr(s.id+' · '+s.name+' · '+s.w+' × '+s.d+' m')+'</title>')
  box(x,z,s.w,s.d,light[s.type],light[s.type+'edge'])
  if(s.type==='F'){
   if(s.id==='G10')line(r-.28,z+3,r-.28,b-3,'style="stroke:#135349;stroke-width:.51"')
   else{
    let y=z===3.5?z+.3:b-.3
    line(x+.6,y,r-.6,y,'style="stroke:#135349;stroke-width:.51"')
   }
  }
  const rot=s.w<5&&s.d>5.5,cx=x+s.w/2,cz=z+s.d/2
  label(cx,cz,s.id,s.w<4.8&&!rot?1.68:1.88,'#193634',700,rot?'transform="rotate(-90 '+cx+' '+cz+')"':'')
  a.push('</g>')
 }
 const z=overview?103.86:38.25
 label(-79.7,z-2.85,'20 m',1.47)
 for(let j=0;j<4;j++)box(-89.7+j*5,z-1,5,.65,j%2?light.paper:light.ink,light.ink)
 if(n!==0&&!overview)label(2.25,38.32,'S O U T H     /     A R R I V A L   C O U R T',1.45,'#746b55',600)
 a.push('</svg>')
 return a.join('')
}
let maps=[]
for(let i=0;i<4;i++){
 maps.push(plan(i))
 fs.writeFileSync(path.join(out,codes[i]+'-plan.svg'),maps[i])
 fs.writeFileSync(path.join(out,codes[i]+'-full.svg'),plan(i,true))
}
// Maximal rectangles of the exact cross-floor intersection, including joined lots.
// Retain overlapping alternatives in L-shaped spaces. Never sum them.
function stacks(spaces,levels) {
 const result=[]
 const grid=spaces.filter(q=>q.type==='F'||q.type==='A')
 const axis=i=>[...new Set(grid.flatMap(q=>[q.b[i],q.b[i+2]]))].sort((a,b)=>a-b)
 const x=axis(0),z=axis(1)
 const cut=(a,b)=>Math.max(0,Math.min(a[2],b[2])-Math.max(a[0],b[0]))*Math.max(0,Math.min(a[3],b[3])-Math.max(a[1],b[1]))
 for(const [from,to] of [[1,2],[2,3],[0,1],[1,3],[0,2],[0,3]]) {
  const floors=Array.from({length:to-from+1},(_,i)=>from+i)
  const active=grid.filter(r=>floors.includes(r.floor))
  const mask=z.slice(0,-1).map((Z,j)=>x.slice(0,-1).map((X,i)=>floors.every(f=>active.some(r=>r.floor===f&&cut(r.b,[X,Z,x[i+1],z[j+1]])>0))))
  const found=[]
  for(let j=0;j<mask.length;j++){
   const row=mask[j].map(()=>true)
   for(let k=j;k<mask.length;k++){
    for(let i=0;i<row.length;i++)row[i]=row[i]&&mask[k][i]
    if(z[k+1]-z[j]<3.5)continue
    for(let l=0;l<row.length;l++){
     if(!row[l])continue
     let u=l+1
     while(row[u])u++
     const w=x[u]-x[l],d=z[k+1]-z[j],b=[x[l],z[j],x[u],z[k+1]]
     const grows=other=>other&&other.slice(l,u).every(v=>v)
     if(w>=3.5&&!grows(mask[j-1])&&!grows(mask[k+1])){
      const h=Number((levels[to]+4.6-levels[from]).toFixed(2))
      const lots=active.filter(r=>cut(b,r.b)>0)
      const base=lots.filter(r=>r.floor===from)
      for(const f of floors)if(Math.abs(lots.filter(r=>r.floor===f).reduce((s,r)=>s+cut(b,r.b),0)-w*d)>1e-5)throw Error('Incomplete stack')
      const name=base.sort((a,b1)=>cut(b,b1.b)-cut(b,a.b))[0].name
      const front=base.some(r=>r.type==='F'&&((r.id==='G10'&&b[2]===r.b[2])||(r.id!=='G10'&&(b[1]===3.5||b[3]===-3.5))))
      found.push({from,to,b,w,d,a:w*d,h,lots:lots.map(q=>q.id),name,front})
     }
     l=u-1
    }
   }
  }
  found.sort((a,b)=>b.a-a.a||a.b[0]-b.b[0]||a.b[1]-b.b[1])
  result.push(...found)
 }
 for(const [i,v] of result.entries())v.id='H'+String(i+1).padStart(2,'0')
 for(const v of result)v.overlap=result.filter(q=>q!==v&&q.from<=v.to&&q.to>=v.from&&cut(q.b,v.b)>0).map(q=>q.id)
 return result
}
const tall=stacks(spaces,model.levels)
const stacks_csv=[['ID','Start','Finish','Lower level landmark','Width m','Depth m','Area m2','Possible height m','West X','North Z','East X','South Z','Overlaps plots','Entry','Alternative layouts sharing space'],...tall.map(r=>[r.id,model.names[r.from],model.names[r.to],r.name,r.w,r.d,r.a,r.h,...r.b,r.lots.join(' '),r.front?'Frontage':'Needs a link',r.overlap.join(' ')])]
fs.writeFileSync(path.join(out,'Tall halls.csv'),'\ufeff'+stacks_csv.map(r=>r.map(v=>'"'+String(v).replaceAll('"','""')+'"').join(',')).join('\r\n'))
console.log('Checked',tall.length,'overlapping options across successive levels')
const src=fs.readFileSync(path.join(__dirname,'study_template.html'),'utf8')
const one=src.replace('<!--PLANS-->',maps.join('')).replace('/*SITES*/',JSON.stringify({names:model.names,codes,spaces,tall,desc,levels:model.levels}))
fs.writeFileSync(path.join(out,'index.html'),one)
const csv=[['ID','Floor','Location','Width m','Depth m','Area m2','Typical clear m','West X','North Z','East X','South Z','Access','Notes'],...spaces.map(r=>[r.id,codes[r.floor],r.name,r.w,r.d,r.a,r.h,...r.b,desc[r.type],r.note])]
fs.writeFileSync(path.join(out,'Spaces.csv'),'\ufeff'+csv.map(r=>r.map(v=>'"'+String(v).replaceAll('"','""')+'"').join(',')).join('\r\n'))
console.log('Checked',spaces.length,'spaces including',spaces.filter(r=>r.type==='F').length,'with frontage, no overlaps')

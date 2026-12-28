// Optional source for the in-world print, binding and instrument textures.
// Run with Node.js and sharp. The game uses the finished PNGs directly.
const sharp = require('sharp')
const path = require('node:path')
const fs = require('node:fs')
const out = path.join(__dirname, '..', 'art')
const tau = Math.PI * 2
let seed = 7622151
const rand = () => ((seed = Math.imul(seed, 1664525) + 1013904223 >>> 0) / 4294967296)
const pick = a => a[Math.floor(rand() * a.length)]
const rep = (n, fn) => Array.from({length:n}, (_,i)=>fn(i)).join('')
const attrs = (a) => Object.entries(a).map(([k,v]) => k+'="'+v+'"').join(' ')
const box = (x,y,width,height,fill,rx=0,opacity=1) => '<rect '+attrs({x,y,width,height,fill,rx,opacity})+'/>'
const oval = (cx,cy,r,fill,stroke='none',w=1,opacity=1) => '<circle '+attrs({cx,cy,r,fill,stroke,'stroke-width':w,opacity})+'/>'
const line = (x1,y1,x2,y2,stroke,w=1,opacity=1) => '<line '+attrs({x1,y1,x2,y2,stroke,'stroke-width':w,opacity})+'/>'
const polygon = (points,fill,opacity=1) => '<polygon '+attrs({points,fill,opacity})+'/>'
const poly = (points,stroke,w=1,opacity=1) => '<polyline '+attrs({points,fill:'none',stroke,'stroke-width':w,opacity})+'/>'
const transform = (t, str) => '<g transform="'+t+'">'+str+'</g>'
const turn = (deg,x,y,str) => transform('rotate('+deg+' '+x+' '+y+')',str)
const sans = 'Arial, sans-serif', serif = 'Georgia, serif', mono = 'Consolas, monospace'
function text(x,y,str,size,fill,anchor='start',tracking=0,family=sans,weight='normal') {
  return '<text '+attrs({x,y,fill,'font-family':family,'font-size':size,'text-anchor':anchor,'font-weight':weight,'letter-spacing':tracking})+'>'+str+'</text>'
}
const grad = (id, vertical, stops) => '<linearGradient '+attrs({id,x2:vertical?0:1,y2:vertical?1:0})+'>'+
  stops.map(([offset,color,opacity])=>'<stop '+attrs({offset,'stop-color':color,'stop-opacity':opacity ?? 1})+'/>').join('')+'</linearGradient>'
const golden = '#f6d88c', ivory = '#f9f1dc'
async function save(name,w,h,body,grain=0) {
  const src = '<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'">'+body+'</svg>'
  let image = sharp(Buffer.from(src),{density:144}).resize(w,h).removeAlpha()
  if(grain) {
    const pixels=await image.raw().toBuffer()
    for(let i=0;i<pixels.length;i+=3){
      const v=(rand()+rand()-1)*grain
      for (let j=0;j<3;j++) pixels[i+j]=Math.max(0,Math.min(255,pixels[i+j]+v))
    }
    image=sharp(pixels,{raw:{width:w,height:h,channels:3}})
  }
  await image.png({compressionLevel:8,palette:true,colours:256}).toFile(path.join(out,'collection_'+name+'.png'))
}

const titles = ['On Memory','The Living City','Visual Order','Systems of Light','Motion and Measure','The Public Archive','Working Papers','Open Collections','Index of Works','Design Annual','The Coastal Survey','Technical Studies','Complete Letters','Land and Sea','Reading Space']
const bindings = [
  ['#2d4341','#3f5e55','#333a3e','#6a3930','#a8916b','#bf9f68','#682727','#3d5061','#374c63','#58362f'],
  ['#315a72','#2a414c','#8d8149','#29444f','#16343d','#aa965e','#b38768','#b5a384','#902f24','#692725'],
  ['#5e352d','#9f4829','#4d2031','#dab780','#785545','#826038','#1e4a56','#1d303f','#244032','#5d726a'],
  ['#d7bc92','#f3e5c1','#c99b66','#345261','#196074','#264349','#1a4064','#11736e','#922d2b','#9c3224'],
]
async function spines(index){
  seed=1356+75844*index
  const colors=bindings[index]
  let s='<defs>'+
    grad('bind',false,[[0,'#000',.6],[.05,'#000',.08],[.14,'#ffecc8',.16],[.37,'#fff',.06],[.76,'#000',.04],[.92,'#000',.26],[.98,'#000',.43],[1,'#000',.8]])+
    grad('shelf',true,[[0,'#000',.48],[.28,'#000',.1],[.54,'#000',.04],[.87,'#000',.04],[1,'#000',.53]])+'</defs>'+box(0,0,1024,256,'#221813')
  let x=0
  while (x<1010) {
    let w=pick([17,22,27,30,33,38,40,45])
    let series=Math.min(pick([1,1,1,2,3,4,5]),Math.floor((1024-x)/w))
    if(series==0){ series=1; w=1024-x }
    const h=Math.floor(rand()*63+181),c=pick(colors),title=pick(titles).toUpperCase()
    const onLight=['#d7bc92','#f3e5c1','#c99b66','#dab780','#b5a384','#bf9f68','#a8916b'].includes(c)
    const ink=onLight?'#382b25':pick([ivory,golden,'#e8d4b4'])
    const classic=rand()>.3
    for(let i=0;i<series;i++) {
      const y=256-h+Math.round(rand()*4)
      const m=x+w*.5
      s+=box(x,y,w,256-y,c,1.8)
      if (classic){
        for (const dy of [6,10,28,h-35,h-29,h-10]) s+=line(x+2,y+dy,x+w-2,y+dy,ink,dy==6||dy==h-35?2:.8,.8)
        if(w>23) s+=oval(m,y+19,4.5,'none',ink,1)+polygon([m+','+(y+14),(m-2.5)+','+(y+20),(m+2.5)+','+(y+20)].join(' '),ink)
        s+=turn(-90,m,y+88,text(m,y+91,title,Math.min(10.1,146/title.length),ink,'middle',.54,serif))
        s+=text(m,241,series>1?String(i+1).padStart(2,'0'):'◇',w>22?11:7,ink,'middle',.4,serif)
      } else {
        s+=box(x,y+5,w,24,ink)+text(m,y+22,'ED.',Math.min(w*.38,10),c,'middle',0,sans,'bold')
        s+=turn(90,m,y+36,text(m,y+40,title,Math.min(12,171/title.length),ink,'start',.5,sans,'bold'))
        s+=box(x+4,218,w-8,21,'#e6ddc9')+text(m,227,String(203+index*9),7,'#41352c','middle',0,mono)
      }
      s+=box(x,y,w,256-y,'url(#bind)',2)+line(x+3,y+2,x+w-3,y+2,'#fff',.85,.39)
      x+=w
    }
  }
  s+=box(0,0,1024,256,'url(#shelf)')
  await save('spines_'+index,1024,256,s,5)
}

// Clothbound monographs. Fine blind tooling and a single line of gilt type.
const covers = [
  ['On Memory','#405866','#586d77'],
  ['The Living City','#a4957b','#c2af8b'],
  ['Visual Order','#4d5f70','#657586'],
  ['Systems of Light','#6d5550','#90766d'],
  ['Motion and Measure','#45635e','#617c75'],
  ['The Public Archive','#857c73','#a79a8b']
]
const roman=['I','II','III','IV','V','VI']
async function cover(i) {
  seed=38888+i
  const [name,dark,light]=covers[i]
  let s='<defs>'+grad('field',true,[[0,light],[.52,dark],[1,dark]])+
    grad('shade',false,[[0,'#000',.32],[.018,'#fff',.21],[.036,'#000',.25],[.047,'#fff',.15],[.22,'#000',0],[.96,'#000',0],[1,'#000',.11]])+'</defs>'
  s+=box(0,0,480,720,'url(#field)')
  s+=box(48,53,401,630,dark,1,.4)+box(51,56,395,624,light,1,.23)
  s+=line(95,148,399,148,ivory,1.1,.8)
  s+=text(250,221,name,Math.min(38,554/name.length),ivory,'middle',0,serif)
  s+=line(95,275,399,275,ivory,1.1,.8)
  s+=text(250,592,roman[i],23,ivory,'middle',1.4,serif)
  s+=box(0,0,480,720,'url(#shade)')
  await save('cover_'+i,480,720,s,9)
}

const ice='#76ebe3', blue='#a0d4f5', chalk='#effbff', amber='#ecbe73'
const unit=(x,y,title,subtitle='',col=chalk)=>text(x,y,title,16,col,'start',2.1,sans,'bold')+(subtitle?text(x,y+29,subtitle,14,blue):'')
const fillPanel=(x,y,w,h)=>box(x,y,w,h,'#6cbada',7,.12)
function screenBase(subtitle,title,top='#1772a2',base='#0f3558'){
  return '<defs>'+grad('field',true,[[0,top],[1,base]])+'</defs>'+
    box(0,0,960,540,'url(#field)')+text(44,49,'OAM',21,chalk,'start',2.6,sans,'bold')+
    line(121,28,121,54,ice,1.4)+text(146,47,subtitle,15,ice,'start',2.8)+
    text(43,119,title,46,chalk,'start',.2,serif)+line(43,147,917,147,chalk,1,.56)+
    text(914,47,'THE HOUSE',14,chalk,'end',2.5)
}

function indexBoard(){
  let s=screenBase('COLLECTIONS','Reading index','#1276b2','#063963')
  let listing=[
    [['001','General works'],['020','Libraries'],['030','Directories'],['060','Societies'],['070','Publishing'],['080','Collections'],['090','Manuscripts']],
    [['110','Metaphysics'],['120','Knowledge'],['140','Schools of thought'],['150','Psychology'],['160','Logic'],['170','Ethics'],['180','Ancient philosophy']],
    [['700','Arts'],['710','Landscape'],['720','Architecture'],['730','Sculpture'],['740','Drawing'],['750','Painting'],['770','Photography']]
  ]
  for(let i=0;i<3;i++){
    const x=45+i*297
    s+=box(x,179,274,47,'#d8f8ff',3,.96)+text(x+15,210,['REFERENCE','PHILOSOPHY','DESIGN'][i],17,'#103a5c','start',2.4,sans,'bold')
    for(let j=0;j<7;j++){
      let y=j*38+254
      s+=box(x,y-22,274,35,'#37b3dc',2,j%2?.38:.21)+text(x+13,y+1,listing[i][j][0],18,'#a2f4ff','start',1,mono)+text(x+68,y+1,listing[i][j][1],17,chalk)
    }
  }
  return s
}

function records() {
  let s=screenBase('ADMINISTRATION','File archive','#1d6581','#173b55')
  const series = ['Letters','Reports','Minutes','Records']
  for(let i=0;i<4;i++){
    const x=42+223*i
    s+=fillPanel(x,179,203,235)+text(x+17,222,series[i],25,chalk)
    s+=line(x+18,252,x+183,252,blue,1,.71)
    s+=rep(3,r=>text(x+19,294+r*42,(1000+i*600+r*200)+' – '+(1199+i*600+r*200),21,chalk,'start',0,mono))
  }
  return s+text(45,476,'Stand in the centre aisle and choose a hand wheel to move a bank.',22,chalk)
}

function visitors() {
  let s=screenBase('EAST WING','Registration','#16647a','#123852')
  for(let i=0;i<2;i++){
    const x=43+i*447
    s+=fillPanel(x,174,426,229)
    s+=unit(x+31,222,'COUNTER   0'+(i+1))
    s+=text(x+29,293,['Visitor passes','Enrolment'][i],36,chalk,'start',0,serif)
    s+=line(x+29,326,x+396,326,blue,1,.66)
    s+=oval(x+38,362,6,ice)+text(x+61,369,'Available',22,chalk)
  }
  return s+text(45,477,'Admissions appointments are in the next room.',22,chalk)
}

function paper() {
  seed=12845
  let s='<defs>'+grad('paper',false,[[0,'#f4ecdd'],[.32,'#fffdf6'],[.469,'#f2e6d3'],[.496,'#d4bc98'],[.502,'#a89172'],[.539,'#f1e5cf'],[.791,'#fffdf6'],[1,'#f2ecdd']])+'</defs>'+box(0,0,1024,696,'url(#paper)')
  const ink='#534737', linework='#476973'
  const notes = [
    "Before the first market stall opens, the courier is already across the square. Her bicycle describes a shallow curve between the fountain and the arcade. The flagstones along that line have worn smooth. By ten in the morning the stalls will hide it, and anyone crossing will have to choose a different way through.",
    "Watch from the step of the old post office for a few minutes. The pavement appears to have no particular direction. The feet that pass over it tell another story.",
    "At noon a ribbon of shade begins to travel across the west side. A line forms at the bakery. A boy sits on the rim of the basin with his schoolbag under his feet. There are chairs on the terrace, but here the water cools the air and he can see down both streets.",
    "On the drawing above, the four narrow openings bring streets into a single space. Each opening has a different use at a different hour.",
    "To draw the square a second time, begin with the people who stay. Mark the places where they pause, and the doorways they choose when the rain begins."
  ]
  const rows = (x,y,n) => {
    let r=''
    let words=notes.shift().split(' '),i=0
    while(words.length && i<n){
      let row=words.shift()
      while(words.length && row.length+words[0].length < 54)row+=' '+words.shift()
      r+=text(x,y+11+i*18,row,14,ink,'start',0,serif)
      i++
    }
    return r
  }
  for(let i=0;i<2;i++){
    const x=66+i*512
    s+=line(x,62,x+375,62,ink,1,.58)+text(x+188,45,'THE LIVING CITY',13,ink,'middle',2.7,serif)
    s+=text(x+188,661,String(84+i),15,ink,'middle',1,serif)
  }
  s+=text(66,132,'The public square',31,ink,'start',0,serif)
  s+=rows(66,173,9)+rows(66,355,6)+rows(66,482,8)
  s+=box(583,92,358,229,'#b6cfcc')
  for(let j=0;j<10;j++)for(let k=0;k<6;k++){
    if(j>2 && j<7 && k>0 && k<5)continue
    s+=box(592+34*j,101+35*k,27-(j%3),29,linework,1,.62)+box(597+34*j,106+35*k,17-(j%3),19,'#e1ebe6')
  }
  s+=oval(760,205,54,'#deebdd',linework,2)+oval(760,205,31,'none',linework,1)
  s+=text(765,351,'Figure 12.   The space between streets',15,ink,'middle',.7,serif)
  return s+rows(578,389,6)+rows(578,517,6)
}

function cartography() {
  const ink='#274a60',ocean='#a1c9cc', land='#efeadc'
  let s=box(0,0,960,540,'#f9f8f2')
  s+=text(49,70,'Reading a map',35,ink)+line(49,94,919,94,ink,1.4,.72)
  s+=box(51,132,551,350,land,4)
  s+=polygon('51,132 248,132 209,217 286,261 212,307 244,350 155,367 188,482 51,482',ocean)
  for(let j=0;j<7;j++){
    const p=rep(73,k=>{
      let a=k*Math.PI/36
      let r=(1+.22*Math.sin(3*a+j*.07)+.11*Math.cos(5*a))*(1-j*.131)
      return (443+119*r*Math.cos(a))+','+(298+127*r*Math.sin(a))+' '
    })
    s+=poly(p,'#b19065',2)
  }
  s+=poly('161,145 198,177 205,262 261,307 208,329 277,392 269,464',ink,3)
  s+=line(665,163,728,163,'#b19065',3)+text(748,172,'Contours',23,ink)
  s+=box(665,211,63,22,ocean)+text(748,232,'Water',23,ink)
  s+=line(665,285,728,285,ink,3)+text(748,293,'Route',23,ink)
  s+=text(669,389,'Scale',22,ink)
  s+=box(670,408,193,6,ink)+line(670,402,670,420,ink,3)+line(861,402,861,420,ink,3)
  return s+text(670,446,'0',18,ink)+text(861,446,'500 m',18,ink,'end')
}

function racks(){
  let s=screenBase('OPERATIONS','System overview','#0e5573','#08283d')
  for(let k=0;k<3;k++){
    let x=42+k*298
    s+=fillPanel(x,174,278,154)+unit(x+23,210,['NETWORK','STORAGE','COOLING'][k])
    s+=text(x+19,276,['7.2 Gb/s','824 TB','18.5 °C'][k],42,chalk,'start',0,mono)
    s+=box(x+21,298,233,6,'#325976',3)+box(x+21,298,[170,103,138][k],6,ice,3)
  }
  s+=fillPanel(42,346,576,157)+unit(65,379,'NETWORK   /   24 H')
  for(let k=0;k<5;k++) s+=line(65,405+k*19,593,405+k*19,blue,1,.23)
  for(let k=0;k<2;k++)s+=poly(rep(67,j=>65+j*8+','+(452+12*k+7*Math.sin(j*.43+k*2)+26*Math.sin(j*.1)-rand()*27)+' '),[ice,amber][k],2)
  s+=fillPanel(636,346,278,157)+unit(660,379,'NODE STATUS')
  for(let j=0;j<3;j++){
    let y=412+j*32
    s+=oval(667,y-6,5,ice)+text(687,y,['Processing','Replication','Battery'][j],16,chalk)+text(892,y,['Online','Synced','Ready'][j],16,ice,'end')
  }
  return s
}
function thermal(){
  let s=screenBase('FACILITIES','Air and power','#1d6665','#133344')
  s+=fillPanel(42,172,474,335)+fillPanel(535,172,379,335)
  s+=unit(63,211,'HYDRONIC LOOP')+unit(559,211,'POWER DISTRIBUTION')
  s+=poly('108,312 108,275 413,275 413,419 108,419 108,353',ice,5)
  s+=poly('221,275 221,391 359,391 359,275',amber,4)
  s+=box(76,310,65,54,'#163649',2)+box(82,317,54,39,'none')+line(80,318,136,357,ice,3)+line(136,318,80,357,amber,3)
  s+=oval(413,348,26,'#163649',ice,3)+polygon('396,337 428,337 413,362',ice)
  for(let j=0;j<3;j++){
    let x=253+j*37
    s+=box(x,308,16,83,'#84d0c8',6)+oval(x+8,298,4,ice)
  }
  s+=text(78,469,'RETURN',14,blue,'start',1.5)+text(460,469,'SUPPLY',14,blue,'end',1.5)
  let sectors=['Lighting','Cooling','Transit','Computing','Services']
  for(let j=0;j<5;j++){
    let y=255+j*46
    s+=text(560,y,sectors[j],17,chalk)+text(884,y,[68,58,22,79,46][j]+'%',18,ice,'end',0,mono)
    s+=box(560,y+9,324,7,'#426e7b',3)+box(560,y+9,[220,188,71,256,149][j],7,ice,3)
  }
  return s
}
function lecture(i) {
  const ink='#244560',blue='#2b819a',muted='#7396a5',paper='#f5f9fa'
  let s=box(0,0,960,540,paper)
  s+=line(44,96,916,96,muted,1.2)
  s+=text(45,67,({2:'Composition',4:'Periodic motion',5:'Records and classification'})[i],34,ink)
  s+=text(915,66,'01  /  12',18,muted,'end',1,mono)
  if(i===4){
    s+=text(55,161,'Amplitude and period',27,blue)
    s+=text(56,227,'y = A sin (ωt)',34,ink,'start',1,serif)
    let params=[['A','Amplitude'],['T','Period'],['ω','Angular frequency']]
    for(let j=0;j<params.length;j++){
      s+=text(58,321+42*j,params[j][0],22,ink,'start',1,serif)
      s+=text(108,321+42*j,params[j][1],19,muted)
    }
    for(let j=0;j<=12;j++)s+=line(382+j*42,162,382+j*42,432,muted,.8,.51)
    for(let j=0;j<=6;j++)s+=line(382,162+j*45,886,162+j*45,muted,.8,.51)
    s+=line(382,297,890,297,ink,1.7)+line(382,155,382,441,ink,1.7)
    s+=poly(rep(253,k=>(382+k*2)+','+(297-102*Math.sin(k/252*3*Math.PI))+' '),blue,4)
    s+=text(355,203,'A',16,ink,'end',0,serif)+text(898,302,'t',16,ink)
    s+=text(715,465,'T',16,ink,'middle')
  }else{
    for(let k=0;k<3;k++){
      const x=59+292*k
      s+=box(x,142,252,251,'#dae8eb')
      if(k===0){
        s+=box(x+28,169,196,196,ink)+box(x+48,189,156,156,paper)
        s+=oval(x+126,266,46,blue)
      }else if(k===1){
        s+=box(x+23,167,130,188,blue)+box(x+168,167,57,188,ink)
      }else{
        s+=oval(x+90,263,67,ink)+oval(x+163,263,67,blue,'none',1,.87)
      }
      s+=text(x+126,444,['Symmetry','Proportion','Balance'][k],24,ink,'middle')
    }
  }
  return s
}
function press(){
  let s='<defs>'+grad('field',true,[[0,'#28536f'],[1,'#173e57']])+'</defs>'+box(0,0,960,540,'url(#field)')
  s+=line(376,221,584,221,ivory,1.5,.67)
  s+=text(480,297,'Press briefing',56,ivory,'middle',.3,sans)
  s+=line(376,342,584,342,ivory,1.5,.67)
  return s
}
function rackFace(i) {
  seed=i*2365+54771
  let s='<defs>'+grad('tray',true,[[0,'#384956'],[.07,'#1f303c'],[.7,'#13202c'],[1,'#051522']])+
    grad('steel',false,[[0,'#4d6471'],[.4,'#8d9da1'],[.81,'#486670'],[1,'#203342']])+
    '<pattern id="vent" width="12" height="8" patternUnits="userSpaceOnUse">'+oval(3,2,1.9,'#060c11')+oval(9,6,1.9,'#060c11')+'</pattern></defs>'
  s+=box(0,0,448,1152,'#02080f')
  for(const x of [6,428]){
    s+=box(x,0,14,1152,'url(#steel)')
    for(let j=0;j<48;j++)s+=box(x+4,5+j*24,6,11,'#11212a',1)
  }
  for(let j=0;j<16;j++){
    const y=3+j*72
    s+=box(25,y,398,68,'url(#tray)',3)+box(27,y+4,394,60,'url(#vent)')
    for(const x of [29,399]){
      s+=box(x,y+5,20,57,'url(#steel)',4)+box(x+4,y+12,11,43,'#132936',2)
    }
    s+=box(54,y+5,72,56,'#112635',4)+text(63,y+23,'CORE  '+String(j+1).padStart(2,'0'),12,'#cfdee3','start',0,mono)
    s+=box(64,y+36,16,7,ice,1)+box(88,y+36,11,7,rand()>.25?'#aefcc7':'#325669',1)
    if ((j+i*3)%5==0){
      for(let m=0;m<2;m++)for(let k=0;k<12;k++){
        let x=132+k*22
        s+=box(x,y+9+26*m,18,22,'#364a56',2)+box(x+2,y+10+26*m,14,15,'#09131d')+box(x+2,y+26+26*m,8,3,rand()>.45?ice:amber)
      }
    } else {
      for(let m=0;m<7;m++){
        let x=137+m*37
        s+=box(x,y+6,31,55,'#30414c',2)+box(x+2,y+9,27,36,'#0c161e',2)
        s+=rep(7,n=>line(x+4,y+12+5*n,x+26,y+12+5*n,'#2a3b45',2))
        s+=oval(x+6,y+53,2.8,rand()>.31?'#73ee9e':'#304650')+box(x+12,y+50,11,5,rand()>.4?ice:'#3b809c')
      }
    }
  }
  return s
}
function files(i) {
  seed=i*246852+9935
  const tint=['#d9e4eb','#e7e5e2','#d2dcd8','#c3cdd9'][i]
  const band=['#336782','#9e6f54','#31817b','#5e7192'][i]
  const category=['LETTERS','REPORTS','MINUTES','RECORDS'][i]
  let s='<defs>'+grad('box',false,[[0,'#303b47',.46],[.047,'#fff',.3],[.22,'#fff',.13],[.77,'#000',.015],[.956,'#223542',.083],[1,'#213442',.392]])+
    grad('shade',true,[[0,'#1a303a',.39],[.062,'#1a303a',.046],[.42,'#fff',.08],[1,'#1a303a',.14]])+'</defs>'+box(0,0,1600,400,tint)
  for(let j=0;j<10;j++){
    const x=j*160
    s+=box(x,0,160,400,'url(#box)')+box(x+4,19,152,4,'#8496a7',2,.813)
    s+=box(x+17,43,126,190,'#e2e6e9',10)+box(x+19,45,122,186,'#f9fcff',9)
    s+=box(x+20,49,120,35,band,6)+text(x+80,73,category,15,'#fff','middle',1,sans,'bold')
    s+=text(x+80,149,String(1000+i*600+j*10),37,'#243947','middle',0,mono,'bold')
    s+=line(x+31,165,x+129,165,'#cad1d3',2)
    s+=rep(31,k=>box(x+31+k*3.18,181,rand()*2+.4,30,'#263a48'))
    s+=box(x+32,269,96,43,'#fff',22,.76)+box(x+32,266,96,43,'#788693',22)
    s+=box(x+36,268,88,37,'#485764',20)+box(x+40,269,80,30,'#162731',16)
    s+=box(x+47,290,66,7,'#435464',4)
    for(let k=0;k<4;k++)s+=box(x+23+k*31,358,21,6,k===i?band:'#b6c0c6',3)
  }
  return s+box(0,0,1600,400,'url(#shade)')
}
async function main() {
  fs.mkdirSync(out,{recursive:true})
  if(process.argv.includes('--pages'))return save('notes',1024,696,paper(),3)
  if(!process.argv.includes('--folders')){
    await save('archive',960,540,records())
    await save('visits',960,540,visitors())
    await save('notes',1024,696,paper(),3)
    await save('lecture_1',960,540,cartography())
  }
  if(process.argv.includes('--details'))return
  for(let i=0;i<4;i++)await save('files_'+i,1600,400,files(i),3)
  if(process.argv.includes('--folders'))return
  if(!process.argv.includes('--instruments')){
    for(let i=0;i<4;i++)await spines(i)
    for(let i=0;i<6;i++)await cover(i)
  }
  for(let i=0;i<2;i++)await save('rack_'+i,448,1152,rackFace(i))
  for(let i of [2,4,5])await save('lecture_'+i,960,540,lecture(i))
  await save('index',960,540,indexBoard())
  await save('press',960,540,press())
  await save('thermal',960,540,thermal())
  await save('racks',960,540,racks())
}
main().catch(error=>{ console.error(error);process.exitCode=1 })

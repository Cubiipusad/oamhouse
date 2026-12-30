// First Goetheanum · seats carved into the smaller dome columns and
// the elm speaker's rostrum.  Metric study from Fäth, pp. 139–153.
// node tools/goetheanum_fittings.cjs <temporary-directory>
// godot --headless --script tools/goetheanum_pack.gd -- <temporary-directory>
'use strict'
const fs = require('node:fs')
const path = require('node:path')
const dir = process.argv[2]
if (!dir) throw Error('Pass the output directory for the intermediate meshes.')
fs.mkdirSync(dir, {recursive: true})
const {PI, abs, floor, min, max, sin, cos, sqrt, exp, hypot, pow, sign} = Math
const sat = x => min(1,max(0,x))
const mix = (a,b,t) => a+(b-a)*t
const smooth = (a,b,x) => {const u=sat((x-a)/(b-a)); return u*u*(3-2*u)}
const blend = (a,b,t) => a.map((x,i)=>mix(x,b[i],t))
const bell = (x,s) => exp(-x*x/(s*s))
const rgb = c => [0,2,4].map(i=>parseInt(c.slice(i,i+2),16)/255)
const sub = (a,b) => a.map((x,i)=>x-b[i])
const cross = (a,b) => [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
const norm = (v,s) => {const r=s/max(.0000001,hypot(...v));return v.map(x=>r*x)}
const mean = items => items.reduce((a,b,i)=>blend(a,b,1/(i+1)))
// Retain long planar cuts between narrow bevels. A quadratic turn is
// restricted to a fraction of each segment, including at the seam.
function pathAt(nodes,u,fillet=.15,loop=false) {
  let n=nodes.length-(loop?0:1), t=n*sat(u)
  let i=Math.round(t), h=t-i
  if (fillet>0 && abs(h)<fillet && (loop||i>0&&i<n)) {
    let p=nodes[(i-1+n)%n], a=nodes[i%n], b=nodes[(i+1)%(loop?n:n+1)]
    let s=(h+fillet)/(2*fillet)
    return a.map((v,k)=>v+fillet*((b[k]-v)*s*s+(p[k]-v)*(1-s)*(1-s)))
  }
  let j=min(n-1,floor(t))
  return blend(nodes[j],nodes[(j+1)%nodes.length],t-j)
}

// Knots sit at the exact corners of a cut. Several edge loops on either
// side confine the blended normal to the arris, leaving the long planes
// flat even when one is a narrow notch and its neighbour spans a metre.
function sampleAt(t,segments,w,dense=false) {
  const count=dense?8:6
  const k=Math.round(t*segments*count), i=floor(k/count)
  const span=Math.min(.22,w)
  const offsets=dense?[0,.47*span,span,.262,.50,.738,1-span,1-.47*span]:[0,.47*span,span,.5,1-span,1-.47*span]
  return (i+offsets[k%count])/segments
}
function tangent(a,p,b){
  const left=norm(sub(p,a).slice(0,3),1)
  const right=norm(sub(b,p).slice(0,3),1)
  return left.map((v,k)=>v+right[k])
}

class Timber {
  constructor(hex) {
    this.dye=rgb(hex)
    this.xyz=[]
    this.normal=[]
    this.uv=[]
    this.color=[]
    this.faces=[]
  }
  patch(nx,ny,evaluate,flip=false,closed=false,dye=this.dye) {
    let list=[], off=this.xyz.length/3, w=nx+1
    for(let j=0;j<=ny;j++)for(let i=0;i<=nx;i++) list.push(evaluate(i/nx,j/ny))
    for(let j=0;j<=ny;j++)for(let i=0;i<=nx;i++) {
      const n=j*w+i, p=list[n], idx=off+n
      const a=list[n+(i===0?(closed?nx-1:0):-1)], b=list[n+(i===nx?(closed?1-nx:0):1)]
      const c=list[n-(j===0?0:w)], d=list[n+(j===ny?0:w)]
      const axis=norm(cross(tangent(a,p,b),tangent(c,p,d)),flip?-1:1)
      if(hypot(...axis)<.01)axis[1]=1
      this.xyz.push(p[0],p[1],p[2])
      this.normal.push(...axis)
      this.uv.push(p[0]+p[2]*.81,p[1])
      // Contact shade under a projecting lip, including side and rear views.
      let ao=0
      for(let h=0;h<8;h++){
        let x=[1,1,0,-1,-1,-1,0,1][h],y=[0,1,1,1,0,-1,-1,-1][h],occ=0
        for(let k=1;k<=16;k*=2){
          let u=i+x*k,v=j+y*k
          if(v<0||v>ny)break
          if(closed)u=(u+nx)%nx
          if(u<0||u>nx)break
          let q=list[u+w*v],dx=q[0]-p[0],dy=q[1]-p[1],dz=q[2]-p[2]
          let r=hypot(dx,dy,dz)
          if(r<.00001||r>.62)continue
          occ=max(occ,(dx*axis[0]+dy*axis[1]+dz*axis[2])*(1-r/.64)/r)
        }
        ao+=occ
      }
      const light=(p[3]??1)*max(.55,1.023-.112*ao)
      this.color.push(sat(dye[0]*light),sat(dye[1]*light),sat(dye[2]*light),1)
      if (i<nx&&j<ny) {
        if (flip)this.faces.push(idx,idx+1,idx+w+1,idx+w+1,idx+w,idx)
        else this.faces.push(idx,idx+w+1,idx+1,idx+w+1,idx,idx+w)
      }
    }
  }
  // The first ring is at the base of the form. Its front edge runs from
  // left to right. Chamfer the full footprint before joining the rings.
  solid(rows,corner=.09,edge=.12,dye=this.dye) {
    const count=rows[0].length, levels=rows.length-1
    const nx=count*6, ny=levels*6
    corner=min(.067,corner)
    edge=min(.087,edge)
    const rings=rows.map(row=>Array.from({length:nx+1},(_,j)=>pathAt(row,sampleAt(j/nx,count,corner),corner,true)))
    const verts=rings[0].map((_,k)=>rings.map(r=>r[k]))
    this.patch(nx,ny,(u,v)=>pathAt(verts[Math.round(u*nx)],sampleAt(v,levels,edge),edge),false,true,dye)
    for (const last of [false,true]){
      const ring=rings[last?rings.length-1:0], mid=mean(ring.slice(0,-1))
      this.patch(nx,2,(u,v)=>blend(ring[Math.round(u*nx)],mid,min(v,.9999)),!last,true,dye)
    }
  }
  save(name) {
    const n=this.xyz.length/3
    if(![this.xyz,this.color,this.normal,this.uv].every(x=>x.every(Number.isFinite)))throw Error('Invalid surface '+name)
    const data=[new Uint32Array([n,this.faces.length]),...([this.xyz,this.normal,this.uv,this.color].map(x=>new Float32Array(x))),new Uint32Array(this.faces)]
    fs.writeFileSync(path.join(dir,'goetheanum_'+name+'.meshbin'),Buffer.concat(data.map(a=>Buffer.from(a.buffer))))
    console.log(name,n,'vertices',this.faces.length/3,'triangles')
  }
}

function chamfered(x,r,front,back) {
  return [[-x+r,front],[x-r,front],[x,front-r],[x,back+r],[x-r,back],[-x+r,back],[-x,back+r],[-x,front-r]]
}
function slab(outline,y,s=1,l=1) {
  return outline.map(([x,z])=>[x*s,y,z*s,l])
}
function plinth(m,outline,y0,y1,shade=1) {
  m.solid([
    slab(outline,y0,.974,.737*shade),
    slab(outline,y0+.042,1,.9*shade),
    slab(outline,y1-.025,1,.945*shade),
    slab(outline,y1,.984,shade)
  ],.053,.079)
}

// Fäth 151, 152 and GA 288 plate 66. The highest corner is 2.60 m
// above the timber floor. A carved Y widening toward the speaking
// shelf separates the deeply excavated front of the two raised wings.
function rostrum(){
  const m=new Timber('d2ad88')
  const plan=[[-.327,1.065],[.327,1.065],[.91,.964],[1.256,.816],[1.564,.453],[1.66,.236],[1.66,-.222],[-1.66,-.222],[-1.66,.236],[-1.564,.453],[-1.256,.816],[-.91,.964]]
  // The faceted front foot sits on the projecting stage extension.
  m.solid([
    slab(plan,-.007,.979,.772),slab(plan,.014,.991,.88),
    slab(plan,.238,1,.951),slab(plan,.255,.992,.996)
  ],.017,.031)
  // Each row is half of the outer or inner side seen from the stage.
  // Sections tighten into the two tips which turn backwards over the heads
  // of the steps. Every edge belongs to the same shell, including the caps.
  const outside=[
    [[0,.245,.811,.87],[.244,.245,.806,.88],[.266,.247,.717,.795],[.727,.253,.533,.712],[.823,.239,.856,.855],[1.11,.244,.803,.917],[1.374,.244,.568,.891],[1.62,.242,.243,.914],[1.66,.236,-.05,.884],[1.66,.236,-.239,.81]],
    [[0,.336,.834,.966],[.238,.341,.813,.925],[.267,.356,.702,.72],[.69,.356,.49,.626],[.807,.327,.844,.847],[1.093,.305,.811,.904],[1.352,.338,.581,.926],[1.62,.324,.244,.902],[1.652,.318,-.037,.875],[1.652,.306,-.238,.815]],
    [[0,.77,.845,.956],[.227,.76,.835,.963],[.257,.739,.711,.738],[.656,.73,.507,.739],[.774,.73,.819,.89],[1.012,.787,.787,.913],[1.317,.796,.57,.907],[1.611,.794,.236,.946],[1.64,.801,-.029,.951],[1.64,.809,-.23,.869]],
    [[0,.866,.845,.94],[.237,.866,.833,.957],[.267,.853,.712,.713],[.654,.855,.523,.768],[.764,.877,.821,.899],[1.003,.897,.77,.947],[1.285,.892,.542,.958],[1.546,.846,.232,.881],[1.59,.84,-.024,.876],[1.59,.85,-.223,.883]],
    [[0,.979,.885,1.01],[.261,.981,.867,.968],[.302,.98,.725,.726],[.679,.98,.534,.745],[.75,.99,.792,.894],[.99,.983,.767,.953],[1.254,.98,.546,.923],[1.49,.98,.229,.897],[1.513,.93,-.058,.856],[1.513,.931,-.223,.879]],
    [[0,1.219,.923,.988],[.365,1.22,.879,.996],[.419,1.231,.73,.736],[.702,1.24,.603,.77],[.774,1.24,.766,.881],[.978,1.237,.757,.92],[1.207,1.21,.531,.95],[1.462,1.227,.223,.922],[1.491,1.21,-.062,.899],[1.491,1.21,-.23,.879]],
    [[0,1.519,.949,1.005],[.579,1.516,.893,.997],[.64,1.542,.74,.741],[.711,1.549,.683,.732],[.803,1.581,.745,.917],[.976,1.568,.704,.927],[1.211,1.583,.531,.962],[1.477,1.592,.239,.945],[1.515,1.595,-.048,.899],[1.515,1.594,-.23,.904]],
    [[0,1.73,.964,1.023],[.695,1.733,.906,1.018],[.744,1.742,.813,.943],[.774,1.764,.778,.817],[.827,1.802,.766,.911],[1.043,1.829,.692,.917],[1.281,1.856,.495,.955],[1.506,1.877,.224,.958],[1.545,1.89,-.031,.919],[1.55,1.927,-.23,.903]],
    [[0,1.832,.974,1.02],[.522,1.835,.938,1.01],[.626,1.952,.854,1.013],[.763,2.016,.783,.994],[.913,2.04,.741,1.012],[1.099,2.077,.658,.987],[1.314,2.141,.514,.995],[1.541,2.192,.259,.988],[1.566,2.206,-.041,.945],[1.564,2.217,-.234,.942]],
    [[0,1.846,.973,1.04],[.505,1.846,.944,1.018],[.615,1.985,.84,1.011],[.761,2.045,.758,1.038],[.918,2.067,.707,1.01],[1.122,2.099,.625,1.021],[1.314,2.153,.475,1.026],[1.472,2.254,.195,1.023],[1.419,2.364,-.063,1.016],[1.398,2.416,-.237,.985]],
    [[0,1.851,.947,1.04],[.492,1.854,.916,1.016],[.605,1.997,.826,1.038],[.752,2.059,.734,1.025],[.946,2.073,.683,1.04],[1.126,2.109,.6,1.02],[1.329,2.18,.447,1.038],[1.454,2.252,.169,1.041],[1.267,2.565,-.058,1.028],[1.242,2.60,-.252,1.014]]
  ]
  const innerpath=[
    [0,.423],[.398,.421],[.573,.402],[.652,.378],[.774,.33],[.901,.259],[1.094,.122],[1.207,-.021],[1.217,-.166],[1.199,-.265]
  ]
  const tips=[
    [0,.479],[.472,.464],[.573,.431],[.661,.394],[.798,.358],[.948,.286],[1.117,.128],[1.192,-.027],[1.008,-.189],[.934,-.282]
  ]
  const inside=outside.map((row,j)=>row.map((p,i)=>{
    const [x,z]=blend(innerpath[i],tips[i],smooth(7,10,j))
    return [x,p[1]-.024-.039*smooth(7,10,j)*smooth(4,1,i),z,.806+.155*smooth(.7,2.,p[1])]
  }))
  // Half-width control rings sampled on a chamfered grid. The direction
  // changes at the middle fold define a continuous central ridge.
  const n=144, h=80
  function table(rings){
    return Array.from({length:n+1},(_,k)=>{
      const x=k*2/n-1
      return rings.map(row=>{
        let p=pathAt(row,sampleAt(abs(x),9,.051,true),.051)
        return [p[0]*sign(x),p[1],p[2],p[3]]
      })
    })
  }
  const front=table(outside), back=table(inside)
  function at(grid,u,v){return pathAt(grid[Math.round(u*n)],sampleAt(v,10,.119,true),.119)}
  m.patch(n,h,(u,v)=>at(front,u,v))
  m.patch(n,h,(u,v)=>at(back,u,v),true)
  for (const side of [0,1]) {
    m.patch(10,h,(u,v)=>blend(at(front,side,v),at(back,side,v),u),side===0)
  }
  m.patch(n,12,(u,v)=>{
    let p=blend(at(front,u,1),at(back,u,1),v)
    const weight=smooth(.487,.318,abs(u-.5))
    p[1]+=.018*sin(PI*v)*(1-weight)
    return p
  })
  // Upper landing and stepped returns. The edges turn into the wood
  // of the speaker's two side screens just as the model in Fäth 152 does.
  plinth(m,chamfered(.633,.009,.497,-1.065),-.009,.75,.94)
  for(const side of [-1,1]){
    for(let i=0;i<4;i++){
      const left=mix(1.659,.632,i/4), right=mix(1.659,.632,(i+1)/4)
      const shape=chamfered((left-right)*.5,.003,-.209,-1.065).map(([x,z])=>[x+side*(left+right)*.5,z])
      const y=(i+1)*.1875
      m.solid([slab(shape,-.008,1,.682),slab(shape,y-.045,1,.887),slab(shape,y-.012,1,.984),slab(shape,y,.9996,1.03)],.015,.039)
    }
    // The two diagonally cut stringers are continuous with the base plates.
    const xs=[.616,1.66]
    const form=chamfered(.529,.012,-.129,-.226).map(([x,z])=>[x+1.131*side,z])
    m.solid([slab(form,-.008,1,.72),form.map(([x,z])=>[x,.753-.659*(abs(x)-xs[0]),z,.964])],.08)
  }
  // A transverse timber apron fills the heel of the rostrum below the floor.
  const apron=[[-1.24,-.114],[-.96,.259],[-.662,.427],[0,.466],[.662,.427],[.96,.259],[1.24,-.114],[1.24,-.228],[-1.24,-.228]]
  plinth(m,apron,.174,.746,.897)
  m.save('rostrum')
}

// The six wooden supports, west to east. Photographic studies of Steiner's
// six models in Fäth 146–147, correlated with the long view on 151.
// Their prisms have 3, 4, 5, 5, 4, 3 faces. The three taller sets at
// the west end flank the little pedestal seats. The last three are lower.
const hues=['ead8bc','dcc3a0','c49777','ad8d70','cf957a','e1c9a7']

function stele(m,i,s) {
  const n=[3,4,5,5,4,3][i]
  const h=[1.756,1.707,1.712,.973,.878,.904][i]
  const x=[.707,.708,.731,.611,.897,.908][i]
  const z=[1.398,1.424,1.482,1.393,1.442,1.449][i]
  const foot=[.921,.862,.934,.496,.396,.349][i]
  const radius=[.167,.157,.161,.14,.125,.149][i]
  const angle=n===4?PI/4:(n===3?PI:0)
  const shift=(f,w,d,front,y,l)=>chamfered(w,.054,front,front-d).map(([a,b])=>[a+f*s,y,b,l])
  const a0=[.259,.273,.307,.205,.142,.159][i]
  m.solid([
    shift(x,a0,.852,z+.214,.016,.71),
    shift(x,a0,.864,z+.213,.137,.901),
    shift(x,a0-.002,.826,z+.19,.267,.916),
    shift(x,max(radius*1.031,a0*.658),.654,z+.183,foot-.047,.973),
    shift(x,radius*1.033,.532,z+.181,foot,.997)
  ],.105,.13)
  function ring(y,r,l){
    return Array.from({length:n},(_,j)=>{
      const theta=angle+2*PI*j/n
      return [x*s+r*sin(theta),y,z+cos(theta)*r,l]
    })
  }
  m.solid([
    ring(foot-.024,radius*.94,.837),ring(foot+.005,radius,.904),
    ring(foot+.041,radius,1.027),ring(h-.023,radius,.969),ring(h,radius*.918,1.037)
  ],.071,.084)
}

// Overhang and return behind the seat. Each transverse section has a
// recessed back, dark soffit, narrow arris and the upper face at the shaft.
function hood(m,i) {
  const span=[.866,.815,.693,.948,1.053,.913][i]
  const nx=64, ny=60
  const rows=[]
  for(let k=0;k<=nx;k++) {
    let u=k*2/nx-1,a=abs(u)
    let b=1-a*a
    let peak, eave, lip, half, returnZ, bottom=.121,flare=1, base=1
    let cup=smooth(.563,.924,a)
    switch (i) {
      case 0:
        // A vault with a central ridge and deeply splayed corners.
        peak=2.317-.052*pow(a,1.63)
        eave=2.138-.475*pow(a,1.12)
        lip=1.224-.219*pow(a,2.)
        half=1.042-.25*a
        returnZ=.551+.517*cup
        base=1.03
        break
      case 1:
        // A broad, sloping brow with a cut across its forward projection.
        peak=2.315-.189*b
        eave=1.829-.077*b
        lip=1.314-.533*pow(a,2.598)
        half=1.172-.541*pow(a,2.42)
        returnZ=.548+.231*cup
        flare=.957
        break
      case 2:
        // The Greek seat has a free pentagonal back below the column.
        peak=1.924-.397*a
        eave=1.07+.067*a
        lip=.703+.03*a
        half=.679-.098*a
        returnZ=.569+.059*cup
        base=1.18
        break
      case 4:
        // Straight soffit under a low hipped roof with two thin cheeks.
        peak=2.137-.204*pow(a,1.227)
        eave=1.779-.021*a
        lip=1.254-.201*a*a
        half=1.163-.229*a*a
        returnZ=.567+.194*cup
        flare=.87
        base=.927
        break
      default:
        // Easternmost pair. A tapering, shallow hood over the low bowl.
        peak=2.209-.386*pow(a,1.184)
        eave=1.847-.519*pow(a,1.392)
        lip=1.268-.227*a*a
        half=1.091-.159*a*a
        returnZ=.828+.095*cup
        base=1.083
    }
    const x=u*span
    const shoulder=eave+.073
    const plane=i===2?.051:(i===5?.217:.158)
    const side=smooth(.47,.88,a)
    const profile=[
      [x*base,bottom,.738+.319*side,.743],
      [x*.981,.283,.679+.267*side,.811],
      [x*flare*.996,mix(.317,eave,.279),returnZ+.047,.845],
      [x*flare*.968,mix(.317,eave,.636),returnZ,.858-.17*b],
      [x*flare*.989,eave-.113,returnZ+.026,.688+.087*side],
      [x*flare,eave-.047,half-.089,.705],
      [x*.991,eave,lip-.029,.816],
      [x,shoulder,lip,.98],
      [x,peak-.064,lip-plane,.954],
      [x*.954,peak-.016,.677+.04*b,.997],
      [x*.881,peak,.426,.961]
    ]
    rows.push(profile)
  }
  const face=(u,v)=>pathAt(rows[Math.round(u*nx)],sampleAt(v,10,.098),.098)
  const back=(u,v)=>{
    const p=face(u,v)
    p[2]=-.759+.086*pow(abs(u*2-1),6)
    p[3]=.92
    return p
  }
  m.patch(nx,ny,face)
  m.patch(nx,ny,back,true)
  for(let edge of [0,1]){
    m.patch(8,ny,(u,v)=>blend(face(edge,v),back(edge,v),u),edge===0)
    m.patch(nx,8,(u,v)=>blend(face(u,edge),back(u,edge),v),!edge)
  }
}

// The fourth throne has an opposed pair of triangles. This makes a
// hexagram that can be read in the sketch accompanying the Egyptian scene.
function egyptian(m){
  const contour=[
    [-.887,.157],[-.61,1.188],[-.938,2.214],[-.214,2.208],[0.,2.546],
    [.214,2.208],[.938,2.214],[.61,1.188],[.887,.157]
  ].reverse()
  const nx=contour.length*8, focus=1.329
  function point(u,v){
    const [x,y]=pathAt(contour,sampleAt(u,contour.length,.035,true),.035,true)
    const w=abs(x)
    const zenith=smooth(1.46,2.01,y)
    const depth=.659+.267*zenith+.141*w-.267*zenith*w
    const levels=[
      [.999,-.664,.879],[1.,-.528,.952],[1.,.524,.94],[1.,depth-.084,.961],
      [.976,depth-.026,.988],[.919,depth,1.039],[.79,depth-.024,1.027],
      [.494,depth-.085,.994],[.224,depth-.148,.985],[.001,.702,.971]
    ]
    const [r,d,tint]=pathAt(levels,sampleAt(v,levels.length-1,.069),.069)
    const eta=mix(focus,y,r)
    const lower=max(0.,1.-zenith)*max(0.,d)*.058
    return [x*r,eta,d+lower,tint]
  }
  m.patch(nx,54,point,false,true)
  m.patch(nx,2,(u,v)=>blend(point(u,0),[0,focus,-.664,.898],v),true,true)
  // Inner trapezoid, the two oblique shoulders and the forward bevels.
  // A broad cap spanning the opening is carved in the same piece.
  const outer=[
    [.581,.202,1.468],[.578,.863,1.459],[.581,.922,1.434],
    [.513,1.066,1.382],[.278,1.526,1.239],[.243,1.584,1.148],
    [-.243,1.584,1.148],[-.278,1.526,1.239],[-.513,1.066,1.382],
    [-.581,.922,1.434],[-.578,.863,1.459],[-.581,.202,1.468]]
  const inner=[
    [.331,.202,1.467],[.338,.862,1.464],[.323,.909,1.469],
    [.279,1.022,1.473],[.165,1.285,1.443],[.144,1.316,1.408],
    [-.144,1.316,1.408],[-.165,1.285,1.443],[-.279,1.022,1.473],
    [-.323,.909,1.469],[-.338,.862,1.464],[-.331,.202,1.467]]
  function ring(outer,inner){
    const [x,y,z]=outer,[a,b,c]=inner
    const p=mix(x,a,.17),q=mix(y,b,.17)
    const r=mix(x,a,.86),s=mix(y,b,.86)
    return [
      [x,y,.586,.82],[x,y,z-.082,.907],[x,y,z-.036,.945],
      [p,q,z+.013,1.028],[mix(x,a,.55),mix(y,b,.55),mix(z,c,.704)+.056,1.01],
      [r,s,c+.033,.961],[a,b,c-.014,.913],[a,b,c-.086,.775],[a,b,.61,.667]
    ]
  }
  const arch=(u,v)=>{
    const n=outer.length-1
    const t=sampleAt(u,n,.109)
    const sections=ring(pathAt(outer,t,.109),pathAt(inner,t,.109))
    return pathAt(sections,sampleAt(v,8,.094),.094)
  }
  m.patch((outer.length-1)*6,48,arch)
}

// A hollowed-out seat. A single indexed surface rolls from a slanted
// plinth over the rim of the low rest into the seat itself. On the sixth
// throne it widens and folds forward into the two triangular steles.
function cradle(m,i) {
  const width=[.35,.329,.339,0,0,.58][i]
  const height=[1.561,1.52,1.398,0,0,1.397][i]
  const front=[1.589,1.558,1.608,0,0,1.573][i]
  const bottom=i===5?.666:.62
  const nx=80
  const sections=[]
  for(let k=0;k<=nx;k++){
    const a=2*PI*k/nx
    const l=sin(a),h=cos(a),end=abs(l)
    const x=sign(l)*pow(abs(l),i===5?.798:.823),z=sign(h)*pow(abs(h),.736)
    const back=smooth(.61,-1,h)
    const rear=.631+.136*back
    const riseShape=pow(sat((.535-h)/1.535),i===5?.931:1.274)
    const arch=(i===5?.364:.202)*pow(abs(x),1.32)*riseShape
    const y=bottom+(height-bottom)*riseShape-arch+.049*end*end
    const center=(front+rear)*.5
    const rise=(front-rear)*.5
    const lip=(i===5?.266:.171)*end**2
    const face=(span,breadth,level,shade,shift=0)=>{
      const q=center+z*rise*breadth+shift
      return [x*width*span,level,q,shade]
    }
    const rim=[face(.831,.931,.192,.712),face(.841,.955,.257,.849),
      face(.877,.975,.383,.908),face(.962,1.,bottom-.13+lip*.36,.959),
      face(.997,.992,mix(bottom-.12,y,.382),.974),
      face(1.0,.988,y-.071,.997),face(.985,.978,y-.036,1.035),
      face(.937,.927,y-.002,1.031),face(.862,.821,y+.011,1.038),
      face(.786,.742,y-.009,.974),face(.72,.71,y-.031,.91),
      face(.702,.687,mix(y-.042,bottom-.039,.391),.886,.014),
      face(.682,.662,bottom-.029+.09*back,.754,.029),
      face(.656,.603,bottom-.039+.04*back,.816,.032),
      face(.598,.558,bottom-.058+.019*back,.889,.032),
      face(.447,.392,bottom-.059,.893,.032),
      face(.012,.011,bottom-.063,.891,.032)]
    // At the front the lip turns down into a broad seat pan. The inside
    // remains deep around the back. Keep all sections monotonic in height.
    for(let j=11;j<=14;j++)rim[j][1]-=.013*max(0,h)
    sections.push(rim)
  }
  const n=sections[0].length-1
  m.patch(nx,n*6,(u,v)=>pathAt(sections[Math.round(u*nx)],sampleAt(v,n,.194),.194),false,true)
  m.patch(nx,2,(u,v)=>blend(sections[Math.round(u*nx)].at(-1),[0,bottom-.063,front*.5+.415,.89],v),false,true)
}

// Upright five-sided tablet widening into its crown.
function tablet(m) {
  const front=[[-.713,2.075],[0,2.621],[.713,2.075],[.362,1.032],[-.362,1.032]]
  const outline=front.slice().reverse()
  // The plank is extruded toward the viewer, in successive carved planes.
  const cx=1.842
  const samples=outline.length*8
  function edge(u) {return pathAt(outline,sampleAt(u,outline.length,.019,true),.019,true)}
  const layers=[[.998,.374,.785],[1,.747,.848],[.977,.861,.938],[.838,.87,1.023],[.12,.803,.919],[.001,.79,.914]]
  m.patch(samples,30,(u,v)=>{
    const [xx,yy]=edge(u),[r,z,tint]=pathAt(layers,sampleAt(v,5,.057),.057)
    const x=xx*r,y=mix(cx,yy,r)
    return [x,y,z+.033*(y-cx)+.122*(1-v)*abs(x),tint]
  },false,true)
  m.patch(samples,3,(u,v)=>{
    const [x,y]=edge(u)
    return [x*(1-v*.999),mix(y,cx,v*.999),.374+.122*abs(x)+.033*(y-cx),.81]
  },true,true)
}

function throne(i){
  const m=new Timber(hues[i])
  const width=[.964,.941,1.039,.934,1.033,1.056][i]
  const outline=chamfered(width,i===0?.201:.099,1.694,-.685)
  plinth(m,outline,0,.215,.904)
  if(i===3)egyptian(m)
  else hood(m,i)
  if(i===2)tablet(m)
  if(i===3||i===4) {
    const w=i===3?.393:.467
    const shade=i===3?.909:.987
    plinth(m,chamfered(w,.032,1.491,.429),.201,.592,shade)
    if(i===4)for (const side of [-1,1]) {
      const blade=[[.454,.213,.138,1.583],[.436,.511,.13,1.546],[.409,.687,.079,1.421],
        [.404,1.62,.053,1.226],[.437,1.732,.073,1.211],[.451,1.875,.097,1.039]]
      m.solid(blade.map(([x,y,r,z])=>chamfered(r,.019,z,.55).map(([a,b])=>[x*side+a,y,b,.933])),.058,.119)
    }
  } else cradle(m,i)
  for (const side of [-1,1]){
    if(i===5){
      // The last stele is joined to the return of the hood by a sloping
      // shoulder. Only the front point of its triangular cut stands free.
      const cheek=[[.72,.187,.242,1.374],[.738,.413,.216,1.366],[.727,.737,.183,1.237],
        [.742,1.017,.15,1.033],[.742,1.231,.13,1.019],[.726,1.507,.105,.894]]
      m.solid(cheek.map(([x,y,r,z])=>chamfered(r,.063,z,.598).map(([a,b])=>[x*side+a,y,b,.948])),.054,.098)
    }
    stele(m,i,side)
  }
  m.save('seat'+(i+1))
}

rostrum()
for(let i=0;i<6;i++)throne(i)

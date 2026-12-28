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
      const axis=norm(cross(sub(b,a),sub(d,c)),flip?-1:1)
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
      const light=(p[3]??1)*max(.55,1.025-.164*ao)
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
    const nx=rows[0].length*5, ny=(rows.length-1)*4
    const rings=rows.map(row=>Array.from({length:nx+1},(_,j)=>pathAt(row,j/nx,corner,true)))
    const verts=rings[0].map((_,k)=>rings.map(r=>r[k]))
    this.patch(nx,ny,(u,v)=>pathAt(verts[Math.round(u*nx)],v,edge),false,true,dye)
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
  // An octagonal drum. Its lowest edge enters the sloping timber floor.
  m.solid([
    slab(plan,-.128,.972,.696),slab(plan,.019,.994,.866),
    slab(plan,.235,1,.91),slab(plan,.264,.986,.996)
  ],.125,.072)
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
    return [x,p[1]-.024,z,.729+.221*smooth(.7,2.,p[1])]
  }))
  // Half-width control rings sampled on a chamfered grid. The direction
  // changes at the middle fold define a continuous central ridge.
  const n=144, h=80
  function table(rings){
    return Array.from({length:n+1},(_,k)=>{
      const x=k*2/n-1
      return rings.map(row=>{
        let p=pathAt(row,abs(x),.168)
        return [p[0]*sign(x),p[1],p[2],p[3]]
      })
    })
  }
  const front=table(outside), back=table(inside)
  function at(grid,u,v){return pathAt(grid[Math.round(u*n)],v,.14)}
  m.patch(n,h,(u,v)=>at(front,u,v))
  m.patch(n,h,(u,v)=>at(back,u,v),true)
  for (const side of [0,1]) {
    m.patch(10,h,(u,v)=>blend(at(front,side,v),at(back,side,v),u),side===0)
  }
  m.patch(n,12,(u,v)=>{
    let p=blend(at(front,u,1),at(back,u,1),v)
    const weight=smooth(.487,.318,abs(u-.5))
    p[1]+=.024*sin(PI*v)*(1-weight)-.039*v*weight
    return p
  })
  // Upper landing and stepped returns. The edges turn into the wood
  // of the speaker's two side screens just as the model in Fäth 152 does.
  plinth(m,chamfered(.633,.031,.497,-1.065),-.103,.75,.94)
  for(const side of [-1,1]){
    for(let i=0;i<4;i++){
      const left=mix(1.659,.626,i/4), right=mix(1.659,.626,(i+1)/4)
      const shape=chamfered((left-right)*.5+.001,.007,-.209,-1.065).map(([x,z])=>[x+side*(left+right)*.5,z])
      const y=(i+1)*.1875
      m.solid([slab(shape,-.106,1,.682),slab(shape,y-.045,1,.887),slab(shape,y-.012,1,.984),slab(shape,y,.999,1.03)],.015,.039)
    }
    // The two diagonally cut stringers are continuous with the base plates.
    const xs=[.616,1.66]
    const form=chamfered(.529,.012,-.129,-.226).map(([x,z])=>[x+1.131*side,z])
    m.solid([slab(form,-.08,1,.72),form.map(([x,z])=>[x,.753-.659*(abs(x)-xs[0]),z,.964])],.08)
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
  const nx=64, ny=42
  const rows=[]
  for(let k=0;k<=nx;k++) {
    let u=k*2/nx-1,a=abs(u)
    let b=1-a*a
    let peak, eave, lip, half, returnZ, bottom=.121,flare=1, base=1
    let cup=smooth(.563,.924,a)
    switch (i) {
      case 0:
        // A vault with a central ridge and deeply splayed corners.
        peak=2.317-.058*a
        eave=2.141-.463*pow(a,1.15)
        lip=1.164-.25*pow(a,3)
        half=1.042-.25*a
        returnZ=.551+.517*cup
        base=1.03
        break
      case 1:
        // A broad, sloping brow with a cut across its forward projection.
        peak=2.312-.167*b
        eave=1.814-.031*b
        lip=1.321-.646*pow(a,3.24)
        half=1.172-.541*pow(a,2.42)
        returnZ=.548+.231*cup
        flare=.957
        break
      case 2:
        // The Greek seat has a free pentagonal back below the column.
        peak=1.924-.397*a
        eave=1.07+.067*a
        lip=.698+.069*a
        half=.689+.059*a
        returnZ=.541+.147*cup
        base=1.18
        break
      case 3:
        // The large Egyptian seat. A flat lintel within a six-pointed hood.
        peak=2.211+max(0,.345-1.438*a)
        eave=1.391-.381*smooth(.134,.58,a)
        lip=1.028-.239*a*a
        half=.862-.168*a*a
        returnZ=.561+.131*smooth(.231,.55,a)
        flare=.863
        break
      case 4:
        // Straight soffit under a low hipped roof with two thin cheeks.
        peak=2.148-.209*a
        eave=1.779-.021*a
        lip=1.254-.201*a*a
        half=1.163-.229*a*a
        returnZ=.567+.194*cup
        flare=.87
        base=.927
        break
      default:
        // Easternmost pair. A tapering, shallow hood over the low bowl.
        peak=2.188-.326*pow(a,1.211)
        eave=1.774-.437*pow(a,1.6)
        lip=1.203-.37*a*a
        half=1.027-.255*a*a
        returnZ=.628+.409*cup
        base=1.083
    }
    const x=u*span
    let shoulder=(i===3?1.601:eave+.089)
    const plane= i===2?.051:.153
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
    if(i===3){
      // Retain two angular notches at the shoulders of the upper triangle.
      profile[7]=[x*.796,eave+.098,lip,.967]
      profile[8]=[x,peak-.11,1.072-.282*a,1.011]
      profile[9]=[x*.987,peak-.024,.807,.972]
    }
    rows.push(profile)
  }
  const face=(u,v)=>pathAt(rows[Math.round(u*nx)],v,.125)
  const back=(u,v)=>{
    const p=face(u,v)
    p[2]=-.612+.114*pow(abs(u*2-1),6)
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

// A concave seat cut into the front of a pedestal. The flanks rise around
// the hips before turning up into a curved, peaked back. The rounding
// gradually hardens into an arch toward the easternmost pair.
function bowl(m,i) {
  const width=[.354,.328,.326,.466,.391,.579][i]
  const rise=[1.574,1.551,1.398,.64,.561,1.369][i]
  const nx=44,ny=64
  const lip=[1.589,1.558,1.631,1.488,1.526,1.571][i]
  const base=i===5?.701:.661
  const nxRows=[]
  for(let k=0;k<=nx;k++) {
    const x=2*k/nx-1, a=abs(x)
    const peak=rise-(1.-sqrt(max(0.,1.-a*a)))*(rise-base)*.715
    const flare=smooth(.566,.948,a), flank=.13*flare+.069*a*a
    const sidez=.13*pow(a,2.72)
    let row=[
      [x*width*.831,.195,lip-.065,.678],
      [x*width*.87,.326,lip-.037,.831],
      [x*width*.924,.517,lip-.012,.906],
      [x*width*.981,base-.041+flank,lip-sidez,.963],
      [x*width,base+.021+flank,lip-.04-sidez,1.01],
      [x*width*.98,base+.039+flank,lip-.105-sidez,.972],
      [x*width*.948,base-.007+flank,1.299,.934],
      [x*width*.881,base-.027+.196*flare,1.048,.732],
      [x*width*.897,base+.108+.157*flare,.973+.127*flare,.757],
      [x*width*.984,mix(base+.119,peak,.648),1.021+.059*flare,.82],
      [x*width,peak-.088,.997+.117*flare,.919],
      [x*width*.997,peak-.035,1.026+.093*flare,.978],
      [x*width*.979,peak,.927+.093*flare,1.017],
      [x*width*.974,peak-.031,.648,.977],
      [x*width*.903,peak-.114,.551,.922],
      [x*width*.818,.219,.52,.811],
      [x*width*.831,.195,lip-.065,.678]
    ]
    nxRows.push(row)
  }
  m.patch(nx,ny,(u,v)=>pathAt(nxRows[Math.round(u*nx)],v,.247))
  for(let k of [0,nx]) {
    const profile=nxRows[k], center=[sign(k-nx/2)*width*.914,.623,1.048,.893]
    m.patch(12,ny,(u,v)=>blend(pathAt(profile,v,.247),center,.999*u),k===0)
  }
}

// Upright five-sided tablet widening into its crown.
function tablet(m) {
  const front=[[-.713,2.075],[0,2.621],[.713,2.075],[.362,1.032],[-.362,1.032]]
  const outline=front.slice().reverse()
  // The plank is extruded toward the viewer, in successive carved planes.
  const cx=1.842
  const samples=outline.length*14
  function edge(u) {return pathAt(outline,u,.061,true)}
  const layers=[[.998,.374,.785],[1,.747,.848],[.977,.861,.938],[.838,.87,1.023],[.12,.803,.919],[.001,.79,.914]]
  m.patch(samples,25,(u,v)=>{
    const [xx,yy]=edge(u),[r,z,tint]=pathAt(layers,v,.16)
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
  hood(m,i)
  if(i===2)tablet(m)
  if(i===3||i===4) {
    // The recessed bench below the ribs of the square canopy.
    const w=i===3?.455:.481
    const shade=i===3?.836:.975
    plinth(m,chamfered(w,.064,1.508,.429),.201,.584,shade)
    for (const side of [-1,1]) {
      const arch=i===3
        ? [[.453,.214,.169,1.461],[.456,.538,.125,1.478],[.453,.938,.119,1.489],[.225,1.434,.122,1.451],[.214,1.538,.123,1.448],[.209,1.645,.117,1.209],[.208,1.741,.112,.968]]
        : [[.454,.213,.142,1.583],[.436,.503,.116,1.546],[.412,.69,.083,1.421],[.41,1.65,.061,1.238],[.422,1.816,.076,1.201],[.435,1.92,.091,1.008]]
      m.solid(arch.map(([x,y,r,z])=>chamfered(r,.024,z,.55).map(([a,b])=>[x*side+a,y,b,.935])),.058,.12)
    }
    if (i===3) {
      m.solid([
        slab(chamfered(.235,.037,1.433,.551),1.311,.995,.683),
        slab(chamfered(.243,.037,1.479,.551),1.418,1,.882),
        slab(chamfered(.27,.032,1.431,.54),1.543,1,.971),
        slab(chamfered(.29,.038,1.115,.56),1.676,1,.947)
      ])
    }
  } else bowl(m,i)
  for (const side of [-1,1])stele(m,i,side)
  m.save('seat'+(i+1))
}

rostrum()
for(let i=0;i<6;i++)throne(i)

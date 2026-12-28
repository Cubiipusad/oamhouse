// Carved architraves of the First Goetheanum. Positions, normals and shading
// are evaluated offline on the continuous timber. No displacement in game.
// From the project directory, with Node and Godot on the path:
// node tools/goetheanum_carve.cjs <output-directory>
// godot --headless --script tools/goetheanum_pack.gd -- <output-directory>
'use strict'
const fs = require('node:fs')
const path = require('node:path')
const out = process.argv[2]
if (!out) throw Error('Pass an output directory for temporary geometry.')
fs.mkdirSync(out, { recursive: true })
const { abs, cos, sin, tanh, sqrt, pow, min, max, floor, ceil, PI, exp, hypot } = Math
const rad = d => d * PI / 180
const sat = x => min(1,max(0,x))
const mix = (a,b,u) => a+(b-a)*u
const smooth = (a,b,x) => {
  let u=sat((x-a)/(b-a))
  return u*u*(3-2*u)
}
const bell = (x,r) => exp(-x*x/(r*r))
const curve = (knots, count=7) => {
  let result=[]
  for (let i=0;i<knots.length-1;i++) {
    const p=knots[max(0,i-1)], a=knots[i], b=knots[i+1], q=knots[min(i+2,knots.length-1)]
    for (let j=0;j<count;j++) {
      let t=j/count
      result.push(a.map((v,k)=>v+.5*t*(b[k]-p[k]+t*(2*p[k]-5*v+4*b[k]-q[k]+t*(3*(v-b[k])+q[k]-p[k])))))
    }
  }
  result.push(knots.at(-1))
  return result
}
const rgb = hex => [0,2,4].map(i=>parseInt(hex.slice(i,i+2),16)/255)
const blend = (a,b,t) => a.map((v,i)=>mix(v,b[i],t))

// Each cut follows a four-component spline. The last two components control
// breadth and relief, both varying continuously along the path of the gouge.
class Carving {
  constructor(nx,ny,ratio,y0=0,y1=1) {
    this.nx=nx
    this.ny=ny
    this.width=nx+1
    this.ratio=ratio
    this.y0=y0
    this.y1=y1
    this.span=y1-y0
    this.z=new Float64Array((nx+1)*(ny+1))
    this.cavity=new Float64Array(this.z.length)
    this.bend=new Float64Array(this.z.length)
  }
  oval(cx,cy,rx,ry,height,lean=0) {
    for(let j=0;j<=this.ny;j++){
      const v=(mix(this.y0,this.y1,j/this.ny)-cy)/ry
      if(abs(v)>=1)continue
      for(let i=0;i<=this.nx;i++){
        let u=(i/this.nx-cx-lean*v)/rx
        let f=max(0,1-u*u-v*v)
        this.z[i+j*this.width]+=height*pow(f,1.37)
      }
    }
    return this
  }
  cut(knots,kind='blade',bias=0) {
    const n=this.nx,m=this.ny, w=this.width, r=this.ratio
    const points=curve(knots,7)
    // Keep just the nearest segment per stroke so tight turns can never
    // accumulate a row of round beads on a sharp ridge.
    const dist=new Float32Array(this.z.length)
    const depth=new Float32Array(this.z.length)
    dist.fill(2)
    for(let k=1;k<points.length;k++){
      const a=points[k-1],b=points[k]
      const dx=b[0]-a[0],dy=(b[1]-a[1])*r
      const lengthSq=dx*dx+dy*dy
      if(lengthSq<1e-12)continue
      const pad=max(a[2],b[2]) * 1.44
      const i0=max(0,floor((min(a[0],b[0])-pad)*n))
      const i1=min(n,ceil((max(a[0],b[0])+pad)*n))
      const j0=max(0,floor((min(a[1],b[1])-this.y0-pad/r)*m/this.span))
      const j1=min(m,ceil((max(a[1],b[1])-this.y0+pad/r)*m/this.span))
      for(let j=j0;j<=j1;j++){
        const y=(mix(this.y0,this.y1,j/m)-a[1])*r
        for(let i=i0;i<=i1;i++){
          let x=i/n-a[0]
          const t=sat((x*dx+y*dy)/lengthSq)
          let l=x-dx*t, h=y-dy*t
          let d=sqrt(l*l+h*h)/max(.004,mix(a[2],b[2],t))
          const off=j*w+i
          if(d>1.4 || d>=abs(dist[off]))continue
          dist[off]=(dx*y-dy*x<0 ? -1 : 1)*d
          depth[off]=mix(a[3],b[3],t)
        }
      }
    }
    for(let off=0;off<dist.length;off++){
      let d=dist[off],a=abs(d)
      if(a>1.4)continue
      const f=max(0,1-a*a)
      let shape=0,incision=0
      switch(kind) {
        case 'plane':
          shape=(sat((1-a)*1.312)*.784+.216*max(0,1-a))*(1+.28*d*bias)
          incision=.067*bell(a-.981,.102)
          shape-=incision
          break
        case 'roll':
          shape=.218*pow(f,.89)+.782*sat((1-a)*1.287)
          incision=.045*bell(a-.935,.115)
          shape-=incision
          break
        case 'scoop':
          shape=pow(f,1.33)
          incision=.67*shape
          break
        case 'lobe':
          shape=(pow(f,1.185)*.696+.304*max(0,1-a))*(1+bias*d)
          incision=.095*bell(a-.927,.186)
          break
        case 'fold':
          // One lip is soft, the return folds back against a sharp groove.
          d*=bias<0 ? -1:1
          shape=(pow(f,1.2)*.54+max(0,1-a)*.46)*(.97+.47*d)
          incision=.24*bell(d+.655,.153)+.064*bell(d-.96,.098)
          shape-=incision
          break
        case 'vein':
          shape=max(0,1-a)*.88+pow(f,3)*.12
          incision=.17*bell(a-.92,.21)
          shape-=incision
          break
        default:
          shape=(max(0,1-a)*.719+pow(f,1.38)*.281)*(1.042+.32*bias*d)
          incision=.176*bell(a-.939,.17)*(1-bias*.42*d)+.071*bell(d-.561,.103)
          shape-=incision
      }
      const amp=depth[off]
      this.z[off]+=shape*amp
      this.cavity[off]+=min(1,abs(amp)*4.4)*incision
      this.bend[off]+=.043*d*f
    }
    return this
  }
  both(knots,kind='blade',bias=0) {
    this.cut(knots,kind,bias)
    this.cut(knots.map(([u,v,w,h])=>[1-u,v,w,h]),kind,-bias)
    return this
  }
}

// Front and back ribs are one connected surface. Accumulated arc lengths
// provide the wood grain with a continuous, horizontal cut across each turn.
class Mesh {
  constructor(nx,ny) {
    this.nx=nx
    this.ny=ny
    this.w=nx+1
    this.n=this.w*(ny+1)
    this.pos=new Float32Array(this.n*3)
    this.normal=new Float32Array(this.n*3)
    this.uv=new Float32Array(this.n*2)
    this.col=new Float32Array(this.n*4)
    this.index=new Uint32Array(nx*ny*6)
  }
  add(i,j,p,u,v,c,s) {
    let k=i+j*this.w
    this.pos.set(p,k*3)
    this.uv.set([u,v],k*2)
    this.col.set([c[0]*s,c[1]*s,c[2]*s,1],k*4)
  }
  finish(name,reverse=false) {
    let {nx,ny,w,n,pos:p,normal:normal,col,index}=this
    let tri=0
    for(let j=0;j<=ny;j++)for(let i=0;i<=nx;i++){
      const k=j*w+i
      const a=k*3,b=a-(i===0?0:3),c=a+(i===nx?0:3),d=a-(j===0?0:3*w),e=a+(j===ny?0:3*w)
      const xu=p[c]-p[b],yu=p[c+1]-p[b+1],zu=p[c+2]-p[b+2]
      const xv=p[e]-p[d],yv=p[e+1]-p[d+1],zv=p[e+2]-p[d+2]
      let x=yv*zu-zv*yu,y=zv*xu-xv*zu,z=xv*yu-yv*xu
      const inv=(reverse ? -1 : 1)/max(1e-12,sqrt(x*x+y*y+z*z))
      x*=inv;y*=inv;z*=inv
      normal.set([x,y,z],a)
      if(i<nx&&j<ny){
        if(reverse)index.set([k,k+w+1,k+1,k+w+1,k,k+w],tri)
        else index.set([k,k+1,k+w+1,k+w+1,k+w,k],tri)
        tri+=6
      }
      // Directional horizon integration. Shadows survive the oblique view
      // from below and do not depend on the depth buffer reaching the niche.
      let blocked=0
      for(let h=0;h<8;h++){
        let du=[1,1,0,-1,-1,-1,0,1][h],dv=[0,1,1,1,0,-1,-1,-1][h]
        let horizon=0
        for(let r=1;r<=16;r*=2) {
          if(i+du*r<0||i+du*r>nx||j+dv*r<0||j+dv*r>ny)break
          let off=a+3*r*(du+w*dv)
          let dx=p[off]-p[a],dy=p[off+1]-p[a+1],dz=p[off+2]-p[a+2]
          let distance=sqrt(dx*dx+dy*dy+dz*dz)
          if(distance>1.53 || distance<.001)continue
          horizon=max(horizon,(x*dx+y*dy+z*dz)/distance*(1-.48*distance))
        }
        blocked+=horizon
      }
      let shade=max(.40,1.035-blocked*.14)
      col[4*k]=sat(col[4*k]*shade)
      col[4*k+1]=sat(col[4*k+1]*pow(shade,1.08))
      col[4*k+2]=sat(col[4*k+2]*pow(shade,1.133))
    }
    let arrays=[new Uint32Array([n,tri]),p,normal,this.uv,col,index]
    fs.writeFileSync(path.join(out,'goetheanum_'+name+'.meshbin'),Buffer.concat(arrays.map(a=>Buffer.from(a.buffer))))
    console.log(name,n,'vertices',tri/3,'faces')
  }
}


// The photographs in GA 288 show deeply stepped cuts and a plain cove.
// Work in widths of one intercolumniation. x=0 is the first column of
// each sequence. All strokes share the same drawing, including those that
// extend across a column into the next bay. Height is measured from the
// line of the capitals. The curved under-surface is drawn separately.
class Relief extends Carving {
  constructor(left,right,height,density) {
    const extent=right-left
    super(ceil(extent*density),ceil(height*density),1/extent,0,height)
    this.left=left
    this.extent=extent
  }
  tool(path,kind='plane',bias=0){
    // Keep the hooked and crossing forms slender. The photographic
    // plates show the full thickness, while the tool takes a half-width.
    const points=path.map(([x,y,w,z])=>{
      let thickness=1,depth=1
      if(this.left> -1){
        if(x>=2.03&&x<5.35){
          thickness=z<0?.687:.486
          if(x>2.872&&x<3.141&&y<.459)thickness=.379
          depth=z<0?.868:.781
        }else if(x>=5.35)thickness=.686
        if(x>2.889)y-=.055*smooth(.19,.592,y)*smooth(2.889,3.105,x)
        if(x>2.878&&x<3.129&&y<.437)y=.043+(y-.043)*1.09
      }else{
        thickness=z<0?.866:.802
        depth=.871
      }
      return [(x-this.left)/this.extent,y,w*thickness/this.extent,z*depth]
    })
    super.cut(points,kind,bias)
  }
  lens(x,y,w,h,d,lean=0) {
    return super.oval((x-this.left)/this.extent,y,w/this.extent,h,d,lean/this.extent)
  }
  read(x,y,data=this.z) {
    const u=sat((x-this.left)/this.extent)*this.nx,v=sat(y/this.y1)*this.ny
    const i=min(this.nx-1,floor(u)),j=min(this.ny-1,floor(v)), k=j*this.width+i
    return mix(mix(data[k],data[k+1],u-i),mix(data[k+this.width],data[k+this.width+1],u-i),v-j)
  }
  // The flat sides of each V cut are joined at a point below the
  // timber surface. Barycentric heights preserve the straight arrises.
  facet(poly,tip,depth) {
    let [cx,cy]=tip
    let x0=min(...poly.map(p=>p[0])),x1=max(...poly.map(p=>p[0]))
    let y0=min(...poly.map(p=>p[1])),y1=max(...poly.map(p=>p[1]))
    let i0=max(0,floor((x0-this.left)/this.extent*this.nx))
    let i1=min(this.nx,ceil((x1-this.left)/this.extent*this.nx))
    let j0=max(0,floor(y0/this.y1*this.ny)), j1=min(this.ny,ceil(y1/this.y1*this.ny))
    for(let j=j0;j<=j1;j++)for(let i=i0;i<=i1;i++) {
      let x=i/this.nx*this.extent+this.left-cx, y=j/this.ny*this.y1-cy
      for(let k=0;k<poly.length;k++){
        const a=poly[k],b=poly[(k+1)%poly.length]
        const u=a[0]-cx,v=a[1]-cy,w=b[0]-cx,h=b[1]-cy
        let den=u*h-v*w
        if(abs(den)<1e-7)continue
        let da=(x*h-y*w)/den,db=(y*u-x*v)/den
        if(da<-.00003||db<-.00003||da+db>1.)continue
        let value=1-da-db
        this.z[j*this.width+i]+=depth*value
        if(depth<0)this.cavity[j*this.width+i]+=.492*value
        break
      }
    }
  }
  hone() {
    for(let data of [this.z,this.cavity]){
      const previous=data.slice()
      for(let j=1;j<this.ny;j++)for(let i=1;i<this.nx;i++){
        const k=j*this.width+i
        data[k]=.48*previous[k]+.13*(previous[k-1]+previous[k+1]+previous[k-this.width]+previous[k+this.width])
      }
    }
  }
}

const westAngles=[13.55,35.2,56.95,78.5,100.2,122.95,144.9]
const eastAngles=[52.3,73.2,93.7,115,135.2,155.8]
const species=['f5e1c4','f0d2aa','e9b691','c69f80','d7aa87','ecd3af','fae0bf'].map(rgb)
const take=(value,scale)=>scale*tanh(value/scale)
const tent=(d,r)=>max(0,1-abs(d/r))

// Linear facets with eased arrises. The plateau in each of the first
// openings is horizontal, never a semicircle or a repeated scallop.
function polygon(P,x) {
  if(x<=P[0][0])return P[0][1]
  for(let i=1;i<P.length;i++){
    const [a,b]=P[i-1],[c,d]=P[i]
    if(x<=c)return mix(b,d,(x-a)/(c-a))
  }
  return P.at(-1)[1]
}
function profile(P,x,w=.016){
  if(w<.02)return .5*polygon(P,x)+.25*(polygon(P,x-w)+polygon(P,x+w))
  let s=0
  for(let i=-7;i<=7;i++)s+=(8-abs(i))*polygon(P,x+w*i/7)
  return s/64
}

const westEdges=[
  [[0,-.012],[.105,-.012],[.137,.056],[.284,.19],[.716,.19],[.863,.056],[.895,-.012],[1,-.012]],
  [[0,-.012],[.104,-.012],[.161,.14],[.303,.274],[.365,.29],[.623,.29],[.728,.242],[.957,-.012],[1,-.012]],
  [[0,-.012],[.041,-.012],[.178,.211],[.327,.279],[.596,.279],[.71,.218],[.959,-.012],[1,-.012]],
  [[0,-.012],[.04,-.012],[.201,.145],[.336,.195],[.657,.195],[.777,.146],[.964,-.012],[1,-.012]],
  [[0,-.012],[.035,-.012],[.181,.142],[.266,.194],[.353,.151],[.448,.066],[.514,.028],[.617,.092],[.691,.124],[.774,.096],[.964,-.012],[1,-.012]],
  [[0,-.012],[.036,-.012],[.193,.088],[.265,.118],[.351,.117],[.467,.052],[.526,.047],[.64,.111],[.736,.125],[.802,.098],[.962,-.012],[1,-.012]],
  [[0,-.012],[.035,-.012],[.19,.121],[.275,.175],[.337,.18],[.489,.111],[.564,.125],[.681,.272],[.738,.299],[.791,.232],[.95,-.012],[1,-.012]],
  [[0,-.012],[.035,-.012],[.145,.108],[.256,.359],[.363,.528],[.514,.621],[.674,.702],[.892,.728],[1,.73]]
]

function westRelief(c) {
  // 31, 33. Plain stepped bays. The massive offsets are cut on the
  // underside itself in steps(), below. Leave the face above them quiet.
  // 35. Terminal of the second bay is a slender hollow, with a short
  // uncut block above the third capital where the two steps break off.
  c.tool([[.996,.085,.008,-.04],[1.014,.21,.067,-.219],[1.015,.314,.087,-.311],[1.003,.431,.055,-.244],[.982,.53,.008,-.032]],'plane')
  c.tool([[.938,.151,.016,.029],[.911,.267,.064,.146],[.919,.393,.042,.092],[.974,.525,.011,.041]],'plane')
  c.tool([[1.739,.356,.017,.052],[1.794,.298,.07,.274],[1.843,.236,.069,.292],[1.902,.183,.013,.064]],'roll')
  c.tool([[1.786,.175,.013,.103],[1.857,.135,.036,.169],[1.902,.089,.02,.083]],'plane')

  // 37. Lifted hooked ledge. Undercut and land intentionally follow
  // different paths, so the ledge rolls over its shadow at the return.
  c.tool([[2.094,.263,.017,-.016],[2.095,.346,.051,-.184],[2.156,.438,.079,-.289],[2.358,.46,.095,-.315],[2.609,.459,.107,-.265],[2.814,.431,.039,-.146]],'roll')
  c.tool([[2.107,.233,.013,.009],[2.066,.342,.069,.245],[2.147,.481,.076,.334],[2.29,.546,.072,.346],[2.614,.546,.07,.367],[2.771,.519,.067,.365],[2.818,.481,.056,.293],[2.722,.421,.065,.397],[2.524,.367,.063,.332],[2.421,.384,.057,.175],[2.355,.422,.028,.014]],'plane',.37)
  c.tool([[2.422,.319,.013,-.008],[2.563,.309,.044,-.143],[2.731,.369,.042,-.202],[2.819,.451,.021,-.086]],'plane')
  // Interlocking necks over Mars. Each grows out of the wider plane.
  c.lens(3,.211,.169,.197,-.274)
  c.tool([[2.874,.39,.016,.13],[2.9,.299,.052,.272],[3.033,.251,.044,.298],[3.087,.182,.044,.273],[3.04,.101,.048,.296],[2.951,.062,.021,.138]],'roll')
  c.tool([[3.123,.408,.017,.116],[3.105,.311,.049,.254],[2.967,.253,.051,.318],[2.917,.198,.041,.348],[2.974,.118,.047,.292],[3.052,.064,.027,.149]],'roll')
  c.tool([[2.91,.357,.012,.091],[3.012,.381,.039,.248],[3.064,.35,.018,.121]],'plane')

  // 39. A high horizontal shelf, a deep return beneath it and the
  // suspended, tapering form above an asymmetrical double scallop.
  c.tool([[2.874,.527,.019,-.071],[3,.604,.059,-.363],[3.278,.609,.058,-.383],[3.628,.611,.055,-.362],[3.977,.592,.058,-.254],[4.112,.548,.016,-.051]],'plane')
  c.tool([[2.762,.608,.013,.028],[3,.667,.051,.195],[3.218,.685,.073,.221],[3.731,.674,.082,.267],[3.98,.678,.041,.166],[4.177,.65,.011,.047]],'plane',-.6)
  c.lens(3.385,.337,.304,.224,-.203,-.061)
  c.tool([[3.1,.39,.031,.174],[3.192,.483,.093,.367],[3.29,.53,.09,.407],[3.45,.46,.094,.432],[3.48,.22,.088,.483],[3.54,.15,.036,.204]],'roll')
  c.tool([[3.535,.455,.023,-.049],[3.568,.286,.048,-.381],[3.658,.209,.054,-.251],[3.804,.274,.024,-.131]],'plane')
  c.tool([[3.574,.541,.029,.081],[3.759,.482,.124,.312],[3.865,.407,.103,.275],[3.915,.279,.031,.101]],'plane')
  // Narrow cup over Mercury.
  c.tool([[3.872,.467,.024,.053],[3.925,.365,.057,.268],[4,.318,.064,.274],[4.075,.365,.057,.268],[4.128,.467,.024,.053]],'plane')
  c.tool([[4,.345,.037,.227],[4,.204,.048,.342],[4,.113,.051,.25],[4,.079,.02,.018]],'roll')

  // 41. Wide cut folded down and up in the middle, with one fine
  // descending tongue in the centre of the upper, otherwise plain plane.
  const ledge=[[4,.46,.044,.102],[4.198,.496,.067,.334],[4.243,.482,.059,.283],[4.288,.408,.058,.286],[4.474,.406,.056,.306],[4.512,.418,.051,.303],[4.552,.483,.047,.287],[4.856,.498,.09,.29],[5.091,.446,.035,.085]]
  c.tool(ledge.map(([u,v,w,d])=>[u,v-.082,w*.94,-d*1.14]),'plane')
  c.tool(ledge,'plane',-.62)
  c.tool([[4.255,.652,.017,.028],[4.391,.633,.067,.212],[4.432,.562,.049,.287],[4.427,.461,.015,.183]],'plane')
  c.tool([[4.081,.196,.013,-.048],[4.251,.259,.041,-.225],[4.347,.278,.047,-.246],[4.471,.163,.021,-.119]],'roll')
  c.tool([[4.592,.144,.036,.044],[4.659,.264,.097,.232],[4.766,.291,.102,.273],[4.935,.176,.063,.184],[5.064,.12,.026,.047]],'roll')
  c.tool([[4.934,.227,.017,-.056],[4.984,.339,.067,-.241],[5.076,.431,.077,-.232],[5.217,.492,.026,-.133]],'plane')

  // 43 and 45. The last bay turns bodily over the stage opening.
  c.tool([[5.027,.117,.018,.082],[5.146,.328,.096,.278],[5.242,.504,.091,.388],[5.417,.561,.086,.372],[5.551,.504,.09,.253],[5.669,.354,.022,.094]],'plane',.49)
  c.tool([[5.144,.223,.009,-.012],[5.293,.381,.089,-.313],[5.448,.438,.073,-.282],[5.574,.32,.047,-.149]],'plane')
  c.tool([[5.327,.323,.023,.138],[5.435,.364,.047,.224],[5.541,.29,.045,.269],[5.577,.177,.028,.209]],'roll')
  c.tool([[5.659,.599,.022,-.154],[5.806,.402,.104,-.395],[6,.196,.118,-.517],[6.205,.423,.1,-.435],[6.31,.625,.033,-.142]],'plane')
  c.tool([[5.606,.591,.028,.049],[5.702,.48,.103,.352],[5.819,.236,.103,.382],[5.993,.076,.074,.394],[6.162,.221,.105,.437],[6.302,.484,.103,.473],[6.501,.617,.039,.203]],'plane',-.46)
  c.tool([[5.659,.661,.014,.036],[5.822,.618,.099,.323],[5.988,.414,.08,.404],[6.139,.615,.094,.326],[6.287,.666,.028,.137]],'plane')
  c.tool([[5.846,.595,.018,-.132],[5.987,.476,.061,-.361],[6.128,.614,.024,-.114]],'plane')
  c.tool([[5.991,.412,.009,.058],[5.996,.293,.049,.287],[6.002,.218,.042,.248],[6,.183,.008,.139]],'roll')
  c.tool([[5.798,.432,.018,.091],[5.796,.533,.054,.316],[5.716,.623,.061,.267],[5.606,.635,.032,.171]],'roll')
  // Wide chisel cuts on the recessed grounds, especially the two deep
  // V's turning around the last column at the proscenium.
  c.facet([[2.049,.351],[2.179,.495],[2.556,.529],[2.719,.48],[2.401,.429],[2.287,.351],[2.179,.269]],[2.266,.44],-.148)
  c.facet([[2.861,.132],[2.923,.33],[3.051,.419],[3.15,.294],[3.115,.119],[3.005,.047]],[2.997,.221],-.176)
  c.tool([[2.993,.058,.014,.118],[3,.143,.036,.339],[3,.303,.026,.371],[3.003,.449,.019,.116]],'plane')
  c.facet([[3.146,.291],[3.197,.407],[3.304,.481],[3.401,.423],[3.463,.169],[3.266,.222]],[3.349,.367],-.221)
  c.facet([[3.539,.161],[3.535,.412],[3.711,.548],[3.861,.487],[3.723,.404],[3.654,.272]],[3.63,.383],-.273)
  c.facet([[4.129,.321],[4.301,.467],[4.471,.389],[4.499,.155],[4.331,.237],[4.228,.218]],[4.272,.34],-.161)
  c.facet([[4.504,.161],[4.524,.381],[4.803,.459],[4.992,.353],[4.674,.302]],[4.654,.35],-.246)
  c.facet([[5.333,.238],[5.481,.472],[5.568,.497],[5.693,.41],[5.719,.383],[5.594,.226]],[5.556,.394],-.321)
  c.facet([[5.741,.469],[5.838,.412],[6,.138],[6.196,.382],[6.26,.585],[6.128,.512],[5.992,.406],[5.881,.523]],[5.99,.295],-.283)
  c.facet([[5.765,.686],[5.855,.526],[5.993,.428],[6.171,.553],[6.283,.698]],[5.994,.556],-.457)
  c.facet([[5.998,.402],[5.938,.256],[5.954,.184],[6.004,.137],[6.052,.203],[6.041,.317]],[5.999,.232],.539)
  c.hone()
}


// The eastern ring is substantially deeper relative to its narrower bays.
// Its last opening is broad enough for the pair of scrolls and the crown.
const eastEdges=[
  [[0,-.028],[.13,-.028],[.197,.066],[.283,.151],[.379,.174],[.436,.129],[.459,.033],[.484,.001],[.522,.002],[.55,.045],[.591,.138],[.684,.167],[.8,.092],[.887,-.028],[1,-.028]],
  [[0,-.028],[.132,-.028],[.222,.101],[.339,.161],[.407,.127],[.468,.054],[.536,.041],[.619,.106],[.694,.16],[.781,.143],[.907,-.028],[1,-.028]],
  [[0,-.028],[.108,-.028],[.278,.171],[.693,.171],[.773,.136],[.898,-.028],[1,-.028]],
  [[0,-.028],[.11,-.028],[.213,.169],[.354,.35],[.5,.432],[.622,.378],[.789,.187],[.901,-.028],[1,-.028]],
  [[0,-.028],[.122,-.028],[.248,.191],[.389,.279],[.505,.225],[.647,.24],[.779,.193],[.91,-.028],[1,-.028]],
  [[0,-.028],[.082,-.028],[.155,.114],[.267,.216],[.376,.245],[.49,.213],[.592,.17],[.736,.142],[1,.145]],
  [[0,-.028],[.061,-.028],[.189,.34],[.369,.711],[.55,1.014],[.818,1.249],[1,1.311]]
]
const halfEast=24.2/20.65
function eastRelief(c) {
  // 54. Flared upright and great asymmetric, hollow inverted U.
  c.tool([[-.414,1.231,.013,.046],[-.159,.991,.145,.267],[-.064,.524,.133,.263],[-.031,.076,.035,.163]],'plane')
  c.tool([[-.034,.074,.023,.091],[.071,.326,.098,.232],[.118,.715,.109,.319],[.178,.962,.093,.353],[.313,1.079,.071,.244],[.628,1.065,.076,.251],[.875,.986,.024,.071]],'plane')
  c.tool([[.239,.331,.023,-.071],[.237,.797,.099,-.241],[.269,.957,.09,-.31],[.474,.997,.086,-.34],[.676,.925,.087,-.344],[.776,.541,.079,-.27],[.877,.338,.019,-.104]],'plane')
  c.tool([[.254,.351,.019,-.161],[.421,.539,.058,-.234],[.619,.747,.013,-.063]],'plane')
  c.tool([[.327,.379,.017,.032],[.474,.501,.058,.223],[.642,.691,.046,.155],[.647,.811,.023,.141]],'plane')
  c.tool([[.284,.229,.019,.042],[.404,.311,.075,.236],[.495,.167,.082,.303],[.499,.052,.051,.164]],'roll')
  c.tool([[.509,.139,.026,.039],[.611,.279,.071,.216],[.81,.248,.039,.104]],'plane')
  // A narrow almond cut over the second shaft.
  c.tool([[1.002,.379,.015,-.03],[.992,.58,.104,-.278],[1.014,.766,.086,-.358],[1.005,1.012,.014,-.044]],'plane')
  c.tool([[.949,.384,.017,.031],[.868,.662,.094,.231],[.918,.882,.046,.193],[.993,1.054,.014,.071]],'plane')
  // 63. Long rolled ledge ends beyond the next capital.
  c.tool([[1.158,.338,.015,.067],[1.266,.623,.145,.321],[1.352,.803,.102,.36],[1.53,.897,.096,.348],[1.833,.908,.118,.389],[2.179,.932,.128,.344],[2.431,.95,.081,.289],[2.513,.938,.038,.106]],'roll')
  c.tool([[1.305,.328,.016,-.061],[1.455,.714,.083,-.328],[1.851,.758,.081,-.313],[2.167,.788,.072,-.287],[2.42,.861,.017,-.114]],'plane')
  c.tool([[1.315,.213,.017,.027],[1.466,.283,.072,.26],[1.497,.148,.075,.219],[1.537,.095,.012,.017]],'roll')
  c.tool([[1.521,.316,.013,.027],[1.622,.489,.114,.205],[1.783,.573,.096,.364],[1.858,.502,.073,.236],[1.809,.411,.021,.056]],'plane')
  c.tool([[1.984,.262,.013,-.082],[2.043,.417,.087,-.337],[2.181,.62,.119,-.336],[2.299,.653,.019,-.088]],'roll')
  c.tool([[2.044,.194,.023,.062],[2.193,.396,.078,.269],[2.358,.737,.071,.229],[2.387,.903,.027,.11]],'plane')
  // Three intervening tines and the counter-form over the fourth column.
  c.tool([[2.33,.947,.029,.09],[2.393,.646,.127,.377],[2.513,.359,.082,.398],[2.514,.748,.068,.266],[2.507,1.025,.02,.09]],'plane')
  c.tool([[2.551,.408,.032,.119],[2.654,.527,.073,.337],[2.803,.971,.054,.218]],'plane')
  c.tool([[2.562,.797,.02,-.054],[2.591,.573,.044,-.247],[2.662,.493,.057,-.262],[2.783,.726,.036,-.167]],'plane')
  c.tool([[2.901,.932,.022,-.066],[3.004,.772,.104,-.329],[3.04,.598,.131,-.423],[2.988,.433,.063,-.295],[3.011,.262,.017,-.049]],'plane')
  c.tool([[2.759,.981,.019,.036],[3.025,1.076,.077,.371],[3.211,.939,.088,.254],[3.277,.837,.025,.117]],'plane')
  // 64. Inverted, scalloped cut below a broad return.
  for(const dir of [-1,1]){
    const stroke=(P,style='plane')=>c.tool(P.map(([u,y,w,z])=>[3.5+dir*u,y,w,z]),style)
    stroke([[.428,.088,.027,.046],[.28,.411,.122,.342],[.168,.56,.103,.232],[.019,.607,.064,.153]])
    stroke([[.367,.96,.027,.07],[.246,.726,.092,.337],[.109,.694,.07,.247],[0,.715,.046,.158]])
    stroke([[.014,.56,.021,-.081],[.111,.771,.063,-.332],[.211,.789,.071,-.357],[.293,.695,.061,-.318],[.243,.618,.024,-.16]])
    stroke([[.388,.891,.017,.054],[.248,1.017,.093,.256],[.087,.987,.083,.331],[.01,.859,.035,.207]])
  }
  c.tool([[3.5,.894,.063,.164],[3.5,.717,.081,.361],[3.5,.567,.011,.091]],'plane')
  c.tool([[3.922,.269,.023,-.084],[4.049,.614,.137,-.273],[3.978,.932,.025,-.151]],'plane')
  c.tool([[4.13,.25,.039,.113],[4.199,.489,.105,.347],[4.332,.695,.119,.281],[4.575,.796,.123,.273],[4.783,.652,.078,.199],[4.95,.396,.037,.067]],'plane')
  c.tool([[4.21,.382,.016,-.081],[4.294,.52,.066,-.32],[4.451,.583,.089,-.284],[4.593,.497,.057,-.343],[4.556,.417,.017,-.137]],'roll')
  c.tool([[4.114,1.106,.018,.008],[4.499,1.011,.106,.263],[4.86,1.087,.138,.267],[5.101,.867,.105,.279],[5.161,.493,.064,.228],[5.114,.271,.014,.039]],'plane')
  // 65. Two turned lobes under a raised pair of brows. The five terminal
  // planes are incised pointed cuts extending down from one high crown.
  const end=5+halfEast
  for(const dir of [-1,1]) {
    const stroke=(P,style='plane',bias=0)=>c.tool(P.map(([u,y,w,z])=>[end+dir*u,y,w,z]),style,bias*dir)
    c.lens(end+dir*.284,.548,.235,.225,.377)
    c.lens(end+dir*.284,.548,.114,.126,.087)
    stroke([[.123,.514,.019,-.067],[.252,.685,.077,-.292],[.426,.658,.081,-.319],[.487,.501,.079,-.331],[.399,.38,.046,-.193],[.294,.413,.017,-.112]],'roll')
    stroke([[.012,.587,.017,.084],[.146,.746,.098,.293],[.334,.83,.113,.351],[.583,.701,.113,.362],[.676,.512,.046,.218],[.641,.381,.016,.066]],'plane',-.43)
    stroke([[.093,.54,.014,-.062],[.156,.332,.041,-.174],[.379,.302,.061,-.224],[.514,.374,.025,-.117]],'plane')
    stroke([[.762,.989,.034,.097],[.901,.773,.106,.337],[.927,.529,.092,.277],[.847,.321,.027,.114]],'plane')
    for(let i=0;i<3;i++){
      let x=.64+.047*i, y=.455+i*.153
      stroke([[x+.213,y+.113,.062,-.261],[x+.092,y+.017,.069,-.341],[x,y-.055,.006,-.089]],'plane')
    }
    stroke([[.073,.719,.014,-.037],[.359,.951,.078,-.333],[.645,.963,.058,-.241],[.829,.839,.019,-.078]],'plane')
    stroke([[.749,.881,.046,.04],[.634,1.099,.111,.214],[.337,1.219,.128,.284],[.054,1.214,.068,.101]],'plane')
    c.facet([[.05,1.211],[.244,.817],[.416,1.182],[.309,1.272]].map(([u,v])=>[end+dir*u,v]),[end+dir*.249,1.092],-.678)
    c.facet([[.312,1.211],[.459,.872],[.727,1.123],[.624,1.246]].map(([u,v])=>[end+dir*u,v]),[end+dir*.507,1.127],-.566)
  }
  c.facet([[end-.159,1.239],[end,.711],[end+.159,1.239],[end,1.308]],[end,1.103],-.751)
  c.hone()
}


// First three bays. The change in radius is an actual step, with a
// chamfer and a dark face below it. Varying its footprint opens out the
// shoulder without sticking extra mouldings onto the timber.
function steps(x,y,edge) {
  if(x>2.08)return [0,0]
  const tier=(a,h) => {
    const t=y-a
    const face=sat((t+.006)/.013)
    return h*(1-face+.024*tent(t+.012,.009)-.022*tent(t-.014,.011))
  }
  const tip=smooth(1.603,2.011,x)
  const rise=smooth(.377,.985,x)
  const q=x<0?abs(x+.5):abs(x-Math.round(x))
  const drift=.024*rise*tent(q-.182,.16)
  const divide=smooth(.836,.984,x)
  const tight=min(1,abs(x-Math.round(x))*10.22)
  const shoulder=1.-divide*(1.-tight)*.84
  const a=edge+(.126+drift+.018*tip)*shoulder
  const b=edge+(.267+drift*.66+.03*tip)*shoulder
  const fade=1-smooth(1.84,2.086,x)
  const float1=1-tip*(1-smooth(.05,.154,y))
  const float2=1-tip*(1-smooth(.086,.247,y))
  const depth=tier(a,.423)*float1+tier(b,.481)*float2
  const shadow=.261*tent(y-a+.014,.016)*float1+.269*tent(y-b+.012,.015)*float2
  return [depth*fade,shadow*fade]
}

const contacts=[]
function beam(east) {
  const A=(east?eastAngles:westAngles).map(rad)
  const R=east?8.6:12.37
  const inner=east?7.219:10.504
  const top=east?12.94:14.49
  const H=east?1.54:.856
  const X=east?[-52.3/20.65,0,1,2,3,4,5,5+halfEast]:[-.5,0,1,2,3,4,5,6,6+35.1/22.]
  const angles=[0,...A,PI]
  const ends=angles.length-1
  const capY=k=>east?9.38:10.36+.66*k+.10*(12.37*cos(A[k])-13.5)
  const drawing=new Relief(X[0]-.135,X.at(-1)+.135,H,east?128:164)
  if(east)eastRelief(drawing)
  else westRelief(drawing)
  const density=east?103:137
  const divisions=X.slice(1).map((x,j)=>ceil((x-X[j])*density))
  divisions[east?0:ends-1]=192
  const half=divisions.reduce((a,b)=>a+b,0)
  const front=east?139:116,back=5,soffit=18, hi=back+soffit+front
  const mesh=new Mesh(half*2,hi)
  const tie=[]
  let offset=0
  for(let k=0;k<ends;k++) {
    const n=divisions[k]
    const ii=max(0,k-1),jj=min(k,A.length-1)
    const portal=east?k===0:k===ends-1
    const base=capY(ii)
    const end=capY(jj)
    const table=east?eastEdges[portal?6:ii]:westEdges[k]
    for(let i=0;i<=n;i++){
      const t=i/n,angle=mix(angles[k],angles[k+1],t)
      const x=mix(X[k],X[k+1],t), u=portal&&east?1-t:t
      const opening=portal?smooth(.035,.89,u):0
      const crown=mix(base,end,smooth(.03,.97,t))
      const edge=profile(table,k===0&&!east?.5+t*.5:u,portal?.023:(k===0&&!east?.061:.008))
      const height=top-.123-crown
      const z0=crown+edge*height/H
      const timber=east?rgb('ecc7a6'):blend(species[ii],species[jj],smooth(.001,.999,t))
      const tone=blend(timber,east?rgb('e2b490'):rgb('e9be91'),east?.29:.57)
      const id=offset+i
      function add(j,r,y,shade){
        const rz=cos(angle)*r,rx=sin(angle)*r
        for(const sign of [-1,1]){
          mesh.add(half+sign*id,j,[sign*rx,y,rz],angle*R*sign,y,tone,shade)
        }
      }
      // Three horizontal landings broadening toward the lip of the dome.
      function cut(y) {
        const q=sat(y/H)
        const plain=smooth(east?.787:.794,1,q)
        const [step,contact]=east?[0,0]:steps(x,y,edge)
        const transition=east?.103:.061
        // The notch in the terminal wing reaches down to about .15 of
        // the adjoining span above the seventh abacus (plates 43/45).
        let sample=y
        if(!east&&abs(x-6.)<.308){
          const stretch=y<.249?y*.428/.249:mix(.428,H,(y-.249)/(H-.249))
          sample=mix(y,stretch,1-smooth(.027,.302,abs(x-6)))
        }
        const carved=take(drawing.read(x,sample),.71)
        const ground=east?.43:.536
        const face=ground*(1-smooth(.016,.693,q))*(east?1:smooth(.83,2.24,x))
        const hollow=.213*bell(q-.882,.096)
        const lip=.098*tent(q-.984,.021)
        const relief=carved*(1-plain)*smooth(-.036,transition,y)
        const radius=inner+.079+step+face+hollow-lip-relief
        let tint=.961-.245*drawing.read(x,sample,drawing.cavity)*(1-plain)-contact+.066*tanh(4.2*relief)
        tint-=.13*tent(q-.95,.023)+.055*bell(q-.873,.079)
        tint+=.053*tent(q-.986,.019)
        return [radius,tint]
      }
      const [mouth,shade]=cut(edge)
      const rear=mix(R+(east?.75:.99),east?8.163:11.371,opening)
      for(let j=0;j<back;j++){
        const q=j/back
        add(j,rear+.048*sin(q*PI),mix(top-.012,z0+.132,q),.895)
      }
      if(portal)tie[east?n-i:i]=[sin(angle)*rear,z0+.132,cos(angle)*rear+(east?-9.64:11.36)]
      for(let j=0;j<soffit;j++) {
        const q=j/soffit
        let rr=mix(rear,mouth,q)
        let chamfer=.086*tent(q-.168,.097)-.031*tent(q-.363,.06)
        let y=z0+.132*(1-q)+chamfer
        add(j+back,rr,y,mix(.817,shade,q)-.124*tent(q-.39,.098))
      }
      for(let j=0;j<=front;j++){
        const q=j/front
        const y=mix(edge,H,q)
        const [r,lighting]=cut(y)
        const bottom=.037*(1-smooth(.002,.03,y-edge))
        add(j+soffit+back,r+bottom,crown+height*y/H,lighting)
      }
    }
    offset+=n
  }
  contacts.push(tie)
  mesh.finish(east?'stage':'audience')
}

// Both roof crowns now run right around the two drums. A small vault
// closes the shared opening, springing from exactly the same edge vertices.
function crossing() {
  const half=contacts[0].length-1
  const nx=half*2,ny=46
  const mesh=new Mesh(nx,ny)
  for(let i=0;i<=nx;i++){
    const sign=Math.sign(i-half)
    const ix=half-abs(i-half)
    const a=contacts[1][ix],b=contacts[0][ix]
    for(let j=0;j<=ny;j++){
      const t=j/ny
      const p=blend(a,b,t)
      const arch=sin(PI*t)**1.64
      const ledge=.069*tent(t-.273,.072)+.116*tent(t-.733,.119)
      p[0]*=sign
      p[1]-=.19*arch+ledge
      mesh.add(i,j,p,p[0],.553*p[2]+.364*p[1],rgb('e3b98f'),.917-.161*tent(t-.605,.071))
    }
  }
  mesh.finish('opening',true)
}

// Plate 62. A restrained, smooth wall below the terminal carving. The
// recess is empty. Only its shoulders return forward to meet the cornice.
function recess() {
  const nx=128,ny=87
  const mesh=new Mesh(nx,ny)
  for(let j=0;j<=ny;j++)for(let i=0;i<=nx;i++){
    const v=j/ny, u=i/nx, w=abs(u*2-1)
    const spring=smooth(.643,1.,v)
    const rim=smooth(.713,.93,w)
    const flute=.088*tent(w-.864,.081)-.063*tent(w-.764,.037)
    const x=(u-.5)*(6.262+.697*spring)
    const y=v*11.22-.061
    const z=-.186+.502*rim+flute+.061*w*w+spring*(1.833-.453*w*w)
    const tone=blend(rgb('f2cfa8'),rgb('d3a787'),rim)
    mesh.add(i,j,[x,y,z],x,y,tone,.912+.062*w+flute*.7)
  }
  mesh.finish('niche',true)
}

// A copper beech overdoor at the threshold under the organ. The carving
// sweeps past both shoulders, back into the reveal and down to the floor.
// Its wing-like folds recall the two rhythms of the large hall.
function foyer(){
  const n=438,h=135,b=15
  const mesh=new Mesh(n,h+b), c=new Carving(n,h,.225)
  const contour=curve([
    [-2.811,-.063,-4.386,-.063],
    [-2.811,1.014,-4.32,1.184],
    [-2.811,2.171,-4.173,2.383],
    [-2.811,2.866,-4.283,3.137],
    [-2.804,3.117,-4.372,4.14],
    [-2.749,3.176,-4.148,5.471],
    [-2.104,3.192,-3.416,6.269],
    [-1.226,3.203,-2.227,6.639],
    [-.593,3.216,-1.14,7.321],
    [0,3.221,0,7.507],
    [.593,3.216,1.14,7.321],
    [1.226,3.203,2.227,6.639],
    [2.104,3.192,3.416,6.269],
    [2.749,3.176,4.148,5.471],
    [2.804,3.117,4.372,4.14],
    [2.811,2.866,4.283,3.137],
    [2.811,2.171,4.173,2.383],
    [2.811,1.014,4.32,1.184],
    [2.811,-.063,4.386,-.063]
  ],16)
  c.oval(.5,.557,.171,.339,-.168)
  c.both([[0,.715,.02,.119],[.091,.639,.026,.184],[.183,.728,.04,.193],[.239,.826,.019,.132],[.307,.832,.023,.181],[.39,.793,.019,.129],[.49,.932,.01,.038]],'blade',1)
  c.both([[.01,.267,.031,.044],[.129,.308,.047,.129],[.204,.429,.061,.212],[.269,.611,.042,.281],[.335,.651,.038,.297],[.398,.783,.026,.116],[.46,.892,.01,.018]],'fold',1)
  c.both([[.003,.154,.014,.031],[.128,.185,.015,.112],[.233,.271,.021,.153],[.31,.465,.031,.176],[.382,.499,.022,.237],[.448,.531,.013,.04]],'vein')
  c.both([[.161,.193,.016,.029],[.231,.227,.024,.107],[.297,.363,.047,.272],[.375,.423,.043,.203],[.461,.327,.027,.113],[.489,.165,.007,.029]],'blade',-1)
  c.both([[.272,.057,.013,.027],[.341,.118,.024,.157],[.395,.246,.031,.253],[.459,.215,.023,.097],[.498,.116,.009,.043]],'fold',1)
  c.both([[.211,.353,.009,.006],[.244,.551,.018,.169],[.31,.594,.013,.096],[.347,.681,.008,.019]],'vein')
  c.both([[.322,.553,.012,.069],[.365,.509,.029,.259],[.435,.571,.033,.295],[.467,.715,.018,.18],[.479,.86,.006,.024]],'fold',-1)
  c.both([[.37,.641,.008,.013],[.421,.69,.02,.154],[.457,.838,.018,.149],[.501,.895,.008,.047]],'blade')
  c.both([[.482,.157,.011,.037],[.45,.379,.022,.183],[.449,.519,.019,.239],[.479,.653,.018,.159],[.497,.579,.009,.043]],'blade')
  c.both([[.495,.175,.011,.022],[.478,.397,.018,.242],[.483,.475,.021,.28],[.502,.561,.01,.093]],'fold',1)
  c.oval(.5,.691,.027,.176,.173)
  c.oval(.5,.395,.033,.105,-.121)
  for(let i=0;i<=n;i++) {
    const u=i/n,t=u*(contour.length-1)
    const a=contour[floor(t)],d=contour[ceil(t)]
    const [x,y,X,Y]=blend(a,d,t-floor(t))
    const up=smooth(.078,.381,min(u,1-u))
    const z0=-.098+.041*up
    const tone=blend(rgb('c89375'),rgb('edc89f'),up*.73)
    for(let k=0;k<b;k++){
      let r=k/b
      let trim=.038*bell(r-.453,.078)+.041*bell(r-.892,.073)
      const p=[x-Math.sign(x)*trim*(1-up),y-trim*up,mix(-.77,z0,r)]
      mesh.add(i,k,p,u*5.16,.41*p[2],tone,.694-.23*bell(r-.36,.061)+.124*bell(r-.89,.063))
    }
    for(let j=0;j<=h;j++){
      let v=j/h, id=c.width*j+i
      let q=v
      let finish=smooth(.883,1.,v)
      const weight=smooth(.042,.216,v)*(1-finish)
      let ridge=.094*bell(v-.033,.036)+.069*bell(v-.11,.017)+.043*bell(v-.802,.028)+.049*bell(v-.871,.016)
      let shadow=.039*bell(v-.077,.017)+.027*bell(v-.14,.013)+.043*bell(v-.836,.015)
      let relief=take(c.z[id],.422)*weight
      let z=mix(z0,.046+.204*up,smooth(0,.195,v))+.127*sin(PI*v)+ridge-shadow+relief
      let p=[mix(x,X,q),mix(y,Y,q),mix(z,-.349,finish)]
      let tint=blend(tone,rgb('b67b61'),finish)
      let cut=.923+.059*tanh(relief*7)+.73*ridge-shadow*6.7-.213*c.cavity[id]*weight
      mesh.add(i,j+b,p,.396*p[0]+.031*relief,.361*p[1]+.062*c.bend[id]+.27*relief,tint,cut)
    }
  }
  mesh.finish('foyer',true)
}

// One small raised panel for the open door leaves, visible from either side.
function panel() {
  const n=102,h=115, c=new Carving(n,h,1.465)
  const mesh=new Mesh(n,h)
  c.oval(.5,.47,.373,.405,-.038)
  c.both([[.099,.097,.023,.013],[.135,.264,.044,.054],[.117,.565,.052,.048],[.179,.772,.047,.058],[.4,.831,.023,.043],[.499,.896,.012,.018]],'blade')
  c.both([[.17,.142,.029,.017],[.206,.339,.034,.046],[.178,.59,.039,.029],[.268,.706,.031,.043],[.426,.747,.026,.024],[.494,.827,.01,.017]],'fold',1)
  c.both([[.15,.331,.011,.006],[.215,.241,.047,.039],[.35,.188,.041,.049],[.486,.124,.017,.021]],'blade',-1)
  c.both([[.227,.649,.012,.008],[.286,.735,.036,.046],[.429,.757,.051,.056],[.503,.681,.019,.014]],'blade',1)
  c.both([[.333,.815,.014,.012],[.449,.82,.031,.037],[.49,.889,.017,.027]],'vein')
  for(let j=0;j<=h;j++)for(let i=0;i<=n;i++) {
    const u=i/n,v=j/h,k=i+c.width*j
    const edge=min(v,1-v,u,1-u)
    const x=(u-.5)*1.909,y=.178+2.764*v
    const z=.039*smooth(.02,.065,edge)+.019*bell(edge-.038,.014)+c.z[k]+.014-.027*bell(edge,.014)
    const light=.84+.121*smooth(.005,.091,edge)-.123*bell(edge-.062,.012)-.064*c.cavity[k]
    mesh.add(i,j,[x,y,z],.671*x,.38*y,rgb('deb38f'),light)
  }
  mesh.finish('panel',true)
}

foyer()
panel()
beam(false)
beam(true)
crossing()
recess()

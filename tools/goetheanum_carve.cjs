// Carved entrance surround and door leaves of the First Goetheanum.
// For the two architraves, arch and niche see tools/woodwork/architraves.py.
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


const take=(value,scale)=>scale*tanh(value/scale)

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

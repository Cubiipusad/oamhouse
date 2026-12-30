'use strict';
// First Goetheanum • inside faces of the two painted cupolas.
// Developed hemispheres, north at left, east at bottom, as seen from below
// by a visitor in the stalls looking vertically up whilst facing the stage.
// Distances are fractions of the meridian, not of the projected plan radius.
// Call from goetheanum_paint.gd. See Cupola research.md for image sources.
const fs = require('node:fs');
const path = require('node:path');
const [work, requested] = process.argv.slice(2);
const size = Number(requested);
const {abs, atan2, cos, exp, floor, hypot, max, min, sin, sqrt, PI} = Math;
const clamp = x => min(1, max(0, x));
const mix = (a, b, t) => a + t * (b - a);
function ease(a, b, x) { let t = clamp((x-a)/(b-a)); return t*t*(3-2*t); }
function gauss(x, y) { return exp(-x*x - y*y); }
function tint(c, q, t) {
  c[0] += (q[0] - c[0]) * t; c[1] += (q[1] - c[1]) * t; c[2] += (q[2] - c[2]) * t;
}
function add(c,t) { c[0]+=t; c[1]+=t; c[2]+=t; }
function level(c) { return c[0]*.29 + c[1]*.57 + c[2]*.14; }
function colour(r, g, b) { return [r, g, b]; }
function ramp(t, stops) {
  let i = 1;
  while (i < stops.length-1 && t > stops[i][0]) ++i;
  const [a,r,g,b] = stops[i-1], [z,R,G,B] = stops[i], f = ease(a,z,t);
  return colour(mix(r,R,f),mix(g,G,f),mix(b,B,f));
}
function saturate(c, t) {
  const l = level(c);
  c[0]=mix(l,c[0],t); c[1]=mix(l,c[1],t); c[2]=mix(l,c[2],t);
}
function hatch(n) {
  n=Math.imul(n^n>>>16,0x7feb352d);
  n=Math.imul(n^n>>>15,0x846ca68b);
  return ((n^n>>>16)>>>0) / 4294967296 - .5;
}
const lattice = Float32Array.from({length:1<<19}, (_,i) => hatch(i+57593));
function noise(x, y) {
  const u=floor(x), v=floor(y), i=u+v*727, a=x-u, b=y-v;
  const f=a*a*(3-2*a), g=b*b*(3-2*b);
  return mix(mix(lattice[i&524287],lattice[i+1&524287],f),
             mix(lattice[i+727&524287],lattice[i+728&524287],f),g);
}
// Reference coordinates in the comments and masks below use a common
// thumbnail width per plate. Sample full scans, at texel centres.
class Plate {
  constructor(key, width) {
    const bytes=fs.readFileSync(path.join(work,key+'.rgb'));
    this.w=bytes.readUInt32LE(0); this.h=bytes.readUInt32LE(4);
    if(bytes.length!==this.w*this.h*3+8) throw new Error('Bad image '+key);
    this.data=bytes.subarray(8);
    this.scale=this.w/width; this.width=width; this.height=this.h/this.scale;
  }
  read(x,y) {
    const X=max(0,min(this.w-1.001,x*this.scale-.5));
    const Y=max(0,min(this.h-1.001,y*this.scale-.5));
    const i=floor(X), j=floor(Y), a=X-i, b=Y-j;
    const p=(j*this.w+i)*3,q=p+this.w*3,d=this.data;
    return colour(
      mix(mix(d[p],d[p+3],a),mix(d[q],d[q+3],a),b),
      mix(mix(d[p+1],d[p+4],a),mix(d[q+1],d[q+4],a),b),
      mix(mix(d[p+2],d[p+5],a),mix(d[q+2],d[q+5],a),b));
  }
}
// A few diffuse glazes, directional brush hairs and a fine tooth kept in
// texture space: the mip chain removes the tooth with distance.
function brush(c,x,y,u,v,grain) {
  const h=noise(x*17+u,y*17+v);
  const fibres=noise(u*57+v*7+h*.54,v*342+h*2.3);
  const value=(.014*h + .022*fibres + .035*noise(x*270,y*270) +
    .043*noise(x*691+fibres,y*691+h) + .028*grain);
  add(c,(172 + level(c)*.24)*value);
}


// The surviving photographs are oblique views of painted curved surfaces.
// Each [x,y,u,v] identifies a landmark in the development and its counterpart
// in a photograph. Solve a thin-plate interpolant once on a fine auxiliary
// grid. Its luminance gives the final brush drawing inside the colour key.
function spline(points) {
  const n=points.length, m=n+3;
  const M=Array.from({length:m},()=>new Float64Array(m+2));
  const base=(s,t) => { const r=s*s+t*t; return r*Math.log(1.e-9+r); };
  for(let i=0;i<n;i++) {
    const [x,y,u,v]=points[i];
    for(let j=0;j<n;j++) M[i][j]=base(x-points[j][0],y-points[j][1]);
    M[i][i]=22;  // soften uncertainty at individual pencil points
    M[i][n]=M[n][i]=1; M[i][n+1]=M[n+1][i]=x; M[i][n+2]=M[n+2][i]=y;
    M[i][m]=u; M[i][m+1]=v;
  }
  for(let i=0;i<m;i++){
    let p=i;
    for(let j=i+1;j<m;j++) if(abs(M[j][i])>abs(M[p][i])) p=j;
    [M[i],M[p]]=[M[p],M[i]];
    const d=M[i][i];
    if(abs(d)<1.e-14) throw Error('Collinear registration points');
    for(let k=i;k<m+2;k++) M[i][k]/=d;
    for(let j=0;j<m;j++) if(j!==i) {
      const t=M[j][i];
      for(let k=i;k<m+2;k++) M[j][k]-=M[i][k]*t;
    }
  }
  return (x,y)=>{
    let u=M[n][m]+x*M[n+1][m]+y*M[n+2][m];
    let v=M[n][m+1]+x*M[n+1][m+1]+y*M[n+2][m+1];
    for(let i=0;i<n;i++){
      const t=base(x-points[i][0],y-points[i][1]);
      u+=t*M[i][m]; v+=t*M[i][m+1];
    }
    return [u,v];
  };
}
function register(key,bounds,points,amplitude,contrast,lift) {
  const photo=new Plate(key,380), map=spline(points), light=coat(photo,6.2);
  const [x0,y0,x1,y1]=bounds, w=2+Math.ceil((x1-x0)/2),h=2+Math.ceil((y1-y0)/2);
  const A=new Float32Array(w*h), B=new Float32Array(w*h);
  for(let j=0;j<h;j++)for(let i=0;i<w;i++){
    [A[j*w+i],B[j*w+i]]=map(x0+i*2,y0+j*2);
  }
  return function(c,x,y,amount=1) {
    if(x<=x0||x>=x1||y<=y0||y>=y1||amount<=0) return;
    const fx=(x-x0)/2,fy=(y-y0)/2,i=floor(fx),j=floor(fy),a=fx-i,b=fy-j,p=j*w+i;
    const u=mix(mix(A[p],A[p+1],a),mix(A[p+w],A[p+w+1],a),b);
    const v=mix(mix(B[p],B[p+1],a),mix(B[p+w],B[p+w+1],a),b);
    const fade=ease(14,47,min(u,380-u,v,photo.height-v))*
               ease(0,19,min(x-x0,y-y0,x1-x,y1-y));
    if(fade<=0) return;
    const pigment=eastWash.read(x,y);
    const tone=light.read(u,v)[0]*contrast+lift;
    const drawing=(photo.read(u,v)[0]-light.read(u,v)[0])*contrast;
    // Retain the local hue of the plate but transfer the drawing from
    // a single negative. Blending two sharp edges gives a doubled profile.
    add(pigment,.64*(tone-level(pigment))+drawing);
    tint(c,pigment,amplitude*amount*fade);
  };
}
const centre=register('bk0023',[2,130,621,673],[
  [16,410,14,84],[58,599,15,183],[128,424,109,110],[170,383,123,73],
  [133,658,95,264],[204,505,103,203],[261,469,166,169],[280,444,181,156],
  [312,353,224,99],[345,299,254,80],[322,215,283,29],[389,175,335,23],
  [277,164,243,10],[386,373,251,148],[345,514,189,204],[384,517,208,213],
  [280,560,139,226],[305,595,153,248],[347,630,195,281],[492,665,263,323],
  [439,406,275,159],[475,454,281,191],[434,498,253,205],[510,475,315,201],
  [549,587,292,275],[581,580,306,276],[563,667,305,330]
],.78,.77,24);
const centaur=register('bk0005',[36,372,223,512],[
  [64,470,67,124],[110,451,175,52],[111,486,167,181],[145,445,253,57],[175,464,312,152]
],.73,.72,47);
const horse=register('bk0007',[460,382,669,664],[
  [512,444,109,92],[528,472,136,188],[591,460,297,152],[588,554,207,359],
  [538,591,69,425],[563,584,120,427],[602,594,204,451],[555,628,100,508],
  [636,500,342,255],[481,627,6,529],[515,553,60,343],[620,642,272,537]
],.80,.84,71);
const binding=register('bk0010',[171,442,361,597],[
  [204,518,83,103],[251,492,135,79],[286,444,206,4],[310,524,272,155],
  [256,569,144,179],[262,583,195,204],[326,573,324,204]
],.76,.69,18);
const initiates=register('bk0001',[547,205,810,543],[
  [582,288,58,75],[686,264,234,73],[626,406,130,244],[657,413,183,251],
  [695,413,231,266],[724,421,274,257],[670,452,179,342],[698,470,186,433],
  [720,489,206,482],[710,537,155,535],[764,520,237,545]
],.69,.99,3);
const child=register('bk0004',[644,417,810,653],[
  [678,462,86,44],[735,468,238,84],[712,535,158,231],[766,524,299,240],
  [760,581,272,373],[681,619,41,412],[746,620,216,481],[793,607,351,460]
],.89,.71,36);
const meditation=register('bk0019',[833,147,1035,390],[
  [878,209,110,185],[947,273,229,188],[990,300,323,302],[936,332,252,397],
  [874,307,95,307],[900,356,126,447]
],.72,.66,83);
const pharaoh=register('bk0022',[820,429,962,649],[
  [890,453,191,35],[888,514,184,233],[848,564,31,381],[939,562,346,373],[889,593,199,468]
],.80,.75,48);
const word=register('bk0014',[1054,192,1247,410],[
  [1092,243,50,52],[1131,275,173,180],[1123,338,72,351],[1159,310,194,313],
  [1185,272,241,261],[1211,272,297,297],[1230,289,354,342],[1165,389,230,481]
],.65,.72,32);
const spirit=register('bk0016',[1172,82,1387,318],[
  [1199,278,64,166],[1243,171,221,106],[1227,211,170,154],
  [1315,142,339,64],[1343,193,350,155],[1296,238,295,204]
],.69,.72,65);
const death=register('bk0015',[1089,355,1310,644],[
  [1201,417,251,119],[1216,452,247,195],[1157,477,77,259],
  [1246,461,314,254],[1235,492,236,304],[1241,606,206,527],[1280,598,256,521]
],.95,.69,22);


// The stage. The fully coloured development runs from just north of
// the eastern axis to the last southern bay, with a join at x=695.
// Retain its actual asymmetric centre, even where this crosses north.
const east=new Plate('EAST',1390), eastWash=coat(east,3.4);
function stagePigment(x,y,north) {
  const x1=x;
  // The ends of the two colour plates overlap in the deep red cloud.
  const seam=ease(678,711,x);
  const u=min(1386,max(4,x)), v=min(686,max(3,y));
  const c=east.read(u,v);
  if(abs(x-695)<16) {
    const join=east.read(min(u,693),v);
    tint(join,east.read(max(698,u),v),seam);
    tint(c,join,ease(16,3,abs(x-695)));
  }
  if (north && u>525) {
    // The north painters repeated Steiner's south sequence, in a
    // cooler register. Preserve book lettering on both sides.
    const mask=ease(1,.63,hypot((u-1206)/34,(v-279)/37));
    if(mask>0) tint(c,east.read(1206-.78*(u-1206)+.625*(v-279),279+.625*(u-1206)+.78*(v-279)),mask);
  }
  if(x1<671) {
    const edge=ease(666,568,y)*ease(32,85,x)*ease(537,435,x)*
      ease(1,.81,hypot((x-292)/247,(y-367)/277));
    centre(c,u,v,edge);
    centaur(c,u,v,ease(1,.63,hypot((u-123)/81,(v-439)/65)));
    horse(c,u,v,max(ease(1,.62,hypot((u-547)/64,(v-461)/62)),ease(1,.37,hypot((u-550)/48,(v-594)/45))));
    binding(c,u,v,ease(1,.63,hypot((u-268)/104,(v-519)/76)));
  }
  if(x1>535) {
    initiates(c,u,v,ease(1,.56,hypot((u-666)/116,(v-385)/144)));
    child(c,u,v,ease(1,.75,hypot((u-727)/84,(v-530)/107)));
    meditation(c,u,v,ease(1,.53,hypot((u-943)/73,(v-278)/112)));
    pharaoh(c,u,v,ease(1,.49,hypot((u-891)/74,(v-540)/92)));
    const text=north?ease(.74,1,hypot((u-1206)/40,(v-279)/41)):1;
    word(c,u,v,text*ease(1,.48,hypot((u-1131)/62,(v-282)/72)));
    spirit(c,u,v,text*ease(1,.53,hypot((u-1261)/82,(v-174)/77)));
    death(c,u,v,ease(1,.71,hypot((u-1220)/107,(v-486)/143)));
  }
  if(north) {
    const f=ease(520,745,x1), l=level(c);
    const shift=gauss((v-242)/370,(x1-953)/408);
    tint(c,[l+(c[2]-l)*.93,l+(c[1]-l)*.64,l+(c[0]-l)*.78],f*(.18+.135*shift));
    tint(c,[82,88,153],f*.21*shift);
  }
  saturate(c,1.09);
  return c;
}
function minor(x,y,t,grain) {
  const a=atan2(x,y), theta=abs(a)*180/PI;
  const nx=noise(x*3,y*3), ny=noise(x*15+nx,y*13+nx);
  const flare=.86*ease(.74,.065,t);
  const angle=theta-flare*sin(theta*.024)*11;
  const along=angle*8.48+7.5*sin(angle*.045);
  // Align the central figure, initiates and Death to the carved seats below.
  const u=313+along;
  const v=689*(t-.189)/.815;
  const base=x<0?313-along:313+along;
  let edge=angle;
  if (x<0) edge+=1.11*ease(79,108,angle)*sin(t*5);
  // The exposed part of the upper ground and the interval over the
  // proscenium carry continuous rising strokes in the same pigments.
  const wind=sin(a*2+t*6+nx*.4)*.13+nx*.083+ny*.042;
  const k=sin(9*t-3*a+wind*3+noise(34*t,x*9)*.18);
  const q=cos(15*t+2*a+wind*7)*ease(.01,.24,t);
  const field=ramp(t+wind*.58*ease(.03,.25,t)+.043*q,[
    [-.14,239,202,146],[.18,197,129,96],[.36,185,90,76],
    [.53,194,112,75],[.77,141,74,67],[1.05,84,43,38]
  ]);
  const veil=ease(.04,.4,t);
  tint(field,[69,74,113],veil*ease(-.5,-.86,sin(a+wind+1.6))*(.4+.27*q-.18*k));
  const g=34*noise(t*42+wind*9,x*14+q)+24*noise(t*120,x*36+wind*15)+8*ny;
  add(field,veil*(g+13*k-5*q));
  if(t<.344) {
    // The colour plate cuts off at the orange sheaf. Continue its turns
    // through the summit in a pink field as in the stage elevation.
    // This register is in tangent coordinates to avoid a pinched pole.
    const px=x+.083,py=y-.164, dist=hypot(px,py);
    const sx=269+112*Math.tanh(5.34*x+.46*ny+.25*nx+1.5*y);
    const dy=dist+ny*.016+nx*.037+x*.25+.16*y;
    const sy=68+40*sin(12.83*dy+5.17*x+.36*ny);
    const sky=east.read(sx,sy), dark=eastWash.read(sx,sy);
    const ray=cos(132*dy+8*x+ny*3+noise(66*x+ny,55*y)*1.1);
    const l=level(sky),w=level(dark);
    const horizon=colour(167,73,79);
    tint(horizon,[209,101,95],.75+.17*sin(6*px+10*dy));
    tint(horizon,[189,77,115],.66*ease(.34,.07,t));
    tint(horizon,[144,82,115],.49*ease(.05,-.11,x));
    tint(horizon,[248,174,113],.85*ease(.29,.02,dist));
    add(horizon,.74*(l-w)+.51*(w-173)+6.4*ray+22*nx+13*ny);
    tint(field,horizon,ease(.344,.106,t));
  }
  let c=field;
  if(t>.117 && edge<138) {
    const photoV=v>=4?v:8-v;
    const pigment=stagePigment(u,photoV,x<0);
    if(x<0 && angle<36.5) {
      const genuine=stagePigment(base,photoV,false);
      tint(pigment,genuine,ease(36.5,24.5,angle));
    }
    const terminal=ease(134,117,edge+2.6*ny+2*k);
    tint(c,pigment,terminal*ease(.117,.224,t));
  }
  // The sun lies just beyond the cut at the top of the eastern plate.
  // Its position is fixed by the surviving sheaf of rays.
  const d=hypot((x+.083)*1.02,y-.164)+.003*noise(x*44,y*44);
  const warm=ease(.116,.009,d);
  tint(c,[255,229,159],warm*(.75+.16*cos(d*191)));
  tint(c,[234,183,85],.73*ease(.041,.018,d));
  brush(c,x,y,x+ny*.004,y+x*.16+wind*.095,grain);
  return c;
}


// Soft undercoat with a smaller radius for the grain of the 1914 pastels.
// This is the optical equivalent of several translucent washes. The sharp
// drawing survives on top of a broader transfer of hue.
function coat(plate, rx, ry=rx) {
  const out=Object.create(plate);
  const w=plate.w,h=plate.h;
  const tmp=Buffer.alloc(plate.data.length);
  out.data=Buffer.alloc(plate.data.length);
  function pass(src,dst,n,m,a,b,r) {
    for(let j=0;j<m;j++)for(let k=0;k<3;k++) {
      const pos=j*b+k;
      let sum=0;
      for(let i=-r;i<=r;i++) sum+=src[pos+max(0,i)*a];
      for(let i=0;i<n;i++) {
        dst[pos+i*a]=Math.round(sum/(2*r+1));
        sum+=src[pos+min(n-1,i+r+1)*a]-src[pos+max(0,i-r)*a];
      }
    }
  }
  pass(plate.data,tmp,w,h,3,3*w,Math.ceil(rx*plate.scale));
  pass(tmp,out.data,h,w,3*w,3,Math.ceil(ry*plate.scale));
  return out;
}
function study(key,width,blur) {
  const source=new Plate(key,width);
  return {source, wash:coat(source,blur)};
}
function lay(c,p,u,v,mask,ground=.4,body=.68,tooth=.56) {
  if(mask<=0) return;
  const col=p.wash.read(u,v);
  const pigment=clamp(ease(223,78,level(col)) + ease(17,123,max(...col)-min(...col)));
  tint(col,p.source.read(u,v),tooth);
  saturate(col,1.08);
  tint(c,col,mask*min(.982,ground+pigment*body));
}
const westView=study("WESTVIEW",459,11), West=study('WEST',1010,1.6), Eye=study('EYES',690,3.4), IAO=study('LETTERS',1120,1.45);
function creation(c,x,y,t,n) {
  const h=abs(x), a=abs(atan2(x,-y));
  // West, from the springing towards the zenith. Elohim, eye and ear,
  // Jehovah. The bases of these three scenes face the organ loft.
  if(t>.486 && a<.89) {
    const u=302-a*380, v=22+(t-.488)*654;
    const veil=ease(.825,.61,a)*ease(.488,.606,t)*ease(.999,.968,t);
    tint(c,[239,216,193],.74*veil*ease(.7,.86,t)*ease(.62,.12,a));
    lay(c,West,u,v,veil*ease(30,53,u)*.72,.31,.66);

  }
  if(h<.439 && y<-.36 && t<.763) {
    const u=(h-.009)*1810;
    const v=(-y-.383+.084*(h/.32)**2)*1290;
    const mask=ease(1.08,.78,hypot((u-330)/319,(v-211)/222))*
      ease(4,60,u)*ease(680,634,u)*ease(0,26,v)*ease(381,348,v)*ease(.36,.432,-y);
    lay(c,Eye,u,v,mask*.72,.35,.59,.36);
  }
  if(h<.3 && -y>.038 && -y<.462) {
    const u=711-x*1043, v=39+(-y-.095)*964;
    const rim=min((v+9)-abs(x)*958,357-v,974-u,u-503);
    const m=ease(0,43,rim)*ease(23,43,v);
    lay(c,West,u,v,m*.82,.59,.43,.31);
  }
  // Recover the heads, moving pale cloud, eyes and central triangle from
  // the pre-fire photograph in GA 289. The section through the cupola
  // there rises to the right. Correct its tilt before the colour transfer.
  if(h<.48 && t<1.01 && y<-.053) {
    const d=-y;
    const u=289-72*d-x*(500-25*d);
    const v=11+d*333+max(0,d-.31)*108+x*x*120-x*22;
    const pale=ease(.61,.74,d), cloud=ease(.41,.246,h);
    const image=ease(3,41,u)*ease(453,428,u)*ease(417,385,v);
    const use=ease(.428,.321,h)*ease(.053,.156,d)*image;
    if(use>0) {
      const density=westView.source.read(u,v)[0];
      const body=westView.wash.read(u,v)[0];
      const modulation=(density-body)*.65+(.55*(body-174));
      tint(c,[239,216,182],.46*use*pale*cloud);
      add(c,modulation*use*(.66+.48*pale));
    }
  }
}
function letters(c,x,y) {
  // The three vowels are upright to the audience, above the stage arch.
  // The top pair of eyes are contiguous with the flame and dragon below.
  const h=abs(x);
  if(y>.001 && y<.458 && h<.184) {
    const u=153+x*832,v=228+(y-.244)*959;
    const m=ease(38,73,u)*ease(296,240,u)*ease(36,89,v)*ease(426,378,v)*ease(1.28,.73,hypot((u-159)/120,(v-231)/192));
    lay(c,IAO,u,v,m,.47,.56,.4);
  }
  if(y>.351 && y<.708 && h<.26) {
    const u=539+x*789,v=237+(y-.525)*871;
    const rim=min(u-364,732-u,374-v,v-(103+.0047*(u-542)**2));
    const voidBelow=hypot((u-526)/97,(v-415)/101);
    lay(c,IAO,u,v,ease(1,53,rim)*ease(.67,1.15,voidBelow),.51,.48,.5);
  }
  if(y>.55 && h<.212) {
    const u=937+x*817,v=240+(y-.794)*1048;
    const m=ease(.55,.633,y)*ease(797,842,u)*ease(1082,1033,u)*ease(427,404,v)*
            ease(1.1,.86,hypot((u-936)/145,(v-245)/176));
    lay(c,IAO,u,v,m,.81,.16,.67);
  }
}


// The original pastels for four of the six lateral scenes.
// Local coordinates follow the fall of each field towards its architrave.
const Greek=study('GREECE',690,3), Indian=study('INDIA',690,3);
const Atlantean=study('ATLANTIS',690,2.8), Lemurian=study('LEMURIA',1010,2.1);
function panel(x,y,X,Y,w,h,angle) {
  const a=angle*PI/180, s=sin(a), c=cos(a), i=x-X, j=y-Y;
  return [(c*i+s*j)/w,(-s*i+c*j)/h];
}
function epochs(c,x,y,n) {
  const h=abs(x);
  if(y<.07 && y>-.507 && x>.106 && x<.769) {
    const [i,j]=panel(x,y,.405,-.191,.223,.144,-168);
    const u=343+341*i,v=225+223*j;
    const m=ease(1.15,.8,hypot(i,j)+n*.035)*ease(.998,.736,abs(i))*ease(1,.59,abs(j));
    lay(c,Greek,u,v,m,.53,.45,.45);
  }
  if(y>.091 && y<.86 && x<-.108 && x>-.86) {
    const [i,j]=panel(x,y,-.478,.482,.294,.231,36);
    const u=298+252*i, v=187+209*j;
    const m=ease(-.846,-.595,i)*ease(1,.45,i)*ease(1,.48,j)*ease(0,24,v)*
            ease(1.18,.79,hypot(i,j)+n*.037);
    lay(c,Indian,u,v,m,.25,.73,.396);
  }
  if(h>.478 && y<.435 && y>-.413) {
    if(x>0) {
      const [i,j]=panel(x,y,.774,.004,.346,.228,-99);
      const u=352+249*i,v=223+228*j;
      const m=ease(1.046,.676,hypot(i,j)+n*.053)*ease(.977,.752,abs(j))*ease(1,.72,abs(i));
      lay(c,Atlantean,u,v,m,.44,.55,.47);
    } else {
      const [i,j]=panel(x,y,-.772,.006,.361,.237,93);
      const u=227+221*i,v=181+167*j;
      const m=ease(1.06,.699,hypot(i,j)+n*.048)*ease(.96,.626,abs(j))*ease(.91,.60,abs(i));
      lay(c,Lemurian,u,v,m,.48,.53,.39);
    }
  }
}
// Two scenes survive here as line transcriptions. Build a separate ground
// and pigment under each. Spread hatching along the narrow axis of the
// source strokes to keep grouped values without a black-and-white pattern.
function ink(key,w,r) {
  const source=new Plate(key,w);
  return {source, wash:coat(source,r,.7), broad:coat(source,12,8)};
}

// The Persian and Egyptian studies in this edition are line drawings.
// A limited-palette underpainting follows their contours before selective
// transfer of the line work. Retain different widths and uneven pressure.
class Glazes {
  constructor(h,w=862) {
    this.w=w*2; this.h=2*h;
    this.rgba=new Float32Array(this.w*this.h*4);
  }
  mark(rgb,density,knots) {
    const color=[rgb>>16,(rgb>>8)&255,rgb&255], data=this.rgba;
    for(let k=1;k<knots.length;k++) {
      const a=knots[k-1], b=knots[k], n=max(1,Math.ceil(hypot(b[0]-a[0],b[1]-a[1])));
      const A=knots[max(0,k-2)], B=knots[min(knots.length-1,k+1)];
      for(let j=0;j<n;j++) {
        const t=j/n;
        function curve(i) {
          return mix(a[i],b[i],t*t*(3-2*t))+
            .5*t*(1-t)*((b[i]-A[i])*(1-t)-(B[i]-a[i])*t);
        }
        const x=2*curve(0),y=2*curve(1),r=max(2,2*curve(2));
        const pressure=min(1,density*2.8/r);
        const x0=max(0,floor(x-r)),x1=min(this.w,x+r), y0=max(0,floor(y-r)),y1=min(this.h,y+r);
        for(let v=y0;v<y1;v++) for(let u=x0;u<x1;u++) {
          const dist=((u-x)**2+(v-y)**2)/(r*r);
          if(dist>=1) continue;
          const weight=pressure*(1-dist)*(1-.33*dist),p=4*(v*this.w+u);
          data[p  ]=mix(data[p  ],color[0],weight);
          data[p+1]=mix(data[p+1],color[1],weight);
          data[p+2]=mix(data[p+2],color[2],weight);
          data[p+3]=mix(data[p+3],255,weight);
        }
      }
    }
  }
  over(c,u,v,strength=1) {
    const x=floor(u*2),y=floor(v*2);
    if(x<0||x>=this.w-1||y<0||y>=this.h-1)return;
    const p=4*(y*this.w+x),q=p+4*this.w,d=this.rgba;
    const a=2*u-x, b=2*v-y;
    const z=(1-a)*(1-b), j=a*(1-b), k=(1-a)*b, l=a*b;
    const f=1-strength*(d[p+3]*z+d[p+7]*j+d[q+3]*k+d[q+7]*l)/255;
    for(let t=0;t<3;t++)
      c[t]=f*c[t]+strength*(d[p+t]*z+d[p+4+t]*j+d[q+t]*k+d[q+4+t]*l);
  }
}
function egyptGround() {
  const g=new Glazes(543), s=(...a)=>g.mark(...a);
  // Stream under the golden face, pyramid and the Sphinx.
  s(0x64304a,2,[[12,295,2],[50,343,81],[110,426,81],[214,478,64],
    [382,419,61],[498,376,38],[685,400,23],[778,381,27],[810,333,1]]);
  s(0xac4628,.93,[[32,421,4],[96,462,24],[206,499,44],[342,455,26],[579,387,2]]);
  s(0x391935,.81,[[92,370,4],[141,319,68],[197,333,23],[146,361,16],[137,303,21],[191,278,1]]);
  s(0x644356,.96,[[66,297,3],[83,281,27],[129,269,37],[203,244,6]]);
  s(0xf7dc83,1.43,[[119,216,21],[186,260,83],[227,336,52],[220,393,64],[192,424,8]]);
  s(0x923828,1.93,[[123,225,3],[188,216,27],[236,290,4],[268,338,5],[252,351,4],
    [235,353,3],[256,361,3],[244,367,2],[257,372,2],[244,376,2],[235,398,8],[210,398,2]]);
  s(0x4e2535,1.79,[[183,281,1],[216,286,13],[232,282,10],[204,295,2]]);
  s(0x993a30,1.12,[[197,365,1],[239,375,5],[250,374,3]]);
  for(let i=0;i<6;i++)
    s(0xe8be72,1.7,[[443-20*i,284+i*20,5],[465,283+i*20,16],[489+22*i,285+i*20,4]]);
  s(0x374754,2.01,[[295,299,2],[440,191,33],[497,102,58],[527,115,67],[553,195,50],[569,260,13]]);
  s(0x803e39,1.32,[[359,256,4],[448,221,31],[491,156,41],[530,187,28],[545,232,6]]);
  s(0xf2b266,1.95,[[467,94,6],[491,84,37],[490,124,38],[525,189,33],[506,278,1]]);
  s(0x6a3530,2,[[471,104,3],[486,110,4],[497,102,7],[512,101,2]]);
  s(0xfeecae,1.35,[[759,14,1],[612,77,11],[742,55,8],[577,111,7],[744,86,3]]);
  s(0x25273e,1.75,[[590,323,3],[624,289,20],[663,247,21],[681,266,1]]);
  s(0xfac475,1.43,[[652,267,2],[666,252,13],[673,258,1]]);
  for(const [x,y] of [[618,169],[585,219],[528,275],[689,255],[773,211],[758,309],[657,344]]) {
    s(0xeee4b5,1.64,[[x-38,y-14,1],[x-7,y+5,11],[x+8,y+7,7],[x+47,y-12,2]]);
    s(0xb15d41,1.24,[[x-5,y-14,3],[x+3,y+5,12],[x+12,y+25,1]]);
  }
  return g;
}
function persiaGround() {
  const g=new Glazes(714), s=(...a)=>g.mark(...a);
  // Solar rays and the raised Persian face.
  for (let i=0;i<14;i++){
    const phi=-2.4+i*.163;
    const p=(d,r)=>[225+cos(phi)*d,393+sin(phi)*d,r];
    s(0xffcb62,.71,[p(32,4),p(194,11+i%6),p(422,2)]);
  }
  s(0xb56335,.95,[[73,462,5],[134,310,89],[217,347,43],[239,415,16],[181,500,35],[266,583,2]]);
  s(0xfde2a2,1.84,[[147,341,4],[172,340,67],[241,384,44],[283,424,40],[255,480,65],[332,509,13]]);
  s(0x87412c,1.48,[[120,297,1],[194,344,16],[270,391,6],[316,420,6],[302,435,8],
    [315,446,6],[299,453,4],[310,468,3],[300,481,8],[323,493,4],[331,517,1]]);
  s(0x402c43,1.78,[[213,347,4],[243,362,17],[273,383,4],[232,365,3]]);
  s(0xb36631,.78,[[217,391,2],[241,464,18],[311,510,10],[356,529,2]]);
  s(0x67322a,.95,[[183,347,3],[201,413,11],[224,439,3]]);
  s(0xffedb3,1.94,[[190,308,3],[222,328,20],[306,308,8],[378,268,3]]);
  s(0xffe08c,1.71,[[210,351,3],[312,324,9],[380,276,3]]);
  // Confronting hosts. The pale wing is deliberately held across the dark.
  s(0x5b3341,1.49,[[359,173,4],[471,154,75],[553,198,119],[682,273,57],[729,317,4]]);
  for(const [x,y] of [[400,116],[476,152],[536,139],[510,215],[559,248],[618,235],[647,278]]) {
    s(0x30233a,1.94,[[x-36,y+24,1],[x,y+11,14],[x+16,y+49,13],[x+61,y+69,4]]);
    s(0x38233b,1.87,[[x-7,y+14,2],[x+13,y-15,14],[x+71,y-52,2]]);
    s(0xbe7941,.82,[[x-2,y-12,4],[x,y-3,8],[x+5,y+5,2]]);
  }
  s(0xffeeb2,1.95,[[245,211,2],[330,64,31],[370,158,32],[367,238,22],[426,245,39],[464,221,3]]);
  s(0xf8e4a1,1.85,[[320,198,4],[346,211,19],[383,253,18],[368,311,10],[321,404,3]]);
  s(0xa98a54,1.39,[[332,198,3],[360,209,8],[381,223,4]]);
  s(0xfbedca,1.51,[[327,201,1],[308,155,16],[338,59,13],[362,116,1]]);
  return g;
}
const oldEgypt=egyptGround(), oldPersia=persiaGround();

const Egypt=ink('EGYPT',862,1.4), Persia=ink('PERSIA',862,4.9);
function tonal(c,plate,u,v,strength,ink) {
  const d=level(plate.source.read(u,v))/255;
  const medium=level(plate.wash.read(u,v))/255;
  const broad=level(plate.broad.read(u,v))/255;
  const density=(1-broad)*.45+(1-medium)*.46+(1-d)*.09;
  tint(c,ink,clamp(strength*(density*1.15+.06*(1-d))));
  return density;
}
function egyptian(c,x,y,n) {
  const [i,j]=panel(x,y,-.409,-.182,.229,.151,178);
  if(abs(i)>1 || abs(j)>1) return;
  const u=431+429*i,v=274+270*j;
  const fade=ease(1,.74,abs(i))*ease(.98,.65,abs(j))*
    ease(1.11,.72,hypot(i,j)+n*.051);
  if(fade<=0) return;
  const ground=ramp(v+n*39,[
    [0,82,127,99],[112,223,168,86],[248,249,210,107],[441,206,124,66],[528,110,47,52]
  ]);
  // The bent serpent under the stepped pyramid; the face and rays of the
  // thinker at left; the Sphinx rising from the steps, winged souls at right.
  const serpent=gauss((v-424-66*sin(u*.007))/(48-19*i),i*.3);
  tint(ground,[161,50,47],serpent*.88);
  tint(ground,[255,227,139],gauss((u-205)/83,(v-341)/105));
  const beam=abs(sin(atan2(u-153,v+120)*25));
  tint(ground,[253,225,139],ease(.49,.12,beam)*ease(239,92,v)*ease(266,146,u)*.8);
  tint(ground,[68,74,77],gauss((u-91)/77,(v-319)/111)*.91);
  tint(ground,[120,65,42],gauss((u-514)/106,(v-139)/126)*.96);
  tint(ground,[235,173,82],gauss((u-489)/52,(v-111)/66));
  tint(ground,[210,219,159],gauss((u-684)/115,(v-219)/123)*.81);
  tint(ground,[133,58,66],gauss((u-673)/123,(v-81)/45)*.78);
  tint(ground,[195,128,60],gauss((u-458)/110,(v-330)/52));
  oldEgypt.over(ground,u,v,.66);
  tonal(ground,Egypt,u,v,.77,[60,37,50]);
  tint(c,ground,fade*.97);
}
function persian(c,x,y,n) {
  const [i,j]=panel(x,y,.499,.463,.239,.212,-9);
  if(abs(i)>1 || abs(j)>1) return;
  const u=431+429*i, v=357+356*j;
  const fade=ease(1,.779,abs(i))*ease(1,.783,abs(j))*ease(1.1,.726,hypot(i,j)+n*.07);
  if(fade<=0) return;
  const ground=ramp(v+u*.25+n*78,[
    [0,184,61,47],[232,240,160,79],[407,254,220,139],[635,219,125,70],[908,166,49,64]
  ]);
  const rays=.62+.32*cos(41*atan2(v-384,u-221));
  tint(ground,[255,232,150],gauss((u-231)/226,(v-336)/264)*rays);
  tint(ground,[242,207,121],gauss((u-244)/104,(v-438)/119));
  tint(ground,[35,37,53],gauss((u-541)/159,(v-247)/131)*.71);
  const lightBird=gauss((u-386)/68,(v-220)/83);
  tint(ground,[255,244,173],lightBird);
  oldPersia.over(ground,u,v,.65);
  tonal(ground,Persia,u,v,.78,[49,28,41]);
  tint(ground,[251,217,142],lightBird*.41);
  tint(c,ground,fade);
}


// Broad unifying sweeps, then short passages in the eye, temple and I A O.
// Coordinates are on a projected 860-unit diameter. No second printed
// outline is overlaid on the oil-stick drawings.
function colourGround() {
  const g=new Glazes(860), s=(...a)=>g.mark(...a);
  s(0xc65033,.43,[[115,510,4],[289,468,51],[458,477,56],[626,455,33],[758,501,9]]);
  s(0xffce6c,.71,[[131,363,2],[333,422,52],[439,436,67],[537,417,45],[695,380,6]]);
  for(const d of [-1,1]) {
    const sym=(colour,density,knots)=>s(colour,density,knots.map(([x,y,r])=>[430+d*x,y,r]));
    sym(0x38536f,.67,[[353,326,2],[287,217,42],[184,115,61],[6,46,4]]);
    sym(0x406e68,.86,[[387,451,4],[319,269,54],[233,212,68],[171,158,17],[136,117,3]]);
    sym(0x779057,.49,[[354,393,4],[262,305,51],[186,287,25],[127,321,9]]);
    sym(0xe6ae55,.56,[[91,418,3],[203,380,33],[339,358,53],[382,394,29],[371,446,6]]);
    sym(0xe7be61,.62,[[238,411,3],[309,492,28],[343,520,49],[321,588,34],[266,636,3]]);
    sym(0xdc8247,.57,[[18,531,1],[147,488,29],[224,524,48],[312,518,43],[361,448,3]]);
    sym(0xb6393e,.49,[[0,590,4],[87,546,66],[172,521,58],[245,533,3]]);
    sym(0xd35c37,.63,[[239,565,5],[192,604,48],[174,688,78],[221,737,36],[239,723,2]]);
    sym(0xa53748,.63,[[77,524,2],[108,574,53],[149,692,83],[151,774,44],[126,811,4]]);
    sym(0x67314c,.47,[[18,517,6],[47,575,44],[78,684,43],[95,789,61],[69,838,12]]);
    sym(0x754062,.49,[[17,682,3],[74,787,48],[49,850,54]]);
    sym(0xdea968,.48,[[130,518,5],[77,510,43],[58,545,33],[63,575,3]]);
    sym(0xb6534d,.65,[[29,454,3],[63,500,52],[54,562,22],[93,601,3]]);
    sym(0xd28f56,.42,[[99,259,4],[159,232,46],[226,200,50],[281,199,3]]);
  }
  return g;
}
function colourFinishes() {
  const g=new Glazes(860), s=(...a)=>g.mark(...a);
  for(const d of [-1,1]) {
    const sym=(colour,density,knots)=>s(colour,density,knots.map(([x,y,r])=>[430+d*x,y,r]));
    // The meeting of light and sound. The eyes in the original are full
    // almond forms, and the inner curled ears face the central stream.
    sym(0x344676,.85,[[31,254,1],[66,239,16],[86,234,21],[127,226,10],[136,224,2]]);
    sym(0x1e294f,1.98,[[49,247,1],[64,232,7],[73,228,5],[98,238,4],[123,241,1]]);
    sym(0xeee1ad,1.31,[[52,244,1],[66,239,7],[76,238,9],[98,241,5],[123,241,1]]);
    sym(0x2c3553,1.61,[[62,240,2],[70,233,5],[77,239,8],[72,244,2]]);
    sym(0x201e37,1.8,[[64,243,1],[68,235,4],[67,242,3],[62,244,1]]);
    sym(0xf4dda4,1.98,[[68,234,1],[72,232,2.4],[77,236,1]]);
    sym(0x233452,1.15,[[54,245,1],[69,244,3],[98,245,2],[119,241,1]]);
    sym(0xf8a55c,.85,[[37,255,1],[66,249,3],[89,248,3],[139,245,1]]);
    for(let i=0;i<7;i++)
      sym(0x55364c,.89,[[66+6*i,246-i*.32,1],[69+6*i,248-i*.19,1.2],[82+5.1*i,251-i*.24,.5]]);
    sym(0xb83e43,1.81,[[42,191,1],[26,201,8],[19,216,9],[22,229,8],[29,227,6],[33,215,1]]);
    sym(0xf29f77,1.56,[[41,187,1],[26,194,5],[18,208,6],[15,221,5],[22,230,4],[29,225,1]]);
    sym(0x892e45,1.86,[[39,195,1],[29,204,3],[24,217,4],[25,222,2],[31,217,1]]);
    sym(0xdc8654,1.54,[[32,202,1],[35,209,4],[35,220,4],[30,225,1]]);
    for(let k=0;k<4;k++) {
      const i=4-k;
      sym(0x5f4062,.95,[[34,224-7*i,1],[46+i,225-i*6,2.4],[62+i*3,231-i*5,2.3],[72+i,229-5*i,1]]);
      sym(0xede7c9,1.3,[[31,223-7*i,1],[46+i,222-i*6,3.3],[62+i*3,228-i*5,3],[72+i,227-5*i,1]]);
    }
    // White-to-gold beams oblique to the winged Elohim.
    sym(0xfdbc5d,.71,[[50,46,1],[98,80,6],[178,125,4],[241,139,1]]);
    sym(0xfade9a,.83,[[14,56,2],[43,78,4],[116,140,3],[183,160,1]]);
    // Flow red into the triangle, leaving its central opening untouched.
    sym(0xa63e37,.96,[[6,388,2],[53,348,7],[103,289,7],[102,270,5],[75,261,1]]);
    sym(0xd49a4e,.64,[[25,392,1],[94,329,8],[155,285,12],[243,277,1]]);
    sym(0xdf8948,.33,[[318,353,5],[295,425,39],[251,493,61],[154,482,8]]);
    // In the eastern motif the flaming eye arc grows into a pair of
    // clasping hands. The seven dancers rise between the hands.
    sym(0x522931,.67,[[2,469,4],[25,475,18],[53,485,8],[82,514,1]]);
    sym(0xe98b48,.62,[[2,486,2],[21,493,4],[48,488,1]]);
    sym(0xf4a962,.68,[[60,520,2],[49,559,7],[31,579,9],[6,588,6]]);
    sym(0x63344c,.73,[[4,600,2],[25,595,7],[51,576,8],[67,546,1]]);
    sym(0x864161,.48,[[14,596,4],[49,612,8],[85,657,17],[127,683,1]]);
    for(let k=0;k<3;k++)
      sym(0xfabe88,.98,[[38,574+4*k,1],[23,578+4*k,3],[13,584+4*k,2],[5,584+4*k,1]]);
    sym(0x773856,.64,[[13,687,3],[58,672,11],[89,648,4],[105,615,1]]);
    sym(0xd87653,.42,[[21,688,2],[63,721,14],[71,788,13],[86,825,4]]);
    sym(0xb9554c,.52,[[58,668,3],[122,688,16],[160,744,21],[206,729,1]]);
  }
  // Veins of warmth crossing the seven and twelve, with a cool answer.
  s(0xf7c481,.43,[[382,630,1],[435,663,14],[460,688,15],[403,715,6],[362,752,1]]);
  s(0x67648e,.38,[[503,631,1],[471,680,8],[464,735,6],[467,818,1]]);
  return g;
}
const warmGround=colourGround(), mainFinish=colourFinishes();

const spectrum=[
  [-1.09,61,45,87],[-.902,94,73,112],[-.722,69,89,122],[-.528,47,102,108],
  [-.372,75,118,83],[-.204,141,144,79],[-.097,211,166,70],[.013,248,201,103],
  [.151,227,128,69],[.296,197,65,51],[.493,179,44,56],[.706,156,54,76],
  [.951,101,52,88],[1.21,80,62,106]
];
function major(x,y,t,grain) {
  // The horizon rises in the west, curling down either side of the warm
  // eastern field. Follow the turns on Steiner's painted interior model.
  const s=abs(x), bell=exp(-(((s-.552)*5.7)**2));
  const g=noise(x*4.,y*4.3), n=noise(x*13+g,y*13+g);
  const u=s+.037*sin(5*y+2*s)+.028*g+.016*n;
  const v=y+.092*sin(s*8.7+.65)*sin(y*4)+.092*g+.034*n;
  const z=.16+.84*ease(-.021,.437,y);
  const sweep=t-.056*sin(10*u)*ease(.19,.68,v)+.019*g;
  const bend=1.92*z*ease(.11,.821,u+.134*ease(.539,.995,y))*ease(.614,1.116,sweep);
  const band=v-.038+.07*s+.054*bell+.079*ease(.74,.28,s)*ease(.05,.74,v)-bend;
  const curving=sin(34*band+u*14+noise(u*11,v*9));
  const c=ramp(band+.019*curving+.014*noise(u*39,band*71),spectrum);
  const tooth=18*noise(u*51,band*179)+12*noise(x*37,y*47)+8*curving;
  add(c,tooth);
  const X=x+.0039*n+.0031*noise(x*38,y*33)+.0012*noise(x*178,y*201);
  const Y=y+.0057*noise(x*16,y*17)+.0045*noise(x*40,y*38)+.0013*noise(x*163,y*207);
  const amber=gauss((s-.703)/.202,(v+.005)/.292);
  tint(c,[244,196,94],.86*amber);
  const eastWind=gauss((s-.363)/.21,(v-.343)/.215);
  tint(c,[196,63,54],.6*eastWind);
  warmGround.over(c,430+429*X,430+429*Y,.72);
  if(y<-.018) creation(c,X,Y,t,n);
  epochs(c,X,Y,n);
  if(x<-.104 && y<.097) egyptian(c,X,Y,n);
  if(x>.155 && y>.041) persian(c,X,Y,n);
  // On the eastern axis the three-part motif rises clear of the arched
  // return. Compensate along meridians before transferring the hands, etc.
  const lift=ease(0,.093,y)*ease(.401,.138,s);
  const elevation=Y*(1+.24*lift), eastX=X*(1+.079*lift);
  if(y>=0 && s<.265) letters(c,eastX,elevation);
  mainFinish.over(c,430+429*eastX,430+429*elevation,.63);
  brush(c,x,y,u,band,grain);
  return c;
}


function paint(title, project) {
  console.time(title);
  const pixels=Buffer.alloc(size*size*3);
  let p=0;
  for(let i=0;i<size;i++) {
    const y=(i+.5-size*.5)/(.499*size);
    for(let j=0;j<size;j++,p+=3) {
      const x=(j+.5-size*.5)/(.499*size), t=sqrt(x*x+y*y);
      if(t>1.024)continue;
      const c=project(x,y,t,hatch(p));
      for(let k=0;k<3;k++) pixels[p+k]=min(255,max(0,c[k]+.5));
    }
  }
  fs.writeFileSync(path.join(work,title+'.rgb'),pixels);
  console.timeEnd(title);
}
paint('major',major);
paint('minor',minor);

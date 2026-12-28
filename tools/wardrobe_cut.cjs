/* Objects for the Mirror room. All parts are modelled here in centimetres.
 * node tools/wardrobe_cut.cjs <temporary directory>, then wardrobe_pack.gd.
 */
const fs = require("fs"), path = require("path");
const out = process.argv[2];
if (!out) throw Error("Pass a temporary output directory");
fs.mkdirSync(out,{recursive:true});
const {PI,abs,exp,sin,cos,sqrt,sign,min,max,pow,floor,ceil,acos,atan2}=Math, TAU=2*PI;
const clamp=(a,l=0,h=1)=>max(l,min(a,h)),mix=(a,b,t)=>a+(b-a)*t;
const plus=(a,b)=>a.map((v,i)=>v+b[i]),sub=(a,b)=>a.map((v,i)=>v-b[i]);
const mul=(a,t)=>a.map(v=>v*t),dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0);
const norm=a=>mul(a,1/(sqrt(dot(a,a))||1)),lerp=(a,b,t)=>plus(a,mul(sub(b,a),t));
const cross=([x,y,z],[u,v,w])=>[y*w-z*v,z*u-x*w,x*v-y*u];
const X=[1,0,0],Y=[0,1,0],Z=[0,0,1],O=[0,0,0],sides=[-1,1];
function cat(p,t){
 let i=clamp(floor(t),0,p.length-2);t=clamp(t-i);
 let a=p[max(i-1,0)],b=p[i],c=p[i+1],d=p[min(i+2,p.length-1)];
 return b.map((x,j)=>x+.5*t*((c[j]-a[j])+t*(2*a[j]-5*x+4*c[j]-d[j]+t*(-a[j]+3*x-3*c[j]+d[j]))));
}
// Monotone profile, each row [height, half-width, z-centre, half-depth, x-centre].
function at(rows,y){
 let i=0;while(i<rows.length-2&&rows[i+1][0]<y)i++;
 let p=rows[i],q=rows[i+1];return lerp(p,q,clamp((y-p[0])/(q[0]-p[0])));
}
function smooth(l,h,t){let f=clamp((t-l)/(h-l));return f*f*(3-2*f)}
function bell(x,w=1){return exp(-x*x/(w*w))}
function color(c){
 if(Array.isArray(c))return c;
 return c.match(/\w\w/g).map(v=>parseInt(v,16)/255);
}
const tint=(c,k)=>mul(color(c),k).map(v=>clamp(v));
const blend=(a,b,t)=>lerp(color(a),color(b),t);
const optic=(metal,rough)=>[metal,rough];
const porcelain=optic(.09,.281),enamel=optic(.236,.368),alloy=optic(.759,.274);
const brushed=optic(5,.363),glass=optic(3,.224),tread=optic(.055,.736),felt=optic(4,.952);
const light=w=>[2,w],gold="d5b57f",brass="aa794b",silver="d3d7da",ink="232931",black="111b23";
const pearl="f5f1e4",cool="a8f2ed",warm="ffe2a1",lagoon="229693",aqua="54dacc",smoke="2f4550";
const V=["Pearl","Graphite","Celadon","Champagne"];
const evalAt=(v,...args)=>typeof v==="function"?v(...args):v;
const powS=(x,p)=>sign(x)*pow(abs(x),p);
const rotY=a=>([x,y,z])=>[x*cos(a)+z*sin(a),y,z*cos(a)-x*sin(a)];
for(const [k,label] of V.entries()){
 const p=[],n=[],cols=[],uv=[],indices=[],weights=[],bones=[],boneIndex={};
 const bone=(name,parent,origin)=>{boneIndex[name]=bones.length;bones.push([name,parent?boneIndex[parent]:-1,...origin]);};
 const root="Root",core="Chassis",head="Crown",optic="Focus",gimbal="Gimbal",drive="Drive",keel="Keel",halo="Halo";
 const heights=[119,109,128,129],eyes=[136,136,131,129];
 const anchor=h=>[0,h,0];
 bone(root,null,O);
 bone(core,root,anchor(heights[k]));
 bone(head,core,anchor(eyes[k]));
 bone(optic,head,[0,eyes[k],[23,20,23,16][k]]);
 bone(gimbal,core,anchor([93,86,108,129][k]));
 bone(drive,k===1?root:core,anchor([80,29,104,129][k]));
 bone(keel,k===1?root:core,anchor([84,72,115,129][k]));
 bone(halo,core,anchor([127,104,121,129][k]));
 for(let s of sides){
  let fin=[[13.6*s,155,-8.13],[32*s,137,-4],[8*s,149,-3],[30.7*s,129,0]][k];
  bone("Fin"+s,head,fin);
  bone("Tip"+s,"Fin"+s,plus(fin,[[3*s,10,-3],[0,3,0],[10*s,13,-4],[0,0,0]][k]));
  bone("Petal"+s,core,[[20*s,112,-1.4],[25*s,105,0],[21*s,121,-2],[12*s,117,-1]][k]);
  bone("Spark"+s,optic,[[0,136,30],[11*s,136,24],[8.6*s,131,26],[0,129,24]][k]);
 }
 function bind(w){
  if(typeof w==="string")return [boneIndex[w],1,0,0,0,0,0,0];
  let r=[];for(let i=0;i<w.length;i+=2){r.push(boneIndex[w[i]],w[i+1])}
  while(r.length<8)r.push(0);
  return r;
 }
 function skin(a,b,t){t=clamp(t);return [a,1-t,b,t]}
 function grid(U,V,point,col,material,bindTo,wrap=false,flip=false){
  let base=p.length,W=wrap?U:U+1;
  for(let j=0;j<=V;j++) for(let i=0;i<W;i++){
   let u=i/U,v=j/V,pt=point(u,v);
   p.push(pt);n.push(O.slice());cols.push(color(evalAt(col,u,v,pt)));uv.push(evalAt(material,u,v,pt));weights.push(bind(evalAt(bindTo,u,v,pt)));
  }
  function tri(i,j,k){
   if(flip)[j,k]=[k,j];
   let t=cross(sub(p[j],p[i]),sub(p[k],p[i]));
   for(let q of [i,j,k])n[q]=plus(n[q],t);
   indices.push(i,j,k);
  }
  for(let j=0;j<V;j++)for(let i=0;i<U;i++){
   let a=base+j*W+i,b=base+j*W+(i+1)%W;
   tri(a,b,a+W);tri(a+W,b,b+W);
  }
 }
 function loft(rows,col,material,binding,N=32,steps=1,change=null){
  grid(N,(rows.length-1)*steps,(u,v)=>{
   let [y,w,z,d,x=0]=cat(rows,v*(rows.length-1));
   let pt=[x+abs(w)*sin(TAU*u),y,z+abs(d)*cos(TAU*u)];
   return change?change(pt,u,v):pt;
  },col,material,binding,true);
 }
 function ellipse(center,r,col,m,b,N=12,M=8,rotate=null){
  grid(N,M,(u,v)=>{
   let a=TAU*u,t=(v-.5)*(PI-.003),pt=[sin(a)*cos(t)*r[0],sin(t)*r[1],cos(a)*cos(t)*r[2]];
   return plus(center,rotate?rotate(pt):pt);
  },col,m,b,true);
 }
 function sweep(points,r,col,m,b,N=8,steps=3,flat=1,axis=Z){
  let V=(points.length-1)*steps;
  let rings=[];
  for(let j=0;j<=V;j++){
   let t=j/steps,o=cat(points,t),forward=norm(sub(cat(points,t+.012),cat(points,t-.012)));
   let side=norm(cross(forward,abs(dot(forward,axis))>.985?X:axis));
   let up=norm(cross(side,forward));
   rings.push([o,side,up,evalAt(r,j/V,o)]);
  }
  grid(N,V,(u,v)=>{
   let [o,x,z,d]=rings[Math.round(v*V)];
   return plus(o,plus(mul(x,sin(TAU*u)*d),mul(z,cos(TAU*u)*d*flat)));
  },col,m,b,true);
 }
 const rotZ=a=>([x,y,z])=>[x*cos(a)-y*sin(a),y*cos(a)+x*sin(a),z];
 const rotX=a=>([x,y,z])=>[x,y*cos(a)-z*sin(a),y*sin(a)+z*cos(a)];
 const tr=(p,off)=>p.map(q=>plus(q,off));


 function shell(o,r,dye,finish,joint,power=.66,N=40,M=23,rotate=null,vertical=power){
  grid(N,M,(u,v)=>{
   let a=TAU*u,t=(v-.5)*(PI-.00002);
   let f=powS(cos(t),vertical),pt=[powS(sin(a),power)*f*r[0],powS(sin(t),vertical)*r[1],powS(cos(a),power)*f*r[2]];
   return plus(o,rotate?rotate(pt):pt);
  },dye,finish,joint,true);
 }
 // Turn a radial section, [axial offset, radius], about any axis.
 function lathe(o,axis,section,dye,finish,joint,N=48,depth=1){
  let y=norm(axis),x=norm(cross(y,abs(y[2])>.99?mul(Y,-1):Z)),z=cross(x,y);
  grid(N,section.length-1,(u,v)=>{
   let [a,b]=section[Math.round(v*(section.length-1))],t=TAU*u;
   return plus(o,plus(mul(y,a),plus(mul(x,b*sin(t)),mul(z,b*depth*cos(t)))));
  },dye,finish,joint,true);
 }
 function disk(o,axis,r,h,c,m,b,N=40,fillet=.123){
  let q=min(r*fillet,h*.375);
  lathe(o,axis,[[-h/2,.009],[-h/2,r-q],[-h/2+.42*q,r-.22*q],[-h/2+q,r],[h/2-q,r],[h/2-q*.33,r-q*.24],[h/2,r-q],[h/2,.009]],c,m,b,N);
 }
 function ring(o,axis,r,t,c,m,b,N=48,D=1,width=1){
  let profile=[];for(let i=0;i<=8;i++){let a=TAU*i/8;profile.push([sin(a)*t*width,r+cos(a)*t]);}
  lathe(o,axis,profile,c,m,b,N,D);
 }
 function arc(o,axis,r,t,a,b,c,m,joint,steps=24){
  let y=norm(axis),x=norm(cross(y,abs(y[2])>.99?mul(Y,-1):Z)),z=cross(x,y);
  let pts=Array.from({length:steps+1},(_,i)=>{
   let theta=mix(a,b,i/steps);return plus(o,plus(mul(x,r*sin(theta)),mul(z,r*cos(theta))));
  });
  sweep(pts,t,c,m,joint,7,1,1,axis);
  for(let i of [0,steps])ellipse(pts[i],[t,t,t],c,m,joint,7,4);
 }
 function rivets(o,r,count,bolt,c,m,joint,phase=0){
  for(let j=0;j<count;j++){
   let a=TAU*j/count+phase;ellipse(plus(o,[r*sin(a),r*cos(a),0]),[bolt,bolt,bolt*.56],c,m,joint,8,6);
  }
 }
 function cornerVane(path,width,depth,dye,finish,joint,grain=Z,N=16,M=21){
  let axes=[];
  for(let i=0;i<=M;i++){
   let t=i/M*(path.length-1),point=cat(path,t);
   let tangent=norm(sub(cat(path,t+.012),cat(path,t-.012)));
   let x=norm(cross(tangent,grain)),z=cross(x,tangent);
   axes.push([point,x,z]);
  }
  grid(N,M,(u,v)=>{
   let [o,x,z]=axes[Math.round(v*M)];
   return plus(o,plus(mul(x,evalAt(width,v)*sin(TAU*u)),mul(z,evalAt(depth,v)*cos(TAU*u))));
  },dye,finish,joint,true);
 }
 const edge=(t,p=.71)=>pow(max(.0001,sin(t*PI)),p);
 const ramp=(base,shade,low=.28)=>((u,v)=>blend(shade,base,smooth(0,low,v)));
 const lightArc=(o,r,a,b,col,joint)=>arc(o,Z,r,.31,a,b,col,light(1.06),joint);
 const glint=(o,w,h,d,j)=>ellipse(o,[w,h,d],"f9f5e7",light(.806),j,17,9,rotZ(.37));
 function shellBand(o,rx,ry,rz,expo,thickness,dye,m,b){
  let pts=[];for(let i=0;i<=64;i++){
   let a=TAU*i/64;
   pts.push(plus(o,[rx*powS(sin(a),expo),ry*powS(cos(a),expo),rz*pow(cos(a),2)]));
  }
  sweep(pts,thickness,dye,m,b,8,1);
 }
 function seam(points,tone,width,joint,direction=Z){
  sweep(points,width,tone,brushed,joint,7,3,.72,direction);
 }

 if(k===0){
  // Pearl. A free-floating lens with two hinged porcelain sails. The dark
  // lacquer between shells is left visible at the joints and acoustic slots.
  const shellShadow="b5ac9b",lens="112f39",sea="437e7f";
  loft([[107,8,0,8],[108,15,.03,14],[111,21,.41,19],[116,26,.572,22],
    [123,29.5,.55,24.37],[132,31.233,.16,25.68],[142,30.5,0,25.56],
    [151,27.01,-.82,23.247],[158,21.711,-1.296,19.274],[163,13.631,-1.856,12.819],[165.714,.063,-2.24,.08]],
    (u,v)=>tint(pearl,.83+.17*smooth(.04,.51,v)),porcelain,head,64,3);
  // Nested spherical optic. A stopped iris and an offset lens are animated
  // independently from the rim, exposing the satin copper recess below.
  for(let [z,r,h,dye,m] of [[18.246,22.978,4.373,"cfbd9e",porcelain],[20.597,22.312,3.621,gold,alloy],
    [22.287,21.834,3.12,ink,enamel],[23.37,20.917,2.453,sea,alloy],[24.53,20.366,2.155,black,glass]]){
   disk([0,136,z],Z,r,h,dye,m,head,72,.047);
  }
  ring([0,136,25.114],Z,20.316,.394,"f3deb9",alloy,head,76);
  ring([0,136,25.391],Z,19.889,.197,cool,light(.426),head,76);
  rivets([0,136,24.037],21.394,8,.385,silver,alloy,head,PI/8);
  ellipse([0,136,25.042],[20.015,20.015,4.181],
   (u,v,[x,y,z])=>blend("091720","315461",.16+.53*smooth(-13,17,y-136)),glass,head,56,40);
  arc([0,136,27.402],Z,16.659,.241,.343,2.031,"78b2bf",light(.479),head);
  arc([0,136,27.302],Z,16.715,.253,3.42,4.217,"64909b",light(.394),head);
  arc([0,136,27.625],Z,15.213,.14,3.643,4.886,"3a6b70",enamel,head);
  const pupil="Spark1";
  disk([0,136,28.728],Z,11.537,1.851,"164751",glass,optic,60);
  disk([0,136,29.718],Z,10.64,.613,"10373f",glass,optic,56);
  ring([0,136,30.127],Z,10.75,.256,lagoon,alloy,optic,60);
  for(let j=0;j<20;j++){
   let a=TAU*j/20;
   ellipse([9.825*sin(a),136+9.825*cos(a),30.059],[.206,.66,.197],tint(aqua,.527+.159*(j%3)),glass,optic,7,5,rotZ(-a-.248));
  }
  ellipse([0,136,30.036],[9.443,9.443,1.42],lens,glass,pupil,48,28);
  ring([0,136,31.186],Z,7.735,.748,aqua,light(1.607),pupil,56);
  ring([0,136,31.367],Z,6.78,.296,cool,light(1.72),pupil,56);
  ellipse([0,136,31.013],[6.699,6.699,1.267],"05141b",glass,pupil,44,29);
  glint([2.698,139.315,31.978],1.713,1.429,.32,pupil);
  glint([.313,141.361,31.82],.535,.459,.173,pupil);
  glint([-4.271,133.713,31.984],.679,.573,.261,pupil);
  for(let s of sides){
   let a="Fin"+s,f="Petal"+s;
   let path=[[12.484*s,151.829,-8.061],[14.251*s,157.39,-10.811],[18.982*s,164.397,-12.929],[22.583*s,171.923,-15.308],[21.366*s,178.578,-18.481]];
   let hinge=[14.43*s,155.749,-9.863];
   disk(hinge,[s,0,0],5.563,5.803,ink,enamel,a);
   disk(plus(hinge,[s*2.8,0,0]),[s,0,0],4.164,1.599,gold,alloy,a);
   cornerVane(path,t=>6.595*edge(t,.544),t=>3.309*edge(t,.754),pearl,porcelain,a);
   let inset=path.map(([x,y,z],i)=>[x,y+(i===0?1.17:0),z+2.65*edge(i/4,.815)]);
   cornerVane(inset,t=>4.287*edge(t,.764),t=>.979*edge(t,.737),gold,alloy,a);
   cornerVane(inset.map(([x,y,z])=>[x,y,z+.166]),t=>3.418*edge(t,.883),t=>1.039*edge(t,.783),"e1a16c",enamel,a);
   sweep(inset.slice(1,4).map(p=>plus(p,[0,0,1.223])),.246,warm,light(1.284),a);
   // Gimbal pivots with their own radial surround.
   let pivot=[s*29.582,135,-2.156],axis=[s,0,0];
   disk(pivot,axis,9.822,3.682,"747a75",alloy,head);
   disk(plus(pivot,[s*1.699,0,0]),axis,8.417,1.919,pearl,porcelain,head);
   disk(plus(pivot,[s*2.778,0,0]),axis,5.158,1.277,gold,alloy,head);
   ring(plus(pivot,[s*3.536,0,0]),axis,3.858,.296,"917443",alloy,head);
   disk(plus(pivot,[s*3.713,0,0]),axis,1.924,1.05,cool,light(1.264),head,27);
   // Pearlescent steering paddles fold against the fuselage in a seat.
   let petal=[[18.731*s,114.921,-1.882],[25.513*s,110.467,-.343],[29.25*s,104.748,2.828],[33.113*s,98.652,4.392],[35.137*s,93.246,4.017]];
   ellipse(petal[0],[5.978,5.59,5.613],ink,enamel,f,20,14);
   cornerVane(petal,t=>4.63*edge(t,.63),t=>8.422*edge(t,.797),pearl,porcelain,f,Z,24);
   let trim=petal.map(([x,y,z],i)=>[x+s*.319,y,z+7.284*edge(i/4,.672)]);
   cornerVane(trim,t=>1.73*edge(t,.803),t=>1.648*edge(t,.73),gold,alloy,f);
   ring([s*5.59,149.929,-21.997],Z,3.531,.63,gold,alloy,head,26);
  }
  // Rear inspection hatch and cooling grille.
  disk([0,135,-23.092],mul(Z,-1),14.812,4.296,ink,enamel,head,56);
  disk([0,135,-25.27],mul(Z,-1),13.194,1.271,"d8d4c4",porcelain,head,56);
  ring([0,135,-26.023],Z,12.372,.296,gold,alloy,head,48);
  for(let i=-3;i<=3;i++){
   shell([i*2.146,135,-26.029],[.531,7.48-.32*i*i,.395],ink,enamel,head,.546,12,10);
  }
  disk([0,110.189,0],Y,17.832,4.354,black,enamel,core);
  ring([0,108.383,0],Y,17.164,.678,gold,alloy,core);
  ring([0,106.874,0],Y,16.512,.553,cool,light(1.212),core);
  loft([[79.576,3,.279,3],[81.699,9.871,.172,9.281],[85.652,15.436,0,14.696],[91.96,19.216,0,18.235],
   [99.286,21.039,0,19.681],[103.981,19.092,0,18.81],[106.158,15.57,0,15.163]],ramp(pearl,"a69c86",.39),porcelain,core,48,3);
  for(let j=0;j<3;j++)ring([0,103.074-j*.949,0],Y,20.293+j*.249,.243,gold,alloy,core,48,.959);
  disk([0,94.392,18.751],Z,4.736,1.899,gold,alloy,core);
  disk([0,94.392,19.771],Z,3.637,.922,black,enamel,core);
  disk([0,94.392,20.112],Z,1.938,.931,cool,light(1.261),core);
  disk([0,82.157,0],Y,11.672,4.42,smoke,alloy,core);
  ring([0,79.234,0],Y,10.861,.536,gold,alloy,drive);
  disk([0,79.171,0],Y,9.436,1.552,aqua,light(1.44),drive);
  for(let i=0;i<3;i++)arc([0,76.339,0],Y,9.44,.413,i*TAU/3+.121,(i+1)*TAU/3-.121,cool,light(1.218),drive);
 }

 if(k===1){
  // Graphite, a low-slung single-wheel instrument with a gimballed monitor.
  const coal="333a42",steel="7d8589",rim="b7b7ac",apricot="ffba6a",copper="cd844e";
  const axis=X,hub=anchor(29);
  lathe(hub,axis,[[-13.98,15.963],[-14.077,22.412],[-12.34,26.19],[-9.42,28.357],
   [-4.19,28.918],[4.19,28.918],[9.42,28.357],[12.34,26.19],[14.077,22.412],[13.98,15.963]],"202326",tread,drive,64);
  for(let j=0;j<38;j++){
   let a=(j+.5)*TAU/38;
   let center=plus(hub,[0,28.733*cos(a),28.733*sin(a)]);
   for(let s of sides){
    let r=rotX(a);
    shell(plus(center,r([s*5.034,-.22,s*.244])),[4.837,.443,1.394],"303336",tread,drive,.55,10,7,
     v=>r(rotY(s*.237)(v)));
   }
  }
  for(let s of sides){
   let dir=[s,0,0],cx=x=>plus(hub,[x*s,0,0]);
   disk(cx(11.494),dir,18.429,5.366,"62696b",brushed,drive);
   disk(cx(14.41),dir,16.522,.968,ink,enamel,drive);
   ring(cx(14.856),axis,15.251,.627,copper,alloy,drive);
   for(let j=0;j<8;j++){
    let a=TAU*j/8;
    shell(plus(cx(15.426),[0,11.073*cos(a),11.073*sin(a)]),[.542,3.039,1.287],steel,alloy,drive,.536,11,8,rotX(a-.177));
   }
   disk(cx(15.191),dir,8.2,2.924,black,enamel,keel);
   // Twin vertical suspension blades retract into the lower shell.
   let strut=[[16.139*s,28.56,.62],[17.119*s,38.466,-3.741],[16.943*s,61.424,-3.928],[13.623*s,72.804,-.58]];
   sweep(strut,t=>4.18+1.142*t,steel,alloy,keel,12,3,1.434,Z);
   sweep(strut.map(([x,y,z])=>[x+s*4.111,y,z]),.839,copper,alloy,keel);
   disk(cx(18.979),dir,6.273,2.387,coal,brushed,keel);
   disk(cx(20.463),dir,4.342,1.603,rim,alloy,keel);
   disk(cx(21.37),dir,2.418,1.024,apricot,light(1.419),keel,24);
  }
  shell([0,68.475,-4.739],[21.991,9.661,17.736],coal,brushed,keel,.423,36,20);
  for(let y of [69.121,73.947,78.37]){
   disk(anchor(y),Y,16.112,3.677,black,enamel,core);
   ring(anchor(y+1.876),Y,14.475,1.051,steel,alloy,core);
  }
  shell([0,95.217,-2.588],[27.978,18.809,18.617],coal,enamel,core,.592,44,28);
  shell([0,99.187,-2.589],[27.356,14.546,19.407],steel,brushed,core,.449);
  shell([0,97.013,15.421],[22.569,13.426,5.276],ink,brushed,core,.431,40,22);
  shell([0,97.04,19.549],[19.317,9.509,1.811],"525b5e",brushed,core,.346,37,17);
  shell([0,97.151,21.169],[17.813,8.325,1.134],black,enamel,core,.394,37,18);
  for(let j=-2;j<3;j++){
   shell([0,96.722+j*2.446,22.432],[11.976-abs(j)*.247,.513,.623],"565e61",alloy,core,.614,21,8);
  }
  for(let s of sides){
   for(let i=0;i<3;i++)ellipse([s*14.549,93.437+i*3.438,22.046],[.711,.607,.593],i===2?apricot:"9fa299",i===2?light(1.327):alloy,core,10,5);
   let f="Petal"+s;
   shell([28.482*s,98.548,-.506],[6.019,13.932,14.453],black,tread,f,.53,32,18);
   shell([31.358*s,98.64,-1.079],[5.236,12.015,12.893],rim,brushed,f,.421,32,17);
   for(let i=-1;i<=1;i++){
    shell([36.577*s,98.633+i*3.657,-.481],[.446,1.066,7.139],ink,enamel,f,.637,19,13);
   }
   shell([30.327*s,98.161,12.838],[2.364,8.227,.741],copper,enamel,f,.492,22,14);
   for(let i=0;i<2;i++)shell([30.296*s,96.411+i*3.581,13.678],[1.426,.42,.297],apricot,light(1.586),f,.836,12,7);
  }
  shell([0,97.439,-19.283],[20.21,13.558,3.714],coal,enamel,core,.347);
  for(let j=-2;j<=2;j++)shell([0,97.231+j*3.893,-22.861],[15.153-abs(j)*.544,1.086,.727],black,enamel,core,.526,23,8);
  disk([0,113,0],Y,14.151,9.7,black,tread,core);
  ring([0,113.7,0],Y,13.552,.867,apricot,light(1.117),core);
  // Continuous satin rim, impact shield and a blue-black curved display.
  shell([0,136,-1.451],[34.846,21.446,19.791],"393e48",brushed,head,.473,52,36);
  shell([0,136,2.436],[35.386,21.909,16.931],rim,brushed,head,.443,52,36);
  shell([0,136,8.423],[34.983,21.207,13.016],coal,enamel,head,.444,52,32);
  shell([0,136,15.938],[32.75,19.241,6.513],brass,alloy,head,.43,52,32);
  shell([0,136,17.079],[32.055,18.684,6.61],"181e23",enamel,head,.42,52,32);
  shell([0,136,18.333],[30.573,17.179,6.741],
   (u,v,[x,y,z])=>blend("0e161e","344455",.104+.515*smooth(128,154,y)),glass,head,.451,60,34);
  // A living pair of rounded columns behind the protective bezel.
  for(let s of sides){
   let lit="Spark"+s;
   shell([10.675*s,136.917,25.101],[3.287,7.025,.731],"f49e4e",light(1.261),lit,.872,21,24);
   shell([10.675*s,136.917,25.471],[2.412,6.345,.544],"ffe7a7",light(1.561),lit,.894,19,24);
   for(let j=0;j<3;j++)shell([s*(18.354+j*1.533),129.223,24.952],[.392,1.42-j*.332,.192],copper,light(.626),head,.699,8,8,rotZ(-.34));
   let ear="Fin"+s,dir=[s,0,0],o=[s*34.166,137.133,-3.461];
   disk(o,dir,10.639,4.726,ink,enamel,ear);
   disk(plus(o,[s*2.174,0,0]),dir,9.959,2.069,steel,brushed,ear);
   ring(plus(o,[s*3.344,0,0]),dir,8.208,.54,copper,alloy,ear);
   disk(plus(o,[s*3.471,0,0]),dir,6.841,1.591,coal,alloy,ear);
   disk(plus(o,[s*4.271,0,0]),dir,2.813,.596,apricot,light(.956),ear);
   let mast="Tip"+s,end=[(34.126-2.007*s)*s,166.719+4*s,-8.631];
   sweep([[35.129*s,145.024,-5.442],[35.617*s,155.674,-6.783],end],t=>1.487-.689*t,steel,brushed,mast,12,4);
   ellipse(end,[2.351,2.481,2.337],ink,enamel,mast,18,12);
   ring(end,Y,2.12,.412,apricot,light(1.378),mast,18);
  }
  shell([0,136,-20.637],[25.794,13.343,2.468],black,enamel,head,.47);
  for(let j=-6;j<=6;j++)shell([j*3.583,136,-23.181],[.844,8.627-.118*j*j,.48],steel,brushed,head,.835,14,10,rotZ(.145));
  shell([0,155.416,-5.246],[17.11,1.717,6.037],ink,tread,head,.362,29,14);
  shell([0,157.008,-5.467],[11.957,.886,2.124],copper,enamel,head,.477,22,9);
 }

 if(k===2){
  // Celadon. Tufted moss felt, stitched edging, curved leaf antennae and a
  // floating tail of little ceramic seeds. The teardrop is a single body.
  const sage="72a493",pine="365e5a",fern="497667",mint="acd0ac",cream="ede8cb",lime="d5ef9b";
  let state=6312;
  const dice=()=>((state=(state*1664525+1013904223)>>>0)/4294967296);
  let bellshape=[[86.841,.108,-4.211,.166],[90.288,12.641,-5.717,10.18],
   [97.008,22.028,-4.117,18.834],[108.172,29.31,-2.664,24.594],
   [122.047,31.83,-1.76,26.224],[134.379,30.554,-.447,25.289],[145.116,25.168,-.952,21.465],
   [152.901,15.758,-1.714,14.373],[156.189,.08,-2.21,.1]];
  const surface=(u,v)=>{
   let [y,w,z,d]=cat(bellshape,v*(bellshape.length-1));
   return [abs(w)*sin(TAU*u),y,z+abs(d)*cos(TAU*u)];
  };
  grid(66,38,surface,(u,v)=>blend(fern,sage,smooth(.05,.62,v)),felt,core,true);
  // Tuft strips are real silhouette geometry. Shorter fibres are shaded from
  // the rest coordinates so the pile doesn't swim as the model moves.
  function tuft(o,d,side,r,l,dye,b){
   let i=p.length,j=bind(b),nn=norm(d);
   let tip=plus(o,mul(d,l)),left=plus(o,mul(side,r)),right=sub(o,mul(side,r));
   p.push(left,right,tip);
   for(let f=0;f<3;f++){n.push(nn.slice());uv.push(felt);cols.push(tint(dye,f===2?1.17:.975));weights.push(j)}
   indices.push(i,i+1,i+2,i+1,i,i+2);
  }
  for(let j=0;j<6100;j++){
   let u=dice(),v=.041+.905*dice(),a=u*TAU;
   let pt=surface(u,v),tangent=[cos(a),0,-sin(a)];
   let d=norm(cross(tangent,sub(surface(u,v+.006),surface(u,v-.006))));
   let q=norm(plus(mul(d,.89),[.159*sin(j),-.616+.174*sin(j*.17),.22*cos(j)]));
   let side=norm(plus(tangent,[0,dice()-.5,0]));
   tuft(sub(pt,mul(d,.144)),q,side,.131+dice()*.105,.396+dice()*.876,
    tint(blend(fern,sage,smooth(.05,.62,v)),.793+.196*dice()),core);
  }
  // Soft lower gusset, little seams and a single brass clasp.
  ellipse([0,106.35,14.73],[19.218,15.517,8.436],cream,felt,core,44,23,rotX(-.128));
  for(let i=-2;i<=2;i++){
   ellipse([i*3.167,104.793,22.814-abs(i)*.236],[.577,1.277,.446],"b6b597",felt,core,9,6,rotZ(i*.169));
  }
  disk([0,115.415,21.723],Z,2.877,2.614,"b59352",alloy,core,24);
  disk([0,115.415,23.172],Z,1.842,.724,lime,light(1.379),core,24);
  // The oval instrument window is inset into a pale rolled piping.
  shell([0,131,17.164],[24.803,17.993,9.9],mint,felt,head,.914,52,36);
  shell([0,131,20.209],[22.591,15.77,8.135],pine,enamel,head,.887,52,34);
  shell([0,131,22.603],[21.4,14.583,6.784],
   (u,v,[x,y,z])=>blend("0c2728","2c514a",.273+.51*smooth(125,144,y)),glass,head,.893,52,33);
  for(let s of sides){
   let spark="Spark"+s;
   ellipse([8.312*s,132.716,28.92],[3.682,3.978,1.617],"dcecb2",light(1.128),spark,25,15);
   ellipse([8.006*s,133.191,30.294],[2.131,2.352,.57],"fbf5d0",light(1.479),spark,21,12);
   for(let j=0;j<3;j++){
    let rx=11.269+j*1.835;
    ellipse([rx*s,126.72+j*.51,28.272-j*.479],[.452,.629,.421],"8ec981",light(.873),head,10,8,rotZ(-s*.471));
   }
   let fin="Fin"+s;
   // Left leaf bends at the tip, right one rises upright. Each is two-jointed.
   let leaf=s===1?[[7.209,146.418,-2.1],[10.192,155.374,-2.916],[15.467,164.621,-4.776],[24.381,176.844,-6.445],[26.101,186.987,-10.711]]:
    [[-7.3,146.438,-2.1],[-9.649,156.923,-4.611],[-17.76,164.334,-7.685],[-29.566,164.477,-9.238],[-35.78,157.949,-8.982]];
   let joint=(u,v)=>skin(fin,"Tip"+s,smooth(.317,.811,v));
   cornerVane(leaf,t=>10.53*edge(t,.736),t=>4.814*edge(t,.710),
    (u,v)=>blend(pine,sage,.135+.72*v),felt,joint,Z,30,28);
   let inset=leaf.map(([x,y,z],i)=>[x,y,z+3.327*edge(i/4,.675)]);
   cornerVane(inset,t=>7.915*edge(t,.884),t=>2.381*edge(t,.799),
    (u,v)=>blend(mint,lime,.358*v),felt,joint,Z,25,23);
   sweep(inset.map(([x,y,z],i)=>[x,y,z+2.471*edge(i/4,.775)]),t=>.446*edge(t,.416),cream,felt,joint,7,6);
   for(let j=0;j<6;j++){
    let a=.255+.092*j,o=cat(leaf,4*a),vec=norm(sub(cat(leaf,4*a+.05),cat(leaf,4*a-.05))),crossing=norm(cross(vec,Z));
    for(let side of sides){
     let q=plus(o,plus(mul(crossing,side*5.59*edge(a)),[0,0,4.731*edge(a)]));
     sweep([plus(q,mul(vec,-.713)),plus(q,mul(vec,.749))],.184,cream,felt,joint(0,a),6,1);
    }
   }
   // Woven side fins. No arms or working fingers.
   let petal="Petal"+s;
   let vein=[[23.151*s,128.446,-1.673],[32.458*s,122.228,-2.518],[35.729*s,111.033,-5.138],[32.16*s,101.937,-7.613]];
   cornerVane(vein,t=>5.438*edge(t,.593),t=>13.782*edge(t,.776),fern,felt,petal,Z,26,20);
   for(let i=0;i<3;i++){
    let line=vein.map(([x,y,z])=>[x+s*(2.231+i*1.277),y+2.232*i,z+(i-1)*5.281]);
    cornerVane(line,t=>2.674*edge(t,.542),t=>4.845*edge(t,.875),[sage,mint,sage][i],felt,petal);
   }
   // A dark, hand-stitched seam follows the back, with visible knots.
   let trace=[];
   for(let j=0;j<26;j++){
    let v=.076+j*.033;
    let u=.5+s*(.084+.072*sin(v*PI));
    let point=surface(u,v),pt=plus(point,[s*-.433,0,-.364]);
    trace.push(pt);
    if(j%2===0)ellipse(pt,[.477,.933,.524],"b0c099",felt,core,7,5,rotZ(s*.376));
   }
   seam(trace,pine,.209,core);
  }
  for(let j=-1;j<=1;j++){
   let q=[[j*3.17,100,-11.227],[j*6.432,94.539,-22.1],[j*9.163,87.96,-25.214],[j*12.04,82.981,-21.711]];
   cornerVane(q,t=>4.921*edge(t,.73),t=>4.945*edge(t,.719),j?fern:mint,felt,keel);
   ellipse([j*12.04,83.217,-21.417],[1.124,1.292,1.11],gold,alloy,keel,12,8);
  }
  for(let j=0;j<3;j++){
   let r=[.977,1.264,.753][j];
   ellipse([3*j-3,81.864-3.419*j,-7.173],[r,r,r],lime,light(1.047),drive,14,10);
  }
 }

 if(k===3){
  // Champagne is a clockwork astronomical instrument. The outer meridian
  // carries a freely turning equatorial circle around a dark enamel orb.
  const o=anchor(129),midnight="193b4c",bronze="967247",champ="edcf94",peacock="1f6576";
  const center=[0,129,0];
  ellipse(o,[22.945,22.945,22.945],(u,v)=>blend(midnight,peacock,.29+.36*sin(PI*v)),glass,core,68,44);
  // Sector cuts in the enamel, with radial lines like a finely turned globe.
  for(let j=0;j<7;j++){
   let a=TAU*j/7;
   let axis=[sin(a),0,cos(a)];
   ring(o,axis,22.977,.154,bronze,alloy,core,58);
  }
  for(let j=-2;j<=2;j++){
   let y=j*7.223,r=sqrt(22.907**2-y*y);
   ring(plus(o,[0,y,0]),Y,r,.242,gold,alloy,core);
  }
  for(let s of sides){
   lathe(plus(o,[0,17.086*s,0]),[0,s,0],[[-2.941,15.522],[0,15.619],[2.117,13.167],[3.354,10.484],[4.365,7.117],[4.862,1.273]],"ceb582",brushed,core,52);
   ring(plus(o,[0,17.191*s,0]),Y,15.723,.348,champ,alloy,core);
  }
  // A segmented brass bezel surrounds a moving luminous crystal.
  for(let [z,r,h,dye,m] of [[18,16.676,4.862,bronze,brushed],[20.429,15.873,2.311,champ,alloy],
   [21.819,14.513,1.241,ink,enamel],[23.469,13.174,2.906,"19252c",brushed]]){
   disk([0,129,z],Z,r,h,dye,m,head,58);
  }
  ring([0,129,22.352],Z,14.559,.472,gold,alloy,head,60);
  for(let j=0;j<12;j++){
   let a=TAU*j/12;
   arc([0,129,24.981],Z,12.782,.699,a+.033,a+.457,j%3===0?champ:gold,alloy,head,7);
  }
  disk([0,129,24.823],Z,11.857,1.457,midnight,glass,head,48);
  for(let j=0;j<10;j++){
   let a=TAU*j/10;
   shell([8.71*sin(a),129+8.71*cos(a),25.55],[1.183,2.652,.322],j%2?"977043":gold,alloy,optic,.747,10,7,rotZ(-a-.452));
  }
  let jewel="Spark1";
  ring([0,129,25.799],Z,6.447,.527,warm,light(1.286),jewel,47);
  ellipse([0,129,25.626],[5.773,5.773,3.291],(u,v)=>blend("e4994b","fff1b8",.493+.311*sin(PI*v)),light(1.451),jewel,35,21);
  glint([2.116,131.568,28.536],1.38,.97,.417,jewel);
  // The rear cover is made of concentric fine ribs around a winding ratchet.
  disk([0,129,-20.756],mul(Z,-1),13.624,4.167,gold,brushed,core,54);
  disk([0,129,-23.141],mul(Z,-1),11.707,1.144,midnight,glass,core,48);
  for(let r of [4,6.417,8.205,9.051])ring([0,129,-23.739],Z,r,.237,bronze,alloy,core,43);
  for(let j=0;j<8;j++){
   let a=TAU*j/8;
   shell([6.716*sin(a),129+6.716*cos(a),-24.166],[.349,4.103,.424],champ,alloy,core,.743,10,7,rotZ(-a));
  }
  // Broad outside arc, crown, base and pivot journals.
  lathe(o,Z,[[-2.417,36.873],[-2.756,37.329],[-2.756,39.898],[-2.417,40.302],
   [2.452,40.302],[2.796,39.898],[2.796,37.329],[2.452,36.873],[-2.417,36.873]],
   (u,v)=>blend(bronze,champ,.42+.384*sin(u*20)),brushed,halo,104);
  ring(o,Z,40.18,.687,champ,alloy,halo,94);
  ring(o,Z,36.701,.514,gold,alloy,halo,94);
  for(let j=0;j<72;j++){
   let a=TAU*j/72,major=j%6===0,r=38.476;
   shell([r*sin(a),129+r*cos(a),2.827],[major?.409:.188,major?1.512:.753,.174],major?warm:"704925",major?light(.991):enamel,halo,.707,8,5,rotZ(-a));
  }
  for(let s of sides){
   let axis=[s,0,0];
   disk([s*31.078,129,0],axis,3.947,17.041,bronze,alloy,core,26);
   let q="Fin"+s;
   for(let [x,r,h,c,m] of [[24.418,6.419,3.381,champ,brushed],[28.603,4.842,1.946,ink,enamel],[38.611,5.934,4.873,gold,alloy],
    [41.836,4.622,2.931,midnight,enamel],[43.707,2.517,1.87,warm,light(1.094)]]){
    disk([x*s,129,0],axis,r,h,c,m,q,32);
   }
  }
  // Tilted nested hoops have separate pivots and their own counterweights.
  for(let j=0;j<2;j++){
   let r=j?29.431:33.336,part=j?gimbal:drive;
   let a=j?.983:-.637,axis=rotX(a)(Z);
   ring(o,axis,r,1.314,j?champ:bronze,alloy,part,90,1,1.68);
   ring(o,axis,r-1.583,.249,j?"7dd8df":warm,light(.813),part,82);
   for(let t of [0,PI]){
    let pos=plus(o,rotX(a)([r*sin(t),r*cos(t),0]));
    ellipse(pos,[3.241,3.241,3.241],champ,alloy,part,18,13);
    ring(pos,axis,3.098,.414,midnight,enamel,part,21);
   }
  }
  for(let [y,r,h,c,m] of [[170.286,6.217,3.016,champ,alloy],[172.414,4.879,1.572,midnight,enamel],
    [173.817,3.926,2.393,bronze,brushed],[87.35,7.763,3.279,gold,brushed],[84.951,6.529,2.475,midnight,enamel],[83.102,5.671,1.753,champ,alloy]]){
   disk(anchor(y),Y,r,h,c,m,halo,38);
  }
  ellipse(anchor(177.099),[3.293,3.311,3.287],peacock,glass,halo,24,18);
  ring(anchor(177.411),Y,3.291,.213,warm,light(1.283),halo,29);
  lathe([0,78,0],Y,[[-8,.069],[-4.14,2.336],[.104,4.161],[2.871,4.69],[4.761,3.268]],champ,alloy,keel,24);
  ellipse(anchor(69.703),[1.473,1.79,1.471],warm,light(1.514),keel,15,8);
 }
 const data={label,bones,p:p.flat(),n:n.map(norm).flat(),indices,cols:cols.flat(),uv:uv.flat(),weights:weights.flat()};
 for(let key of ["p","n","cols","uv","weights","indices"]){
  if(data[key].some(v=>!Number.isFinite(v)))throw Error(label+": invalid "+key);
  if(key!=="indices")data[key]=data[key].map(v=>Math.round(v*1e5)/1e5);
 }
 fs.writeFileSync(path.join(out,"device_"+k+".json"),JSON.stringify(data));
 console.log(label,p.length,"vertices",indices.length/3,"triangles");
}

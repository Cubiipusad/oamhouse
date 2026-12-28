/* C1. Custom patterns in centimetres. Each sample has an explicit cut, colour
 * channel and articulated skin. Use node tools/wardrobe_folds.cjs <temporary
 * directory>, then pack the meshes using tools/wardrobe_folds.gd. No modelling
 * tools or JavaScript are required by the game.
 */
"use strict";
const fs=require("fs"),path=require("path");
const out=process.argv[2];
if(!out)throw Error("Supply a temporary directory");
fs.mkdirSync(out,{recursive:true});
const {sin,cos,abs,min,max,pow,exp,sqrt,PI,sign,floor,round}=Math,T=2*PI;
const X=[1,0,0],Y=[0,1,0],Z=[0,0,1],O=[0,0,0],BOTH=[-1,1];
const add=(a,b)=>a.map((n,i)=>n+b[i]),sub=(a,b)=>a.map((n,i)=>n-b[i]);
const mul=(a,t)=>a.map(n=>n*t),mix=(a,b,t)=>a+(b-a)*t,blend=(a,b,t)=>a.map((n,i)=>mix(n,b[i],t));
const dot=([x,y,z],[u,v,w])=>x*u+y*v+z*w,cross=([x,y,z],[u,v,w])=>[y*w-z*v,z*u-x*w,x*v-y*u];
const unit=v=>mul(v,1/(sqrt(dot(v,v))||1)),clamp=(v,l=0,h=1)=>min(h,max(l,v));
const smooth=(a,b,t)=>{let v=clamp((t-a)/(b-a));return v*v*(3-2*v)};
const bell=(t,s=.1)=>exp(-t*t/(s*s)), signed=(x,p)=>sign(x)*pow(abs(x),p);
const evalAt=(fn,...args)=>typeof fn==="function"?fn(...args):fn;
const pins=(a,b,t)=>[a,1-clamp(t),b,clamp(t)];
function cat(points,t) {
 const u=clamp(t)*(points.length-1),i=min(floor(u),points.length-2),f=u-i;
 const a=points[max(0,i-1)],b=points[i],c=points[i+1],d=points[min(i+2,points.length-1)];
 return b.map((v,j)=>v+.5*f*(c[j]-a[j]+f*(2*a[j]-5*v+4*c[j]-d[j]+f*(3*(v-c[j])+d[j]-a[j]))));
}
const garment=0,accent=1,trouser=2,lining=3,trim=4,crystal=5,glint=6,eyes=7,shoe=8,spark=9,amber=10;
const rotY=(a,[x,y,z])=>[cos(a)*x+sin(a)*z,y,cos(a)*z-sin(a)*x];
const grey=t=>[t,t,t],taupe=t=>[t,.968*t,.93*t];
const dye=x=>typeof x==="number"?grey(x):x;
const flute=(phase)=>.86*sin(phase)+.23*sin(2*phase+.2)-.07*sin(3*phase);
const fold=(phase)=>.956+.041*flute(phase)-.073*pow(max(0,-flute(phase)),3);
const turns=(n,fn)=>Array.from({length:n+1},(_,i)=>fn(i/n));

class Cut {
 constructor(label){
  Object.assign(this,{label,p:[],n:[],cols:[],uv:[],weights:[],bones:[],indices:[]});
  this._names={};
 }
 joint(label,parent,origin){
  this._names[label]=this.bones.length;
  this.bones.push([label,parent?this._names[parent]:-1,...origin]);
 }
 point(p,channel,dyeValue,skin,gloss){
  const v=this.p.length;
  this.p.push(p);
  this.n.push([0,0,0]);
  this.cols.push(dye(dyeValue).map(x=>clamp(x)));
  this.uv.push([channel,gloss]);
  if(typeof skin==="string")skin=[skin,1];
  let list=[];
  for(let i=0;i<skin.length;i+=2){
   if(this._names[skin[i]]==null)throw Error("Missing joint "+skin[i]);
   list.push(this._names[skin[i]],skin[i+1]);
  }
  while(list.length<8)list.push(0);
  this.weights.push(list);
  return v;
 }
 tri(i,j,k,flip=false){
  if(flip)[k,j]=[j,k];
  let norm=cross(sub(this.p[j],this.p[i]), sub(this.p[k],this.p[i]));
  for(let t of [i,j,k])this.n[t]=add(this.n[t],norm);
  this.indices.push(i,j,k);
 }
 patch(U,V,sample,channel,tint,binding,{closed=false,flip=false,gloss=.5}={}){
  const base=this.p.length,W=closed?U:U+1;
  for(let j=0;j<=V;j++)for(let i=0;i<W;i++){
   const u=i/U,v=j/V,p=sample(u,v),args=[u,v,p];
   this.point(p,evalAt(channel,...args),evalAt(tint,...args),evalAt(binding,...args),evalAt(gloss,...args));
  }
  for(let j=0;j<V;j++)for(let i=0;i<U;i++){
   const a=base+j*W+i,b=base+j*W+(i+1)%W;
   this.tri(a,b,a+W,flip);
   this.tri(a+W,b,b+W,flip);
  }
 }
 loft(rows,channel,tint,binding,N=40,steps=1,change=p=>p){
  this.patch(N,(rows.length-1)*steps,(u,v)=>{
   const [y,w,d,x=0,z=0]=cat(rows,v);
   return change([x+abs(w)*sin(T*u),y,z+abs(d)*cos(T*u)],u,v);
  },channel,tint,binding,{closed:true});
 }
 ellipsoid(p,r,channel,tint,binding,N=12,M=8,rot=null){
  this.patch(N,M,(u,v)=>{
   let a=u*T,b=(v-.5)*(PI-.003);
   let pos=[r[0]*sin(a)*cos(b),r[1]*sin(b),r[2]*cos(a)*cos(b)];
   return add(p,rot?rot(pos):pos);
  },channel,tint,binding,{closed:true});
 }
 wire(path,radius,channel,tint,binding,N=6,axis=Z){
  const frames=path.map((p,i)=>{
   const tangent=unit(sub(path[min(i+1,path.length-1)],path[max(i-1,0)]));
   const side=unit(cross(tangent,abs(dot(tangent,axis))>.972?(axis===X?Y:X):axis));
   return [p,side,cross(side,tangent)];
  });
  this.patch(N,path.length-1,(u,v)=>{
   const [p,x,y]=frames[round(v*(path.length-1))];
   const r=evalAt(radius,v);
   return add(p,add(mul(x,sin(T*u)*r),mul(y,cos(T*u)*r)));
  },channel,tint,binding,{closed:true});
 }
 path(points,r,channel,tint,binding,steps=3,N=8,axis=Z){
  this.wire(turns((points.length-1)*steps,t=>cat(points,t)),r,channel,tint,binding,N,axis);
 }
 face(coords,channel,tint,binding,centre=O,gloss=.5) {
  const norm=cross(sub(coords[1],coords[0]),sub(coords[2],coords[0]));
  let indices=coords.map((p,i)=>this.point(p,channel,evalAt(tint,i,p),binding,gloss));
  for(let i=2;i<coords.length;i++)this.tri(indices[0],indices[i-1],indices[i],dot(norm,sub(coords[0],centre))<0);
 }
 save(file) {
  const r=x=>round(x*1e5)/1e5;
  this.n=this.n.map(unit);
  for(const k of ["p","n","cols","weights","uv"]){
   this[k]=this[k].flat().map(r);
   if(!this[k].every(Number.isFinite))throw Error("Non-finite "+k+" in "+this.label);
  }
  delete this._names;
  fs.writeFileSync(path.join(out,file+".json"),JSON.stringify(this));
  console.log(this.label,this.p.length/3,"verts",this.indices.length/3,"tris");
 }
}


// Shared rest axis, including the boning for independent coat tails. Replacing
// a crystal never changes the sleeve, hem, leg or sole placement.
function cut(k,label) {
 const c=new Cut(label),b=(a,p,v)=>c.joint(a,p,v);
 const hip=89,knee=48,ankle=8,span=[16.4,17.6,18.65][k],breadth=[1,1.05,1.12][k];
 const arm=s=>"Bicep"+s,fore=s=>"Forearm"+s,hand=s=>"Palm"+s,digit=s=>"Fingers"+s;
 const thigh=s=>"Thigh"+s,shin=s=>"Shin"+s,foot=s=>"Sole"+s,tail=s=>"Train"+s,tip=s=>"Tail"+s;
 const elbow=112,cuff=86,hipWidth=[8.2,8.9,9.44][k],wrist=span+[5.4,5.7,7.6][k],elbowX=span+[4.6,5.2,5.6][k];
 const armCentre=(s,y)=>{
  if(y>=elbow){
   const t=clamp((y-elbow)/(139-elbow));
   return [s*mix(elbowX,span,t),y,mix(-2.4,0,t)];
  }
  const t=clamp((y-cuff)/(elbow-cuff));
  return [s*mix(wrist,elbowX,t),y,mix(2.9,-2.4,t)];
 };

 b("Root",null,O);b("Pelvis","Root",[0,hip,0]);b("Ribs","Pelvis",[0,112,0]);b("Jewel","Ribs",[0,165,0]);
 for(const s of BOTH){
  b(thigh(s),"Pelvis",[s*hipWidth,hip,0]);b(shin(s),thigh(s),[s*hipWidth,knee,0]);b(foot(s),shin(s),[s*hipWidth,ankle,0]);
  b(arm(s),"Ribs",armCentre(s,139));
  b(fore(s),arm(s),armCentre(s,elbow));
  b(hand(s),fore(s),armCentre(s,cuff));b(digit(s),hand(s),[s*wrist,cuff-8,3.7]);
  b(tail(s),"Pelvis",[s*14,98,-1.8]);b(tip(s),tail(s),[s*17,66,-8.5]);
  b("Look"+s,"Jewel",[s*2.5,164.6,7.4]);
  b("Apron"+s,thigh(s),[s*hipWidth,hip,0]);
 }
 const trunk=(u,v,p)=>pins("Pelvis","Ribs",smooth(97,123,p[1]));
 const bindArm=(s,p)=>pins(fore(s),arm(s),smooth(elbow-6,elbow+6,p[1]));
 const bindPant=(s,p)=>{
  let y=p[1];
  if(y>81)return pins(thigh(s),"Pelvis",smooth(82,100,y));
  return pins(shin(s),thigh(s),smooth(knee-8,knee+8,y));
 };
 const bwidth=[14.8,16.5,19.1][k],waist=[10.7,13.63,17.2][k],depth=[10.,10.7,12.6][k];
 const hwidth=2*hipWidth;
 // A simple low-level block pattern shared by the jacket, tunic and sash.
 const profile=[[81,hwidth+2.1,13.463],[93,hwidth+.81,12.65],[102,hwidth*.89,11.37],
    [111,waist,depth*.863],[123,bwidth*.9,depth*.97],[131,bwidth,depth*1.115],
    [137,bwidth+.75,depth*.98],[141,span-.15,depth*.857],[144,11.8,7.72],[145,7.8,6.08]];
 function shape(y){
  let i=0;while(i<profile.length-2&&profile[i+1][0]<y)i++;
  return cat(profile,(i+clamp((y-profile[i][0])/(profile[i+1][0]-profile[i][0])))/(profile.length-1));
 }
 const birch=(a,y,r=0)=>{
  let [_,w,d]=shape(y);
  const q=1.-.289*smooth(109.,86.,y);
  return [(w+r)*signed(sin(a),q),y,(d+r)*signed(cos(a),q)];
 };

 function legs(s){
  const x=hipWidth*s,full=[1,1.11,1.16][k];
  const rows=[
   [9.3,6.24*full,6.91,x,.06],[10.8,6.32*full,6.92,x,.06],
   [19.56,6.21*full,6.95,x,-.09],[34.8,6.12*full,7.09,x,-.16],
   [44.1,6.04*full,6.69,x,.06],[48,6.12*full,6.8,x,.11],
   [51.5,6.41*full,7.13,x,.04],[57.63,6.82*full,7.54,x,.11],
   [69.6,7.42*full,8.16,x,-.03],[80.1,hipWidth*.994,9.46,x,-.42],
   [86.2,hipWidth*.957,10.113,x*.948,-.26],[92.7,hipWidth*.844,9.063,x*.819,-.391],
   [98,hipWidth*.756,7.71,x*.732,-.36],[101.6,hipWidth*.721,7.682,x*.653,.02]];
  function shape(u,v){
   let [y,w,d,x,z]=cat(rows,v),a=T*u;
   let twist=a*4-.052*y*s+.19*cos(.04*y),a1=a-.027*cos(.168*y);
   let pleat=bell(sin(a1),.145)*smooth(95,68,y);
   let wrinkle=.36*sin(y*1.026-cos(a)*1.69)*bell(y-47.61,4.51);
   let r=.32*flute(twist)*(.62+.482*bell(y-88,7))+wrinkle+.45*pleat;
   let lineY=.67*cos(a-.89*s)*smooth(17.,8.,y);
   return [x+signed(sin(a),.93)*(w+r),y+lineY,z+(d+r)*cos(a)];
  }
  const bind=(u,v,p)=>bindPant(s,p);
  c.patch(44,34,shape,trouser,(u,v,p)=>{
   let a=T*u,y=p[1];
   return .949+.033*flute(4*a-.051*y*s)+.031*bell(sin(a),.093)-.141*bell(y-96,5.2)-.106*bell(cos(a),.42)*max(0,-sin(a)*s);
  },bind,{closed:true});
  c.wire(turns(44,u=>shape(u,.008)),.133,trouser,.821,bind,5,Y);
  c.wire(turns(44,u=>shape(u,.028)),.052,trouser,.789,bind,4,Y);
  c.patch(44,1,(u,v)=>blend(shape(u,0),[x,9.76,0],v*.986),trouser,.316,shin(s),{closed:true,flip:true});
  c.wire(turns(26,v=>shape(.25*s,v*.902+.038)),.097,trouser,.72,bind,6,Z);
  // A single seam continues from crease to vamp. Distinguish ankle boots,
  // dark loafers with a keeper and formal trainers with stitched laces.
  const boot=foot(s),blk=k==1?shoe:garment;
  const sole=(a,w,d,xc,zc)=>{
   let toe=.9+.046*cos(a)-.23*pow(max(0,cos(a)),8)*(k==0?1:.34);
   return [xc+w*signed(sin(a),k==0?.901:.815)*toe,0,zc+d*signed(cos(a),.811)];
  };
  const vamp=(u,v)=>{
   const a=T*u;
   const [height,ww,depth,centre]=cat([[.45,5.17,11.62,5.31],[.8,5.5,11.731,5.43],[1.81,5.47,11.844,5.42],[2.446,5.43,11.714,5.38],[3.325,5.28,11.43,5.246],[4.41,5.17,10.561,4.482],[5.43,5.31,9.715,3.77],[7.271,5.261,7.384,1.64],[9.632,4.763,5.173,.313],[14.113,4.419,4.906,0]],v);
   let pt=sole(a,ww*(k==2?1.08:1),depth*(k==2?1.087:1.02),x,centre);
   pt[1]=height+.116*cos(a)+.21*pow(max(0,cos(a)),4);
   return pt;
  };
  c.patch(40,7,(u,v)=>vamp(u,v/3),k===0?trim:shoe,(u,v)=>v>.46?(k==2?.92:.76):.52,boot,{closed:true});
  c.patch(40,14,(u,v)=>vamp(u,(v+.5)/1.5),blk,(u,v)=>.978-.24*bell(v-1,.287),boot,{closed:true});
  c.patch(40,1,(u,v)=>blend(vamp(u,0),[x,.322,5.306],.997*v),shoe,.559,boot,{closed:true,flip:true});
  c.wire(turns(40,u=>vamp(u,.323)),.144,k==2?garment:trim,.952,boot,6,Y);
  if(k==2){
   for(let i=0;i<4;i++){
    let v=.596+i*.04;
    c.wire(turns(14,u=>add(vamp(.099*(2*u-1),v+.018*(u-.5)),[0,.111,.045])),.195,garment,1,boot,6,Y);
   }
  }else{
   const across=(u,v)=>add(vamp((2*u-1)*.157,.598+.075*v),[0,.091,.055]);
   c.patch(22,3,across,blk,.941,boot);
   c.wire(turns(22,u=>across(u,0)),.111,k==1?trim:garment,.926,boot,6,Y);
  }
 }


 let sweepingEdge;
 function jacket(){
  const bodyTone=k===0?garment:accent;
  // A tapered waist with continuous diagonal pleating, a coloured inset on
  // the two wider blocks and a deep gold-lined open stand collar.
  const block=(u,v)=>{
   const a=T*u;
   const y=mix(k==2?94.77-11.41*pow(max(0,cos(a-.191)),4.177):95.26,138.9,v);
   const pleat=flute(16*a+v*6.5)*.326+.196*sin(8*a-v*5.2);
   const p=birch(a,y,.216+pleat+.218*bell(y-94,2.48));
   return blend(p,[0,y,0],.789*smooth(126.2,138.9,y));
  };
  c.patch(80,26,block,bodyTone,(u,v)=>fold(T*16*u+v*6.5)*(.83+.158*sin(PI*v)),trunk,{closed:true});
  c.wire(turns(80,u=>block(u,0)),.221,trim,.89,trunk,6,Y);
  if(k==1){
   c.patch(64,4,(u,v)=>add(block(u,v*.126),[.14*sin(T*u),0,.22*cos(T*u)]),accent,.81,trunk,{closed:true});
   c.wire(turns(64,u=>add(block(u,.126),[.14*sin(T*u),0,.216*cos(T*u)])),.132,accent,.63,trunk,5,Y);
  }
  let path=turns(33,v=>birch(.047,95.401+v*27.87,.639));
  if(k==1)c.wire(path,.101,accent,.763,trunk,6);
  const pleat=(a,v)=>13.*a+2.12*v+.89*sin(a-.6)*v;
  const collar=(u,v)=>{
   const a=T*u;
   const h=mix(129.981+.94*sin(a)+2.63*sin(2.*a),149.612+3.276*sin(a)-2.98*cos(a),v);
   const width=mix(span+1.496,12.423+(.68*k),v)-1.332*sin(v*PI);
   const depth=mix(15.54+k*1.003,9.42+.478*k,v)-.864*sin(v*PI);
   const r=.243*flute(pleat(a,v))+.264*sin(6*a-1.94*v);
   return [(width+r)*sin(a),h,(depth+r)*cos(a)-.092];
  };
  c.patch(95,15,collar,k===0?accent:garment,(u,v)=>fold(pleat(T*u,v))*(.88+.119*v),trunk,{closed:true});
  c.wire(turns(95,u=>collar(u,1)),.227,trim,.947,trunk,7,Y);
  c.wire(turns(95,u=>collar(u,.009)),.135,trim,.889,trunk,6,Y);
  const inside=(u,v)=>{
   let q=collar(u,v);
   const t=.24+.71*(1.-v);
   return add(q,[-t*sin(T*u),.014,-t*cos(T*u)]);
  };
  c.patch(78,7,inside,lining,(u,v)=>.42+.51*v,"Ribs",{closed:true,flip:true});
  c.patch(64,1,(u,v)=>blend(inside(u,0),[0,135.381,0],v*.999),lining,.496,"Ribs",{closed:true});
  // Triangular silk overlay flowing from the pin around the wearer's right shoulder.
  const lapel=(u,v)=>{
   const a=mix(-.697+.114*v,1.269+.743*v,u);
   const edge=mix(.57,1.,smooth(0,.48,u));
   let p=collar(a/T,mix(.021,1.,v)*edge);
   const q=1.289+.439*flute(5.1*T*v+u*6.7)+.841*bell(v-.32,.296);
   p[1]-=2.49*(1.-v)*sin(u*PI);
   return add(p,[q*sin(a),0,q*cos(a)]);
  };
  c.patch(30,29,lapel,k===0?accent:garment,(u,v)=>fold(5.1*T*v+u*6.7),trunk);
  c.wire(turns(30,u=>lapel(u,0)),.151,trim,.998,trunk,6,Y);
  c.wire(turns(30,u=>lapel(u,1)),.144,trim,.968,trunk,6,Y);
  // One spiral is wrapped in a different position for each cut. The burgundy
  // sash is wider at the waist, leaving a shoulder of the dyed fabric showing.
  const sash=(u,v)=>{
   let base=[97.6,96.73,90.88][k];
   let y=mix(base+u*[9.172,17.6,19.31][k]+1.56*sin(PI*u),134.747+3.311*u,v);
   let start=mix([.119,.324,.731][k],[-.621,-.58,-.617][k],v)+.134*cos(v*PI+.785)-.13*sin(v*PI);
   let end=mix([2.251,2.276,2.64][k],[.376,.532,-.077][k],v)+.134*sin(PI*v);
   const a=mix(start,end,u)+.102*sin(PI*v);
   let r=2.161+.546*flute(T*6.133*u-.806*v)+.193*sin(11.1*u+.64*v);
   r-=1.954*smooth(125.,134.,y);
   let p=birch(a,y,r);
   if(y>131.)p=blend(p,add(lapel(0,.54),[0,.24*u,.52]),.74*smooth(128.,139.,y));
   return p;
  };
  sweepingEdge=sash;
  c.patch(49,29,sash,k===0?accent:garment,(u,v)=>fold(T*6.133*u-.61*v)*(.94+.057*sin(v*PI)),trunk);
  for(let j of [0,1]){
   c.wire(turns(29,v=>sash(j,v)),.158,trim,j===0?.98:.89,trunk,6,Z);
   if(j||k===2)c.wire(turns(49,u=>sash(u,j)),.135,trim,.915,trunk,6,Y);
  }
  // A small engine-turned, eight-facet clasp. No lettering or emblem.
  let o=add(lapel(0,.422),[.25,0,1.21]);
  let axis=unit([-.326,.044,1]),hor=unit(cross(Y,axis)),up=cross(axis,hor);
  const med=(rad,z,a)=>add(add(o,mul(axis,z)),add(mul(hor,rad*sin(a)),mul(up,rad*cos(a))));
  c.ellipsoid(o,[2.494,2.516,1.024],trim,.664,"Ribs",32,10,p=>rotY(-.315,p));
  c.wire(turns(48,u=>med(2.136,.994,u*T)),.19,trim,1.,"Ribs",7,Z);
  for(let j=0;j<16;j++){
   let a=T*j/16;
   c.face([med(2.109,1.017,a),med(2.109,1.017,a+T/16),med(0,1.49,0)],trim,
      i=>i===2?.96:(j%2?.872:1.),"Ribs",o);
  }
  c.ellipsoid(med(0,1.46,0),[.294,.294,.226],glint,.911,"Ribs",11,7);
 }


 function train(s){
  const long=s>0, side=s<0;
  let hem=k===2?65:k===1?(long?16:20):(long?10:25);
  const hang=(u,v,p)=>{
   const y=p[1],front=smooth(1.14,10.473,p[2])*smooth(94.,81.,y);
   if(y>88){
    let t=smooth(88,101,y);
    return [tail(s),(1-t)*(1.-front),"Pelvis",t*(1.-front),"Apron"+s,front];
   }
   let t=smooth(49,80,y);
   return [tip(s),(1.-t)*(1.-front),tail(s),t*(1.-front),"Apron"+s,front];
  };
  const skirt=(u,v)=>{
   let t=1.-v;
   let end=hem+21.326*u+10.671*u*u+4.06*sin(6.*u-.48);
   if(k==2)end=hem+4.2*sin(T*.438*u)+8.4*u;
   // The central opening climbs into the jacket. The train continues behind
   // the wearer in overlapping arcs instead of pinching the two legs together.
   let top=mix(k===2?91:93.361,102.284,u)+(long?.137:3.252);
   let y=mix(top,end,t);
   let start=k===2?.918+.621*t:(side?.657+1.477*t+.066*sin(9.*t):.021+.846*t+.38*sin(1.4*t)+1.459*t*t*t-.447*sin(3.*t));
   if(k===1&&long)start=.543+1.644*t-.13*sin(T*t);
   let stop=3.126-.041*t+.049*s;
   let a=s*mix(start,stop,u);
   let w=19.23+(k==2?2.11:0)+pow(t,.74)*(k==2?2.3:10.5)+4.1*bell(t-.494,.224)*(k==2?.12:1);
   let d=16.56+.37*k+5.433*t+3.48*bell(t-.646,.257);
   let pleat=flute(T*(7.18*u+.21*t))*(.391+t*.499);
   let sweep=.632+.268*t+.186*sin(u*PI);
   let r=pleat*sweep;
   let x=(w+r)*sin(a);
   let z=(d+r)*cos(a)-2.7*t;
   if(k!==2)x+=s*t*(4.31*cos(8.311*t+.09)-1.36);
   let pos=[x,y,z];
   if(v>.65){
    let land=birch(a,y,1.791+r);
    if(k!==2&&long){
     if(u<.768)land=sweepingEdge(u/.768,.003);
     else {
      const end=sweepingEdge(1.,.003);
      land=blend(end,birch(mix(2.23,stop,(u-.768)/.232),y,1.791+r),smooth(.768,.82,u));
     }
    }
    pos=blend(pos,land,smooth(.646,1.,v));
   }
   return pos;
  };
  // Two faces separated by the rolled hem. The interior is a warmer satin.
  c.patch(42,k===2?14:35,skirt,k===0&&long?accent:garment,(u,v)=>fold(T*(6.33*u+.28*(1.-v)))*(.91+.085*sin(T*v*.52)),hang,{flip:side});
  const inner=(u,v)=>{
   const p=skirt(u,v);
   return [p[0]*.99,p[1],p[2]*.987];
  };
  c.patch(42,k===2?14:35,inner,lining,(u,v)=>fold(T*(6.33*u+.28*(1.-v)))*.94,hang,{flip:!side});
  let points=turns(42,u=>skirt(u,0));
  c.wire(points,.191,trim,.961,hang,6,Y);
  for(let j of [0,1])c.wire(turns(36,v=>skirt(j,v)),.182,trim,.938,hang,7,X);
  c.wire(turns(35,v=>skirt(.034,v)),.074,trim,.866,hang,5,X);
  if(long){
   for(let i of [0,1,2]){
    c.wire(turns(23,u=>add(skirt(u*.68,.031+.033*i+.11*Math.pow(1.-u,2)),[s*.113,.02,.023])),.104,trim,.924,hang,6,Y);
   }
  }
 }


 function sleeve(s) {
  const puff=[1.,1.07,1.228][k];
  const bind=(u,v,p)=>bindArm(s,p);
  const rs=[
   [85.7,[5.77,6.295,6.61][k],6.497],[91.476,5.74,6.21],
   [102.77,4.426,4.468],[110.6,5.163,5.117],[112.4,5.088,5.337],
   [116.2,4.533,4.86],[125.5,4.949,5.504],[131.3,5.139,5.829],
   [134.5,4.61,5.677],[136.2,3.236,3.328],[137.89,.899,1.002],[137.93,.04,.053]];
  function sleeveProfile(u,v){
   const a=u*T;
   let [y,w,d]=cat(rs,v);
   let [x,_,z]=armCentre(s,y);
   const turn=5.7*a+s*(.096*y+1.022*cos(v*PI)), elbowFolds=sin(.966*y-cos(a)*2.283)*bell(y-112.,4.);
   const drape=bell(y-85.7,8.43);
   let r=.252*flute(turn)+.398*elbowFolds+.616*drape;
   if(k==2)r+=.758*bell(y-99.,6.933);
   if(y>141.9)r*=smooth(143.,141.9,y);
   const extension=(k===0&&s>0?6.3:k==2?1.6:2.65);
   return [x+(w+r)*sin(a)*puff,y-extension*(1.-cos(a))*.5*drape,z+(d+r)*cos(a)*puff-.416*drape];
  }
  c.patch(35,33,sleeveProfile,garment,(u,v,p)=>fold(5.7*u*T+s*(.096*p[1]+1.022*cos(v*PI)))*(.867+.125*sin(v*PI)),bind,{closed:true});
  c.patch(35,5,(u,v)=>{
   let p=sleeveProfile(u,v*.261);
   return add(p,[-.181*sin(u*T),0,-.28*cos(u*T)]);
  },lining,(u,v)=>.82-.4*v,fore(s),{closed:true,flip:true});
  c.wire(turns(35,u=>sleeveProfile(u,0)),.182,trim,.974,fore(s),7,Y);
  if(k==2){
   const knot=(u,v)=>{
    let p=sleeveProfile(u,v*.101);
    return add(p,[sin(T*u)*.364,-.254,cos(T*u)*.458]);
   };
   c.patch(35,5,knot,garment,.946,fore(s),{closed:true});
   c.wire(turns(35,u=>knot(u,.894)),.099,trim,.902,fore(s),6,Y);
  }
  // A folded silk cap bridges sleeve and collar. Its tip folds back on itself.
  {
   const cap=(u,v)=>{
    let a=-T*u;
    let crease=flute(7.41*a+.534*v);
    let point=k===0?2.544:1.127;
    let w=span+.916+(.653*k+6.71)*cos(a)+point*bell(cos(a)-1,.151),d=(8.42+.531*k)*sin(a);
    let y=133.911+(k===0?2.74:4.225)*cos(a)-2.347*sin(a);
    let low=[(w+.19*crease*cos(a))*s,y+.09*crease,d+.243*crease*sin(a)];
    let apex=[s*11.184,142.818+.38*cos(a),.581*sin(a)];
    let q=blend(low,apex,v);
    q[1]+=(1.682+.331*crease)*sin(v*PI);
    q[0]+=s*cos(a)*sin(v*PI)*1.543;
    q[2]+=sin(a)*sin(v*PI)*1.684;
    return q;
   };
   let tone=s>0?accent:garment;
   c.patch(48,14,cap,tone,(u,v)=>fold(T*7.13*u+.74*v),arm(s),{flip:s<0});
   c.wire(turns(48,u=>cap(u,0)),.157,trim,.963,arm(s),6,Y);
  }
 }
 function fingers(s){
  const p0=armCentre(s,cuff);
  const palm=hand(s),tips=digit(s);
  const scale=[.923,.997,1.045][k];
  const pos=(x,y,z)=>add(p0,mul([x*s,y,z],scale));
  const bend=(u,v,p)=>pins(palm,tips,smooth(cuff-5.81,cuff-9.32,p[1]));
  // Elliptical palm tapers into jointed, naturally curled digits. Positive Z
  // is the thumb and the index, with the little finger nearest the wrist seam.
  const rows=[[-9.357,.441,2.274,.264,.47],[-8.05,1.626,3.593,.192,.449],
   [-6.61,1.837,3.612,.115,.21],[-4.36,1.994,3.275,.05,.249],[-2.57,1.914,2.857,0,.106],
   [-1.149,1.843,2.64,0,0],[1.62,2.156,2.946,0,-.441],[6.71,2.511,2.935,0,-.737]];
  c.loft(rows.map(([y,w,d,x,z])=>[cuff+y*scale,w*scale,d*scale,p0[0]+x*s,p0[2]+z*scale]),amber,
   (u,v)=>.946-.36*smooth(.78,1.,v),bend,24,2);
  for(let i=0;i<4;i++){
   const span=[7.12,7.817,7.436,5.832][i],h=[-7.818,-8.14,-7.925,-7.29][i],z=3.021-i*1.706;
   const curl=.96+i*.179;
   let pts=[pos(.09,h+.816,z),pos(.234,h-.46,z+.11),
     pos(.304,h-span*.361,z+.261-.139*i),
     pos(-.164*curl,h-span*.634,z+.441-.251*i),
     pos(-.891*curl,h-span*.883,z+.57-.287*i),
     pos(-1.763*curl,h-span,z+.622-.304*i)];
   let width=[.843,.854,.803,.723][i]*scale;
   c.path(pts,t=>width*(1.-.281*t+.051*cos(t*T*2.93)),amber,(u,v)=>.977-.11*bell(v-.506,.036)-.118*bell(v-.776,.053),bend,3,9,X);
   c.ellipsoid(pts.at(-1),mul([.753,.704,.753],width),amber,.987,tips,9,5);
   c.path([pts[1],pts[2],pts[3]].map(p=>add(p,[.711*s,0,.067])),.056,glint,.65,bend,3,5,Y);
  }
  const thumb=[pos(-.36,-3.26,1.76),pos(-.83,-4.34,3.1),pos(-1.36,-5.7,4.09),pos(-1.92,-7.69,4.75),pos(-2.53,-9.64,4.751)];
  c.path(thumb,t=>scale*(1.573-.749*t),amber,(u,v)=>.951-.141*bell(v-.71,.083),palm,3,11,X);
  c.ellipsoid(thumb[4],mul([.797,.926,.816],scale),amber,.99,palm);
  const bangle=turns(24,u=>pos(2.124*sin(u*T),-.33,2.871*cos(u*T)));
  c.wire(bangle,.171,trim,.938,palm,6,Y);
 }


 function faceted(){
  const centre=[0,165,0],pin="Jewel";
  const peak=[[.25,179.4,-.34],[0,181.81,-1.6],[-1.102,175.399,-4.581]][k];
  const nadir=[[.041,152.01,1.77],[.022,151.19,2.163],[.082,153.899,11.318]][k];
  const width=[7.71,8.37,10.88][k],depth=[7.991,8.89,13.84][k];
  const planes=[[0,.923,1.755,2.814,3.923,5.245],[0,.999,1.895,3.14159,4.389,5.284],[0,.785,1.67,2.55,3.361,4.221,5.417]][k];
  const stones=planes.map((a,i)=>{
   const h=[168.2,168.77,166.59][k]+(i===0?1.865:(i%2?-.732:1.21));
   return [width*sin(a),h,depth*cos(a)];
  });
  const facet=i=>[[1,0,0],[0,1,0],[0,0,1]][i];
  for(let i=0;i<stones.length;i++){
   const p=stones[i],e=stones[(i+1)%stones.length];
   c.face([peak,p,e],crystal,facet,pin,centre,.336+i*.068);
   c.face([nadir,e,p],crystal,facet,pin,centre,-.231-i*.092);
   // Rolled gold bevel with the fine strip of warm light caught inside it.
   for(let [a,b] of [[peak,p],[nadir,p],[p,e]]){
    let d=unit(sub(blend(a,b,.5),centre));
    const r=(i===0||a===p?.148:.119);
    c.wire([a,b],r,trim,.97,pin,6,X);
    c.wire([add(a,mul(d,r*.817)),add(b,mul(d,r*.817))],r*.61,glint,.963,pin,6,X);
   }
  }
  // The same two inset porcelain eyes on every cut, projected onto the
  // actual front facets so the width and separation survive a head swap.
  for(const s of BOTH){
   const a=stones[0],b=stones[s>0?1:stones.length-1];
   const n=unit(cross(sub(a,nadir),sub(b,nadir)));
   const normal=n[2]>0?n:mul(n,-1);
   const point=[s*2.45,164.31,0];
   point[2]=(normal[0]*(a[0]-point[0])+normal[1]*(a[1]-point[1]))/normal[2]+a[2];
   const right=unit(cross(Y,normal)),up=unit(cross(normal,right));
   const tilt=([x,y,z])=>add(add(mul(right,x),mul(up,y)),mul(normal,z));
   c.ellipsoid(add(point,mul(normal,.055)),[.79,1.442,.218],11,1.,"Look"+s,18,12,tilt);
   c.ellipsoid(add(point,mul(normal,.198)),[.597,1.209,.273],eyes,1.,"Look"+s,18,12,tilt);
   // Four hairline stays, curved toward narrow gold anchors inside the empty collar.
   for(const d of BOTH){
    let q=[s*[4.37,4.94,6.1][k],162.74,d*1.574];
    let e=[s*(d>0?8.4:9.213),141.051,d*4.781];
    let mid=blend(q,e,.524);
    mid[0]-=s*.84;
    mid[2]-=d*1.;
    c.path([e,mid,q],t=>.067+.023*bell(t-.5,.43),spark,(u,v)=>.652+.333*v,(u,v)=>pins("Ribs","Jewel",smooth(.091,.876,v)),9,6,Z);
   }
  }
 }
 return {
  garment(){
   for(let s of BOTH)legs(s);
   jacket();
   for(let s of BOTH){train(s);sleeve(s);fingers(s);}
   c.save("fold_"+k);
  },
  jewel(){faceted();c.save("gem_"+k)}
 };
}
for(let [k,label] of ["Cascade","Mantle","Sash"].entries()){
 cut(k,label).garment();
 cut(k,["Spire","Prism","Kite"][k]).jewel();
}

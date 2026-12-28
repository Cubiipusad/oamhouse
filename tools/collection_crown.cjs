// Author a cutout of a leafy branch for the distant stand of trees only.
// The playable garden uses individual mesh leaves. Requires Node and sharp.
const sharp = require('sharp')
const path = require('node:path')
let seed = 239115
const rnd = () => ((seed = Math.imul(seed,1664525) + 1013904223 >>> 0) / 4294967296)
const lerp=(a,b)=>a+rnd()*(b-a)
const tau=Math.PI*2
const tone=(v,k)=>Math.min(255,Math.max(0,Math.round(v*k)))
const rgb=(r,g,b,c)=>'rgb('+tone(r,c)+','+tone(g,c)+','+tone(b,c)+')'
let stems=[],leaves=[]
const edge=(x0,y0,x1,y1,d)=>stems.push('<path d="M'+x0+' '+y0+' L'+x1+' '+y1+'" stroke="#534e36" stroke-width="'+d+'"/>')
for(let k=0;k<138;k++){
  const a=k*2.39996
  const r=335*Math.sqrt(k/139)*lerp(.86,1)
  const x=384+Math.cos(a)*r
  const y=384+Math.sin(a)*r
  const dark=lerp(.69,1.03)+(.5-y/768)*.29
  const size=lerp(25,54)
  edge(384+(x-384)*.57,420+(y-420)*.63,x,y,lerp(1.2,2.7))
  for(let j=0;j<42;j++){
    const ang=lerp(0,tau)
    const radius=size*Math.sqrt(rnd())
    const px=x+radius*Math.sin(ang)
    const py=y+radius*Math.cos(ang)
    const w=lerp(6,15)
    const c=dark*lerp(.77,1.24)
    const color=rgb(lerp(80,134),lerp(120,158),lerp(58,90),c)
    const rot=ang*57.296+lerp(-56,56)
    leaves.push('<ellipse cx="'+px+'" cy="'+py+'" rx="'+w+'" ry="'+w*lerp(.45,.73)+'" fill="'+color+'" transform="rotate('+rot+' '+px+' '+py+')"/>')
  }
}
const src='<svg xmlns="http://www.w3.org/2000/svg" width="768" height="768" viewBox="0 0 768 768">'+stems.join('')+leaves.join('')+'</svg>'
sharp(Buffer.from(src)).resize(512,512).png({palette:true,colours:256}).toFile(path.join(__dirname,'..','art','collection_crown.png'))

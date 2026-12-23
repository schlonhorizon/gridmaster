/* ---------- Gelände: ein Netz für das ganze Land, Farbe nach Feldart ---------- */
const H=E.H,gy=(x,z)=>Math.max(-.85,H(x,z)),{OX,OZ,OS,ON}=OWN;
{const st=2.3,x0=-152,x1=262,z0=-190,z1=205,nx=Math.ceil((x1-x0)/st),nz=Math.ceil((z1-z0)/st),hh=[],P=[],M=[],C=[];
 for(let i=0;i<=nx;i++){hh.push([]);for(let j=0;j<=nz;j++){const e=i===0||j===0||i===nx||j===nz;const jx=e?0:(hash(i,j)-.5)*.8,jz=e?0:(hash(j,i+7)-.5)*.8,x=x0+i*st+jx,z=z0+j*st+jz;hh[i].push([x,H(x,z),z])}}
 const gr=['#93c178','#9ac97e','#8bba70','#a3cc83'],fl=['#d9cd83','#b4cd79','#c6d688','#a3c976','#d2c078'],wa=['#7fb069','#76a863','#89b872'],ro=['#a9a496','#b7b2a5','#9c978a'];
 const tri=(a,b,c)=>{const x=(a[0]+b[0]+c[0])/3,y=(a[1]+b[1]+c[1])/3,z=(a[2]+b[2]+c[2])/3,h=hash(Math.floor(x/7),Math.floor(z/7)),w=E.wt(x,z);let k;const sl=Math.max(a[1],b[1],c[1])-Math.min(a[1],b[1],c[1]);
  if(y<-.3)k='#dccb9d';else if(y<.35&&(w.M>.2||E.fd(x,z)<5))k='#ead9a8';else if(y>21)k='#f2f4f5';else if(y>13||sl>3.6)k=ro[Math.floor(h*3)];else if(w.C>.55)k=h>.5?'#b99a74':h>.25?'#a88a68':'#c4ab84';else if(w.W+w.G>.5)k=wa[Math.floor(h*3)];else{const cx=Math.floor((x+z*.2)/9),cz=Math.floor((z-x*.1)/6),f=hash(cx+3,cz);k=(w.E+w.K)>.5&&f>.52?fl[Math.floor(f*97)%5]:gr[Math.floor(h*4)]}
  col.set(k);for(const p of[a,b,c]){P.push(p[0],p[1],p[2]);C.push(col.r,col.g,col.b)}const u=V(b[0]-a[0],b[1]-a[1],b[2]-a[2]).cross(V(c[0]-a[0],c[1]-a[1],c[2]-a[2])).normalize();for(let i=0;i<3;i++)M.push(u.x,u.y,u.z)};
 for(let i=0;i<nx;i++)for(let j=0;j<nz;j++){const a=hh[i][j],b=hh[i][j+1],c=hh[i+1][j+1],d=hh[i+1][j];if((i+j)&1){tri(a,b,c);tri(a,c,d)}else{tri(a,b,d);tri(b,c,d)}}
 const q=new T.BufferGeometry();q.setAttribute('position',new T.Float32BufferAttribute(P,3));q.setAttribute('normal',new T.Float32BufferAttribute(M,3));q.setAttribute('color',new T.Float32BufferAttribute(C,3));add(new T.Mesh(q,lam({vertexColors:true}))).receiveShadow=true}
const water=add(new T.Mesh(new T.PlaneGeometry(1400,1200,1,1).rotateX(-Math.PI/2).translate(50,-.85,0),lam({color:'#62b5cf'},{snow:0})));

/* Feldgrenzen */
const HEX={};for(const f of E.FID){const F=E.F[f],p=[],R0=E.K.R*.985;for(let k=0;k<6;k++){const a=Math.PI/3*k+Math.PI/6,b=a+Math.PI/3,A=[F.x+Math.cos(a)*R0,F.z+Math.sin(a)*R0],B=[F.x+Math.cos(b)*R0,F.z+Math.sin(b)*R0];let o=null;for(let s=0;s<=9;s++){const x=lerp(A[0],B[0],s/9),z=lerp(A[1],B[1],s/9),v=V(x,gy(x,z)+.5,z);if(o)p.push([bar(o,v,.2),'#fff']);o=v}}
 const m=add(new T.Mesh(merge(p),bas({color:'#ffffff',transparent:true,opacity:0,depthWrite:false})));HEX[f]=m}

/* ---------- Bauwerke ---------- */
const trafo=(x,z,s=1)=>[[box(3*s,2.2*s,2*s,x,.1,z),'#6f8f86'],[box(3.4*s,1.5*s,.4*s,x,.3,z+1.25*s),'#56746c'],...[-1,0,1].map(k=>[cyl(.13*s,.2*s,1.2*s,x+k*s,2.3*s,z,6),'#b0563f'])];
const port=(x,z,w,h)=>[[box(.2,h,.2,x-w/2,0,z),'#8d99a3'],[box(.2,h,.2,x+w/2,0,z),'#8d99a3'],[box(w+.3,.22,.22,x,h,z),'#8d99a3']],pad=(w,d,c='#c6c1b4')=>[box(w,.5,d,0,-.38,0),c];
const cool=(x,z,s)=>[[cyl(1.5*s,2.3*s,4.4*s,x,0,z,14),'#e8e4da'],[cyl(1.75*s,1.5*s,1.3*s,x,4.4*s,z,14),'#dcd7cb']],stack=(x,z,h,r=.45)=>[[cyl(r*.75,r,h,x,0,z,10),'#ddd5c8'],[cyl(r*.78,r*.8,h*.09,x,h*.84,z,10),'#cf5a45']];
const bladeG=(()=>{const b=[];for(let i=0;i<3;i++)b.push([new T.BoxGeometry(.4,4.6,.1).translate(0,2.5,0).rotateZ(i*2.0944),'#ffffff']);b.push([new T.SphereGeometry(.4,8,6),'#e9eef0']);return merge(b)})(),bladeM=lam({vertexColors:true},{snow:0});
const wt=(s,x,z,k=1)=>[[cyl(.15*k,.34*k,9*k,x,0,z,7),'#f4f6f6'],[box(.62*k,.62*k,1.5*k,x,8.7*k,z),'#e2e8ea']];
/* Jede Art liefert Körper, Rotoren, Rauch und Leuchten */
const BAU={
 alt:()=>({p:[pad(6.4,5.4),[box(3.6,2.3,3,-.8,0,.2),'#b5674c'],[box(3.9,.3,3.3,-.8,2.3,.2),'#6d7580'],...stack(1.9,-.6,5.4,.42)],rauch:[1.9,5.5,-.6,.5]}),
 sp:()=>({p:[pad(2.6,2.2),[box(1,1.1,.8,0,.1,0),'#6f8f86'],...port(0,-.6,1.8,2.6)]}),
 uw:()=>({p:[pad(7,5.4),...trafo(-1.3,.5,.62),...trafo(1.3,.5,.62),...port(0,-1.6,5,4.2)]}),
 uw3:()=>({p:[pad(10,8),...trafo(-2.2,.8,.95),...trafo(2.2,.8,.95),...port(0,-2.6,7.6,6.6),...port(0,-1.2,7.6,5)]}),
 grenz:()=>({p:[pad(8,6),...trafo(0,.6,1),...port(0,-1.7,5.6,6),[box(3.6,1.3,.2,0,2.4,2.4),'#3f6fa8'],[box(.18,2.6,.18,0,0,2.3),'#8d99a3']]}),
 wind:o=>({p:[...wt(o,-2.2,1),...wt(o,2.4,-.8)],rot:[[-2.2,9,1.9,1],[2.4,9,.1,1]]}),
 off:o=>({p:[[-5,2],[0,-3],[5,2]].flatMap(([x,z])=>[[cyl(.8,.8,1.6,x,-1,z,8),'#f0b429'],...wt(o,x,z,1.35)]),rot:[[-5,12.1,3.2,1.35],[0,12.1,-1.8,1.35],[5,12.1,3.2,1.35]]}),
 solar:()=>({p:[-2.4,0,2.4].flatMap(z=>[-2.2,0,2.2].flatMap(x=>[[new T.BoxGeometry(2,.09,1.5).rotateX(.5).translate(x,.85,z),'#2d5f9e'],[box(.14,.7,.14,x,0,z),'#aab2b8']]))}),
 wasser:()=>({p:[[box(5.4,3,1.6,0,-.6,0),'#cfcabd'],[box(1.8,2.6,2.4,-2.6,0,1.2),'#e9e4d8'],[box(2,.3,2.6,-2.6,2.6,1.2),'#b5674c'],[box(5.4,.14,1,0,2.4,.1),'#8d99a3']]}),
 bat:()=>({p:[pad(5.6,4.4),...[-1.7,0,1.7].flatMap(x=>[[box(1.3,1.3,3,x,.1,0),'#eef1f1'],[box(1.36,.18,3.1,x,1.4,0),'#4b8f8a']])],led:[-1.7,0,1.7]}),
 gas:()=>({p:[pad(7.6,6.4),[box(3.4,2.6,3,-1.3,0,.2),'#d9d2c6'],[box(3.7,.3,3.3,-1.3,2.6,.2),'#4f86a8'],...stack(1.8,-1.2,6.4,.55),[cyl(1.1,1.1,1.7,2,0,1.7,14),'#e8e3da']],rauch:[1.8,6.5,-1.2,.7]}),
 kohle:()=>({p:[pad(10,8.6),[box(3.6,4.6,3.4,-2.4,0,-.6),'#8e979e'],[box(3.9,.4,3.7,-2.4,4.6,-.6),'#59636b'],...stack(-.1,-2.4,9,.6),...cool(2.7,-.4,.95),[new T.ConeGeometry(1.7,1.4,7).translate(-1.6,.7,2.9),'#3a3d42'],[new T.ConeGeometry(1.2,1,7).translate(.8,.5,3.1),'#3a3d42']],rauch:[2.7,5.6,-.4,1.3]}),
 braun:()=>({p:[pad(12,10),[box(4.6,5.6,4,-2.6,0,-1),'#a08a74'],[box(4.9,.4,4.3,-2.6,5.6,-1),'#6b5a4b'],...stack(.4,-3,10,.65),...cool(3.6,-1.4,1),...cool(3.4,2.8,1),[box(5,.4,.7,-2.4,2.4,2.7),'#8d99a3'],[new T.ConeGeometry(2,1.5,7).translate(-3,.75,3.4),'#6b4a36']],rauch:[3.6,5.8,-1.4,1.5]}),
 atom:()=>({p:[pad(15,12.6),[cyl(2.3,2.3,3.4,-2.6,0,1.4,18),'#eceae3'],[new T.SphereGeometry(2.3,18,9,0,6.3,0,1.57).translate(-2.6,3.4,1.4),'#f6f5f0'],[box(5,2.8,2.8,-2.2,0,-2.8),'#c9d0d4'],...cool(3.6,1.6,1.35),...cool(3.9,-3.3,1.25)],rauch:[3.6,7.6,1.6,2]}),
 saege:()=>({p:[pad(6,5,'#cbb791'),[box(3.4,1.8,2.4,-.8,0,-.6),'#b98a5c'],[box(3.7,.3,2.7,-.8,1.8,-.6),'#8c5a4a'],...[0,1,2].map(k=>[cyl(.3,.3,2.4,0,0,0,7).rotateZ(1.57).translate(1.4+1.2,.35+(k===2?.55:0),1.4+(k===2?.35:k*.7)),'#a9793f'])],rauch:0}),
 kuehl:()=>({p:[pad(6,5),[box(4.6,2.2,3.4,0,0,0),'#e8eff3'],[box(4.7,.3,.2,0,1,1.75),'#4f86a8'],[box(.9,.6,.9,-1,2.2,-.4),'#9fb0ba'],[box(.9,.6,.9,.8,2.2,-.4),'#9fb0ba']]}),
 fabrik:()=>({p:[pad(8,6.4),[box(5.6,2.4,3.6,-.4,0,0),'#d9c3a4'],...[-2.2,-.4,1.4].map(x=>[new T.CylinderGeometry(1,1,3.6,3).rotateX(1.57).rotateZ(.52).translate(x-.2,2.7,0),'#8c5a4a']),...stack(2.9,-1.3,5,.4)],rauch:[2.9,5.1,-1.3,.6]}),
 rz:()=>({p:[pad(9.6,8),[box(7.4,2.6,2.6,0,0,-1.7),'#39434d'],[box(7.4,2.6,2.6,0,0,1.7),'#39434d'],[box(7.5,.2,.1,0,1.5,3.05),'#6fd3ff'],...[-2.6,-.8,1,2.8].flatMap(x=>[[box(1,.6,1.2,x,2.6,-1.7),'#c9d0d4'],[box(1,.6,1.2,x,2.6,1.7),'#c9d0d4']])]}),
 stahl:()=>({p:[pad(15,12),[box(8,3.8,4.6,-1.8,0,-2.4),'#aab4ba'],[box(8.3,.4,4.9,-1.8,3.8,-2.4),'#7f8d96'],[box(5,5.4,4,4.2,0,-2),'#b8c2c8'],...stack(-5.4,1.6,10,.7),...stack(-3.8,2.2,9,.7),[cyl(1.4,1.4,2.8,.6,0,3.4,14),'#d9543f'],[cyl(1.4,1.4,2.8,3.8,0,3.4,14),'#e4b04a']],rauch:[-5.4,10,1.6,1.1]}),
 chemie:()=>({p:[pad(17,13),...[[-5,-3],[-1.6,-3],[-5,.6],[-1.6,.6]].map(([x,z])=>[cyl(1.4,1.4,2.6,x,0,z,14),'#f1eee6']),...[2.4,4,5.6].map((x,k)=>[cyl(.55,.6,7-k,x,0,-2.6,10),'#c9d0d4']),[box(6,.35,.35,3.4,3.4,-.6),'#e4b04a'],[box(6,.35,.35,3.4,2.4,-.2),'#4f86a8'],[box(4.4,2.4,3,4,0,3.4),'#d9d2c6'],[new T.SphereGeometry(1.6,12,9).translate(-3.4,2,4),'#eef1f1']],rauch:[2.4,7,-2.6,.8]}),
 flug:()=>({p:[[box(22,.5,2.8,0,-.36,-3.4),'#747a82'],...Array.from({length:7},(_,k)=>[box(1.5,.04,.24,-9+k*3,.16,-3.4),'#fff']),[box(17,.5,4.6,0,-.37,.8),'#a2a6ab'],[box(10,2,2.6,-1,0,3.4),'#e9edef'],[box(10.3,.35,3,-1,2,3.4),'#5b8fb0'],[cyl(.4,.5,4.6,6.4,0,3.2),'#e9edef'],[cyl(1,.7,1,6.4,4.6,3.2),'#5b8fb0'],[cyl(.3,.3,2.6,0,0,0).rotateZ(1.57).translate(-3,.55,.6),'#fff'],[box(.7,.08,3,-4.3,.5,.6),'#dfe6ea']]}),
 hafen:()=>{const c=['#d9543f','#3f6fa8','#f0b429','#5c9663'],p=[pad(14,12,'#b9b2a2')];for(let k=0;k<14;k++)p.push([box(1.7,.75,.75,-1+(k%4)*1.95,.15+Math.floor(k/8)*.78,-3.4+(k%8)*.95),c[k%4]]);for(const z of[-3,2.4])p.push([box(.34,5.4,.34,-5.6,.1,z),'#e2603f'],[box(.34,5.4,.34,-3.4,.1,z),'#e2603f'],[box(7,.4,.46,-6.2,5.5,z),'#e2603f']);return{p}}};
BAU.pw=BAU.wind;BAU.ps=BAU.solar;
const HM=new Map(),turb=[],smoke=[],leds=[],rauchG=new T.IcosahedronGeometry(1,1);
const makeSite=o=>{const g=new T.Group(),y=o.k==='off'?-.85:gy(o.x,o.z);g.position.set(o.x,y,o.z);scene.add(g);const b=BAU[o.k]?.(o);if(b){solid(b.p,g);(b.rot||[]).forEach(([x,h,z,k])=>{const r=add(new T.Mesh(bladeG,bladeM),g);r.castShadow=true;r.position.set(x,h,z);r.scale.setScalar(k);r.rotation.z=hash(o.x+x,o.z)*6;turb.push({r,o,k:.85+hash(x,o.z)*.3})});
  if(b.rauch)for(let p=0;p<5;p++){const m=add(new T.Mesh(rauchG,lam({color:'#ffffff',transparent:true,opacity:.7,depthWrite:false},{snow:0})),g);smoke.push({m,o,x:b.rauch[0],y:b.rauch[1],z:b.rauch[2],s:b.rauch[3],p:p*.2})}
  if(b.led)b.led.forEach((x,k)=>{const m=add(new T.Mesh(box(.9,.7,.08,x,.4,1.55),bas({color:'#49d3a5'})),g);leds.push({m,o,k})})}
 else if(E.T[o.k].t==='c')solid([[box(1.4,1.6,2.4,0,0,.6),'#f5efe2'],[box(1,o.k==='gstadt'?6.5:3.6,1,0,0,-.9),'#f5efe2'],[new T.ConeGeometry(.8,1.9,4).rotateY(.785).translate(0,o.k==='gstadt'?7.4:4.5,-.9),'#6d7580']],g);
 return{g,s:o.st==='ok'?1:0}};
const dropSite=(id,h)=>{scene.remove(h.g);h.g.traverse(c=>{if(c.geometry&&c.geometry!==bladeG&&c.geometry!==rauchG)c.geometry.dispose()});for(const a of[turb,smoke,leds])for(let i=a.length-1;i>=0;i--)if(a[i].o.id===id)a.splice(i,1);HM.delete(id)};
/* Baustelle */
const siteG=merge([[box(2.4,.12,2.4,0,.05,0),'#c9a878'],[box(.22,5.4,.22,-.8,0,-.6),'#f0b429'],[box(3.6,.22,.22,.4,5.4,-.6),'#f0b429'],[box(.06,1.6,.06,1.8,3.8,-.6),'#4a5560'],[box(.9,.6,.9,.7,.1,.7),'#d9543f']]),SITES=[0,1,2,3,4,5,6,7].map(()=>{const m=add(new T.Mesh(siteG,lam({vertexColors:true})));m.castShadow=true;m.visible=false;return m});

/* ---------- Häuser ---------- */
const WALL=['#f3e7d3','#efd9c3','#e8e4da','#f5efe2','#e7cfc0','#dfe3df'],ROOF=['#b8573f','#a84c3a','#c46a4a','#8c5a4a','#6d7580'],lots=[],MAXL=1500;
const TOWN={dorf:[5.2,2.5],kstadt:[7.4,2.45],stadt:[10.8,2.5],gstadt:[14.6,2.55]};
const townLots=o=>{const[r0,sp]=TOWN[o.k],n=Math.ceil(r0/sp),a=[];for(let i=-n;i<=n;i++)for(let j=-n;j<=n;j++){const x=o.x+(i+(j&1)*.4)*sp+(hash(i+n,j+o.x)-.5)*.8,z=o.z+j*sp+(hash(j+3,i+o.z)-.5)*.8,d=Math.hypot(x-o.x,z-o.z);if(d<1.9||d>r0||E.fd(x,z)<4.4||H(x,z)<-.2)continue;a.push({i:o.id,x,z,y:gy(x,z)-.15,d,r:hash(i*3+o.x,j*7+o.z),h:0,t:0,R:r0,k:o.k,m0:o.mw})}return a.sort((p,q)=>p.d-q.d)};
for(const o of Object.values(g.sites))if(TOWN[o.k])lots.push(...townLots(o));
const goal=l=>{const o=g.sites[l.i];if(!o)return 0;const gr=o.mw/l.m0,f=l.d/l.R;if(f>.72+.4*(gr-1)+(l.k==='dorf'?.2:.1)||l.r>.94)return 0;const top={dorf:0,kstadt:1.2,stadt:6,gstadt:13}[l.k]*(.8+.5*(gr-1)*2);return 1.15+l.r*.5+top*Math.pow(Math.max(0,1-f),1.5)*(.3+l.r)};
const nL=lots.length,bgeo=new T.BoxGeometry(1,1,1).translate(0,.5,0);bgeo.setAttribute('pw',new T.InstancedBufferAttribute(new Float32Array(nL),1));
const bM=add(new T.InstancedMesh(bgeo,lam({},{win:1}),nL));bM.castShadow=bM.receiveShadow=true;
const roofG=(()=>{const q=new T.BufferGeometry(),a=[-.5,0,.5],b=[.5,0,.5],c=[.5,0,-.5],d=[-.5,0,-.5],e=[-.5,1,0],f=[.5,1,0];q.setAttribute('position',new T.Float32BufferAttribute([...a,...b,...f,...a,...f,...e,...c,...d,...e,...c,...e,...f,...b,...c,...f,...d,...a,...e],3));q.computeVertexNormals();return q})();
const rM=add(new T.InstancedMesh(roofG,lam({}),nL));rM.castShadow=true;lots.forEach((l,i)=>{bM.setColorAt(i,col.set(WALL[Math.floor(l.r*97)%6]));rM.setColorAt(i,col.set(ROOF[Math.floor(l.r*53)%5]))});
const DM=new T.Object3D();
const gt=(()=>{const c=document.createElement('canvas');c.width=c.height=128;const x=c.getContext('2d'),q=x.createRadialGradient(64,64,0,64,64,64);q.addColorStop(0,'#fff');q.addColorStop(.35,'rgba(255,255,255,.42)');q.addColorStop(1,'rgba(255,255,255,0)');x.fillStyle=q;x.fillRect(0,0,128,128);return new T.CanvasTexture(c)})();
const GLOW={},glow=o=>{const r=E.T[o.k].r*3.4;return GLOW[o.id]=add(new T.Mesh(new T.PlaneGeometry(r,r).rotateX(-Math.PI/2).translate(o.x,gy(o.x,o.z)+.6,o.z),bas({map:gt,color:'#ff9d3c',transparent:true,opacity:0,depthWrite:false,blending:T.AdditiveBlending})))};
const ring=add(new T.Mesh(new T.RingGeometry(.9,1,48).rotateX(-Math.PI/2),bas({color:'#ffffff',transparent:true,opacity:.95,depthWrite:false,depthTest:false})));ring.renderOrder=5;const ring2=add(ring.clone());ring2.material=bas({color:'#ffc13d',transparent:true,opacity:1,depthWrite:false,depthTest:false});ring2.renderOrder=5;ring.visible=ring2.visible=false;
/* Bauraster */
const NC=130,cells=add(new T.InstancedMesh(new T.CircleGeometry(E.CP*.52,6).rotateX(-Math.PI/2).rotateY(Math.PI/6),bas({color:'#ffffff',transparent:true,opacity:.55,depthWrite:false}),NC));cells.count=0;cells.renderOrder=4;

/* ---------- Leitungen je Spannungsebene ---------- */
const LM=new Map(),LS=[{h:3.1,sp:6,off:[[-.75,2.9],[0,3.2],[.75,2.9]],sag:.55,w:.055,g:2},{h:7.2,sp:11,off:[[-1.6,5.4],[1.6,5.4],[-1,7],[1,7]],sag:1.3,w:.07,g:4.2},{h:11.4,sp:16,off:[[-2.6,8],[2.6,8],[-2,9.8],[2,9.8],[-1.2,11.3],[1.2,11.3]],sag:2,w:.09,g:6.4}];
const tower=(h,B,arms)=>{const p=[],c=[[-1,-1],[1,-1],[1,1],[-1,1]].map(([u,v])=>[V(u*B,-.6,v*B),V(u*B*.24,h,v*B*.24)]);c.forEach((k,q)=>{const n=c[(q+1)%4];p.push([bar(k[0],k[1],.12),'#7f8b95']);for(let s=0;s<3;s++)p.push([bar(k[0].clone().lerp(k[1],s/3),n[0].clone().lerp(n[1],(s+1)/3),.07),'#8f9aa3'])});arms.forEach(([y,w])=>p.push([box(w,.17,.17,0,y,0),'#7f8b95']));return merge(p)};
const poleG=[merge([[cyl(.08,.12,3.6,0,-.5,0,5),'#8a6a4c'],[box(1.7,.12,.12,0,2.8,0),'#7a5c40']]),tower(7.2,.72,[[5.4,3.5],[7,2.3]]),tower(11.6,1.15,[[8,5.6],[9.8,4.4],[11.3,2.7]])],poleM=lam({vertexColors:true});
const gant=(x,z,ry,v)=>{const h=LS[v].g,w=[1.7,3.2,4.8][v];return[[box(.16,h+.5,.16,-w/2,-.5,0),'#8d99a3'],[box(.16,h+.5,.16,w/2,-.5,0),'#8d99a3'],[box(w+.2,.16,.16,0,h,0),'#8d99a3']].map(([q,c])=>[q.rotateY(ry).translate(x,gy(x,z),z),c])};
const ends=l=>{const A=g.sites[l.a],B=g.sites[l.b],d=Math.hypot(B.x-A.x,B.z-A.z)||1,ux=(B.x-A.x)/d,uz=(B.z-A.z)/d,ra=Math.min(d*.4,E.T[A.k].r*.86),rb=Math.min(d*.4,E.T[B.k].r*.86),s=(l.n?1:0)*[1.6,3.4,5][l.v];return[[A.x+ux*ra-uz*s,A.z+uz*ra+ux*s],[B.x-ux*rb-uz*s,B.z-uz*rb+ux*s],-uz,ux]};
const makeLine=l=>{const o=new T.Group();scene.add(o);const S=LS[l.v],[p,q,nx,nz]=ends(l),d=Math.hypot(q[0]-p[0],q[1]-p[1]),ry=Math.atan2(-nz,nx),n=Math.max(1,Math.round(d/S.sp));
 const at=(k,j)=>{const t=k/n,x=lerp(p[0],q[0],t),z=lerp(p[1],q[1],t),e=k===0||k===n,s=e?.8:1;return V(x+nx*S.off[j][0]*s,gy(x,z)+(e?S.g:S.off[j][1]),z+nz*S.off[j][0]*s)};
 const im=new T.InstancedMesh(poleG[l.v],poleM,Math.max(1,n-1));im.castShadow=true;for(let k=1;k<n;k++){const x=lerp(p[0],q[0],k/n),z=lerp(p[1],q[1],k/n);DM.position.set(x,gy(x,z),z);DM.rotation.set(0,ry,0);DM.scale.setScalar(1);DM.updateMatrix();im.setMatrixAt(k-1,DM.matrix)}im.count=n-1;add(im,o);solid([...gant(p[0],p[1],ry,l.v),...gant(q[0],q[1],ry,l.v)],o);
 const W=[],paths=S.off.map((_,j)=>{const a=[];for(let k=0;k<n;k++)for(let s=0;s<4;s++){const t=s/4,v=at(k,j).lerp(at(k+1,j),t);v.y-=S.sag*4*t*(1-t)*Math.min(1,d/n/S.sp);a.push(v)}a.push(at(n,j));for(let i=0;i<a.length-1;i++)W.push([bar(a[i],a[i+1],S.w),'#fff']);return a});
 const wire=add(new T.Mesh(merge(W),bas({color:'#4a5560'})),o);return{o,wire,im,n:n-1,paths,len:d,f:0}};
const killLine=m=>{scene.remove(m.o);m.o.traverse(c=>{if(c.geometry&&!poleG.includes(c.geometry))c.geometry.dispose()})};
const NB=520,beads=add(new T.InstancedMesh(new T.IcosahedronGeometry(1,1),bas({color:'#ffffff'}),NB));

/* ---------- Bäume, Wolken, Regen ---------- */
const trees=[];{let n=0,sd=7;const rnd=()=>{sd=(sd*16807)%2147483647;return sd/2147483647};while(trees.length<1900&&n++<40000){const x=-120+rnd()*350,z=-160+rnd()*340,y=H(x,z);if(y<.1||y>17||E.fd(x,z)<5.4)continue;const w=E.wt(x,z),den=w.W*.75+w.G*.62+w.E*.24+w.K*.12+w.C*.05+w.S*.12;if(noise(x/12+3,z/11)>den+.18&&rnd()>.04)continue;trees.push({x,y,z,s:.5+rnd()*.5,c:rnd(),pine:y>7||rnd()>.5})}}
const tM=[merge([[new T.ConeGeometry(1.25,3.1,6).translate(0,2.3,0),'#fff'],[cyl(.2,.24,1,0,0,0,5),'#9c7a58']]),merge([[new T.IcosahedronGeometry(1.35,0).translate(0,2.3,0),'#fff'],[cyl(.2,.26,1.4,0,0,0,5),'#9c7a58']])].map(q=>{const m=add(new T.InstancedMesh(q,lam({vertexColors:true}),trees.length));m.castShadow=true;return m});
trees.forEach((t,i)=>tM.forEach((m,k)=>m.setColorAt(i,col.set((k?['#79ad5c','#8cbb63','#6da05a']:['#4f8a5b','#5c9663','#467d57'])[Math.floor(t.c*3)]))));
const plant=()=>{const sg=g.lines.map(l=>{const e=ends(l);return[e[0],e[1],[1.6,3,4.4][l.v]]}),si=Object.values(g.sites).map(o=>[o.x,o.z,E.T[o.k].r+1]);trees.forEach((t,i)=>{const on=!si.some(([x,z,r])=>Math.abs(x-t.x)<r&&Math.hypot(x-t.x,z-t.z)<r)&&!sg.some(([a,b,w])=>{const dx=b[0]-a[0],dz=b[1]-a[1],u=clamp(((t.x-a[0])*dx+(t.z-a[1])*dz)/(dx*dx+dz*dz),0,1);return Math.hypot(t.x-a[0]-dx*u,t.z-a[1]-dz*u)<w});DM.position.set(t.x,t.y-.15,t.z);DM.rotation.set(0,t.c*6,0);tM.forEach((m,k)=>{DM.scale.setScalar(on&&(k===0)===t.pine?t.s:0);DM.updateMatrix();m.setMatrixAt(i,DM.matrix)})});tM.forEach(m=>m.instanceMatrix.needsUpdate=true)};
const flakes=(()=>{const n=500,p=new Float32Array(n*3);for(let i=0;i<n;i++){p[i*3]=(Math.random()-.5)*110;p[i*3+1]=Math.random()*45;p[i*3+2]=(Math.random()-.5)*90}const q=new T.BufferGeometry();q.setAttribute('position',new T.BufferAttribute(p,3));return add(new T.Points(q,new T.PointsMaterial({color:'#ffffff',size:.4,transparent:true,opacity:0,depthWrite:false})))})();
const cloudG=k=>{const p=[];for(let i=0;i<4;i++){const s=2.6+hash(k,i)*3;p.push([new T.IcosahedronGeometry(s,1).scale(1.3,.5,1).translate((i-1.5)*3.6,hash(i,k)*1.4,(hash(k+3,i)-.5)*4),'#fff'])}return merge(p)},cloudM=lam({color:'#ffffff',emissive:'#a9bccb',transparent:true,opacity:.85},{snow:0,own:0}),clouds=Array.from({length:9},(_,i)=>{const m=add(new T.Mesh(cloudG(i),cloudM));m.position.set(-110+i*42,30+hash(i,2)*9,-140+hash(i,5)*260);m.castShadow=true;return m});

/* ---------- Licht ---------- */
const SKY=['#22304f','#e2a08d','#f0cfa8','#b9dbe8'],SUNC=['#7f9ce0','#ff9d78','#ffd09a','#fff3df'],KEY=[-.28,-.03,.16,.42],ramp=(a,e,out)=>{let i=0;while(i<2&&e>KEY[i+1])i++;return out.set(a[i]).lerp(col.set(a[i+1]),clamp((e-KEY[i])/(KEY[i+1]-KEY[i]),0,1))};
scene.background=new T.Color('#b9dbe8');const hemi=new T.HemisphereLight('#ffffff','#a99a7c',1);scene.add(hemi);
const sun=new T.DirectionalLight('#ffffff',2);sun.castShadow=true;sun.shadow.mapSize.set(2048,2048);sun.shadow.bias=-.0006;sun.shadow.normalBias=.3;scene.add(sun,sun.target);R.shadowMap.autoUpdate=false;


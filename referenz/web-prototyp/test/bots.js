const E=require('../regeln.js'),{T,L,F}=E;
const spotNear=(s,k,x,z,rmin,rmax,score)=>{let b=null;for(let r=rmin;r<=rmax;r+=3)for(let a=0;a<16;a++){const[X,Z]=E.snap(x+Math.cos(a*.3927)*r,z+Math.sin(a*.3927)*r);if(E.canPlace(s,k,X,Z))continue;const v=score?score(X,Z):-r;if(!b||v>b.v)b={x:X,z:Z,v}}return b};
const hub=(s,v,o,max)=>Object.values(s.sites).filter(x=>x!==o&&s.own.includes(x.f)&&T[x.k].lv.includes(v)&&(T[x.k].t==='k'||v===0&&x.linkd||x.id==='akw')&&!(v===1&&T[x.k].t!=='k')).map(x=>({x,d:E.dist(o,x)})).filter(x=>x.d<=max).sort((a,b)=>a.d-b.d+(v?0:(T[a.x.k].t==='k'?0:9)-(T[b.x.k].t==='k'?0:9)));
function connect(s,o,ring){ // verbindet einen Ort mit dem nächsten Netzpunkt, baut nötigenfalls ein Umspannwerk
 const lv=T[o.k].lv;if(lv.includes(1)&&(o.mw||T[o.k].mw||0)>3){const h=hub(s,1,o,L[1].max)[0];if(h){const n=Math.ceil((o.mw||T[o.k].mw||1)*1.2/40);const l=E.buildLine(s,o.id,h.x.id,1);if(l){o.linkd=1;if(n>1)E.buildLine(s,o.id,h.x.id,1)}return!!l}}
 if(lv.includes(0)){const h=hub(s,0,o,L[0].max).filter(h=>E.linesOf(s,h.x.id).length<5)[0];if(h&&h.d){const l=E.buildLine(s,o.id,h.x.id,0);if(l)o.linkd=1;return!!l}}
 if(E.pay(s,1100))return false;const p=spotNear(s,'uw',o.x,o.z,9,lv.includes(0)?18:36);if(!p)return false;const u=E.place(s,'uw',p.x,p.z);if(!u)return false;
 const g=hub(s,1,u,L[1].max)[0];if(g)E.buildLine(s,u.id,g.x.id,1);else{const g0=hub(s,0,u,L[0].max)[0];if(g0)E.buildLine(s,u.id,g0.x.id,0)}
 const l=E.buildLine(s,o.id,u.id,lv.includes(1)?1:0);if(l)o.linkd=1;return true}
function run(seed,st,months=96,log){const s=E.newGame(seed);s.sites.akw.linkd=1;E.buildLine(s,'akw','alt',0);s.sites.alt.linkd=1;let U=0,D=0,aus=0;const Y=[];
 for(let i=0;i<months&&!s.over;i++){
  for(const k of st.sk)if(!E.has(s,k)){E.learn(s,k);break}
  for(const l of s.lines)if(l.st==='aus')E.fix(s,l);
  {const d=E.today(s);s.lines.forEach((l,i)=>{if(l.st==='ok'&&Math.max(...d.line[i].map(Math.abs))>L[l.v].cap*.95&&s.proj.length<4&&s.cash>600){const n=s.lines.filter(x=>x.a===l.a&&x.b===l.b||x.a===l.b&&x.b===l.a);if(n.length<2)E.buildLine(s,l.a,l.b,l.v)}});if(st.ring&&i%5===4&&s.cash>1500){const u=Object.values(s.sites).filter(o=>o.k==='uw');let b=null;for(const a of u)for(const c of u)if(a.id<c.id&&E.dist(a,c)<64&&E.linesOf(s,a.id).filter(l=>l.v===1).length<2&&!s.lines.some(l=>l.a===a.id&&l.b===c.id||l.a===c.id&&l.b===a.id)){const v=E.dist(a,c);if(!b||v<b.v)b={a,c,v}}if(b)E.buildLine(s,b.a.id,b.c.id,1)}}
  while(s.ask.length&&st.ask){E.answer(s,s.ask[0].id,0)}s.ask=[];
  for(let n=0;n<3&&s.proj.length<E.crews(s)*2+1;n++){
   const own=Object.values(s.sites).filter(o=>s.own.includes(o.f)),wait=own.filter(o=>!o.linkd&&(T[o.k].t==='c'||T[o.k].t==='n'||T[o.k].priv)&&(o.m||0)<=s.m).sort((a,b)=>(a.mw||0)-(b.mw||0));
   const dem=own.filter(o=>T[o.k].t==='c'&&o.linkd).reduce((a,o)=>a+E.peakOf(o),0)*.93;
   let sure=0,en=0;for(const o of own)if(o.linkd){const t=T[o.k];if(t.t==='n')sure+=17;if(t.t==='g'){if(t.src==='wind'||t.src==='solar')en+=t.mw*(t.src==='wind'?.38:.18);else sure+=t.mw}}
   const next=wait[0],want=dem+(next&&T[next.k].t==='c'?E.peakOf(next):0),res=st.res??100;
   if(want>sure*(st.risk||1)&&!st.nogen){let k=st.gen(s,want-sure,s.own.map(f=>F[f].t));if(s.cash<T[k].c+500+res){if(s.loans.length<1&&T[k].c<2500)E.loan(s);else break}
    const hubs=Object.values(s.sites).filter(x=>x.k==='uw'||x.linkd&&T[x.k].lv.includes(T[k].lv[0]));let b=null;for(const h of hubs){const lim=T[k].lv.includes(1)&&h.k==='uw'?40:18;const p=spotNear(s,k,h.x,h.z,8,lim);if(p&&(!b||p.v>b.v))b=p}
    if(!b)break;const o=E.place(s,k,b.x,b.z);if(o)connect(s,o);continue}
   if(st.ee&&en<dem*st.ee&&s.cash>2700+res){const k=E.R?.5:'wind';const hubs=Object.values(s.sites).filter(x=>x.k==='uw');if(hubs.length){let b=null;for(const h of hubs){const p=spotNear(s,'wind',h.x,h.z,8,18,(x,z)=>E.windQ(x,z));if(p&&(!b||p.v>b.v))b=p}if(b){const o=E.place(s,'wind',b.x,b.z);if(o)connect(s,o);continue}}}
   if(next){if(s.cash<300+res||!connect(s,next))break;continue}
   const f=E.FID.filter(f=>!E.canField(s,f)&&F[f].t!=='M').sort((a,b)=>F[a].preis-F[b].preis)[0];if(f&&s.cash>F[f].preis+900+res){E.buyField(s,f);continue}break}
  const h=s.hist.length;E.advance(s);const q=s.hist[h];if(q){U+=q.U;D+=q.E;if(q.U>.05)aus++}
  if(i%12===11)Y.push(`${s.own.length}F ${s.st.orte}K ${s.st.mw.toFixed(0)}MW ${Math.round(s.cash)}`)}
 return{s,U:U/D*100,aus,Y}}
const gasG=()=>'gas',mix=(s,n,t)=>n>16?(t.includes('C')&&s.cash>6500?'braun':'kohle'):'gas';
const ST={'Gas+Wind, Ringe':{gen:gasG,ring:1,ee:.7,sk:['crew2','rotor','fertig','boerse','crew3','bat','sturm'],ask:1},'nur Gas':{gen:gasG,sk:['crew2','fertig','boerse','crew3','sturm','auto','hv'],ask:1},'Gas + Wind':{gen:gasG,ee:.7,sk:['crew2','rotor','fertig','boerse','crew3','bat','sturm'],ask:1},'Kohle, Gas, Wind':{gen:mix,ee:.35,sk:['crew2','fertig','boerse','crew3','sturm','hv','crew4'],ask:1},'ohne Anfragen':{gen:gasG,ee:.7,sk:['crew2','fertig','crew3'],ask:0},'leichtsinnig':{gen:gasG,risk:1.6,res:-150,sk:['crew2','fertig'],ask:1},'nichts bauen':{gen:gasG,nogen:1,res:1e9,sk:[]}};
module.exports={run,ST,connect,spotNear};
if(require.main===module)for(const n in ST){const t=Date.now(),r=[1,2,3,4,5,6].map(i=>run(i*77,ST[n]));console.log(n.padEnd(18),'pleite',r.filter(x=>x.s.over).length+'/6','ohne Strom',(r.reduce((a,x)=>a+x.U,0)/6).toFixed(1)+'%','Ausfallmonate',(r.reduce((a,x)=>a+x.aus,0)/6).toFixed(0),'Ziele',(r.reduce((a,x)=>a+Object.keys(x.s.ms).length,0)/6).toFixed(1),((Date.now()-t)/576).toFixed(1)+'ms/Monat');console.log('   ',r[0].Y.join(' | '))}

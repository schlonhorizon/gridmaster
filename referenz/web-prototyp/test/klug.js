/* Umsichtiger Spieler: probiert Bauideen in einer Kopie durch und nimmt die mit der besten Rendite */
const E=require('../regeln.js'),{T,L,F}=E,{connect,spotNear}=require('./bots.js');
const day=(s,m,w,sun,cold=1,calm)=>{const d=E.runDay(s,m,{wind:Array(24).fill(w),sun,cold,calm});return E.result({...s,m},d)};
const val=s=>{const y=Math.floor(s.m/12)*12;return(day(s,y+4,.33,.8)*3+day(s,y+1,.45,.8)*3+day(s,y+9,.55,.8)*3+day(s,y+10,.12,.5,1.05,1))/10};
const fin=(s)=>{for(const o of Object.values(s.sites))if(o.st==='bau')o.st='ok';for(const l of s.lines)l.st='ok';s.proj=[];E.join(s,[]);return s};
function play(seed,o={},months=96){const s=E.newGame(seed);s.sites.akw.linkd=1;E.buildLine(s,'akw','alt',0);s.sites.alt.linkd=1;const hist=[];let U=0,Q=0,aus=0;
 for(let i=0;i<months&&!s.over;i++){for(const k of o.sk||['crew2','fertig','sturm','boerse','crew3','rotor','bat','hv','auto','crew4'])if(!E.has(s,k)){E.learn(s,k);break}
  for(const l of s.lines)if(l.st==='aus')E.fix(s,l);while(s.ask.length)E.answer(s,s.ask[0].id,0);
  if(s.proj.length<E.crews(s)+1){const base=()=>{const c=JSON.parse(JSON.stringify(s));c.cash=1e6;return c},b0=val(fin(base())),acts=[];
   const hubs=Object.values(s.sites).filter(x=>s.own.includes(x.f)&&(x.k==='uw'||x.linkd&&T[x.k].lv.includes(0)));
   for(const w of Object.values(s.sites))if(s.own.includes(w.f)&&!w.linkd&&(w.m||0)<=s.m&&(T[w.k].t!=='g'||T[w.k].priv)&&T[w.k].t!=='k')acts.push(['con',c=>{const l=c.sites[w.id],r=connect(c,l);return r}]);
   for(const k of['gas','wind','solar','kohle','braun','wasser','bat']){if(o.ohne?.includes(k)||T[k].skill&&!E.has(s,T[k].skill))continue;const sp=[];for(const h of hubs){if(T[k].lv[0]===1&&h.k!=='uw')continue;const p=spotNear(s,k,h.x,h.z,8,T[k].lv[0]===1?40:18,(x,z)=>k==='wind'?E.windQ(x,z):k==='solar'?E.sonnQ(x,z):-Math.hypot(x-h.x,z-h.z)/30);if(p)sp.push(p)}sp.sort((a,b)=>b.v-a.v);for(const p of sp.slice(0,3))acts.push([k,c=>{const g=E.place(c,k,p.x,p.z);return g&&connect(c,g)}])}
   const uw=hubs.filter(h=>h.k==='uw');for(const a of uw)for(const b of uw)if(a.id<b.id&&E.dist(a,b)<64&&!s.lines.some(l=>l.a===a.id&&l.b===b.id||l.a===b.id&&l.b===a.id))acts.push(['ring',c=>E.buildLine(c,a.id,b.id,1)]);
   const td=E.today(s);s.lines.forEach((l,k)=>{if(Math.max(...td.line[k].map(Math.abs))>L[l.v].cap*.9)acts.push(['zweite',c=>E.buildLine(c,l.a,l.b,l.v)])});
   const f=E.FID.filter(f=>!E.canField({...s,cash:1e9},f)&&F[f].t!=='M').sort((a,b)=>F[a].preis-F[b].preis)[0];
   let best=null;for(const[n,f]of acts){const c=base(),x=f(c);if(!x)continue;const cost=1e6-c.cash,g=val(fin(c))-b0,r=g/cost;if(!best||r>best.r)best={n,f,r,cost,g}}
   const lim=o.lim||1/22,need=o.res??150;
   if(best&&best.r>lim){if(s.cash<best.cost+need&&s.loans.length<1&&best.r>.07)E.loan(s);if(s.cash>best.cost+need){best.f(s);hist.push(s.m+':'+best.n)}else hist.push(s.m+':spart')}
   else if(f&&s.cash>F[f].preis+800){E.buyField(s,f);hist.push(s.m+':Feld '+f)}}
  const h=s.hist.length;E.advance(s);const q=s.hist[h];U+=q.U;Q+=q.E;aus+=q.U>.05}
 return{s,U:U/Q*100,aus,hist}}
module.exports={play,val};
if(require.main===module){const M=+process.argv[2]||72,S={'alles erlaubt':{},'nur Brennstoff':{ohne:['wind','solar','wasser','bat']},'nur Erneuerbar':{ohne:['gas','kohle','braun']}};for(const n in S)for(const sd of[77,154,231]){const t=Date.now(),r=play(sd,S[n],M),s=r.s;console.log(n.padEnd(15),sd,s.over?'PLEITE':'ok    ','ohne Strom',r.U.toFixed(1)+'%','Ausfallmonate',r.aus,'Ziele',Object.keys(s.ms).length,Math.round((Date.now()-t)/1000)+'s','|',s.hist.filter((h,i)=>i%12===11).map(h=>h.pk.toFixed(0)+'MW '+h.cash).join(' | '),'|',s.own.length+'F',s.st.orte+'K');if(sd===77)console.log('   ',r.hist.filter(x=>!x.includes('spart')).join(' '))}}

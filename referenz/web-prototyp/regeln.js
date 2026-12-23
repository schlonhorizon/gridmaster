/* GRIDMASTER Sechseck-Test: Regeln ohne Grafik. Browser: window.RG, Node: module.exports.
   Ein Spieltag steht für einen Monat. MW, Tsd. €. Alle Werte sind Platzhalter zum Ausprobieren. */
(function(root){
const KARTEN=root.KARTEN||require('./karte.js');
const MON=['März','April','Mai','Juni','Juli','August','September','Oktober','November','Dezember','Januar','Februar'],SEAS=['Frühling','Sommer','Herbst','Winter'];
const seas=m=>Math.floor((m%12)/3),clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),ss=(a,b,x)=>{const t=clamp((x-a)/(b-a),0,1);return t*t*(3-2*t)},lerp=(a,b,t)=>a+(b-a)*t;
const R=s=>{const a=s.rs=(s.rs+0x6D2B79F5)|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296};
const hash=(x,y)=>{const s=Math.sin(x*127.1+y*311.7)*43758.5453;return s-Math.floor(s)};
const noise=(x,y)=>{const i=Math.floor(x),j=Math.floor(y),f=ss(0,1,x-i),q=ss(0,1,y-j);return lerp(lerp(hash(i,j),hash(i+1,j),f),lerp(hash(i,j+1),hash(i+1,j+1),f),q)};

/* ---------- Land ---------- */
const KN=root.KARTE||(typeof process!=='undefined'&&process.env.KARTE)||'nordland',K=KARTEN[KN],F=K.felder,FID=Object.keys(F),W3=Math.sqrt(3)*K.R,DZ=K.R*1.5,C0=F[K.start].c,R0=F[K.start].r;
const fx=(c,r)=>W3*(c-C0+((r&1)-(R0&1))*.5),fz=r=>DZ*(r-R0);for(const i of FID){F[i].x=fx(F[i].c,F[i].r);F[i].z=fz(F[i].r)}
const AT={};for(const i of FID)AT[F[i].c+','+F[i].r]=i;
const near=(x,z)=>{const r0=Math.round(z/DZ)+R0,o=[];for(let r=r0-1;r<=r0+1;r++){const c=Math.round(x/W3-((r&1)-(R0&1))*.5)+C0;for(let k=c-1;k<=c+1;k++){const X=fx(k,r),Z=fz(r);o.push({c:k,r,d:Math.hypot(X-x,Z-z)})}}return o.sort((a,b)=>a.d-b.d)};
const feldAt=(x,z)=>{const n=near(x,z)[0];return AT[n.c+','+n.r]||null};
const typ=(c,r)=>{const i=AT[c+','+r],q=K.rand;return i?F[i].t:r<q.meerNordVorR||c<0&&r<q.meerWestVorR?'M':r>q.bergNachR?'G':'E'};
const nachbar=(a,b)=>Math.hypot(F[a].x-F[b].x,F[a].z-F[b].z)<K.R*2;
const fd=(x,z)=>{let b=1e9;const P=K.fluss;for(let i=0;i<P.length-1;i++){const[a,c]=P[i],dx=P[i+1][0]-a,dz=P[i+1][1]-c,t=clamp(((x-a)*dx+(z-c)*dz)/(dx*dx+dz*dz),0,1);b=Math.min(b,Math.hypot(x-a-dx*t,z-c-dz*t))}return b+(noise(x/9,z/9)-.5)*2.4};
/* Höhe: Feldtypen fließen ineinander, damit die Kacheln nicht auffallen */
const wt=(x,z)=>{const w={M:0,G:0,W:0,S:0,C:0,K:0,E:0};let s=0;const X=x+(noise(x/14+5,z/14)-.5)*16,Z=z+(noise(x/14,z/14+9)-.5)*16;for(const n of near(X,Z)){const k=Math.exp(-n.d*n.d/330);w[typ(n.c,n.r)]+=k;s+=k}for(const k in w)w[k]/=s;return w};
const H=(x,z)=>{const w=wt(x,z),land=1-w.M;let y=.5+w.W*(1.5+7*noise(x/17,z/17))+w.G*(5+24*Math.pow(noise(x/19+3,z/19),1.6)+5*noise(x/7,z/7))+w.C*(noise(x/8,z/8)>.62?-1.2:.6)+w.K*1.2*noise(x/20,z/20);
 const d=fd(x,z);if(d<26)y=lerp(Math.min(y,.6),y,ss(5,24,d));if(d<4.2&&land>.4)y=lerp(-2.2,y,ss(1.6,4.2,d));return lerp(-3.5,y,ss(.36,.56,land))};
const wasser=(x,z)=>{if(fd(x,z)<13)return true;for(let a=0;a<8;a++)if(H(x+Math.cos(a*.785)*12,z+Math.sin(a*.785)*12)<-1.5)return true;return false};
const windQ=(x,z)=>{const w=wt(x,z);return w.M*1.5+w.K*1.26+w.W*(.86+.32*noise(x/17,z/17))+w.G*1+w.E*.84+w.C*.84+w.S*.68};
const sonnQ=(x,z)=>clamp(1+z/520+(feldAt(x,z)==='sonne'?.14:0),.8,1.3);
const wort=q=>q>1.35?'stürmisch':q>1.15?'sehr gut':q>.95?'gut':q>.8?'mittel':'schwach';
/* Bauraster: kleine Sechsecke */
const CP=4.4,CZ=CP*Math.sqrt(3)/2,snap=(x,z)=>{const r=Math.round(z/CZ),o=(r&1)*.5,c=Math.round(x/CP-o);return[+((c+o)*CP).toFixed(2),+(r*CZ).toFixed(2)]};

/* ---------- Was man bauen kann ---------- */
const PF={hh:[.34,.3,.28,.28,.3,.4,.64,.76,.6,.48,.46,.5,.58,.5,.45,.47,.6,.82,.98,1,.92,.77,.58,.43],
 stadt:[.45,.41,.39,.38,.41,.5,.68,.82,.86,.86,.86,.88,.9,.86,.84,.84,.88,.96,1,.98,.9,.78,.64,.52],
 band:[.9,.9,.9,.9,.9,.92,.95,1,1,1,1,1,1,1,1,1,1,.97,.95,.95,.93,.92,.9,.9],
 tag:[.25,.25,.25,.25,.3,.5,.85,1,1,1,1,1,.95,1,1,1,.95,.8,.6,.45,.35,.3,.25,.25],
 flug:[.35,.3,.3,.35,.6,.85,1,1,.95,.9,.9,.9,.9,.9,.9,.95,1,1,1,.95,.85,.7,.5,.4]};
/* Spannungsebenen. lv: welche ein Gebäude anschließen kann */
const L=[{n:'20 kV',a:'Holzmasten',cap:8,max:20.5,c:6,mon:40,loss:.0035},{n:'110 kV',a:'Stahlmasten',cap:40,max:64,c:12,mon:42,loss:.0009},{n:'380 kV',a:'Höchstspannung',cap:160,max:150,c:36,mon:50,loss:.00025,skill:'hv'}];
const T={
 dorf:{g:'Wohnen',art:'Dorf',p:'hh',w:1.35,pr:218,lv:[0],r:5},kstadt:{g:'Wohnen',art:'Kleinstadt',p:'hh',w:1.3,pr:202,lv:[0,1],r:7.5},stadt:{g:'Wohnen',art:'Stadt',p:'stadt',w:1.2,pr:158,lv:[1],r:11},gstadt:{g:'Wohnen',art:'Großstadt',p:'stadt',w:1.15,pr:142,lv:[1,2],r:15},
 saege:{g:'Gewerbe',art:'Sägewerk',p:'tag',w:1,pr:188,lv:[0],r:4},fabrik:{g:'Gewerbe',art:'Fabrik',p:'tag',w:1,pr:158,lv:[0,1],r:5},kuehl:{g:'Gewerbe',art:'Kühlhaus',p:'band',w:.9,pr:166,lv:[0],r:4},hafen:{g:'Gewerbe',art:'Hafen',p:'band',w:1,pr:138,lv:[1],r:8},flug:{g:'Gewerbe',art:'Flughafen',p:'flug',w:1.05,pr:175,lv:[1],r:10},rz:{g:'Industrie',art:'Rechenzentrum',p:'band',w:.95,pr:128,lv:[1],r:6},stahl:{g:'Industrie',art:'Stahlwerk',p:'band',w:1,pr:114,lv:[1],r:9},chemie:{g:'Industrie',art:'Chemiepark',p:'band',w:1,pr:116,lv:[1,2],r:10},
 alt:{t:'g',src:'gas',art:'altes Gaskraftwerk',mw:3,mc:112,up:10,lv:[0],r:4},grenz:{t:'n',art:'Grenzkuppelstelle',mw:25,lv:[1],r:5},
 sp:{b:'Netz',art:'Schaltpunkt',c:70,mon:1,up:1,lv:[0],r:2.2,d:'Verzweigt oder verlängert 20-kV-Leitungen.'},
 uw:{b:'Netz',art:'Umspannwerk',c:450,mon:1,up:4,lv:[0,1],tr:25,r:4,d:'Verbindet 20 kV mit 110 kV. Schafft 25 MW.'},
 uw3:{b:'Netz',art:'Großumspannwerk',c:2300,mon:3,up:22,lv:[1,2],tr:130,r:5.5,skill:'hv',d:'Verbindet 110 kV mit 380 kV. Schafft 130 MW.'},
 wind:{b:'Erneuerbar',t:'g',src:'wind',art:'Windpark',mw:6,c:1800,mon:2,up:32,lv:[0],r:4,mc:0,d:'Kostenloser Strom, wenn Wind weht.'},
 solar:{b:'Erneuerbar',t:'g',src:'solar',art:'Solarpark',mw:5,c:950,mon:1,up:14,lv:[0],r:4,mc:0,d:'Günstig, liefert aber nur am Tag.'},
 wasser:{b:'Erneuerbar',t:'g',src:'wasser',art:'Wasserkraftwerk',mw:10,c:3200,mon:4,up:12,lv:[0,1],r:4,mc:0,d:'Läuft fast immer. Nur am Fluss in den Bergen.'},
 off:{b:'Erneuerbar',t:'g',src:'wind',art:'Windpark auf See',mw:40,c:11500,mon:6,up:60,lv:[1],r:8,mc:0,skill:'off',d:'Viel Wind, weit weg von allen.'},
 bat:{b:'Erneuerbar',t:'g',src:'bat',art:'Batteriespeicher',mw:6,mwh:24,c:1100,mon:1,up:6,lv:[0,1],r:3.4,skill:'bat',d:'Lädt mit Überschuss, hilft am Abend.'},
 gas:{b:'Brennstoff',t:'g',src:'gas',art:'Gaskraftwerk',mw:12,c:1900,mon:3,up:26,lv:[0,1],r:4.4,d:'Springt sofort ein. Der Gaspreis schwankt.'},
 kohle:{b:'Brennstoff',t:'g',src:'kohle',art:'Steinkohlekraftwerk',mw:30,c:4700,mon:5,up:78,lv:[1],r:5.5,ww:1,d:'Viel Leistung. Braucht Kühlwasser.'},
 braun:{b:'Brennstoff',t:'g',src:'braun',art:'Braunkohlekraftwerk',mw:36,c:5200,mon:5,up:95,lv:[1],r:6.5,feld:'C',d:'Sehr billiger Brennstoff, nur im Kohlerevier.'},
 atom:{b:'Brennstoff',t:'g',src:'atom',art:'Kernkraftwerk',mw:90,c:21000,mon:12,up:260,lv:[1,2],r:8,ww:1,skill:'atom',d:'Riesige Leistung, teuer, lange Bauzeit.'},
 pw:{t:'g',src:'wind',art:'fremder Windpark',mw:8,lv:[0],r:4.4,mc:58,priv:1},ps:{t:'g',src:'solar',art:'fremder Solarpark',mw:6,lv:[0],r:4.4,mc:48,priv:1}};
for(const k in T)T[k].t=T[k].t||(T[k].b?'k':'c');
const SRC={solar:'Sonne',wind:'Wind',wasser:'Wasser',atom:'Kernkraft',braun:'Braunkohle',kohle:'Steinkohle',bat:'Speicher',gas:'Gas',imp:'Import'};

/* ---------- Firma: Abteilungen und Meilensteine ---------- */
const SK={Bau:[{id:'crew2',n:'Zweiter Bautrupp',c:1,d:'Zwei Baustellen gleichzeitig.'},{id:'fertig',n:'Fertigteile',c:1,d:'Lange Bauten sind einen Monat schneller.'},{id:'crew3',n:'Dritter Bautrupp',c:2,d:'Drei Baustellen gleichzeitig.'},{id:'crew4',n:'Vierter Bautrupp',c:3,d:'Vier Baustellen gleichzeitig.'}],
 Netz:[{id:'sturm',n:'Sturmfeste Masten',c:1,d:'Stürme reißen nur noch halb so viele Leitungen um.'},{id:'hv',n:'380 kV',c:2,d:'Höchstspannung und Großumspannwerke.'},{id:'trafo',n:'Starke Trafos',c:2,d:'Umspannwerke schaffen die Hälfte mehr.'},{id:'auto',n:'Störungsdienst',c:2,d:'Umgestürzte Leitungen werden sofort und ohne Bautrupp repariert.'}],
 Erzeugung:[{id:'bat',n:'Batteriespeicher',c:1,d:'Überschuss für den Abend aufheben.'},{id:'rotor',n:'Größere Rotoren',c:2,d:'Deine Windparks liefern ein Fünftel mehr.'},{id:'off',n:'Wind auf See',c:2,d:'Windparks im Meer bauen.'},{id:'atom',n:'Kernkraft',c:3,d:'Kernkraftwerke bauen.'}],
 Handel:[{id:'boerse',n:'Börsenzugang',c:1,d:'Besserer Preis beim Kauf und Verkauf ins Ausland.'},{id:'vertrag',n:'Brennstoffverträge',c:1,d:'Preis für Gas oder Kohle ein Jahr lang festschreiben.'},{id:'bank',n:'Gute Bonität',c:1,d:'Doppelt so hoher Kredit, bis zu vier gleichzeitig.'},{id:'ruf',n:'Guter Ruf',c:2,d:'Doppelte Prämien bei Anschlüssen.'}]};
const has=(s,k)=>!!s.sk[k],skill=(s,k)=>{for(const a in SK){const i=SK[a].findIndex(x=>x.id===k);if(i>=0)return{a,i,...SK[a][i],prev:i?SK[a][i-1].id:null}}};
const canSkill=(s,k)=>{const x=skill(s,k);return has(s,k)?'Schon da':x.prev&&!has(s,x.prev)?'Erst „'+skill(s,x.prev).n+'“':s.pt<x.c?(x.c>1?x.c+' Punkte nötig':'1 Punkt nötig'):''};
const learn=(s,k)=>{if(canSkill(s,k))return false;s.pt-=skill(s,k).c;s.sk[k]=1;return true};
const crews=s=>1+has(s,'crew2')+has(s,'crew3')+has(s,'crew4');
const MS=[{id:'licht',n:'Licht an',d:'Altdorf versorgen',f:s=>s.st.orte>=1},{id:'drei',n:'Drei Kunden',d:'3 Kunden am Netz',f:s=>s.st.orte>=3},{id:'uw',n:'Hochspannung',d:'2 Umspannwerke mit 110 kV verbinden',f:s=>s.lines.some(l=>l.v===1&&l.st==='ok'&&s.sites[l.a].k==='uw'&&s.sites[l.b].k==='uw')},{id:'f3',n:'Expansion',d:'3 Felder besitzen',f:s=>s.own.length>=3},{id:'mw10',n:'10 Megawatt',d:'10 MW Spitze versorgen',f:s=>s.st.mw>=10},{id:'ruhe',n:'Verlässlich',d:'6 Monate ohne Ausfall',f:s=>s.st.ruhe>=6},{id:'anf',n:'Gute Nachbarn',d:'2 Anfragen erfüllen',f:s=>s.st.anf>=2},{id:'sturm',n:'Sturmerprobt',d:'Einen Sturm ohne Ausfall überstehen',f:s=>s.st.sturm>0},{id:'mw25',n:'25 Megawatt',d:'25 MW Spitze versorgen',f:s=>s.st.mw>=25},{id:'gruen',n:'Grüner Monat',d:'Einen Monat mit 70 % Erneuerbaren, ab 10 MW',f:s=>s.st.gruen>=.7&&s.st.mw>=10},{id:'f7',n:'Regionalversorger',d:'7 Felder besitzen',f:s=>s.own.length>=7},{id:'mw60',n:'60 Megawatt',d:'60 MW Spitze versorgen',f:s=>s.st.mw>=60},{id:'jahr',n:'Ein Jahr Licht',d:'12 Monate ohne Ausfall',f:s=>s.st.ruhe>=12},{id:'f12',n:'Landesnetz',d:'12 Felder besitzen',f:s=>s.own.length>=12},{id:'mw120',n:'120 Megawatt',d:'120 MW Spitze versorgen',f:s=>s.st.mw>=120},{id:'alle',n:'Ganz Nordland',d:'Alle Felder besitzen',f:s=>s.own.length>=FID.length}];

/* ---------- Wetter, Preise, Bedarf ---------- */
const sunAt=(h,q)=>{const[a,b,k]=[[6,19.5,.74],[5,21,.9],[7,18,.54],[8.3,16.4,.26]][q];return h>a&&h<b?Math.sin((h-a)/(b-a)*Math.PI)**1.2*k:0};
const windF=(w,q)=>{const v=w*q;return v<.05?0:Math.min(1,1.1*v**1.25)},AVG=[.42,.31,.46,.52];
const weather=(s,m)=>{const q=seas(m),w=clamp(AVG[q]+(R(s)-.5)*.4,.1,.9),ph=R(s)*24,a=.1+R(s)*.16,o={wind:Array.from({length:24},(_,i)=>+clamp(w+a*Math.sin((i+ph)/24*6.283)+a*.5*Math.sin((i+ph)/9*6.283),.02,1).toFixed(3)),sun:+(.6+R(s)*.4).toFixed(2),cold:1};
 if(m%12===7){o.storm=16;o.wind=o.wind.map((v,i)=>+Math.min(1,v+Math.max(0,.6-Math.abs(i-17)*.07)).toFixed(3))}
 if(m%12===10&&R(s)<.6&&m>12){o.calm=1;o.cold=1.1;o.wind=o.wind.map((v,i)=>+(.05+.04*Math.sin(i/4)).toFixed(3))}
 if(m%12===5&&R(s)<.45){o.hitze=1;o.sun=1}return o};
const price=(s,src)=>({gas:s.vt.gas?s.vt.gas.p:s.px.gas,kohle:s.vt.kohle?s.vt.kohle.p:s.px.kohle,braun:46,atom:14}[src]);
const mcost=(s,o)=>{const t=T[o.k];return t.mc??price(s,t.src)};
const load=(s,o,m,h,cold=1)=>{const c=T[o.k],q=seas(m),k=q===3?c.w*cold:q===1?1-(c.w-1)*.35:1+(c.w-1)*.35;return o.mw*PF[c.p][h]*k};
const peakOf=o=>o.mw*Math.max(1,T[o.k].w);
const wq=q=>[1,.72,.8,.9][q];
const cap=(s,o,h,m,wx)=>{const t=T[o.k],mw=o.mw||t.mw,q=seas(m);if(t.src==='wind')return mw*windF(wx.wind[h],o.q||1)*(has(s,'rotor')&&!t.priv?1.2:1);if(t.src==='solar')return mw*sunAt(h+.5,q)*wx.sun*(o.q||1);if(t.src==='wasser')return mw*wq(q)*(wx.hitze?.6:1);return mw*(wx.hitze&&t.ww?.7:1)};

/* ---------- Netz: Strom sucht sich den günstigsten Weg (Minimale-Kosten-Fluss) ---------- */
const dist=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z);
function solve(s,gen,dem,out){const ids=Object.keys(s.sites),ix={};let n=0;for(const i of ids)ix[i]=(n++)*3;let nn=n*3;const S=nn++,Z=nn++,cnt=nn+gen.length+dem.length,hd=new Int32Array(cnt).fill(-1),to=[],cp=[],co=[],nx=[];
 const add=(a,b,c,w)=>{to.push(b);cp.push(c);co.push(w);nx.push(hd[a]);hd[a]=to.length-1;to.push(a);cp.push(0);co.push(-w);nx.push(hd[b]);hd[b]=to.length-1;return to.length-2};
 const ge=gen.map(g=>{const u=nn++;for(const l of T[g.o.k].lv)add(u,ix[g.o.id]+l,1e4,0);return add(S,u,g.c,g.w)}),de=dem.map(d=>{const u=nn++;for(const l of T[d.o.k].lv)add(ix[d.o.id]+l,u,1e4,0);return add(u,Z,d.c,-d.v)});
 const tr={};for(const i of ids){const o=s.sites[i],t=T[o.k];if(!t.tr||o.st!=='ok')continue;const c=t.tr*(has(s,'trafo')?1.5:1),a=ix[i]+t.lv[0],b=ix[i]+t.lv[1];tr[i]=[add(a,b,c,.4),add(b,a,c,.4)]}
 const le=s.lines.map(l=>{if(l.st!=='ok'||out&&out.includes(l.id))return null;const a=ix[l.a]+l.v,b=ix[l.b]+l.v,c=L[l.v].cap,w=.2+l.d*L[l.v].loss*90;return[add(a,b,c*.6,w),add(a,b,c*.4,w+2),add(b,a,c*.6,w),add(b,a,c*.4,w+2)]});
 const D=new Float64Array(cnt),pe=new Int32Array(cnt),inq=new Uint8Array(cnt);
 for(let it=0;it<900;it++){D.fill(1e9);D[S]=0;const q=[S];for(let qi=0;qi<q.length;qi++){const u=q[qi];inq[u]=0;for(let e=hd[u];e>=0;e=nx[e])if(cp[e]>1e-6&&D[u]+co[e]<D[to[e]]-1e-6){D[to[e]]=D[u]+co[e];pe[to[e]]=e;if(!inq[to[e]]){inq[to[e]]=1;q.push(to[e])}}}
  if(D[Z]>-1e-5)break;let f=1e9;for(let v=Z;v!==S;v=to[pe[v]^1])f=Math.min(f,cp[pe[v]]);for(let v=Z;v!==S;v=to[pe[v]^1]){cp[pe[v]]-=f;cp[pe[v]^1]+=f}}
 return{g:ge.map(e=>cp[e^1]),d:de.map(e=>cp[e^1]),l:le.map(e=>e?cp[e[0]^1]+cp[e[1]^1]-cp[e[2]^1]-cp[e[3]^1]:0),t:Object.fromEntries(Object.entries(tr).map(([i,e])=>[i,Math.abs(cp[e[0]^1]-cp[e[1]^1])]))}}
const all=(s,t)=>Object.values(s.sites).filter(o=>T[o.k].t===t&&o.st==='ok'),cust=s=>all(s,'c').filter(o=>o.on);
const linesOf=(s,id)=>s.lines.filter(l=>l.a===id||l.b===id);
const ip=(s,h,q,wx)=>84+(h>=16&&h<=21?80:h>=6&&h<=9?34:0)+(q===3?22:0)+(wx.calm?60:0)+(s.px.gas-98)*.4-(has(s,'boerse')?14:0),ep=(s,h,q,wx)=>clamp(56-44*sunAt(h+.5,q)*wx.sun-22*wx.wind[h]+(h>=16&&h<=21?24:0)+(has(s,'boerse')?14:0),5,120);

/* Ein ganzer Tag */
function runDay(s,m,wx,o={}){const z=()=>new Array(24).fill(0),q=seas(m),D={load:z(),srv:z(),exp:z(),chg:z(),lost:z(),loss:z(),line:s.lines.map(()=>z()),tr:{},cust:{},gen:{},off:Array(24),rev:0,fuel:{},impc:0,ppa:0,expr:0,comp:0,lossc:0,E:0,U:0,green:0,soc:z()};
 for(const k in SRC)D[k]=z();const cs=cust(s),gs=all(s,'g').filter(x=>linesOf(s,x.id).length),ns=all(s,'n').filter(x=>linesOf(s,x.id).some(l=>l.st!=='bau'));
 for(const c of cs)D.cust[c.id]={l:z(),s:z()};for(const g of[...gs,...ns])D.gen[g.id]=z();
 const bat=gs.filter(g=>g.k==='bat'),soc={};let BE=0;for(const b of bat){soc[b.id]=(o.soc??s.soc[b.id]??.4)*T.bat.mwh;BE+=T.bat.mwh}
 for(const h of o.hours||[...Array(24).keys()]){const gen=[],dem=[],eve=h>=16&&h<=22;let pot=0;
  for(const g of gs){const t=T[g.k];if(t.src==='bat'){gen.push({o:g,src:'bat',c:Math.min(t.mw,soc[g.id]),w:eve&&s.rule.bat?75:600});continue}const c=cap(s,g,h,m,wx),w=mcost(s,g);if(t.src==='wind'||t.src==='solar')pot+=c;gen.push({o:g,src:t.src,c,w})}
  const pi=ip(s,h,q,wx),pe=ep(s,h,q,wx);for(const n of ns)gen.push({o:n,src:'imp',c:T.grenz.mw*(wx.calm?.7:1),w:s.rule.imp?pi:Math.max(260,pi),p:pi});
  for(const c of cs)dem.push({o:c,c:load(s,c,m,h,wx.cold),v:1500});const nc=dem.length;for(const b of bat)dem.push({o:b,c:Math.min(T.bat.mw,(T.bat.mwh-soc[b.id])/.9),v:58});const nb=dem.length;for(const n of ns)dem.push({o:n,c:T.grenz.mw,v:Math.min(pe,pi-3)});
  const f=solve(s,gen,dem,o.out&&h>=(o.from??0)?o.out:null);
  D.off[h]=gen.map((g,k)=>({id:g.o.id,src:g.src,c:g.c,w:g.src==='bat'?75:g.p??g.w,g:f.g[k]}));
  gen.forEach((g,k)=>{const v=f.g[k];D[g.src][h]+=v;D.gen[g.o.id][h]=v;if(g.src==='imp')D.impc+=v*pi;else if(g.src==='bat')soc[g.o.id]-=v;else if(T[g.o.k].priv)D.ppa+=v*g.w;else if(g.w)D.fuel[g.src]=(D.fuel[g.src]||0)+v*g.w;if('solar wind wasser'.includes(g.src))D.green+=v});
  cs.forEach((c,k)=>{const l=dem[k].c,v=f.d[k];D.load[h]+=l;D.srv[h]+=v;D.cust[c.id].l[h]=l;D.cust[c.id].s[h]=v;D.rev+=v*(c.pr||T[c.k].pr);D.E+=l;const u=Math.max(0,l-v);if(u>.01){D.U+=u;D.comp+=u*150}});
  bat.forEach((b,k)=>{const v=f.d[nc+k];D.chg[h]+=v;soc[b.id]=Math.min(T.bat.mwh,soc[b.id]+v*.9);D.soc[h]+=soc[b.id]/BE});ns.forEach((n,k)=>{const v=f.d[nb+k];D.exp[h]+=v;D.expr+=v*pe;D.gen[n.id][h]-=v});
  D.lost[h]=Math.max(0,pot-D.wind[h]-D.solar[h]);f.l.forEach((v,k)=>{D.line[k][h]=v;D.loss[h]+=Math.abs(v)*s.lines[k].d*L[s.lines[k].v].loss});D.lossc+=D.loss[h]*85;for(const i in f.t)(D.tr[i]=D.tr[i]||z())[h]=f.t[i]}
 D.end={};for(const b of bat)D.end[b.id]=soc[b.id]/T.bat.mwh;for(const k of['rev','impc','ppa','expr','comp','lossc'])D[k]*=.03;for(const k in D.fuel)D.fuel[k]*=.03;D.fuels=Object.values(D.fuel).reduce((a,b)=>a+b,0);return D}

/* Härteste Stunde des Jahres: kommt genug an, wenn kein Wind weht und keine Sonne scheint? */
function outlook(s){const y=Math.floor(s.m/12)*12,o=[];let hard={load:0,m:s.m,h:19};const cs=cust(s),gs=all(s,'g').filter(g=>linesOf(s,g.id).some(l=>l.st!=='bau')),ns=all(s,'n').filter(g=>linesOf(s,g.id).some(l=>l.st!=='bau'));
 for(let k=0;k<12;k++){const m=y+k,q=seas(m);let pk=0,ph=19;for(let h=0;h<24;h++){let v=0;for(const c of cs)v+=load(s,c,m,h);if(v>pk){pk=v;ph=h}}let sure=ns.length*T.grenz.mw*.7,exp=0;for(const g of gs){const t=T[g.k];if(t.src==='wind')exp+=t.mw*windF(AVG[q],g.q||1);else if(t.src==='solar')exp+=t.mw*sunAt(ph+.5,q)*.8;else sure+=t.src==='wasser'?t.mw*wq(q):t.mw}o.push({m,pk,ph,sure,exp:sure+exp});if(pk>hard.load+1e-6)hard={load:pk,m,h:ph}}
 const d=runDay(s,hard.m,{wind:Array(24).fill(.05),sun:.3,cold:1,calm:1},{hours:[hard.h],soc:1});return{mon:o,peak:hard,safe:Math.min(hard.load,d.srv[hard.h]),sure:o.find(x=>x.m===hard.m).sure}}
/* Wer sitzt im Dunkeln, wenn genau diese Leitung ausfällt? */
function critical(s,only){const h=19,wx={wind:Array(24).fill(.4),sun:.6,cold:1},m=Math.floor(s.m/12)*12+9,run=out=>runDay(s,m,wx,{hours:[h],soc:.8,out,from:0}),b=run(),r={},cs=cust(s);for(const l of only||s.lines)if(l.st==='ok'){const d=run([l.id]);r[l.id]=cs.filter(c=>d.cust[c.id].l[h]-d.cust[c.id].s[h]>.05+Math.max(0,b.cust[c.id].l[h]-b.cust[c.id].s[h])).map(c=>c.id)}return r}

/* ---------- Bauen ---------- */
const short=(s,k)=>has(s,'fertig')&&k>1?k-1:k;
const canPlace=(s,k,x,z,fuer)=>{const t=T[k],f=feldAt(x,z);if(!f||!s.own.includes(f))return'Das Feld gehört dir noch nicht';const y=H(x,z),sea=y<-1.4;if(k==='off'){if(!sea)return'Nur im Meer'}else if(k==='wasser'){if(fd(x,z)>8||fd(x,z)<3.4)return'Nur direkt am Fluss';if(!['G','S'].includes(F[f].t))return'Nur am Fluss in den Bergen oder im Kessel'}else{if(sea)return'Nicht im Wasser';if(fd(x,z)<4.2+t.r*.5)return'Zu nah am Fluss'}
 if(t.feld&&F[f].t!==t.feld)return'Nur im Kohlerevier';if(t.ww&&!wasser(x,z))return'Braucht Fluss oder Küste in der Nähe';for(const i in s.sites){const o=s.sites[i];if(Math.hypot(o.x-x,o.z-z)<(t.r+T[o.k].r)*.94)return'Zu nah an '+o.n}
 /* Plätze offener Anfragen bleiben reserviert */
 for(const q of s.ask)if(q.id!==fuer)for(const p of q.spots)if(Math.hypot(p.x-x,p.z-z)<(t.r+T[q.k].r)*.94)return'Reserviert für '+q.n;return''};
const pay=(s,c)=>s.over?'Spiel beendet':s.cash<c?'Dir fehlen '+Math.ceil(c-s.cash)+' Tsd. €':'';
const num={};const nameFor=(s,k,f)=>{const b=F[f].n+' '+({uw:'Umspannwerk',uw3:'Großumspannwerk',sp:'Schaltpunkt',wind:'Windpark',solar:'Solarpark',pw:'Windpark (fremd)',ps:'Solarpark (fremd)',off:'Seewind',bat:'Speicher'}[k]||T[k].art),n=Object.values(s.sites).filter(o=>o.k===k&&o.f===f).length;return n?b+' '+(n+1):b};
const put=(s,k,x,z,e={})=>{const f=feldAt(x,z),id='b'+s.nl++,t=T[k],o={id,k,f,n:e.n||nameFor(s,k,f),x,z,st:'ok',m:s.m,...e};if(t.src==='wind')o.q=+windQ(x,z).toFixed(2);if(t.src==='solar')o.q=+sonnQ(x,z).toFixed(2);s.sites[id]=o;return o};
function place(s,k,x,z){[x,z]=snap(x,z);if(T[k].skill&&!has(s,T[k].skill)||canPlace(s,k,x,z)||pay(s,T[k].c))return null;const o=put(s,k,x,z,{st:'bau'}),n=short(s,T[k].mon);s.cash-=T[k].c;s.proj.push({t:'site',id:o.id,left:n,of:n,c:T[k].c,m:s.m});return o}
const same=(a,b)=>T[a.k].lv.filter(v=>T[b.k].lv.includes(v));
const lineCost=(d,v)=>Math.round((d*L[v].c+15)/5)*5,lineMon=(s,d,v)=>short(s,Math.max(1,Math.ceil(d/L[v].mon)));
/* Das Spiel wählt die passende Spannung: die höchste, die beide Enden können und die weit genug reicht */
function planLine(s,a,b,want){a=s.sites[a];b=s.sites[b];if(!a||!b||a===b)return{e:'Zieh auf einen anderen Ort'};if([a,b].some(o=>!s.own.includes(o.f)))return{e:'Das Feld gehört dir noch nicht'};let v=same(a,b);const d=dist(a,b);if(!v.length)return{e:'Unterschiedliche Spannung: Dazwischen gehört ein Umspannwerk'};
 const ok=v.filter(k=>(!L[k].skill||has(s,L[k].skill)));if(!ok.length)return{e:'Dafür brauchst du „380 kV“ aus dem Firmenplan'};const reach=ok.filter(k=>d<=L[k].max);if(!reach.length){const k=Math.max(...ok);return{e:'Zu weit: '+L[k].n+' reicht '+Math.floor(L[k].max)+' km, das sind '+Math.round(d)}}
 const k=reach.includes(want)?want:reach[reach.length-1];const n=s.lines.filter(l=>l.v===k&&(l.a===a.id&&l.b===b.id||l.a===b.id&&l.b===a.id)).length;const c=lineCost(d,k),r={v:k,d,c,mon:lineMon(s,d,k),opts:reach,n};if(n>1)r.e='Mehr als zwei Leitungen passen hier nicht';else r.e=pay(s,c);return r}
function buildLine(s,a,b,want){const p=planLine(s,a,b,want);if(p.e)return null;const l={id:s.nl++,a,b,v:p.v,d:+p.d.toFixed(1),st:'bau',n:p.n};s.cash-=p.c;s.lines.push(l);s.proj.push({t:'line',id:l.id,left:p.mon,of:p.mon,c:p.c,m:s.m});return l}
const fixCost=l=>Math.round(lineCost(l.d,l.v)*.2/5)*5,canFix=(s,l)=>s.proj.some(p=>p.t==='fix'&&p.id===l.id)?'Reparatur läuft':pay(s,fixCost(l));
function fix(s,l){if(canFix(s,l))return false;s.cash-=fixCost(l);s.proj.unshift({t:'fix',id:l.id,left:1,of:1,c:fixCost(l),m:s.m});return true}
function cancel(s,p){if(p.m!==s.m)return false;if(p.t==='site'&&linesOf(s,p.id).length)return false;s.cash+=p.c;s.proj=s.proj.filter(x=>x!==p);if(p.t==='line')s.lines=s.lines.filter(l=>l.id!==p.id);if(p.t==='site')delete s.sites[p.id];return true}
function scrap(s,o){if(o.a){s.lines=s.lines.filter(x=>x!==o);s.proj=s.proj.filter(p=>p.id!==o.id);return}for(const l of linesOf(s,o.id))scrap(s,l);delete s.sites[o.id];s.proj=s.proj.filter(p=>p.id!==o.id)}
const loanSum=s=>has(s,'bank')?3000:1500;
function loan(s){if(s.loans.length>=(has(s,'bank')?4:2))return false;s.loans.push({c:loanSum(s)/20,n:24});s.cash+=loanSum(s);return true}
function deal(s,k){if(!has(s,'vertrag')||s.vt[k])return false;s.vt[k]={p:Math.round(s.px[k]*1.06),n:12};return true}

/* ---------- Felder ---------- */
const condT=c=>({orte:c.v+' Kunden am Netz',mw:c.v+' MW Spitze versorgt',uw:c.v+' Umspannwerke',ruhe:c.v+' Monate ohne Ausfall',felder:c.v+' Felder besitzen'}[c.k]);
const condV=(s,c)=>({orte:s.st.orte,mw:s.st.mw,uw:all(s,'k').filter(o=>o.k==='uw').length,ruhe:s.st.best,felder:s.own.length}[c.k]);
const canField=(s,f)=>s.own.includes(f)?'Gehört dir':!s.own.some(o=>nachbar(o,f))?'Grenzt noch nicht an dein Gebiet':condV(s,F[f].cond)<F[f].cond.v?'Bedingung noch nicht erfüllt':pay(s,F[f].preis);
function buyField(s,f){if(canField(s,f))return false;s.cash-=F[f].preis;s.own.push(f);return true}

/* ---------- Anfragen ---------- */
const ASK=[{k:'saege',n:['Sägewerk Holzer','Tischlerei Brandt'],mw:[1,2],ab:4},{k:'kuehl',n:['Kühlhaus Frost','Molkerei Alpina','Großbäckerei Korn'],mw:[1.5,3],ab:4},{k:'fabrik',n:['Fahrradwerk','Papierfabrik','Möbelfabrik','Batteriefabrik'],mw:[2.5,6],ab:9},{k:'rz',n:['Serverfarm','Rechenzentrum Nordlicht'],mw:[8,14],ab:24},{k:'pw',n:['Bürgerwindpark','Windpark Investor AG'],ab:6},{k:'ps',n:['Solarpark Genossenschaft','Solarpark Investor AG'],ab:6}];
function request(s){const mw=s.st.mw,a=ASK.filter(a=>mw>=a.ab);if(!a.length)return null;const q=a[Math.floor(R(s)*a.length)],t=T[q.k],free=[];
 for(let i=0;i<140&&free.length<3;i++){const f=s.own[Math.floor(R(s)*s.own.length)];if(F[f].t==='M'){R(s);R(s);continue}const[x,z]=snap(F[f].x+(R(s)-.5)*46,F[f].z+(R(s)-.5)*50);if(feldAt(x,z)!==f||canPlace(s,q.k,x,z)||H(x,z)>9||free.some(o=>Math.hypot(o.x-x,o.z-z)<16)||free[0]&&Math.hypot(free[0].x-x,free[0].z-z)>75)continue;
  let d=1e9;for(const i in s.sites){const o=s.sites[i];if(o.st==='ok'&&T[o.k].lv.some(v=>t.lv.includes(v))&&T[o.k].t==='k')d=Math.min(d,Math.hypot(o.x-x,o.z-z))}free.push({x,z,f,d:Math.round(d),q:t.src==='wind'?+windQ(x,z).toFixed(2):t.src==='solar'?+sonnQ(x,z).toFixed(2):0})}
 if(!free.length)return null;const one=R(s)<.3&&t.t==='c';const sp=one?free.slice(0,1):free,o={id:'q'+s.nl++,k:q.k,n:q.n[Math.floor(R(s)*q.n.length)],mw:t.mw||+(q.mw[0]+R(s)*(q.mw[1]-q.mw[0])).toFixed(1),until:s.m+3,spots:sp};
 /* Abgelegene Plätze zahlen mehr */
 if(t.t==='c')for(const p of sp){const far=clamp((p.d===1e9?60:p.d)/40,0,1);p.pr=Math.round(t.pr*(.94+.2*far+R(s)*.06));p.b=Math.round(o.mw*(90+140*far+R(s)*40)/10)*10}
 s.ask.push(o);return o}
function answer(s,id,i){const q=s.ask.find(x=>x.id===id);if(!q)return null;if(i==null){s.ask=s.ask.filter(x=>x!==q);return null}const p=q.spots[i];if(canPlace(s,q.k,p.x,p.z,q.id))return null;s.ask=s.ask.filter(x=>x!==q);return put(s,q.k,p.x,p.z,{n:q.n,mw:q.mw,...(p.pr?{pr:p.pr,b:p.b}:{}),due:s.m+10,req:1})}

/* ---------- Monatswechsel ---------- */
function reach(s){const st=[],seen={};for(const o of Object.values(s.sites)){const t=T[o.k];if(o.st==='ok'&&(t.t==='g'||t.t==='n'))for(const v of t.lv)st.push(o.id+v)}st.forEach(k=>seen[k]=1);while(st.length){const k=st.pop(),id=k.slice(0,-1),v=+k.slice(-1),o=s.sites[id],go=n=>{if(!seen[n]){seen[n]=1;st.push(n)}};if(T[o.k].tr&&o.st==='ok')for(const w of T[o.k].lv)go(id+w);for(const l of s.lines)if(l.st==='ok'&&l.v===v){if(l.a===id)go(l.b+v);if(l.b===id)go(l.a+v)}}return seen}
function join(s,ev){const c=reach(s);for(const o of Object.values(s.sites))if(T[o.k].t==='c'&&!o.on&&s.own.includes(o.f)&&(o.m||0)<=s.m&&T[o.k].lv.some(v=>c[o.id+v])){o.on=1;o.since=s.m;const b=(o.b||0)*(has(s,'ruf')?2:1);s.cash+=b;if(o.due){delete o.due;s.st.anf++}ev.push({t:'join',id:o.id,b})}for(const o of Object.values(s.sites))if(o.due&&T[o.k].priv&&linesOf(s,o.id).some(l=>l.st==='ok')){delete o.due;s.st.anf++;ev.push({t:'feed',id:o.id})}}
const fixed=s=>{let f=34+s.own.length*8;for(const o of cust(s))f+=o.mw*4;for(const x of s.loans)f+=x.c;for(const i in s.sites){const o=s.sites[i];if(o.st==='ok')f+=T[o.k].up||0}for(const l of s.lines)if(l.st==='ok')f+=l.d*[.05,.09,.16][l.v];return f};
const today=s=>runDay(s,s.m,s.wx,s.hit?{out:s.hit.ids,from:s.hit.h}:{});
function storm(s,h){const c=s.lines.filter(l=>l.st==='ok'),n=Math.max(1,Math.round((1+c.length/14)*(has(s,'sturm')?.5:1)));if(c.length<2)return null;const hit=[];for(let k=0;k<n;k++){const p=c.filter(l=>!hit.includes(l));if(!p.length)break;const w=p.map(l=>l.d*[1,.45,.12][l.v]);let r=R(s)*w.reduce((a,b)=>a+b,0);hit.push(p[w.findIndex(v=>(r-=v)<=0)]||p[0])}s.hit={ids:hit.map(l=>l.id),h:Math.ceil(h)};return hit}
const result=(s,D)=>D.rev+D.expr-D.fuels-D.impc-D.ppa-D.comp-D.lossc-fixed(s);
function advance(s){if(s.over)return[];const ev=[],st=s.st;if(s.wx.storm&&!s.hit)storm(s,s.wx.storm);const D=today(s),pf=result(s,D);s.cash+=pf;s.soc=D.end;
 const pk=Math.max(...D.srv),gsum=Object.keys(SRC).reduce((a,k)=>a+(k==='bat'?0:D[k].reduce((x,y)=>x+y,0)),0);if(D.U<.05&&cust(s).length)st.ruhe++;else st.ruhe=0;st.best=Math.max(st.best,st.ruhe);st.mw=Math.max(st.mw,pk);st.gruen=gsum?D.green/gsum:0;if(s.hit&&D.U<.05)st.sturm++;
 s.hist.push({m:s.m,pf:Math.round(pf),E:+D.E.toFixed(1),U:+D.U.toFixed(2),cash:Math.round(s.cash),pk:+pk.toFixed(1)});
 if(s.hit){for(const i of s.hit.ids){const l=s.lines.find(x=>x.id===i);if(l){if(has(s,'auto'))s.cash-=fixCost(l);else l.st='aus'}}s.hit=null}
 s.loans.forEach(x=>x.n--);s.loans=s.loans.filter(x=>x.n>0);s.m++;s.h=0;
 s.proj.slice(0,crews(s)).forEach(p=>p.left--);for(const p of s.proj.filter(p=>p.left<=0)){const o=p.t==='site'?s.sites[p.id]:s.lines.find(x=>x.id===p.id);if(o)o.st='ok';ev.push({t:'done',p})}s.proj=s.proj.filter(p=>p.left>0);
 for(const k in s.vt)if(--s.vt[k].n<=0){delete s.vt[k];ev.push({t:'vertrag',k})}
 if(s.kris){if(--s.kris<=0){s.kris=0;ev.push({t:'krisend'})}}else if(s.m>16&&R(s)<.05&&s.m-(s.lk||0)>18){s.kris=5;s.lk=s.m;ev.push({t:'krise'})}
 const goal=s.kris?185:98;s.px.gas=Math.round(clamp(s.px.gas+(goal-s.px.gas)*.45+(R(s)-.5)*16,65,230));s.px.kohle=Math.round(clamp(s.px.kohle+((s.kris?84:68)-s.px.kohle)*.35+(R(s)-.5)*9,48,120));
 /* Jedes Jahr brauchen alle Kunden mehr Strom, gut versorgte Orte wachsen schneller */
 if(s.m%12===0){for(const o of cust(s))o.mw=+(o.mw*(T[o.k].g==='Wohnen'?D.U<.5?1.08:1.03:1.05)).toFixed(2);ev.push({t:'wachs'})}
 for(const o of Object.values(s.sites)){if(o.due&&s.m>=o.due){s.cash-=150;scrap(s,o);ev.push({t:'weg',n:o.n})}if(T[o.k].t==='c'&&!o.on&&o.m===s.m&&s.own.includes(o.f))ev.push({t:'ask',id:o.id})}
 s.ask=s.ask.filter(q=>q.until>s.m);if(s.m>=s.nq&&s.ask.length<2){const q=request(s);s.nq=s.m+(q?3+Math.floor(R(s)*3):1);if(q)ev.push({t:'anfrage',id:q.id})}
 join(s,ev);st.orte=cust(s).length;goals(s,ev);
 if(s.m%12===5&&s.lines.length>1)ev.push({t:'warn'});if(s.cash<-1500){s.over=1;ev.push({t:'over'})}
 s.wx=weather(s,s.m);if(s.wx.hitze)ev.push({t:'hitze'});return ev}
function goals(s,ev){for(const g of MS)if(!s.ms[g.id]&&g.f(s)){s.ms[g.id]=1;s.pt++;ev.push({t:'ziel',id:g.id})}}
function newGame(seed=1){const s={v:1,rs:seed|0,m:0,h:7,cash:3600,sites:{},lines:[],proj:[],loans:[],soc:{},rule:{imp:1,bat:1},nl:1,own:[K.start],hist:[],over:0,hit:null,ask:[],nq:7,sk:{},pt:0,ms:{},px:{gas:98,kohle:68},vt:{},kris:0,st:{orte:0,mw:0,ruhe:0,best:0,gruen:0,sturm:0,anf:0},tut:0};
 for(const o of K.orte){const c={st:'ok',...o};s.sites[o.id]=c}s.wx=weather(s,0);return s}
const X={K,F,FID,MON,SEAS,T,L,SRC,SK,MS,PF,seas,clamp,ss,lerp,hash,noise,near,feldAt,typ,nachbar,fd,wt,H,windQ,sonnQ,wort,snap,CP,CZ,has,skill,canSkill,learn,crews,sunAt,windF,price,mcost,load,peakOf,cap,dist,runDay,outlook,critical,cust,all,linesOf,canPlace,pay,place,planLine,buildLine,fixCost,canFix,fix,cancel,scrap,loan,loanSum,deal,condT,condV,canField,buyField,answer,request,fixed,today,storm,result,advance,newGame,reach,join};
if(typeof module!=='undefined'&&module.exports)module.exports=X;else root.RG=X;
})(typeof window!=='undefined'?window:globalThis);

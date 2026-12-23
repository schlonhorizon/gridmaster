const E=require('../regeln.js');const s=E.newGame(1);
for(const o of Object.values(s.sites)){const f=E.feldAt(o.x,o.z),y=E.H(o.x,o.z);if(f!==o.f||(y<-.5)||E.fd(o.x,o.z)<E.T[o.k].r+2)console.log('LAGE',o.id,o.f,f,y.toFixed(1),E.fd(o.x,o.z).toFixed(1))}
for(let z=-125;z<135;z+=6){let r='';for(let x=-95;x<200;x+=3){const y=E.H(x,z),o=Object.values(s.sites).find(o=>Math.abs(o.x-x)<1.6&&Math.abs(o.z-z)<3.1);r+=o?({c:'@',g:'%',n:'#'}[E.T[o.k].t]):y<-1?' ':y<2?'.':y<8?':':'^'}console.log(r)}

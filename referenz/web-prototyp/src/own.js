/* ---------- Freigeschaltetes Land ist farbig, der Rest liegt im Dunst ---------- */
const OWN={OX:-155,OZ:-195,OS:420,ON:160,v:Object.fromEntries(E.FID.map(f=>[f,g.own.includes(f)?1:0]))};
{const n=OWN.ON,d=new Uint8Array(n*n*4),tx=OWN.tx=new T.DataTexture(d,n,n);tx.magFilter=tx.minFilter=T.LinearFilter;const M=[];for(let j=0;j<n;j++)for(let i=0;i<n;i++){const x=OWN.OX+(i+.5)/n*OWN.OS,z=OWN.OZ+(j+.5)/n*OWN.OS,q=E.near(x,z),at=c=>E.FID.find(f=>E.F[f].c===c.c&&E.F[f].r===c.r);M.push([at(q[0]),at(q[1]),ss(0,5,(q[1].d-q[0].d)/2)])}
 OWN.draw=()=>{M.forEach(([a,b,t],k)=>{const p=a?OWN.v[a]:0,q=b?OWN.v[b]:0;d[k*4]=255*lerp((p+q)/2,p,t);d[k*4+3]=255});tx.needsUpdate=true};OWN.draw();U.uOwn={value:tx}}

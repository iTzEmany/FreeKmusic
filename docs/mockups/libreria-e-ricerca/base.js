/* FreeKmusic · libreria-e-ricerca · shared builders. Each returns an HTML string. Use with base.css. */
const FK=(()=>{
 const A='../../storico/refactor/giro-natale/mockup/assets/';
 // placeholder art (CC0, see ../giro-natale/assets/*/CREDITS.md)
 const covers=[1,2,3,4,5].map(n=>A+'player/cover'+n+'.jpg').concat([1,2,3,4,5].map(n=>A+'statistiche/cover-'+n+'.jpg'));
 const arts=[1,2,3,4,5,6,7,8].map(n=>A+'statistiche/artist-'+n+'.jpg');
 // icons: inner SVG of a 24x24 stroke icon
 const P={
  search:'<circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/>',
  plus:'<path d="M12 5v14M5 12h14"/>',
  export:'<path d="M12 15V4M8 8l4-4 4 4"/><path d="M5 14v5h14v-5"/>',
  back:'<path d="M15 5l-7 7 7 7"/>',chev:'<path d="M9 5l7 7-7 7"/>',close:'<path d="M6 6l12 12M18 6L6 18"/>',
  check:'<path d="M5 12.5l4.5 4.5L19 7.5"/>',more:'<circle cx="12" cy="5.5" r="1"/><circle cx="12" cy="12" r="1"/><circle cx="12" cy="18.5" r="1"/>',
  home:'<path d="M4 11l8-7 8 7v9h-5v-6H9v6H4z"/>',
  libr:'<path d="M5 4v16M10 4v16"/><path d="M14.5 5.5l4.5 14.5"/>',
  gear:'<circle cx="12" cy="12" r="3"/><path d="M12 3v3M12 18v3M3 12h3M18 12h3M5.6 5.6l2.1 2.1M16.3 16.3l2.1 2.1M18.4 5.6l-2.1 2.1M7.7 16.3l-2.1 2.1"/>',
  playlist:'<path d="M4 7h11M4 12h11M4 17h6"/><path d="M19 9v8"/><circle cx="17" cy="17" r="2"/>',
  album:'<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="2.5"/>',
  person:'<circle cx="12" cy="8" r="3.5"/><path d="M5 20c0-3.8 3-6 7-6s7 2.2 7 6"/>',
  follow:'<circle cx="10" cy="8" r="3.5"/><path d="M3.5 20c0-3.8 2.8-6 6.5-6 1.5 0 2.7.3 3.7.9M18 14v6M15 17h6"/>',
  note:'<path d="M9 18V6l10-2v12"/><circle cx="7" cy="18" r="2"/><circle cx="17" cy="16" r="2"/>',
  heart:'<path d="M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z"/>',
  mic:'<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M6 11a6 6 0 0 0 12 0M12 17v4"/>',
  radio:'<rect x="3" y="8" width="18" height="12" rx="2"/><path d="M7 8l9-5"/><circle cx="9" cy="14" r="2"/><path d="M14 13h4M14 16h4"/>',
  genre:'<path d="M6 20V10M12 20V4M18 20v-7"/>',
  hist:'<path d="M3.5 12a8.5 8.5 0 1 0 2.5-6M3.5 4v4.5H8"/><path d="M12 7.5V12l3 2"/>',
  dl:'<path d="M12 4v11M7 11l5 5 5-5M5 20h14"/>',
  folder:'<path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>',
  folderplus:'<path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><path d="M12 10v5M9.5 12.5h5"/>',
  lock:'<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
  sort:'<path d="M4 7h9M4 12h6M4 17h3"/><path d="M17 6v12M14 15l3 3 3-3"/>',
  play:'<path d="M8 5l11 7-11 7z"/>',pause:'<path d="M8 5v14M16 5v14"/>',
  csv:'<path d="M6 3h8l4 4v14H6z"/><path d="M14 3v4h4M9 13h6M9 17h6"/>',
  smart:'<path d="M4 7h11M4 12h7M4 17h4"/><path d="M18 11l1 2.5 2.5 1-2.5 1-1 2.5-1-2.5-2.5-1 2.5-1z"/>',
  alert:'<circle cx="12" cy="12" r="9"/><path d="M12 7.5v5M12 16v.5"/>',
 };
 const ic=(n,c='')=>`<svg class="i ${c}" viewBox="0 0 24 24" aria-hidden="true">${P[n]}</svg>`;
 const cov=(src,c='',st='')=>`<span class="cover ${c}" style="background-image:url(${src});${st}"></span>`;
 const ibt=(i,label,c='')=>`<button class="ibt ${c}" aria-label="${label}">${ic(i)}</button>`;
 // running jobs indicator (ring with arc + count)
 const job=(n)=>`<button class="ibt job" aria-label="${n} operazioni in corso"><svg class="i" viewBox="0 0 40 40"><circle class="ring" cx="20" cy="20" r="16"/><path class="arc" d="M20 4a16 16 0 0 1 16 16"/></svg><b>${n}</b></button>`;
 // tab header: title + actions (strings)
 const th=(t,acts='')=>`<div class="th"><div class="ttl" role="heading" aria-level="1">${t}</div><div class="acts">${acts}</div></div>`;
 // page header: back + title + actions
 const ph=(t,acts='')=>`<div class="ph">${ibt('back','Indietro')}<div class="ttl" role="heading" aria-level="1">${t}</div><div class="acts">${acts}</div></div>`;
 const sh=(t,count='',all='')=>`<div class="sh"><h3>${t}</h3>${count?`<small>${count}</small>`:''}${all?`<button class="all">${all}</button>`:''}</div>`;
 const row=({c,t,s='',tail='',meta='',round=false,hl=false})=>`<div class="row ${hl?'hl':''}">${cov(c,round?'round':'')}<div class="t"><b>${t}</b><small>${s}</small></div>${meta?`<span class="meta">${meta}</span>`:''}${tail?`<span class="tail">${ic(tail)}</span>`:''}</div>`;
 const gb=({i,l,s,c=''})=>`<button class="gb ${c}"><span class="ic">${ic(i)}</span><b>${l}</b><small>${s}</small></button>`;
 const card=(src,t,s,round)=>`<button class="card">${cov(src,round?'round':'')}<b>${t}</b><small>${s}</small></button>`;
 const shelf=(cards)=>`<div class="shelf">${cards}</div>`;
 const chips=(list,sel,c='')=>`<div class="chips">${list.map((x,i)=>`<button class="chip ${c}" aria-pressed="${i==sel}">${x}</button>`).join('')}</div>`;
 const sf=(ph,v='',focus=false)=>`<div class="sf ${focus?'on':''}">${ic('search','s')}<input type="search" placeholder="${ph}" value="${v}" aria-label="${ph}">${v?'':`<span class="hint" aria-hidden="true">${ph}</span>`}${v?`<button class="x" aria-label="Cancella">${ic('close','s')}</button>`:''}</div>`;
 const sortbar=(count,label)=>`<div class="sortbar"><span>${count}</span><button class="sortbtn" aria-haspopup="dialog">${ic('sort','s')}<span><small>Ordina per</small> ${label}</span></button></div>`;
 const sheet=(title,body)=>`<div class="sheetbg"><div class="sheet" role="dialog" aria-label="${title}"><div class="grab"></div><h3>${title}</h3>${body}</div></div>`;
 const opt=(l,on,sub='',i='')=>`<button class="opt" role="radio" aria-checked="${!!on}"><span class="rad"></span>${i?ic(i):''}<span>${l}${sub?`<small>${sub}</small>`:''}</span></button>`;
 // the one "Ordina per" sheet: criteria + direction (same on every Library screen, criteria vary by kind)
 const sortSheet=(crit,sel,dir=0)=>sheet('Ordina per',crit.map((c,i)=>opt(c,i==sel)).join('')+`<div class="seg" role="group" aria-label="Direzione"><button aria-pressed="${dir==0}">Crescente</button><button aria-pressed="${dir==1}">Decrescente</button></div>`);
 const empty=({i,t,h,btns=''})=>`<div class="empty">${ic(i,'l')}<h3>${t}</h3><p>${h}</p><div class="btns">${btns}</div></div>`;
 const btn=(l,c='',i='')=>`<button class="btn ${c}">${i?ic(i,'s'):''}${l}</button>`;
 const scan=(t,s,pct)=>`<div class="scan" role="status"><b>${t}</b><small>${s}</small><div class="bar4"><i style="width:${pct}%"></i></div></div>`;
 const pbar=()=>`<div class="pbar">${cov(covers[2])}<div class="t"><b>Luce (Tramonti a nord est)</b><small>Elisa</small></div>${ibt('play','Riproduci')}</div>`;
 const bnav=(on=2)=>`<nav class="bnav" aria-label="Sezioni">${[['home','Home'],['search','Cerca'],['libr','Libreria'],['gear','Impostazioni']].map((x,i)=>`<span class="${i==on?'on':''}">${ic(x[0])}${x[1]}</span>`).join('')}</nav>`;
 const side=(on=2)=>`<aside class="side"><div class="brand">FreeKmusic</div>${[['home','Home'],['search','Cerca'],['libr','Libreria'],['gear','Impostazioni']].map((x,i)=>`<div class="it ${i==on?'on':''}">${ic(x[0])}${x[1]}</div>`).join('')}</aside>`;
 const sb=()=>`<div class="sb"><span>9:41</span><span>5G</span></div>`;
 // phone screen: status bar + head + scroll body + optional player/nav + overlay (sheet)
 const phone=({theme='dark',x2=0,h=800,head='',body='',overlay='',nav=true,player=true,cls='',id='',on=2})=>`<div ${id?`id="${id}"`:''} class="scr phone ${theme=='light'?'light':''} ${x2?'x2':''} ${cls}" style="--h:${h}px">${sb()}${head}<div class="sc">${body}</div>${player?pbar():''}${nav?bnav(on):''}${overlay}</div>`;
 // desktop screen 1280: sidebar + main (head + scroll body) + player bar across the bottom
 const desk=({theme='dark',h=720,head='',body='',overlay='',cls='',pw=1136,on=2})=>`<div class="scr desk ${theme=='light'?'light':''} ${cls}" style="--h:${h}px;--pw:${pw}px">${side(on)}<div class="main"><div class="sc"><div class="page">${head}${body}</div></div></div>${pbar()}${overlay}</div>`;
  const fig=(h,t,w='')=>`<figure>${h}<figcaption><b>${t}</b>${w?`<span>${w}</span>`:''}</figcaption></figure>`;
 const idx=l=>`<nav class="idx" aria-label="Indice delle ancore"><b>Indice:</b>${l.map(x=>`<a href="#${x}">#${x}</a>`).join('')}</nav>`;
 const disc=(l)=>`<p class="disc">Non scelte: ${l.map(([h,t])=>`<a href="${h}">${t}</a>`).join(' · ')}</p>`;
 // WCAG contrast ratio of two #rrggbb colours
 const lum=h=>{const v=[1,3,5].map(i=>parseInt(h.substr(i,2),16)/255).map(c=>c<=.03928?c/12.92:((c+.055)/1.055)**2.4);return .2126*v[0]+.7152*v[1]+.0722*v[2]};
 const contrast=(a,b)=>{const x=lum(a),y=lum(b),[hi,lo]=x>y?[x,y]:[y,x];return (hi+.05)/(lo+.05)};
 return {fig,idx,disc,A,covers,arts,P,ic,cov,ibt,job,th,ph,sh,row,gb,card,shelf,chips,sf,sortbar,sheet,opt,sortSheet,empty,btn,scan,pbar,bnav,side,sb,phone,desk,contrast};
})();

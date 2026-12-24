// Generated from firmware/web/index.html by tools/embed_ui.py. Edit the HTML, not this file.
#pragma once
#include <Arduino.h>

static const char INDEX_HTML[] PROGMEM = R"EGGUI(<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Egg Controller</title>
<style>
:root{color-scheme:light dark;--bg:#f4f4f2;--card:#ffffff;--tx:#191919;--tx2:#666666;--line:#e4e4e1;--btn:#ececea;
--s1:#257de0;--s2:#f47230;--s3:#00b894;--ok:#1b7f3b;--warn:#a85b00;--bad:#c62828}
@media(prefers-color-scheme:dark){:root{--bg:#101010;--card:#191919;--tx:#efefef;--tx2:#9c9c9c;--line:#2f2f2f;--btn:#2a2a2a;
--s1:#338ced;--s2:#e76624;--s3:#00a888;--ok:#4cc270;--warn:#f0a94a;--bad:#ef6b6b}}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--tx);font:16px/1.4 system-ui,-apple-system,Segoe UI,Roboto,sans-serif}
main{max-width:720px;margin:0 auto;padding:12px}
header{display:flex;justify-content:space-between;align-items:center;margin:4px 2px 12px}
h1{font-size:18px;margin:0}
h2{font-size:14px;margin:0 0 8px;font-weight:600}
.card{background:var(--card);border-radius:12px;padding:14px;margin-bottom:12px}
.chip{font-size:13px;font-weight:600;padding:3px 10px;border-radius:99px;border:1.5px solid currentColor}
.ok{color:var(--ok)}.warn{color:var(--warn)}.bad{color:var(--bad)}.idle{color:var(--tx2)}
.hero{display:flex;justify-content:space-between;align-items:flex-end;flex-wrap:wrap;gap:12px}
.big{font-size:64px;font-weight:700;line-height:1;font-variant-numeric:tabular-nums}
.big small{font-size:24px;font-weight:500;color:var(--tx2)}
.lbl{font-size:13px;color:var(--tx2)}
.sp{display:flex;align-items:center;gap:8px}
.sp b{font-size:28px;min-width:3.2em;text-align:center;font-variant-numeric:tabular-nums}
button{font:inherit;color:var(--tx);background:var(--btn);border:0;border-radius:8px;padding:8px 14px;cursor:pointer}
button.rnd{width:44px;height:44px;font-size:22px;padding:0}
button.on{background:var(--tx);color:var(--card)}
.seg{display:flex;gap:6px;margin-top:14px}.seg button{flex:1}
.meters{display:grid;grid-template-columns:1fr;gap:12px}
.advice{border-left:4px solid var(--warn);font-size:14px}
.meter .v{font-size:22px;font-weight:600;font-variant-numeric:tabular-nums}
.bar{height:6px;background:var(--btn);border-radius:3px;overflow:hidden;margin-top:4px}
.bar i{display:block;height:100%;background:var(--tx2);border-radius:3px;width:0}
.legend{display:flex;gap:14px;font-size:13px;color:var(--tx2);margin-bottom:4px;flex-wrap:wrap}
.legend i{display:inline-block;width:14px;height:0;border-top:2px solid;vertical-align:middle;margin-right:5px}
.chart{position:relative}
svg{display:block;width:100%;height:auto;touch-action:pan-y}
svg text{font-size:11px;fill:var(--tx2)}
.tip{position:absolute;top:4px;pointer-events:none;background:var(--card);border:1px solid var(--line);border-radius:8px;
padding:6px 9px;font-size:12px;white-space:nowrap;box-shadow:0 2px 8px #0003;display:none}
.tip b{font-variant-numeric:tabular-nums}
details{margin-top:4px}summary{cursor:pointer;font-weight:600;font-size:14px}
table{width:100%;border-collapse:collapse;font-size:13px;margin-top:8px}
td,th{text-align:right;padding:3px 6px;border-bottom:1px solid var(--line);font-variant-numeric:tabular-nums}
th{color:var(--tx2);font-weight:500}td:first-child,th:first-child{text-align:left}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:10px;margin:10px 0}
label{font-size:13px;color:var(--tx2);display:block}
input,select{font:inherit;color:var(--tx);background:var(--bg);border:1px solid var(--line);border-radius:8px;padding:7px 9px;width:100%;margin-top:2px}
input[type=range]{padding:0}
.row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-top:8px}
.note{font-size:12px;color:var(--tx2);margin:6px 0 0}
#manualRow{display:none;margin-top:12px}
</style>
</head>
<body>
<main>
<header><h1>Egg Controller</h1><span id="chip" class="chip idle">connecting</span></header>

<div class="card">
  <div class="hero">
    <div><div class="lbl">Pit</div><div class="big"><span id="pit">--</span><small id="unit">°F</small></div>
      <div class="lbl" id="foodRow" style="display:none">Food <b id="food">--</b></div></div>
    <div><div class="lbl">Target</div>
      <div class="sp"><button class="rnd" id="spDn" aria-label="Lower target">−</button><b id="sp">--</b><button class="rnd" id="spUp" aria-label="Raise target">+</button></div></div>
  </div>
  <div class="seg" role="group" aria-label="Mode">
    <button data-mode="0">Off</button><button data-mode="1">Auto</button><button data-mode="2">Manual</button>
  </div>
  <div id="manualRow"><label>Manual output <b id="manV">0</b>%<input type="range" id="man" min="0" max="100" step="1"></label></div>
</div>

<div class="card advice" id="advice" role="status" style="display:none"></div>

<div class="card meters">
  <div class="meter"><div class="lbl">Fan <span id="rpm"></span></div><div class="v"><span id="mFan">0</span>%</div><div class="bar"><i id="bFan"></i></div></div>
</div>

<div class="card">
  <h2>Temperature</h2>
  <div class="legend" id="legT"></div>
  <div class="chart"><svg id="cT" viewBox="0 0 680 220"></svg><div class="tip" id="tipT"></div></div>
  <h2 style="margin-top:14px">Fan, %</h2>
  <div class="chart"><svg id="cO" viewBox="0 0 680 120"></svg><div class="tip" id="tipO"></div></div>
  <details id="tblD"><summary>Data table</summary><table id="tbl"></table></details>
</div>

<div class="card">
  <details><summary>Settings</summary>
    <div class="grid">
      <label>Kp (% per °F)<input id="kp" type="number" step="0.05"></label>
      <label>Ki (% per °F·s)<input id="ki" type="number" step="0.0005"></label>
      <label>Kd (% per °F/s)<input id="kd" type="number" step="5"></label>
      <label>Fan minimum %<input id="fmin" type="number" step="1"></label>
      <label>Fan maximum %<input id="fmax" type="number" step="1"></label>
      <label>Lid-open drop %<input id="lidPct" type="number" step="1"></label>
      <label>Lid-open hold, s<input id="lidSec" type="number" step="10"></label>
      <label>Ease fan off ahead of target, min<input id="brakeMin" type="number" step="0.5" min="0"></label>
      <label>…and on a long warm-up, up to °F early<input id="leadF" type="number" step="1" min="0"></label>
      <label>Fire warning after hard fan, min<input id="fireMin" type="number" step="1" min="1"></label>
      <label>"Fire dying" once down, °F<input id="fireDrop" type="number" step="1" min="1"></label>
      <label>Stop fan if pit reads below, °F<input id="coldF" type="number" step="5" min="0"></label>
      <label>…after hard fan for, min<input id="coldMin" type="number" step="1" min="1"></label>
      <label>Units<select id="unitC"><option value="0">°F</option><option value="1">°C</option></select></label>
    </div>
    <div class="row"><button id="save" class="on">Save settings</button></div>
    <p class="note">The damper is set by hand: leave it open just far enough that the pit settles a little below your target with the fan off. The fan makes up the rest. Fan minimum is the lowest setting at which your fan turns steadily; less than that is given as short bursts.</p>
    <p class="note"><b>Ease fan off ahead of target:</b> while the pit climbs, the fan starts backing off once the pit would reach the target this many minutes from now at its current rate, so a fast climb eases off further out. On a long warm-up it also starts easing once the pit is within a third of the whole climb, up to the °F set below (20 °F by default), because the coals and ceramic keep climbing after the fan stops. Raise either if the pit still overshoots, lower them if it creeps up too slowly at the end; 0 minutes turns the brake off.
    <b>Fire warning:</b> after this long at hard fan without the pit rising, the page warns "fire weak" (holding level) or "fire dying" (fallen the set amount). The fan keeps running either way.
    <b>Stop fan if pit reads below:</b> the only case that stops the fan: a pit that still reads this cold after the set time at hard fan is a fire that is out or a probe that has fallen out of the grill. It restarts by itself once the reading rises 10 °F. 0 means never stop.</p>
  </details>
</div>

<div class="card">
  <details><summary>WiFi</summary>
    <p class="note" id="net"></p>
    <div class="grid">
      <label>Network name<input id="ssid" autocomplete="off" autocapitalize="none" autocorrect="off" spellcheck="false"></label>
      <label>Password<input id="pass" type="password" autocomplete="off" autocapitalize="none" autocorrect="off" spellcheck="false"></label>
    </div>
    <button id="wifi">Save and restart</button>
  </details>
</div>
</main>

<script>
const $=id=>document.getElementById(id);
let S=null,H=null,unitC=false,filled=false;
const toU=f=>unitC?(f-32)*5/9:f, unit=()=>unitC?'°C':'°F';
const fmtT=f=>f==null?'--':Math.round(toU(f));
const FIELDS=['kp','ki','kd','fmin','fmax','lidPct','lidSec','brakeMin','leadF','fireMin','fireDrop','coldF','coldMin'];

async function api(path,body){
  const r=await fetch(path,body?{method:'POST',headers:{'Content-Type':'application/x-www-form-urlencoded'},body:new URLSearchParams(body)}:{});
  return r.json();
}
async function set(o){try{render(await api('/api/set',o))}catch(e){offline()}}
function offline(){const c=$('chip');c.textContent='no connection';c.className='chip bad'}

function render(s){
  S=s;unitC=!!s.unitC;
  $('pit').textContent=fmtT(s.pit);$('unit').textContent=unit();
  $('sp').textContent=fmtT(s.sp)+'°';
  $('foodRow').style.display=s.hasFood?'':'none';
  $('food').textContent=fmtT(s.food)+unit();
  const c=$('chip');let t,k;
  if(s.over){t='Over temperature: fan stopped';k='bad'}
  else if(s.cold){t='Pit cold: fan stopped';k='bad'}
  else if(s.fault&&s.mode==1){t=(s.reader?'Probe fault':'No thermocouple reader')+': fan stopped';k='bad'}
  else if(s.lid){t='Lid open: paused '+Math.round(s.lidLeft)+' s';k='warn'}
  else if(s.mode==1&&s.fire==2){t='Auto: fire dying?';k='bad'}
  else if(s.mode==1&&s.fire==1){t='Auto: fire weak';k='warn'}
  else if(s.mode==1){t=s.brake?'Auto: easing off':'Auto';k='ok'}
  else if(s.mode==2){t='Manual';k='warn'}
  else{t='Off';k='idle'}
  c.textContent=t;c.className='chip '+k;
  document.querySelectorAll('.seg button').forEach(b=>b.classList.toggle('on',+b.dataset.mode==s.mode));
  $('manualRow').style.display=s.mode==2?'block':'none';
  if(document.activeElement!==$('man')){$('man').value=s.manual;$('manV').textContent=Math.round(s.manual)}
  for(const [k2,v] of [['Fan',s.fan]]){$('m'+k2).textContent=Math.round(v);$('b'+k2).style.width=Math.min(100,v)+'%'}
  $('rpm').textContent=s.rpm?'· '+s.rpm+' rpm':'';
  const msg=s.cold?'The pit reads cold and '+s.coldMin+' minutes of full fan did not warm it, so the fan was stopped. Check that the probe is in the grill and the fire is lit. It starts again by itself once the pit warms.':
    s.mode==1&&s.fire==2?'The pit is still falling after '+s.fireMin+' minutes of full fan: the fire may be going out. The fan keeps running. Check the coals.':
    s.mode==1&&s.fire==1?s.fireMin+' minutes of full fan and the pit is only holding level. The fan keeps running. Open the damper lever a click or two, or add fuel.':
    !s.reader?'The thermocouple reader is not answering. Check the small cable between the two boards.':
    s.fanAlarm==1?'The fan is not turning. Check its plug.':
    s.fanAlarm==2?'The fan keeps turning when it is told to stop. Close the damper lever a few clicks to make up for it.':
    s.advice==1?'The fan is off and the pit is still heading past the target on natural draft. Close the damper lever a click or two.':
    s.advice==2?'The fan is working hard and the pit is still below target. Open the damper lever a click or two, or check the fuel.':'';
  const a=$('advice');a.style.display=msg?'block':'none';a.textContent=msg;
  if(!filled){FIELDS.forEach(f=>$(f).value=s[f]);$('unitC').value=s.unitC?1:0;$('ssid').value=s.ssid||'';filled=true}
  $('net').textContent=(s.ap?'Hotspot "'+s.apName+'" is up. ':'')+(s.ip?'On "'+s.ssid+'" at '+s.ip+' (signal '+s.rssi+' dBm).':'Not joined to a network.');
}

// ---- charts: one y-axis each, shared time axis ----
function clock(msAgo){const d=new Date(Date.now()-msAgo);return d.getHours()+':'+String(d.getMinutes()).padStart(2,'0')}
function niceStep(span,n){const r=span/n,p=Math.pow(10,Math.floor(Math.log10(r))),m=r/p;return (m<1.5?1:m<3.5?2:m<7.5?5:10)*p}
function chart(svg,tip,series,o){
  const W=680,Hh=o.h,L=38,R=10,T=8,B=20,n=o.n,pw=W-L-R,ph=Hh-T-B;
  let lo=o.lo,hi=o.hi;
  if(lo==null){lo=1e9;hi=-1e9;series.forEach(s=>s.d.forEach(v=>{if(v!=null){lo=Math.min(lo,v);hi=Math.max(hi,v)}}));
    if(lo>hi){lo=0;hi=1}const pad=Math.max(5,(hi-lo)*.12);lo-=pad;hi+=pad}
  const step=niceStep(hi-lo,4);lo=Math.floor(lo/step)*step;hi=Math.ceil(hi/step)*step;
  const X=i=>L+(n>1?i/(n-1):1)*pw,Y=v=>T+(1-(v-lo)/(hi-lo))*ph;
  let g='';
  for(let v=lo;v<=hi+1e-6;v+=step)g+=`<line x1="${L}" x2="${W-R}" y1="${Y(v)}" y2="${Y(v)}" stroke="var(--line)"/><text x="${L-6}" y="${Y(v)+4}" text-anchor="end">${Math.round(v)}</text>`;
  const ticks=n>1?[0,Math.round((n-1)/2),n-1]:[0];
  ticks.forEach((i,k)=>g+=`<text x="${X(i)}" y="${Hh-5}" text-anchor="${k==0?'start':k==ticks.length-1?'end':'middle'}">${clock((n-1-i)*o.period*1000)}</text>`);
  series.forEach(s=>{let p='',pen=false;s.d.forEach((v,i)=>{if(v==null){pen=false;return}p+=(pen?'L':'M')+X(i).toFixed(1)+' '+Y(v).toFixed(1);pen=true});
    g+=`<path d="${p}" fill="none" stroke="${s.c}" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"${s.dash?' stroke-dasharray="5 4"':''}/>`});
  g+=`<g class="hv" style="display:none"><line y1="${T}" y2="${T+ph}" stroke="var(--tx2)"/>`+series.map(s=>`<circle r="4" fill="${s.c}" stroke="var(--card)" stroke-width="2"/>`).join('')+'</g>';
  g+=`<rect x="${L}" y="${T}" width="${pw}" height="${ph}" fill="transparent"/>`;
  svg.innerHTML=g;
  const hv=svg.querySelector('.hv'),ln=hv.querySelector('line'),dots=hv.querySelectorAll('circle');
  const move=e=>{const b=svg.getBoundingClientRect(),x=(e.clientX-b.left)/b.width*W;
    const i=Math.max(0,Math.min(n-1,Math.round((x-L)/pw*(n-1))));
    hv.style.display='';ln.setAttribute('x1',X(i));ln.setAttribute('x2',X(i));
    let h='<span style="color:var(--tx2)">'+clock((n-1-i)*o.period*1000)+'</span>';
    series.forEach((s,k)=>{const v=s.d[i];dots[k].style.display=v==null?'none':'';
      if(v!=null){dots[k].setAttribute('cx',X(i));dots[k].setAttribute('cy',Y(v));h+=`<br>${s.name} <b>${Math.round(v)}${o.unit}</b>`}});
    tip.innerHTML=h;tip.style.display='block';
    const px=X(i)/W*b.width;tip.style.left=(px>b.width/2?px-tip.offsetWidth-10:px+10)+'px'};
  svg.onpointermove=move;svg.onpointerdown=move;svg.onpointerleave=()=>{hv.style.display='none';tip.style.display='none'};
}
function drawHistory(){
  if(!H)return;
  const n=H.t.length,cv=v=>v==null?null:toU(v/10);
  const pit={name:'Pit',c:'var(--s1)',d:H.t.map(cv)},sp={name:'Target',c:'var(--tx2)',d:H.sp.map(v=>v==null?null:toU(v)),dash:1};
  const ser=[pit];if(H.f)ser.push({name:'Food',c:'var(--s2)',d:H.f.map(cv)});ser.push(sp);
  $('legT').innerHTML=ser.map(s=>`<span><i style="border-color:${s.c};${s.dash?'border-top-style:dashed':''}"></i>${s.name}</span>`).join('');
  chart($('cT'),$('tipT'),ser,{h:220,n,period:H.period,unit:unit()});
  chart($('cO'),$('tipO'),[{name:'Output',c:'var(--s3)',d:H.o}],{h:120,n,period:H.period,unit:'%',lo:0,hi:100});
  if($('tblD').open){const every=Math.max(1,Math.round(300/H.period));let r='<tr><th>Time</th><th>Pit</th>'+(H.f?'<th>Food</th>':'')+'<th>Target</th><th>Output</th></tr>';
    for(let i=n-1;i>=0;i-=every)r+=`<tr><td>${clock((n-1-i)*H.period*1000)}</td><td>${fmtT(H.t[i]==null?null:H.t[i]/10)}</td>`+(H.f?`<td>${fmtT(H.f[i]==null?null:H.f[i]/10)}</td>`:'')+`<td>${fmtT(H.sp[i])}</td><td>${H.o[i]}%</td></tr>`;
    $('tbl').innerHTML=r}
}
async function poll(){try{render(await api('/api/status'))}catch(e){offline()}}
async function pollH(){try{H=await api('/api/history');drawHistory()}catch(e){}}

const stepF=()=>unitC?9:5; // 5 degC or 5 degF per tap
$('spUp').onclick=()=>S&&set({sp:S.sp+stepF()});
$('spDn').onclick=()=>S&&set({sp:S.sp-stepF()});
document.querySelectorAll('.seg button').forEach(b=>b.onclick=()=>set({mode:b.dataset.mode}));
$('man').oninput=()=>$('manV').textContent=$('man').value;
$('man').onchange=()=>set({manual:$('man').value});
$('save').onclick=async()=>{const o={unitC:$('unitC').value};FIELDS.forEach(f=>o[f]=$(f).value);filled=false;await set(o);drawHistory()};
$('wifi').onclick=async()=>{if(!$('ssid').value)return;try{await api('/api/wifi',{ssid:$('ssid').value,pass:$('pass').value})}catch(e){}
  $('net').textContent='Saved. The controller is restarting and will join that network; if it cannot, its hotspot comes back.'};
$('tblD').ontoggle=drawHistory;
poll();pollH();setInterval(poll,1000);setInterval(pollH,30000);
</script>
</body>
</html>
)EGGUI";

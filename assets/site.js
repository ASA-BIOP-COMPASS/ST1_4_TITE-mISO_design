/* Static scientific visualization of the published Table 2 data. No R execution. */
(() => {
  'use strict';
  const el = id => document.getElementById(id);
  if (!el('curve-chart')) return;
  const pct = x => Number(x).toFixed(1) + '%';
  const ns = 'http://www.w3.org/2000/svg';
  const svg = (tag, attrs, text) => {
    const node = document.createElementNS(ns, tag);
    Object.entries(attrs || {}).forEach(([k, v]) => node.setAttribute(k, v));
    if (text !== undefined) node.textContent = text;
    return node;
  };
  function add(parent, tag, attrs, text) { parent.appendChild(svg(tag, attrs, text)); }
  function curve(s) {
    const c = el('curve-chart'); c.replaceChildren();
    c.setAttribute('aria-label', 'Scenario ' + s.id + ': true toxicity and efficacy rates by dose. ' + (s.obd ? 'True OBD at dose ' + s.obd : 'No acceptable dose'));
    const left=44, right=438, top=23, bottom=214;
    const x=j=>left+(j-1)*(right-left)/5;
    const y=p=>bottom-p*(bottom-top);
    if (s.obd) add(c, 'rect', {x:x(s.obd)-13,y:top,width:26,height:bottom-top,rx:8,fill:'#78ded3',opacity:'.12'});
    for (let i=0;i<=5;i++) {
      const p=i/5; add(c,'line',{x1:left,y1:y(p),x2:right,y2:y(p),class:'gridline'});
      add(c,'text',{x:left-9,y:y(p)+4,'text-anchor':'end'}, Math.round(p*100)+'%');
    }
    for (const [p,label] of [[.3,'Tox limit'],[.5,'Eff floor']]) {
      add(c,'line',{x1:left,y1:y(p),x2:right,y2:y(p),class:'threshold'});
      add(c,'text',{x:right-2,y:y(p)-5,'text-anchor':'end','font-size':'10'},label);
    }
    add(c,'line',{x1:left,y1:bottom,x2:right,y2:bottom,class:'axis'});
    const draw=(rates,color)=>{
      add(c,'polyline',{points:rates.map((p,i)=>`${x(i+1)},${y(p)}`).join(' '),fill:'none',stroke:color,'stroke-width':'3.1','stroke-linecap':'round','stroke-linejoin':'round'});
      rates.forEach((p,i)=>add(c,'circle',{cx:x(i+1),cy:y(p),r:4.1,fill:color,stroke:'#121e30','stroke-width':'1.2'}));
    };
    draw(s.toxicity,'#f5c879'); draw(s.efficacy,'#78ded3');
    for(let j=1;j<=6;j++) add(c,'text',{x:x(j),y:bottom+20,'text-anchor':'middle'},'D'+j);
    add(c,'text',{x:(left+right)/2,y:bottom+39,'text-anchor':'middle'},'Dose level');
    if(s.obd) add(c,'text',{x:x(s.obd),y:top-9,'text-anchor':'middle',style:'fill:#78ded3;font-weight:700'},'OBD');
  }
  function bars(s) {
    const c=el('selection-chart'); c.replaceChildren();
    c.setAttribute('aria-label', 'Published selection percentages for scenario '+s.id+': '+s.selection.map((v,i)=>(i===0?'No OBD':'Dose '+i)+' '+pct(v)).join(', '));
    const left=44,right=478,top=28,bottom=204;
    const y=p=>bottom-p/100*(bottom-top); const w=(right-left)/7;
    for(let p=0;p<=100;p+=20) {
      add(c,'line',{x1:left,y1:y(p),x2:right,y2:y(p),class:'gridline'});
      add(c,'text',{x:left-9,y:y(p)+4,'text-anchor':'end'},p+'%');
    }
    s.selection.forEach((p,i)=>{
      const x=left+w*(i+.5), bw=w*.55;
      if(p>0) add(c,'rect',{x:x-bw/2,y:y(p),width:bw,height:bottom-y(p),rx:3,fill:i===s.obd?'#78ded3':'#7492ae'});
      add(c,'text',{x,y:y(p)-7,'text-anchor':'middle',class:'bar-label'},p.toFixed(1));
      add(c,'text',{x,y:bottom+20,'text-anchor':'middle'},i===0?'None':'D'+i);
    });
    add(c,'line',{x1:left,y1:bottom,x2:right,y2:bottom,class:'axis'});
    add(c,'text',{x:(left+right)/2,y:bottom+40,'text-anchor':'middle'},'Final dose recommendation');
  }
  function update(id) {
    const s=TITE_MISO_SCENARIOS.find(row=>row.id===id); if(!s) return;
    document.querySelectorAll('[data-scenario]').forEach(b=>b.setAttribute('aria-pressed', String(Number(b.dataset.scenario)===id)));
    el('scenario-label').textContent=s.label;
    el('true-obd').textContent=s.obd?'Dose '+s.obd:'None';
    el('correct-pct').textContent=pct(s.selection[s.obd]);
    el('no-obd-pct').textContent=pct(s.selection[0]);
    el('mean-n').textContent=s.meanN.toFixed(1);
    el('tite-duration').textContent=s.duration.toFixed(1)+' mo';
    el('suspend-duration').textContent=s.suspendDuration.toFixed(1)+' mo';
    const maxDuration=Math.max(s.duration,s.suspendDuration);
    el('tite-duration-bar').style.width=(s.duration/maxDuration*100)+'%';
    el('suspend-duration-bar').style.width=(s.suspendDuration/maxDuration*100)+'%';
    el('duration-change').textContent=(100*(1-s.duration/s.suspendDuration)).toFixed(1)+'% shorter in the published comparison.';
    el('correct-label').textContent=s.obd?'Correct OBD selection':'Correct no-OBD decision';
    el('result-title').textContent='Scenario '+id+' · '+s.label;
    const body=el('dose-table-body'); body.replaceChildren();
    s.toxicity.forEach((tox,i)=>{
      const tr=document.createElement('tr');
      if(i+1===s.obd) tr.classList.add('selected-row');
      [i+1,Math.round(tox*100)+'%',Math.round(s.efficacy[i]*100)+'%',pct(s.selection[i+1]),pct(s.allocation[i])].forEach((v,j)=>{
        const td=document.createElement(j===0?'th':'td'); td.textContent=v; if(j===0) td.scope='row'; tr.appendChild(td);
      }); body.appendChild(tr);
    });
    curve(s); bars(s);
  }
  document.querySelectorAll('[data-scenario]').forEach(button=>button.addEventListener('click',()=>update(Number(button.dataset.scenario))));
  update(2);
})();

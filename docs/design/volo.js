"use strict";
// Standalone design exercise. The guide never reads or writes a game save.
(() => {
  const panel = document.getElementById("cockpit");
  const canvas = document.getElementById("flight");
  const ctx = canvas.getContext("2d");
  const launch = document.getElementById("takeoff");
  const assist = document.getElementById("assist");
  const radio = document.getElementById("radio");
  const routes = [...panel.querySelectorAll("[data-route]")];
  const planets = [
    {name:"Ocra", weather:"Facile · Aria calma", top:"#31458e", horizon:"#ffa471", rock:"#b44134", light:"#ffbe5a", drift:6},
    {name:"Viridia", weather:"Medio · Raffica dopo le spore", top:"#142963", horizon:"#24b4a1", rock:"#0a515f", light:"#aaff62", drift:-8},
    {name:"Nox", weather:"Medio · Segui i fari", top:"#060924", horizon:"#393e8d", rock:"#191b50", light:"#68edff", drift:11}
  ];
  const clamp = (x,a,b)=>Math.max(a,Math.min(x,b));
  const held = new Set();
  const keys = {KeyA:"left",ArrowLeft:"left",KeyD:"right",ArrowRight:"right",Space:"brake"};
  let index=0, phase, age, prior, x, height, speed, vx, automatic, grade, offset;
  function message(text) {
    if (radio.textContent!==text) radio.textContent=text;
  }
  function select(i) {
    index=i;
    phase="ready";
    age=x=height=speed=vx=0;
    grade="";
    automatic=false;
    held.clear();
    routes.forEach((b,j)=>b.setAttribute("aria-pressed",j===i));
    document.getElementById("conditions").textContent=planets[i].weather;
    assist.disabled=true;
    launch.textContent="Decolla";
    message("Serbatoio pieno · Prova gratuita");
    paint();
  }
  function start() {
    if (phase==="landed") select(index);
    if (phase!=="ready") return;
    phase="launch";
    prior=performance.now();
    launch.disabled=true;
    routes.forEach(b=>b.disabled=true);
    assist.disabled=false;
    canvas.focus({preventScroll:true});
    message("Robbie · Rotta per "+planets[index].name+"!");
    requestAnimationFrame(frame);
  }
  function handOver() {
    if (assist.disabled) return;
    automatic=true;
    message("Robbie · Ci penso io!");
  }
  routes.forEach((b,i)=>b.addEventListener("click",()=>select(i)));
  assist.addEventListener("click",handOver);
  launch.addEventListener("click",start);
  panel.addEventListener("keydown",e=>{
    if (e.target!==canvas && e.target.tagName==="BUTTON" && e.code==="Space") return;
    if (e.altKey || e.ctrlKey || e.metaKey) return;
    if (e.code==="KeyE") handOver();
    if (!keys[e.code]) return;
    e.preventDefault();
    if (e.code==="Space" && !e.repeat && (phase==="ready" || phase==="landed")) start();
    else held.add(keys[e.code]);
  });
  window.addEventListener("keyup",e=>held.delete(keys[e.code]));
  window.addEventListener("blur",()=>held.clear());
  for (const b of panel.querySelectorAll("[data-pilot]")) {
    b.addEventListener("pointerdown",e=>{
      b.setPointerCapture(e.pointerId);
      held.add(b.dataset.pilot);
      canvas.focus({preventScroll:true});
    });
    b.addEventListener("lostpointercapture",()=>held.delete(b.dataset.pilot));
  }
  function move(dt) {
    age+=dt;
    if (phase==="launch") {
      const progress=Math.min(age/3,1);
      height=32*(1-Math.cos(progress*Math.PI))*.5;
      x=planets[index].drift*progress*progress*(3-2*progress);
      if (age>=3) {
        phase="descent";
        age=0;
        speed=1.5;
      }
    } else if (phase==="descent") {
      const wind=index===1 && age>2.6 && age<3.8;
      if (age>9 && height>10) automatic=true;
      const steer=automatic ? clamp(-x*.51-vx*.19,-1,1) : Number(held.has("right"))-Number(held.has("left"));
      const brake=automatic ? height<4 : held.has("brake");
      vx+=(steer*6+(wind?4.8:0)-vx)*Math.min(1,dt*4);
      x=clamp(x+vx*dt,-19,19);
      speed=clamp(speed+(brake?-3.8:1.55)*dt,1.35,4.35);
      height=Math.max(0,height-speed*dt);
      message(automatic ? "Robbie · Ci penso io!" :
        index===1 && age>1.5 && age<3.8 ? "Robbie · Corrente verso destra!" :
        Math.abs(x)>1 ? (x>0?"Robbie · A sinistra!":"Robbie · A destra!") :
        height<6 && speed>=2 ? "Robbie · Ora frena!" : "Robbie · In asse!");
      if (!height) {
        offset=x;
        grade=automatic ? "Assistito" : Math.abs(x)<=1 && speed<2 ? "Perfetto" :
          Math.abs(x)<=3 && speed<4 ? "Buono" : "Movimentato";
        phase="settling";
        age=0;
        assist.disabled=true;
        message(grade+" · Scarto "+num(Math.abs(x))+" m · "+num(speed)+" m/s");
      }
    } else if (phase==="settling") {
      const u=Math.min(1,age/.95);
      x=offset*(1-u)*(1-u);
      height=Math.abs(Math.sin(u*Math.PI*2))*(1-u)*(grade==="Movimentato"?4:1.4);
      if (u===1) {
        phase="landed";
        launch.textContent="Riprova";
        launch.disabled=false;
        routes.forEach(b=>b.disabled=false);
      }
    }
  }
  function frame(now) {
    let elapsed=clamp((now-prior)/1000,0,.1);
    prior=now;
    while (elapsed>0) {
      const step=Math.min(elapsed,1/60);
      move(step);
      elapsed-=step;
    }
    paint();
    if (phase!=="landed") requestAnimationFrame(frame);
  }
  const num=n=>n.toFixed(1).replace(".",",");
  function oval(x,y,w,h,c) {
    ctx.fillStyle=c;
    ctx.beginPath();
    ctx.ellipse(x,y,w,h,0,0,Math.PI*2);
    ctx.fill();
  }
  function poly(c,...p) {
    ctx.fillStyle=c;
    ctx.beginPath();
    for(let i=0;i<p.length;i+=2) ctx.lineTo(p[i],p[i+1]);
    ctx.fill();
  }
  function box(x,y,w,h,r,c) {
    ctx.fillStyle=c;
    ctx.beginPath();
    ctx.roundRect(x,y,w,h,r);
    ctx.fill();
  }
  function rocket(px,py,flame) {
    ctx.save();
    ctx.translate(px,py);
    if (flame) {
      const length=36+7*Math.sin(age*39);
      oval(0,6,14,length,"#ff743a");
      oval(0,3,9,length*.81,"#fff499");
    }
    for(const dir of [-1,1]) {
      ctx.save();
      ctx.scale(dir,1);
      poly("#832c35",14,-36,27,-37,38,-3,25,-5,13,-21);
      box(22,-6,19,6,3,"#252743");
      box(19,-51,12,32,6,"#fff0c1");
      box(22,-41,6,14,2,"#13e4e6");
      ctx.restore();
    }
    box(-18,-16,36,9,3,"#303751");
    box(-23,-69,46,57,14,"#d55226");
    box(-20,-64,31,49,11,"#ff9b23");
    poly("#ffea85",-26,-55,0,-89,26,-55);
    poly("#ffac1d",-13,-55,0,-89,26,-55);
    box(-26,-58,52,6,2,"#dd522e");
    oval(0,-37,14,14,"#ffdf68");
    oval(0,-37,11,11,"#102d54");
    oval(-3,-40,6,6,"#24bed4");
    oval(-5,-43,3,2,"#fff");
    ctx.restore();
  }
  function paint() {
    const {name,top,horizon,rock,light}=planets[index];
    const sky=ctx.createLinearGradient(0,0,0,370);
    sky.addColorStop(0,top);
    sky.addColorStop(1,horizon);
    ctx.fillStyle=sky;
    ctx.fillRect(0,0,1000,390);
    for(let i=1;i<76;i++) oval((i*719)%1000,(i*i*73)%247,1.25,1.25,"#fff8");
    oval(815,125,65,65,light+"55");
    oval(797,110,58,56,top+"66");
    ctx.save();
    ctx.translate(815,125);
    ctx.rotate(-.27);
    oval(0,0,118,6,"#fff6");
    ctx.restore();
    for(let k=0;k<2;k++) {
      ctx.globalAlpha=.32+k*.34;
      for(let i=0;i<13;i++) {
        const a=i*90-70, b=240+Math.sin(i*18+k)*61+48*k+height*1.35;
        poly(rock,a-50,390,a+26,b,a+72,b-16,a+145,390);
        poly(top,a+72,b-16,a+145,390,a+93,390);
        if (index>0 && (i<4||i>8) && b<348) {
          box(a+43,b-29,6,30,3,light);
          oval(a+46,b-32,21,11,light);
          oval(a+46,b-27,19,4,"#ecffad");
          oval(a+40,b-36,4,3,"#fff");
          oval(a+53,b-35,3,2,"#fff");
        }
      }
    }
    ctx.globalAlpha=1;
    box(0,348,1000,46,0,rock);
    for(let i=0;i<25;i++) poly("#09162d55",i*42,348,i*42+38,348,i*42+27,383);
    const px=500+x*22, py=340-height*5.95;
    if(index===1 && phase==="descent" && age>1.5 && age<3.8)
      for(let i=0;i<34;i++) oval((i*61+age*195)%1000,112+(i*i*13)%165,6,2,light);
    box(391,340,218,17,5,"#f8ddaf");
    box(391,351,218,7,3,"#8d7391");
    oval(px,341,34,5,"#09132acc");
    if (phase==="descent") {
      ctx.setLineDash([4,8]);
      ctx.beginPath();
      ctx.moveTo(px,py+8);
      ctx.lineTo(px,340);
      ctx.strokeStyle=Math.abs(x)<=1?"#aaffdd":"#ffe9b8a6";
      ctx.lineWidth=2;
      ctx.stroke();
      ctx.setLineDash([]);
    }
    for (const a of [398,602]) {
      poly(light+"32",a-5,338,a-63,153,a+63,153,a+5,338);
      box(a-5,317,10,23,3,"#484575");
      oval(a,317,12,12,light+"66");
      oval(a,317,6,6,"#fffcb5");
    }
    const brake=phase==="descent" && (automatic?height<4:held.has("brake"));
    rocket(px,py,phase==="launch" || brake);
    if (phase==="settling" || (phase==="launch" && age<1.3)) {
      for(let i=1;i<33;i++) oval(500+Math.sin(i*13)*(40+age*133),340-age*(i%9)*9,5,4,grade==="Perfetto"?"#ffe05c":"#ffeada88");
    }
    box(16,15,968,43,14,"#07152bdb");
    ctx.fillStyle="#ffdf77";
    ctx.font="bold 20px system-ui";
    ctx.fillText(name.toUpperCase()+"   /   "+({ready:"PRONTI",launch:"DECOLLO",descent:"DISCESA",settling:"ARRIVO",landed:"A TERRA"})[phase],36,44);
    ctx.fillStyle="#f8ffff";
    ctx.fillText("Quota  "+num(height)+" m",388,44);
    ctx.fillStyle=speed<2?"#70ffdc":"#fff";
    ctx.fillText("Discesa  "+num(phase==="descent"?speed:0)+" m/s",582,44);
    const bars=phase==="ready"?3:phase==="launch"?3-Math.floor(age):0;
    for(let i=0;i<3;i++) box(861+i*34,30,27,13,4,i<bars?"#5df0ce":"#486180");
  }
  select(0);
})();

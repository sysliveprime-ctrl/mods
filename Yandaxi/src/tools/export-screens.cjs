// Run from the project root using Node and playwright-core with Chrome.
const fs=require('fs'), {chromium}=require('playwright-core');
const english = process.argv.includes("--en");
const root = "scripts/media/yandaxi/";
const shared = new Set(["r_places", "e04_star", "v2_on", "v2_off"]);
(async()=>{
const browser=await chromium.launch({channel:'chrome',headless:true});
try {
const p=await browser.newPage({viewport:{width:820,height:900},deviceScaleFactor:2});
const dest = english ? root + "en/" : root;
if (english) fs.mkdirSync(dest, {recursive:true});
const html=fs.readFileSync("tools/template.html","utf8")
.replace(/data:image\/png;base64,[^"]+/,"")
.replace("show('main')\n})();","window.go=go;window.ic=ic;window.nav=nav;show('main')\n})();");
await p.setContent(html);
const brand=process.argv.includes("--brand");
if (brand && !english) {
 const icon=await browser.newPage({viewport:{width:256,height:256}});
 const svg=await p.locator(".brand svg").evaluate(el=>el.outerHTML);
 await icon.setContent('<style>body{margin:0}svg{display:block;width:256px}</style>'+svg);
 const png=await icon.screenshot({omitBackground:true});
 for(const path of [root+"icon.png","docs/img/icon.png"]) fs.writeFileSync(path,png);
 await icon.close();
}
if (english) await p.evaluate(copy => {
 window.translateScreen = root => {
   const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
   while (walker.nextNode()) {
     const node = walker.currentNode;
     const text = node.textContent.trim();
     if (Object.hasOwn(copy,text)) node.textContent = node.textContent.replace(text, copy[text]);
     else if (/\p{Script=Cyrillic}/u.test(text) && node.parentElement.getClientRects().length) {
       throw Error("Missing screen translation: " + text);
     }
   }
 };
}, require("./screen-copy-en.cjs"));
await p.addStyleTag({content:`
*,*::before,*::after{animation:none!important;transition:none!important}
html,body{background:none!important}
body::before,#scene,.dock,.brand,.city svg g[font-family],.city svg g[transform^=translate]:has(rect),.meter,.maptools,.goLine{display:none!important}
#device{left:10px;top:10px;transform:none;box-shadow:inset 0 0 3px 1px #fff9}
#phone .bottom{height:80px;margin:0;padding:5px 0 12px;border-top:1px solid #eee;background:white}
#phone .bottom button{font-size:16px;font-weight:600;gap:3px}
#phone .bottom .active{color:#181819;background:#ffdd37;border-radius:20px}
#phone .proFoot{height:182px;padding:14px 14px 0}
#phone .proFoot .bottom{margin-top:12px}
#phone .proFoot b{font-size:22px}
#phone .proFoot small{font-size:18px}
.bar>span{display:flex;align-items:center;gap:4px;font:bold 14px Arial;letter-spacing:-.5px}
.bar>span b{background:#ffdb00;color:#141414;font:bold 11px Arial;padding:2px 4px;border-radius:4px}
.priority b{background:#ffdb00;overflow:hidden}
.priority svg{width:54px}
.incomePill button:first-child{width:128px}
.incomePill b{visibility:hidden}.incomePill small{font-size:17px}.status{font-size:18px}
#phone .newSheet{position:absolute;inset:0;z-index:2;letter-spacing:-.03em;color:#1c1c1e;font-size:21px}
.newSheet section{position:absolute;left:0;right:0;bottom:0;height:481px;background:white;border-radius:30px 30px 0 0;box-shadow:0 -4px 20px #0001}
.newSheet .handle{margin:12px auto}
.newSheet .rowTitle{font-size:20px;color:#68686c}
.newSheet .navhead{position:absolute;top:65px;left:16px;border-radius:20px;padding:15px 19px;background:#1c1c1e;color:white;font-size:23px;font-weight:700}
.newSheet .navhead small{font-size:16px;margin-top:3px;color:#fafafa}
.newSheet .navhead svg{margin-right:5px;vertical-align:-4px}
.newSheet .phaseIcon{position:absolute;left:20px;top:33px;width:57px;height:57px;display:grid;place-items:center;border-radius:20px;background:#f3f3f5}
.newSheet .scale{position:absolute;right:20px;top:42px;border-radius:15px;background:#eedfff;color:#7423a8;font-weight:700;padding:8px 11px}
.newSheet .loc{position:absolute;left:23px;font-size:26px;font-weight:650;line-height:1.15}
.newSheet small{display:block;color:#727276;font-weight:500;font-size:18px}
.newSheet .stripe{position:absolute;left:22px;right:22px;height:61px;display:flex;align-items:center;border-top:1px solid #ececef;font-weight:550}
.newSheet .foot{position:absolute;bottom:28px;left:0;right:0;text-align:center;font-weight:600;color:#cc3938;font-size:18px}
.newSheet .action{position:absolute;top:336px;left:18px;width:354px;height:60px;font-size:21px;display:grid;place-items:center}
#phone .account{position:absolute;top:65px;left:19px;right:19px}
.account h1{font-size:36px;margin:0 0 20px}.account h2{font-size:25px;margin:20px 0 10px}
.account .panel{border-radius:24px;padding:19px;background:#f3f3f5;font-weight:600}
.account .panel small{margin-top:5px;line-height:1.28}
.newSheet .bill{position:absolute;inset:0 20px;text-align:center}
.bill .items{position:absolute;top:367px;left:0;right:0;background:#f3f3f5;border-radius:22px;padding:0 18px;text-align:left}
.bill .items div{height:53px;display:flex;align-items:center}
.bill .items div+div{border-top:1px solid #e6e6e8}
.newSheet .bill .action{top:714px;left:0;width:350px}
.bottom{position:relative;z-index:4}
`});
const snap=async(sel,name)=>{
 if(process.argv.includes("--trip")&&!/^(r_(pickup|board|drive)|v2_(kb|ps|xbox)_trip)$/.test(name))return;
 if(brand&&!/^(r_(offer|pickup|board|drive|bill)|v2_(home|search|income)|e04_profile)$/.test(name))return;
 if(process.argv.includes("--parking")&&!["r_pickup","r_inside","r_zone_searching","r_zone_full"].includes(name))return;
 if(process.argv.includes("--seats")&&!name.startsWith("state_"))return;
 if(process.argv.includes("--boarding")&&!["r_board","r_bill"].includes(name))return;
 if(process.argv.includes("--routes")&&!name.startsWith("r_"))return;
 if(process.argv.includes("--e04")&&!name.startsWith("e04_"))return;
 if (english) {
   if (shared.has(name) || !fs.existsSync(root + name + ".png")) return;
   await p.locator(sel).evaluate((el,name) => {
     window.translateScreen(el);
     if (el.id==="a" && (el.scrollWidth>el.offsetWidth+1 || el.scrollHeight>el.offsetHeight+1)) {
       throw Error("English texture overflows: " + name);
     }
   },name);
 }
 await p.locator(sel).screenshot({omitBackground:true,path:dest+name+".png"});
};
await p.addStyleTag({content:`
.ticketInner{padding:0 25px}.ticketHead{height:118px}.ticketHead b{font-size:23px}
.ticketInner .gain{margin:18px 0 4px;font-size:23px}
.ticketInner .addr{font:600 29px/1.2 'Segoe UI';padding:17px 0}
.ticketInner .addr small,.price small{font-size:21px}
.price{height:90px;padding:0!important}.price .chip{font-size:21px;background:#f2f1f0}
.price b{display:block;width:90px;height:34px}
`});
for(const stage of ["r_offer","r_pickup","r_board","r_drive","r_bill","home","search","income","profile","pickup","wait","drive","key_pickup","key_wait","key_drive","receipt","key_receipt"]){
 await p.evaluate(stage=>{
   const keys=stage.startsWith("key_"), kind=stage.replace(/^(key_|r_)/,"");
   const dynamic=stage.startsWith("r_");
   const start=dynamic?"":keys?"Fleeca Bank":"Burger Shot",end=dynamic?"":keys?"New Wave Customs":"Lombank";
   const main=kind==="home"||kind==="search", account=kind==="profile"||kind==="income";
   window.go(main?"main":kind==="drive"?"ride":kind==="board"?"pickup":kind==="bill"?"receipt":kind);
   document.querySelector(".bar>span").innerHTML='Yandaxi <b>TAXI</b>';
   if(kind==="offer"){
     document.querySelector(".pro").innerHTML='<div class="ticket"><div class="ticketHead"><div class="handle"></div><b>До подачи</b></div><div class="ticketInner"><div class="spread gain">Обычный спрос<b>×1,0</b></div><div class="addr"><small>Откуда</small>&nbsp;</div><div class="addr"><small>Куда</small>&nbsp;</div><div class="price spread"><div><b></b><small>За поездку</small></div><span class="chip">Комфорт</span></div><div style="height:97px"></div></div></div>';
     return;
   }
   if(main){
     document.querySelector(".priority b").replaceChildren(document.querySelector(".brand svg").cloneNode(true));
     document.querySelector(".status").textContent=kind==="home"?"Вне линии":"На линии";
     document.querySelector(".incomePill small").textContent="Доход";
     document.querySelector(".proFoot").innerHTML='<div class="handle"></div><div class="row"><span class="x">×1,0</span><div><b>Обычный спрос</b><small>Заказы рядом с вами</small></div></div>'+window.nav();
     if(kind==="search"){document.querySelector(".proFoot .bottom").innerHTML='<b style="text-align:center;flex:1">На линии</b>'}
     return;
   }
   const root=document.querySelector("#phone");
   const avatar=document.querySelector(".profilePage .stats")?.firstElementChild?.outerHTML||"";
   document.querySelector("main").innerHTML="";
   const add=document.createElement("div");add.className="newSheet";
   if(kind==="receipt"||kind==="bill"){
     add.innerHTML=`<div class="bill">
       <small style="margin-top:72px;font-size:22px">Чек Yandaxi Taxi</small>
       <div style="font-size:29px;font-weight:700;margin-top:12px">Поездка завершена</div>
       <div class="items"><div>Поездка</div>${dynamic?"":"<div>Ожидание</div>"}<div>Чаевые</div><div>Оценка</div><div><b>Доход за сессию</b></div></div>
       <div style="position:absolute;top:654px;width:100%;font-size:20px">${dynamic?"":start+" → "+end}</div>
       <div class="action">На главную</div></div>`;
     if(dynamic) for(const row of add.querySelectorAll(".items div"))row.style.height="66px";
   }else if(account){
     add.innerHTML='<div class="account">'+(kind==="profile"?
       '<h1>Профиль</h1><div class="row">'+avatar+'<div><b style="font-size:22px">Водитель Yandaxi Taxi</b><small>&nbsp;</small></div></div><h2 style="margin-top:34px">Тариф</h2><div class="panel" style="height:154px;padding-top:78px"><small>Цена фиксируется при принятии заказа.</small></div><h2 style="margin-top:29px">Уведомления</h2><div class="panel" style="height:155px"><div style="line-height:34px">Звук нового заказа</div></div>':
       '<h1>Доход</h1><div class="panel" style="height:175px;background:#ffdc2f"><div>За эту сессию</div><div style="margin-top:74px;font-size:18px">Завершено поездок</div></div><h2 style="margin-top:25px">История поездок</h2>')+'</div>';
     if(kind==="profile"){
       add.querySelector(".account").insertAdjacentHTML("beforeend",'<small style="margin-top:9px;text-align:center">Локальный рейтинг общий для всех сохранений и персонажей</small>');
     }
   }else{
     const [icon,head,sub,action]=kind==="pickup"?["car","К пассажиру",dynamic?"До зоны посадки":"До подачи",dynamic?"Остановитесь в радиусе 16 м":"Остановитесь у подачи"]:kind==="board"?["car","На месте","Не трогайтесь","Пассажир садится"]:kind==="wait"?["clock","На месте","","Ждём пассажира"]:["nav","В пути","Время в пути","Остановитесь у цели"];
     add.innerHTML='<div class="navhead">'+ic(icon,24)+head+'<small>'+(kind==="wait"||kind==="board"?"Посадка пассажира":"Игровой GPS")+'</small></div><section><div class="handle"></div><div class="phaseIcon">'+ic(icon,31)+'</div><small style="position:absolute;top:69px;left:93px">'+sub+'</small><div class="scale">×1,0</div><div class="loc" style="top:120px"><small>Откуда</small>'+start+'</div><div class="loc" style="top:192px"><small>Куда</small>'+end+'</div><div class="stripe" style="top:266px">За поездку</div><div class="action">'+action+'</div><div class="foot">Отменить заказ</div></section>';
   }
   if(kind==="board"){
     add.querySelector("section").insertAdjacentHTML("beforeend",'<b style="position:absolute;top:33px;left:93px;font-size:26px">Посадка</b>');
   }
   if(kind==="wait"){
     const pill=add.querySelector(".scale");
     pill.textContent="Доплата";
     pill.style.cssText="top:27px;font-size:18px;padding-right:60px";
   }
   root.appendChild(add);
 },stage);
 await snap("#device",stage.startsWith("r_")?stage:(/(profile|wait|receipt)$/.test(stage)?"e04_":"v2_")+stage);
 await p.evaluate(()=>document.querySelector(".newSheet")?.remove());
}
if(brand||process.argv.includes("--boarding"))return;
await p.evaluate(()=>document.body.innerHTML='<div id="a"></div>');
const make=async(name,html,style,file)=>{await p.evaluate(([html,style])=>{let a=document.querySelector('#a');a.style="position:absolute;left:0;top:0;display:flex;align-items:center;justify-content:center;text-align:center;"+style;a.innerHTML=html; if(a.scrollWidth>a.offsetWidth+1||a.scrollHeight>a.offsetHeight+1)throw Error(html)},[html,style]);await snap("#a",file ?? (/^(e04_|r_|state_)/.test(name)?name:"v2_"+name))};
for(const [id,title,sub] of [
 ["vehicle","Нужен автомобиль","С пассажирским местом"],
 ["full","Нет свободных мест","Освободите место для пассажира"]
])await make("state_"+id,'<div><b>'+title+'</b><div style="font-size:19px;font-weight:500;color:#515158;margin-top:3px">'+sub+'</div></div>',"width:350px;height:104px;border-radius:24px;font-weight:650;font-size:28px;letter-spacing:-.03em;color:#1c1c1e;background:white");
if(process.argv.includes("--seats"))return;
await make("r_inside",'<div style="font-size:27px;font-weight:700;color:#008954">Вы в зоне</div><div style="font-size:18px;color:#727276">Посадка пассажира</div>',"width:192px;height:69px;flex-direction:column;align-items:flex-start;gap:3px;background:white;letter-spacing:-.03em");
if(!process.argv.includes("--e04")){
 const names=[];
 for(const m of fs.readFileSync("scripts/lib/yandaxi_places.luau","utf8").matchAll(/label=(\d+)\}, -- (.+)/g)) names[+m[1]]=m[2].trim();
 if(!names.length||names.length>336)throw Error("bad catalog");
 const atlas=await p.evaluate(names=>{
   const c=document.createElement("canvas");
   c.width=320*6;c.height=36*56;
   const ctx=c.getContext("2d");ctx.font="600 26px 'Segoe UI'";ctx.textBaseline="middle";
   ctx.fillStyle="#1c1c1e";
   names.forEach((s,i)=>ctx.fillText(s,320*(i%6)+3,36*Math.floor(i/6)+17,313));
   return c.toDataURL();
 },names);
 if (!english && !process.argv.includes("--trip")) fs.writeFileSync(dest+"r_places.png",Buffer.from(atlas.split(",")[1],"base64"));
 const ab='<div style="display:grid;gap:4px;font-size:16px;font-weight:650"><span style="background:#ffdb00;border-radius:20px;width:25px;height:25px;line-height:25px">А</span><span style="background:#1c1c1e;color:white;border-radius:20px;width:25px;height:25px;line-height:25px">Б</span></div>';
 await make("r_row",ab, "width:352px;height:86px;background:#f4f4f6;border-radius:20px;justify-content:flex-start;padding-left:13px");
 await make("r_ab",ab, "width:26px;height:56px");
 for(const [id,title] of Object.entries({speed:"Скорость",turn:"Манёвры",damage:"Урон авто",damage_turn:"Урон и манёвры",damage_speed:"Урон и скорость"}))
   await make("r_"+id,title,"width:136px;height:32px;color:#a04120;font-size:16px;font-weight:600;letter-spacing:-.03em");
 for(const [id,title] of Object.entries({pickup:"До зоны посадки",drive:"До зоны высадки",stop:"Остановитесь здесь",board:"Пассажир садится",exit:"Пассажир выходит",move:"Сместите машину",searching:"Ищем пассажира",full:"Освободите место"})){
   const near=id==="pickup"||id==="drive";
   const bg=near||id==="move"||id==="full"?"#ffdb00":"#008954";
   const icon=await p.evaluate(id=>window.ic(id,26),id==="wait"?"clock":id==="drive"?"nav":"car");
   await make("r_zone_"+id,icon+title,"width:354px;height:60px;border-radius:19px;gap:10px;font-weight:650;font-size:22px;letter-spacing:-.03em;background:"+bg+";color:"+(bg==="#008954"?"white":"#1c1c1e")+(near?";padding-right:85px":""));
 }
 if(process.argv.includes("--routes")||process.argv.includes("--parking"))return;
}
const caption="color:#68686c;font-size:18px;font-weight:500;justify-content:flex-start;letter-spacing:-.03em;height:28px;";
for(const [id,title] of Object.entries({
 free:"После 30 с — $1,50/мин",paid:"Платное ожидание · $1,50/мин",
 frozen:"Ожидание завершено",looking:"Поиск без оплаты",new:"Новый водитель",
 rating:"Рейтинг",unrated:"Нет данных"
}))await make("e04_"+id,title,caption+"width:"+(id==="unrated"?107:272)+"px;");
await make("e04_star",await p.evaluate(()=>window.ic("star",22)),"width:26px;height:28px;color:#dc9300;");
const pill='font-size:21px;font-weight:650;border-radius:19px;width:354px;height:60px;background:#ffdb00;color:#1c1c1e;';
for(const [id,title] of Object.entries({board:"Пассажир садится",exit:"Пассажир выходит",move:"Сместите машину",look:"Ищем пассажира",cancel:"Остановитесь для выхода"}))await make(id,title,pill);
await make("confirm",'<div><b>Отменить заказ?</b><div style="font-size:20px;margin-top:8px;color:#555">Поездка не будет оплачена</div></div>',"width:354px;height:112px;background:white;border:2px solid #e6e6e6;border-radius:24px;font-size:26px;color:#222");
await make("cancelled","Заказ отменён","width:350px;height:104px;background:white;border-radius:22px;font-size:25px;font-weight:650;color:#1c1c1e");
await make("waiting",'<div><b style="font-size:27px">Ожидаем заказ</b><div style="font-size:20px;color:#68686c;margin-top:3px">Можно свернуть телефон</div></div>',"width:350px;height:104px;background:white;border-radius:22px;color:#1c1c1e");
await make("empty","Здесь появятся оплаченные поездки","width:350px;height:95px;background:#f5f5f7;border-radius:20px;font-size:19px;color:#646468");
for(const [id,from,to] of [["city","Burger Shot","Lombank"],["key","Fleeca Bank","New Wave Customs"]]){
 await make(id,'<div style="text-align:left"><b>'+to+'</b><br><span style="font-size:18px;color:#68686c">из '+from+'</span></div>',"width:352px;height:86px;padding-left:17px;background:#f4f4f6;justify-content:flex-start;border-radius:20px;color:#1c1c1e;font-size:21px");
}
for(const [id,txt] of [["on",""],["off",""]])await make(id,'<div style="background:white;width:26px;height:26px;border-radius:50%;box-shadow:0 1px 3px #1112"></div>',"background:"+(id==="on"?"#ffcd00":"#dedee2")+";padding:3px;justify-content:"+(id==="on"?"flex-end":"flex-start")+";border-radius:19px;width:54px;height:32px");
for(let i=0;i<2;i++){
 await make(i?"economy":"comfort",["Эконом","Комфорт"].map((t,j)=>'<div style="width:50%;height:100%;display:grid;place-items:center;border-radius:15px;background:'+(i!==j?"#ffdc2c":"#fff")+'">'+t+'</div>').join(""),"width:322px;height:49px;gap:5px;font-weight:600;font-size:18px;color:#222");
}
await make("eco","Эконом","width:118px;height:49px;background:#f2f1f0;border-radius:27px;font-size:21px;color:#1c1c1e;font-weight:600");
for(const [kind,[ok,back,skip,lr]] of Object.entries({kb:["Enter","Backspace","Del","Q / E"],ps:["×","○","□","← →"],xbox:["A","B","X","← →"]})){
 const key=s=>'<b style="font-family:Arial;display:flex;align-items:center;justify-content:center;height:29px;min-width:29px;border-radius:8px;padding:0 6px;background:#ffdc19;color:#171719;font-size:'+(kind==="kb"?15:22)+'px">'+s+'</b>';
 const hint=(k,t)=>'<span style="display:flex;align-items:center;gap:6px">'+key(k)+t+'</span>';
 const fold=hint(back,"Свернуть"),home=hint(back,"Назад");
 if (english) {
   const style = "height:48px;background:#15151bf2;border-radius:16px;gap:16px;font-weight:600;font-size:19px;color:white;letter-spacing:-.03em;white-space:nowrap";
   await make("offer",hint(ok,"Accept")+hint(skip,"Skip")+fold,"width:510px;"+style,kind+"_offer");
   await make("receipt",hint(ok,"Home")+fold,"width:380px;"+style,kind+"_receipt");
   await make("trip",fold,"width:210px;"+style,kind+"_trip");
 }
 for(const [phase,w,html] of [
  ["home",660,hint(kind==="kb"?"Q":"←","Доход")+hint(kind==="kb"?"E":"→","Профиль")+hint(ok,"На линию")+fold],
  ["trip",410,hint(skip,"Отменить")+fold],
  ["profile",520,hint(kind==="kb"?"Down":"↓","Сброс")+hint(ok,"Звук")+home],
  ["income",565,hint(lr,"История")+hint(ok,"Чек")+home],
  ["back",215,home],["confirm",420,hint(skip,"Да, отменить")+hint(ok,"Продолжить")],
  ["again",610,hint(ok,"На главную")+hint(skip,"Ещё заказ")+fold],
  ["search",415,hint(skip,"Уйти с линии")+fold]
 ])await make(kind+"_"+phase,html,"width:"+w+"px;height:48px;background:#15151bf2;border-radius:16px;gap:15px;font-weight:600;font-size:19px;color:white;letter-spacing:-.03em;white-space:nowrap");
}
if (english && !process.argv.includes("--e04")) {
 await make("accept","Accept","width:180px;height:70px;font-size:28px;font-weight:650;color:white","accept");
 await make("online","Go online","width:204px;height:74px;font-size:28px;font-weight:650;border-radius:44px;background:#ffdb00;border:2px solid white;color:#1c1c1e","online");
 const notices = {
   bank: ["Paid", "BuckMe account"],
   blocked: ["Path blocked", "Order dropped without penalty"],
   cancel: ["Order canceled", "Stop to let the passenger out"],
   checking: ["Finding a route", "Checking both stops"],
   damage: ["Vehicle damaged", "Use an undamaged vehicle"],
   driver: ["Get in the driver’s seat", "Only the driver can accept"],
   expired: ["Time ran out", "Order dropped without penalty"],
   lost: ["Passenger unavailable", "Order dropped without penalty"],
   mission: ["Story mission", "Return to free roam"],
   money: ["Payment unavailable", "Check your in-game account"],
   offline: ["Orders unavailable", "Check VISE and its log"],
   road: ["No route found", "Try from a different street"],
   skipped: ["Order skipped", "No penalty"],
   unknown: ["Payment unconfirmed", "Check your in-game balance"],
   wallet: ["Paid", "Cash"],
   wanted: ["You’re wanted", "Wait until the chase ends"],
 };
 for (const [id,[title,subtitle]] of Object.entries(notices)) {
   const paid = ["bank","wallet"].includes(id);
   const color = id==="unknown"?"#af4318":paid?"#008954":"#1c1c1e";
   const background = paid||id==="unknown"?"#f4f4f6":"white";
   await make("state_"+id,'<div><b>'+title+'</b><div style="font-size:21px;font-weight:500;color:#515158;margin-top:3px">'+subtitle+'</div></div>',
     "width:350px;height:104px;border-radius:24px;font-weight:650;font-size:28px;letter-spacing:-.03em;color:"+color+";background:"+background);
 }
 const digits = await browser.newPage({viewport:{width:64*17,height:96}});
 const font = fs.readFileSync(root+"PTSans-Bold.ttf").toString("base64");
 await digits.setContent('<style>@font-face{font-family:digits;src:url(data:font/ttf;base64,'+font+')}body{margin:0;display:flex}span{width:64px;text-align:center;color:white;font:76px/96px digits}</style>'+
   [..."0123456789$.,kms~"].map(c=>"<span>"+c+"</span>").join(""));
 await digits.evaluate(()=>document.fonts.ready);
 await digits.screenshot({path:dest+"digits.png",omitBackground:true});
}
 }finally{await browser.close()}
// Legacy exports also write some handset backgrounds and controls. Restore
// the authoritative career artwork before atlas.cjs packs those filenames.
require('node:child_process').execFileSync('python',['tools/city_ui.py']);
})().catch(err=>{console.error(err);process.exitCode=1});

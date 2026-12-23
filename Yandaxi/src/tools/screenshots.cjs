// From project root with Luau, Node.js, playwright-core and Chrome available.
const fs=require("node:fs");
const {execFileSync}=require("node:child_process");
const {chromium}=require("playwright-core");
const english=process.argv.includes("--en");
const dest=english?"docs/img/en/":"docs/img/";
const commands=execFileSync("luau",["tools/frames.luau","-a",english?"en":"ru"],{encoding:"utf8"}).trim().split(/\r?\n/).map(x=>x.split("\t"));
const src={};
for(const [cmd,file] of commands){
  if(cmd==="image"&&!src[file]) src[file]="data:image/png;base64,"+fs.readFileSync("scripts/"+file).toString("base64");
}
(async()=>{
  const browser=await chromium.launch({channel:"chrome",headless:true});
  try {
    const page=await browser.newPage();
    const images=await page.evaluate(async({src,commands})=>{
      const c=document.createElement("canvas"),ctx=c.getContext("2d");
      c.width=615;c.height=1257;
      const result={};
      let name;
      for(const path in src){
        const bitmap=new Image();
        bitmap.src=src[path];
        await bitmap.decode();
        src[path]=bitmap;
      }
      for(const [cmd,...args] of [...commands,["page"]]){
        if(cmd==="page"){
          if(name)result[name]=c.toDataURL().split(",")[1];
          ctx.clearRect(0,0,c.width,c.height);
          name=args[0];
          continue;
        }
        const path=cmd==="image"?args.shift():null;
        const [x,y,w,h,r,g,b,a,rad]=args.map(Number);
        if(cmd==="image"){
          if(path.includes("xbox_"))continue;
          ctx.filter="brightness("+r+")";
          ctx.drawImage(src[path],x,y,w,h);
          ctx.filter="none";
        }else if(cmd==="clip"){
          ctx.save();ctx.beginPath();ctx.rect(x,y,w,h);ctx.clip();
        }else if(cmd==="pop")ctx.restore();
        else if(cmd==="rect"){
          ctx.fillStyle="rgba("+[r*255,g*255,b*255,a].join(",")+")";
          ctx.beginPath();ctx.roundRect(x,y,w,h,rad);ctx.fill();
        }
      }
      return result;
    },{src,commands});
    fs.mkdirSync(dest,{recursive:true});
    for(const [name,data] of Object.entries(images))fs.writeFileSync(dest+name+".png",Buffer.from(data,"base64"));
  }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});

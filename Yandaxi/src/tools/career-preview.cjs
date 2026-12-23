// Run from the repository root with the same Chrome and playwright-core as atlas.cjs.
const fs = require('node:fs');
const path = require('node:path');
const {execFileSync} = require('node:child_process');
const {chromium} = require('playwright-core');
const out = 'local-only/frames';
async function preview(page, lang) {
    const cli = process.env.LUAU_BIN ? path.join(process.env.LUAU_BIN, 'luau') : 'luau';
    const log = execFileSync(cli, ['tools/career_frames.luau','-a',lang], {encoding:'utf8'});
    const images = {}, frames = {};
    let current;
    for (const row of log.trim().split(/\r?\n/)) {
        const [kind,key,...rest] = row.split('\t');
        if (kind === 'frame') {
            current = frames[key] = {width:+rest[0], height:+rest[1], sprites:[]};
        } else if (kind === 'sprite') {
            images[key] ??= 'data:image/png;base64,'+fs.readFileSync('scripts/'+key).toString('base64');
            current.sprites.push([key, ...rest.map(Number)]);
        } else throw Error(row);
    }
    const result = await page.evaluate(async ({images, frames}) => {
        const sheets = {};
        for (const [name,url] of Object.entries(images)) {
            const img = new Image();
            img.src = url;
            await img.decode();
            sheets[name] = img;
        }
        const output = {};
        for (const [key,{width,height,sprites}] of Object.entries(frames)) {
            const canvas = document.createElement('canvas');
            canvas.width = width;
            canvas.height = height;
            const ctx = canvas.getContext('2d');
            ctx.fillStyle = '#364252';
            ctx.fillRect(0,0,width,height);
            if (!sprites.length) throw Error(key+' has no sprites');
            for (const [file,,x,y,w,h,angle,r,g,b,a,u,v,uu,vv] of sprites) {
                const img = sheets[file];
                const sx = u*img.width, sy = v*img.height;
                const sw = (uu-u)*img.width, sh = (vv-v)*img.height;
                if (!(sw>0 && sh>0 && u>=-1e-6 && v>=-1e-6 && uu<=1.000001 && vv<=1.000001))
                    throw Error(key+' invalid UV '+file);
                const dw = w*width, dh = h*height;
                ctx.save();
                ctx.translate(x*width,y*height);
                ctx.rotate(angle*Math.PI/180);
                ctx.globalAlpha = a/255;
                if (r===255 && g===255 && b===255) {
                    ctx.drawImage(img,sx,sy,sw,sh,-dw/2,-dh/2,dw,dh);
                } else {
                    const tile = document.createElement('canvas');
                    tile.width = Math.ceil(sw);
                    tile.height = Math.ceil(sh);
                    const paint = tile.getContext('2d');
                    paint.drawImage(img,sx,sy,sw,sh,0,0,tile.width,tile.height);
                    paint.globalCompositeOperation = 'source-in';
                    paint.fillStyle = 'rgb('+[r,g,b].map(n=>Math.round(255*(n/255)**(1/2.2))).join(',')+')';
                    paint.fillRect(0,0,tile.width,tile.height);
                    ctx.drawImage(tile,-dw/2,-dh/2,dw,dh);
                }
                ctx.restore();
            }
            output[key] = canvas.toDataURL().split(',')[1];
        }
        // Contact sheets sample the same frames, without recreating the UI.
        const views = {};
        for (const [key,data] of Object.entries(output)) {
            const img = new Image();
            img.src = 'data:image/png;base64,'+data;
            await img.decode();
            views[key]=img;
        }
        function sheet(name,width,height,parts) {
            const c=document.createElement('canvas');
            c.width=width;c.height=height;
            const ctx=c.getContext('2d');
            ctx.fillStyle='#364252'; ctx.fillRect(0,0,width,height);
            for (const [key,x,y,sx=0,sy=0,w=386,h=739] of parts)
                ctx.drawImage(views[key],sx,sy,w,h,x,y,w,h);
            output[name]=c.toDataURL().split(',')[1];
        }
        sheet('order-41',1240,779,[['offer',20,20],['offer-hud',418,115,1425,502,422,477],['receipt',834,20]]);
        sheet('career',822,779,[['home',16,20],['profile',420,20]]);
        sheet('tiers',1226,779,[['profile-new',20,20],['profile-rating',420,20],['profile-top',820,20]]);
        sheet('dashboard',1226,779,[['home',20,20],['business',420,20],['plain',820,20]]);
        sheet('alerts',902,742,[
            ...['search-hud','promotion','approach','cancel','offline','late'].map((key,i)=>[key,8,6+i*116,1404,65,440,114]),
            ['board-hud',451,6,1404,65,440,114],['drive-hud',451,122,1404,65,440,114],
            ['bonus-hud',451,238,1404,65,440,266],['large-hud',451,505,1404,65,440,232],
        ]);
        sheet('handoff',913,956,[['next',14,8,1398,46,440,936],['compact',445,10,1404,55,458,326],
            ['compact',445,349,1410,467,470,604]]);
        return output;
    }, {images, frames});
    for (const [name,data] of Object.entries(result))
        fs.writeFileSync(path.join(out,lang+'-'+name+'.png'),Buffer.from(data,'base64'));
    console.log(lang,Object.keys(result).length,'native frames');
}
(async()=>{
    fs.mkdirSync(out,{recursive:true});
    const browser = await chromium.launch({channel:'chrome',headless:true});
    try {
        const page = await browser.newPage();
        for (const lang of ['ru','en']) await preview(page,lang);
    } finally { await browser.close(); }
})().catch(err=>{console.error(err.message);process.exitCode=1;});

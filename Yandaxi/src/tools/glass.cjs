// Generate the hand camera layers. Run from the repository root with Python, Node,
// playwright-core and installed Chrome. No game textures or example rides.
const fs = require('node:fs'), path = require('node:path');
const {chromium} = require('playwright-core');
const root = 'scripts/media/yandaxi';
// Legacy hand-camera fixtures are no longer part of the release manifest.
const tripOnly = process.argv.includes('--trip');
const layers = tripOnly ? ['r_pickup', 'r_board', 'r_drive']
    : fs.readdirSync(path.join(root,'glass')).map(file => path.basename(file,'.png'));

async function draw({assets, masks}) {
    for (const key in assets) {
        const image=new Image();
        image.src=assets[key]; await image.decode(); assets[key]=image;
    }
    const canvas=document.createElement('canvas'),c=canvas.getContext('2d');
    canvas.width=615; canvas.height=1257;
    function projector(width,height,points) {
        const output=document.createElement('canvas'),o=output.getContext('2d');
        output.width=width; output.height=height;
        // Calibrated corner positions relative to the projected right hand at 2560x1440.
        const [a,b,d,e]=points;
        const dx=b[0]-d[0],dy=b[1]-d[1],ex=e[0]-d[0],ey=e[1]-d[1];
        const fx=a[0]-b[0]+d[0]-e[0],fy=a[1]-b[1]+d[1]-e[1],det=dx*ey-dy*ex;
        const G=(fx*ey-fy*ex)/det,H=(fy*dx-fx*dy)/det;
        const [A,D]=b.map((v,i)=>(1+G)*v-a[i]),[B,E]=e.map((v,i)=>(1+H)*v-a[i]);
        const [C,F]=a;
        return function project(page){
            const source=c.getImageData(0,0,615,1257).data;
            const pixels=o.createImageData(output.width,output.height);
            for(let y=0;y<output.height;y++) for(let x=0;x<output.width;x++){
                const p=A-x*G,q=B-x*H,r=D-y*G,s=E-y*H,inv=1/(p*s-r*q);
                const u=((x-C)*s-(y-F)*q)*inv,v=((y-F)*p-(x-C)*r)*inv;
                if(u<0||u>1||v<0||v>1)continue;
                const sy=page==='r_offer'?90+v*1108:109+v*1089;
                const sx=18+u*578;
                const i=(Math.floor(sy)*615+Math.floor(sx))*4,j=(y*output.width+x)*4;
                const h=sx%1,k=sy%1;
                const light=1-.07*v+.025*u+.035*Math.exp(-Math.pow((u+v*.52-.31)*5,2));
                for(let ch=0;ch<3;ch++){
                    const l=i+ch;
                    const color=(source[l]*(1-h)+source[l+4]*h)*(1-k)+(source[l+2460]*(1-h)+source[l+2464]*h)*k;
                    pixels.data[j+ch]=color*light+[2,3,5][ch];
                }
                pixels.data[j+3]=Math.min(1,u*525,v*940,(1-u)*525,(1-v)*940)*255;
            }
            o.putImageData(pixels,0,0);
            return output.toDataURL().split(',')[1];
        };
    }
    const hand = projector(620,946,[[143,2],[618,25],[478,944],[2,880]]);
    const cab = projector(560,950,[[9,25],[533,6],[553,947],[5,924]]);
    const rendered = {};
    for (const [name,source] of Object.entries({...assets,...masks})) {
        if (['v2_home','v2_search','e04_profile','v2_income','r_bill','r_offer','r_pickup','r_board','r_drive'].includes(name)) {
            c.clearRect(0,0,615,1257);
            c.drawImage(source,0,0,615,1257);
            rendered[name] = hand(name);
            rendered['cab_'+name] = cab(name);
            continue;
        }
        // Skew each cell independently. The renderer moves the clip window to
        // address one cell even as distance, language or hand position changes.
        const [cols,rows] = name==='digits' ? [17,1] : name==='r_places' ? [6,56] : [1,1];
        const w = source.width/cols, h = source.height/rows;
        const cw = Math.ceil(w+.16*h), ch = Math.ceil(h+.09*w);
        const layer = document.createElement('canvas'), g = layer.getContext('2d');
        layer.width = cols*cw;
        layer.height = rows*ch;
        for (let i=0;i<cols;i++) for (let j=0;j<rows;j++) {
            g.setTransform(1,.09,-.16,1,i*cw+.16*h,j*ch);
            if (masks[name]) {
                g.fillStyle = 'white';
                g.beginPath();
                g.roundRect(0,0,w,h,source.radius);
                g.fill();
            } else {
                g.drawImage(source,i*w,j*h,w,h,0,0,w,h);
            }
        }
        rendered[name] = layer.toDataURL().split(',')[1];
    }
    return rendered;
}

(async()=>{
    const browser = await chromium.launch({channel:'chrome',headless:true});
    try {
        const page = await browser.newPage();
        for (const dir of [root,path.join(root,'en')]) {
            const assets = {}, masks = {};
            for (const file of fs.readdirSync(dir)) {
                if (!file.endsWith('.png') || !layers.includes(file.slice(0,-4))) continue;
                assets[file.slice(0,-4)] = 'data:image/png;base64,'+fs.readFileSync(path.join(dir,file)).toString('base64');
            }
            if (dir===root && !tripOnly) {
                for (const [width,height,radius] of [[5,5,2],[360,94,23],[362,70,19],[366,75,0],[350,47,0]]) {
                    masks['rect_'+width] = {width,height,radius};
                }
            }
            const result = await page.evaluate(draw,{assets,masks});
            fs.mkdirSync(path.join(dir,'glass'),{recursive:true});
            for (const [name,value] of Object.entries(result)) {
                fs.writeFileSync(path.join(dir,'glass',name+'.png'),Buffer.from(value,'base64'));
            }
            console.log(dir,Object.keys(result).length);
        }
    } finally { await browser.close(); }
})().catch(err=>{console.error(err);process.exitCode=1;});

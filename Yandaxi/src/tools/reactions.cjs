// Static passenger status sprites for both HUD paths. Run before atlas.cjs.
const fs = require('node:fs');
const {chromium} = require('playwright-core');
const root = 'scripts/media/yandaxi/';
const messages = {
    turn: ['Пассажира укачивает', 'The passenger feels carsick'],
    speed: ['Пассажира пугает скорость', 'The speed scares the passenger'],
    damage: ['Пассажир испугался', 'The passenger is startled'],
    stop: ['Пассажир просит выйти', 'The passenger wants to get out'],
};
const symbols = {
    turn: '<g transform="rotate(-10 16 11)" stroke-width="2.4"><path d="M5 17v-6l3-6q1-2 3-2h10q2 0 3 2l3 6v6ZM6 10h20M9 17v2m14-2v2"/><path d="M10 13.5h1m10 0h1"/></g><path stroke-width="2.3" d="M10 22q6 2 0 4t1 4M22 20q6 2 0 4t1 4"/>',
    speed: '<path d="M4.5 24a13 13 0 1 1 23 0M6 13l2.5 1.5M16 7v3M15 20l8-8"/><circle cx="15" cy="20" r="2"/>',
    damage: '<path d="M7 17l-3-6 7 1 2-9 5 7 8-5-2 9 6 3-7 3 2 7-8-4-5 6-1-8-8 1z"/>',
    stop: '<path d="M14 28H5V4h15v6M12 17h17m-6-6 6 6-6 6"/>',
};

(async () => {
    const browser = await chromium.launch({channel:'chrome',headless:true});
    try {
        const page = await browser.newPage({viewport:{width:400,height:58},deviceScaleFactor:2});
        const font = fs.readFileSync(root+'PTSans-Bold.ttf').toString('base64');
        for (const [key,lines] of Object.entries(messages)) {
            for (const [lang,dir] of ['', 'en/'].entries()) {
                const color = key==='speed' || key==='turn' ? '#ffda46' : '#ff8069';
                await page.setContent(`<!doctype html><meta charset="utf-8"><style>
                @font-face{font-family:PT;src:url(data:font/ttf;base64,${font})}
                body{margin:0}
                main{display:inline-flex;align-items:center;gap:14px;padding:0 21px 0 16px;
                    height:58px;background:rgba(22,23,27,.93);border-radius:17px;
                    box-shadow:inset 0 0 0 1px #ffffff18;color:white;white-space:nowrap;
                    font:23px PT;letter-spacing:-.25px}
                svg{padding-right:13px;border-right:1px solid #ffffff3d}
                </style><main><svg width="29" height="29" viewBox="0 0 32 32" fill="none"
                    stroke="${color}" stroke-width="2.85" stroke-linecap="round"
                    stroke-linejoin="round">${symbols[key]}</svg>${lines[lang]}</main>`);
                if (!await page.evaluate(async () => (await document.fonts.load('23px PT')).length===1))
                    throw Error('PT Sans Bold failed to load');
                if (await page.locator('main').evaluate(el=>el.scrollWidth>400)) throw Error(lines[lang]);
                await page.screenshot({path:root+dir+'reaction_'+key+'.png',omitBackground:true});
            }
        }
    } finally { await browser.close(); }
})().catch(err=>{console.error(err);process.exitCode=1});

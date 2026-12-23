// Rendered by atlas.cjs in Chrome. Coordinates match UI.offer at 1920 × 1080.
module.exports = function offerCard(language) {
    const ru = language === 'ru';
    const layers = {};
    const ink = '#161618', gray = '#f1f1f3';
    function layer(name, w, h, draw) {
        const c = document.createElement('canvas');
        c.width = 2*w;
        c.height = 2*h;
        const ctx = c.getContext('2d');
        ctx.scale(2, 2);
        function box(x, y, width, height, radius, color, outline = false) {
            ctx.beginPath();
            ctx.roundRect(x, y, width, height, radius);
            if (outline) {
                ctx.strokeStyle = color;
                ctx.lineWidth = 1.5;
                ctx.stroke();
            } else {
                ctx.fillStyle = color;
                ctx.fill();
            }
        }
        function text(value, x, y, size, color, width) {
            ctx.font = '600 ' + size + 'px "Segoe UI"';
            ctx.textAlign = 'center';
            ctx.textBaseline = 'middle';
            ctx.fillStyle = color;
            ctx.fillText(value, x, y, width);
        }
        draw(box, text, ctx);
        layers['hud_' + name + '.png'] = c.toDataURL();
    }
    layer('card', 392, 236, (box, text) => {
        box(0, 0, 392, 236, 26, 'white');
        box(18, 71, 356, 1, 0, '#e8e8ea');
        for (const [i, label] of [ru ? 'А' : 'A', ru ? 'Б' : 'B'].entries()) {
            box(18, 87+36*i, 25, 25, 13, i ? '#252528' : '#ffda00');
            text(label, 30.5, 100+36*i, 16, i ? 'white' : ink, 19);
        }
        box(18, 168, 149, 52, 16, gray);
        box(176, 168, 198, 52, 16, '#fff1ac');
    });
    layer('fill', 198, 52, box => box(0, 0, 198, 52, 16, '#ffda26'));
    for (const [id, skip, accept] of [['kb','Del','Enter'], ['xbox','X','A'], ['ps','□','×']]) {
        layer(id, 356, 52, (box, text) => {
            function action(x, width, key, label, size, color) {
                const keyWidth = id === 'kb' ? (key === 'Del' ? 32 : 46) : 24;
                const labelWidth = Math.min(width-keyWidth-7, ru ? 102 : 66);
                const left = x + (width-keyWidth-7-labelWidth)/2;
                box(left+0.75, 14.75, keyWidth-1.5, 22.5, 6, color, true);
                text(key, left+keyWidth/2, 26, id==='ps' ? 21 : 15, color, keyWidth-5);
                text(label, left+keyWidth+7+labelWidth/2, 26, size, color, labelWidth);
            }
            action(5, 139, skip, ru ? 'Пропустить' : 'Skip', 17, ink);
            action(164, 140, accept, ru ? 'Принять' : 'Accept', 20, ink);
        });
    }
    function receipt(id,w,h,draw) { layer('bill_'+id,w,h,draw); }
    receipt('card',392,184,(box,text,ctx)=>{
        box(0,0,392,184,26,'white');
        box(16,93,360,76,15,'#f1f3f5');
        ctx.textAlign='left';
        ctx.textBaseline='middle';
        ctx.font='600 20px "Segoe UI"';
        ctx.fillStyle=ink;
        ctx.fillText(ru?'Оценка поездки':'Trip rating',29,114);
        ctx.fillText(ru?'Рейтинг водителя':'Driver rating',29,151);
    });
    receipt('paid',17*32,48,(_,text)=>{
        [...'0123456789$'].forEach((ch,i)=>text(ch,i*32+16,24,38,'#087149',31));
    });
    for(const [id,label] of [['bank',ru?'На карту BuckMe':'To BuckMe'],['wallet',ru?'Наличными':'Cash']]){
        receipt(id,170,36,(_,text,ctx)=>{
            ctx.textAlign='right'; ctx.textBaseline='middle'; ctx.font='600 19px "Segoe UI"';
            ctx.fillStyle='#007854'; ctx.fillText(label,169,18,168);
        });
    }
    receipt('plus',24,30,(_,text)=>text('+',12,15,31,'#087149',23));
    receipt('fare',270,34,(_,text)=>{
        text(ru?'Поездка':'Fare',35,17,18,'#606167',70);
        text(ru?'+  чаевые':'+  tip',168,17,18,'#606167',92);
    });
    receipt('uncertain',352,60,(_,text)=>text(ru?'Выплата не подтверждена':'Payment unconfirmed',176,30,23,'#975409',348));
    receipt('unrated',150,32,(_,text)=>text(ru?'Без оценки':'Not rated',88,16,18,'#606167',120));
    for(const [id,color] of [['star','#ffb900'],['empty','#d7d7dc']])
        receipt(id,26,26,(_,text)=>text('★',13,13,24,color,24));
    // Keep the reason separate so all causes of a cancellation share one card.
    const notices = [
        ['cancel','Заказ отменён','Order cancelled','M7 7l10 10M17 7 7 17'],
        ['offline','Вы сняты с линии',"You're offline",'M12 2.8v8.4M6.6 5.8a9 9 0 1 0 10.8 0'],
        ['approach','Пассажир не может подойти',"Passenger can't reach you",
            'M12 21s7-6.8 7-11.4a7 7 0 0 0-14 0C5 14.2 12 21 12 21ZM12 7.1a2.5 2.5 0 1 0 .01 5 2.5 2.5 0 1 0-.01-5'],
        ['late','Время вышло',"Time’s up",'M21.2 12a9.2 9.2 0 1 1-18.4 0 9.2 9.2 0 1 1 18.4 0M12 6.7v5.6l3.6 2.1'],
    ];
    for (const [id, title, english, path] of notices) {
        layer('notice_'+id,392,84,(box,_,ctx)=>{
            const red = id==='cancel' || id==='offline';
            box(0,0,392,84,22,'white');
            box(16,19,46,46,15,red?'#ffe9e8':id==='approach'?'#e6f2ff':'#fff3c9');
            ctx.font='700 22px "Segoe UI"';
            ctx.fillStyle=ink;
            ctx.fillText(ru?title:english,76,37,300);
            ctx.translate(25,28);
            ctx.scale(28/24,28/24);
            ctx.lineCap=ctx.lineJoin='round';
            ctx.strokeStyle=red?'#b52e21':id==='approach'?'#1067ae':'#9f3c11';
            ctx.lineWidth=id==='cancel'?2.8:2.1;
            ctx.stroke(new Path2D(path));
        });
    }
    for (const [id, reason, english] of [
        ['blocked','Пассажир не смог сесть',"Passenger couldn't get in"],
        ['lost','Пассажир покинул транспорт','Passenger left the vehicle'],
        ['exit','Не удалось завершить поездку',"Couldn't complete the trip"],
        ['road','Маршрут недоступен','Route unavailable'],
        ['full','Нет свободных мест','No free seats'],
        ['driver','Вы больше не за рулём',"You're no longer driving"],
        ['damage','Машина не на ходу','Vehicle disabled'],
        ['wanted','Вас разыскивает полиция','You’re wanted by the police'],
        ['mission','Началась миссия','Mission started'],
        ['unavailable','Заказы недоступны','Orders unavailable'],
        ['move','Подъедьте ближе к тротуару','Pull closer to the curb'],
        ['bonus','Продолжайте без бонуса','Continue without the rush bonus'],
    ]) {
        layer('notice_reason_'+id,300,28,(_,__,ctx)=>{
            ctx.font='400 18px "Segoe UI"';
            ctx.fillStyle='#56575e';
            ctx.fillText(ru?reason:english,0,20,300);
        });
    }
    return layers;
};

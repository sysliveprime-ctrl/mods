-- Realistic Diving 1.0.0 | ThatDamn | 2026
-- Guide text only. Personal names and notes are never translated.
local T = {}
T.fr = {
    labels={"Guide de plongée","Règles du jeu uniquement","Chapitres","Retour","Suivant","Terminer","Passer le guide","Défiler"},
    chapters={
        {"Première immersion","À bord du bateau","Si l’interaction est proposée, utilisez la commande indiquée pour enfiler votre tenue. Ocean Pro apparaît lorsque vous plongez équipé.","Votre ordinateur de plongée","Utilisez les flèches gauche et droite de votre manette pour naviguer entre les deux pages de votre ordinateur."},
        {"Égalisation","À l’alerte de pression","Maintenez les deux gâchettes pendant {hold} s, puis relâchez-les. La prochaine demande arrive {step} après la validation ou le point le moins profond atteint depuis.","Le sifflement persiste ?","Une descente rapide peut créer plusieurs demandes. Après 2 s de grâce, ignorer l’égalisation inflige des dégâts potentiellement mortels."},
        {"Remontée","Surveillez votre vitesse","La flèche indique le sens du déplacement vertical lorsqu’elle apparaît. Ralentissez dès l’alerte.","Si vous remontez trop vite","Des dégâts peuvent survenir et votre vision peut se brouiller temporairement."},
        {"Décompression","Vos paliers","À partir de {start}, une obligation progressive apparaît. La profondeur maximale et la durée augmentent le temps requis. Restez dans la zone indiquée.","Avant de faire surface","Les zones de validation font {zone} de large. Quitter un palier suspend le décompte. Un abandon ou une surface prématurée peut être mortel. Vous restez libre de remonter."},
        {"Carnet de plongée","Enregistrer votre plongée","Votre plongée est automatiquement enregistrée après au moins {duration} d’immersion avec votre équipement. Elle se termine après {surface} s en surface.","Retrouvez vos sites","Ajoutez un nom, une note ou un favori dans la fiche. Le GPS indique le début enregistré."},
    },
}
T.en = {
    labels={"Dive guide","Game rules only","Chapters","Back","Next","Finish","Skip guide","Scroll"},
    chapters={
        {"First dive","Aboard the boat","When the interaction is offered, use the indicated control to put on your gear. Ocean Pro appears when you dive equipped.","Your dive computer","Use the left and right arrows on your controller to switch between your computer’s two pages."},
        {"Equalization","At the pressure alert","Hold both triggers for {hold} s, then release them. The next request is {step} below the validation depth or the shallowest point reached since.","Ringing continues?","A fast descent can queue several requests. After 2 s of grace, ignoring equalization can cause fatal damage."},
        {"Ascent","Watch your speed","The arrow shows vertical direction when visible. Slow down as soon as the warning appears.","If you ascend too fast","Damage may occur and your vision may blur temporarily."},
        {"Decompression","Your stops","At {start}, a progressive obligation begins. Maximum depth and time increase the required duration. Stay in the indicated zone.","Before surfacing","Validation zones are {zone} wide. Leaving a stop pauses its timer. Abandoning a stop or surfacing early can be fatal. You remain free to ascend."},
        {"Dive log","Record your dive","An equipped immersion of at least {duration} qualifies. It ends after {surface} s at the surface.","Find your sites","Add a name, note or favorite in the entry. GPS points to the recorded start."},
    },
}
T.de = {
    labels={"Tauchführer","Nur Spielregeln","Kapitel","Zurück","Weiter","Fertig","Auslassen","Scrollen"},
    chapters={
        {"Erster Tauchgang","An Bord","Nutzen Sie bei verfügbarer Interaktion die angezeigte Taste für Ihre Ausrüstung. Ocean Pro erscheint beim Tauchen mit Ausrüstung.","Ihr Tauchcomputer","Wechseln Sie mit den linken und rechten Pfeilen Ihres Controllers zwischen den zwei Seiten."},
        {"Druckausgleich","Bei der Druckwarnung","Halten Sie beide Trigger {hold} s und lassen Sie sie los. Die nächste Anforderung folgt {step} unter der bestätigten oder seither geringsten Tiefe.","Das Pfeifen bleibt?","Bei schnellem Abstieg können mehrere Anforderungen entstehen. Nach 2 s Schonzeit kann fehlender Druckausgleich tödlichen Schaden verursachen."},
        {"Aufstieg","Achten Sie auf das Tempo","Der Pfeil zeigt bei Anzeige die vertikale Richtung. Werden Sie bei einer Warnung langsamer.","Bei zu schnellem Aufstieg","Sie können Schaden erleiden und vorübergehend verschwommen sehen."},
        {"Dekompression","Ihre Stopps","Ab {start} entsteht eine progressive Pflicht. Maximale Tiefe und Dauer erhöhen die nötige Zeit. Bleiben Sie in der angezeigten Zone.","Vor dem Auftauchen","Die Zonen sind {zone} breit. Beim Verlassen pausiert die Zeit. Ein ausgelassener Stopp oder frühes Auftauchen kann tödlich sein. Sie können jederzeit aufsteigen."},
        {"Tauchtagebuch","Tauchgang speichern","Mindestens {duration} mit Ausrüstung unter Wasser sind nötig. Nach {surface} s an der Oberfläche endet der Tauchgang.","Finden Sie Ihre Orte","Ergänzen Sie Namen, Notiz oder Favorit im Eintrag. GPS zeigt den gespeicherten Startpunkt."},
    },
}
T.it = {
    labels={"Guida alle immersioni","Solo regole del gioco","Capitoli","Indietro","Avanti","Fine","Salta la guida","Scorri"},
    chapters={
        {"Prima immersione","A bordo","Quando è disponibile l’interazione, usa il comando indicato per indossare l’attrezzatura. Ocean Pro appare quando ti immergi attrezzato.","Il tuo computer","Usa le frecce sinistra e destra del controller per passare tra le due pagine."},
        {"Compensazione","All’avviso di pressione","Tieni premuti entrambi i grilletti per {hold} s, poi rilasciali. La prossima richiesta arriva {step} sotto la profondità confermata o la minima raggiunta da allora.","Il sibilo continua?","Una discesa rapida può generare più richieste. Dopo 2 s di tolleranza, ignorare la compensazione può causare danni mortali."},
        {"Risalita","Controlla la velocità","La freccia indica la direzione verticale quando appare. Rallenta appena compare l’avviso.","Se risali troppo in fretta","Potresti subire danni e avere temporaneamente la vista offuscata."},
        {"Decompressione","Le tue soste","Da {start} nasce un obbligo progressivo. Profondità massima e durata aumentano il tempo richiesto. Resta nella zona indicata.","Prima di emergere","Le zone sono larghe {zone}. Uscire sospende il conteggio. Saltare una sosta o riemergere prima può essere mortale. Puoi sempre risalire."},
        {"Diario","Registra l’immersione","Servono almeno {duration} sott’acqua con l’attrezzatura. L’immersione termina dopo {surface} s in superficie.","Ritrova i siti","Aggiungi un nome, una nota o un preferito alla scheda. Il GPS indica il punto iniziale registrato."},
    },
}
T.es = {
    labels={"Guía de buceo","Solo reglas del juego","Capítulos","Volver","Siguiente","Terminar","Omitir guía","Desplazar"},
    chapters={
        {"Primera inmersión","A bordo","Si aparece la interacción, usa el control indicado para equiparte. Ocean Pro aparece al sumergirte con el equipo.","Tu ordenador de buceo","Usa las flechas izquierda y derecha del mando para cambiar entre las dos páginas."},
        {"Compensación","Al aviso de presión","Mantén ambos gatillos durante {hold} s y suéltalos. La siguiente petición llega {step} por debajo de la profundidad validada o la mínima alcanzada desde entonces.","¿Sigue el pitido?","Un descenso rápido puede generar varias peticiones. Tras 2 s de gracia, ignorar la compensación puede causar daños mortales."},
        {"Ascenso","Vigila la velocidad","La flecha indica la dirección vertical cuando aparece. Reduce la velocidad al recibir el aviso.","Si asciendes muy rápido","Puedes sufrir daños y visión borrosa temporal."},
        {"Descompresión","Tus paradas","Desde {start} surge una obligación progresiva. La profundidad máxima y el tiempo aumentan la duración requerida. Permanece en la zona indicada.","Antes de salir","Las zonas tienen {zone} de ancho. Al salir se pausa el contador. Omitir una parada o salir antes puede ser mortal. Siempre puedes ascender."},
        {"Diario de buceo","Guarda tu inmersión","Se requieren al menos {duration} bajo el agua con equipo. Termina tras {surface} s en superficie.","Encuentra tus sitios","Añade un nombre, nota o favorito a la ficha. El GPS señala el inicio guardado."},
    },
}
T["pt-BR"] = {
    labels={"Guia de mergulho","Somente regras do jogo","Capítulos","Voltar","Próximo","Concluir","Pular guia","Rolar"},
    chapters={
        {"Primeiro mergulho","A bordo","Quando a interação estiver disponível, use o comando indicado para se equipar. O Ocean Pro aparece ao mergulhar equipado.","Seu computador","Use as setas esquerda e direita do controle para alternar entre as duas páginas."},
        {"Equalização","No alerta de pressão","Segure os dois gatilhos por {hold} s e solte-os. O próximo pedido surge {step} abaixo da profundidade validada ou da menor atingida desde então.","O chiado continua?","Uma descida rápida pode gerar vários pedidos. Após 2 s de tolerância, ignorar a equalização pode causar danos fatais."},
        {"Subida","Observe a velocidade","A seta indica a direção vertical quando aparece. Desacelere assim que o alerta surgir.","Se subir rápido demais","Você pode sofrer danos e ter visão turva temporariamente."},
        {"Descompressão","Suas paradas","A partir de {start} surge uma obrigação progressiva. A profundidade máxima e o tempo aumentam a duração exigida. Fique na zona indicada.","Antes de subir à superfície","As zonas têm {zone} de largura. Sair pausa o contador. Pular uma parada ou subir cedo pode ser fatal. Você pode continuar subindo."},
        {"Diário de mergulho","Registre o mergulho","São necessários pelo menos {duration} equipado sob a água. O mergulho termina após {surface} s na superfície.","Encontre seus locais","Adicione nome, nota ou favorito à ficha. O GPS indica o início registrado."},
    },
}
local buttons = {
    fr="GUIDE DE PLONGÉE", en="DIVE GUIDE", de="TAUCHFÜHRER",
    it="GUIDA ALLE IMMERSIONI", es="GUÍA DE BUCEO", ["pt-BR"]="GUIA DE MERGULHO",
}
for language, label in pairs(buttons) do T[language].button = label end
function T.get(language) return T[language] or T.fr end
return T

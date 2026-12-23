-- Faim et soif : un mod de survie pour GTA VI, version VISE (VI Script Extender).
-- Deux fichiers, posés tels quels (pas de dossier) dans le dossier « scripts » de VISE
-- (LMB / CNF : bin\scripts ; VODKA : scripts à côté de vodka.exe) :
--   faim_soif.luau          le mod (ce fichier)
--   faim_soif_config.luau   les réglages, à ouvrir avec le Bloc-notes
-- VISE ne sait pas lire un .ini : le fichier de réglages est donc un petit script que VISE charge
-- aussi, et qui donne ses valeurs au mod (vise.exports). Il est relu toutes les 2 secondes :
-- un réglage changé et enregistré marche aussitôt, même jeu ouvert. Sans lui, les valeurs de
-- CONFIG ci-dessous servent.
--
-- Deux jauges, la faim et la soif, descendent avec le temps de jeu (plus vite quand on court,
-- qu'on sprinte ou qu'on nage). À 0, le joueur perd de la vie petit à petit.
-- Sous un tiers (faim OU soif), le souffle s'épuise plus vite et revient moins vite ; la vie n'y
-- est pour rien : elle ne baisse qu'à 0. Les jauges passent à l'orange sous un tiers, au rouge à 10 %.
-- Ce qu'on mange ou boit dans le jeu remplit les jauges, gorgée par gorgée : le mod regarde l'objet que
-- le joueur tient et le compteur de gorgées (ou de bouchées) que le jeu tient lui-même pour cet objet.
-- Page Haut : manger. Page Bas : boire (en plus, pour tricher ou essayer).
-- Les jauges sont à droite de la mini-carte et s'affichent avec elle : croix bas (flèche bas ou Z au
-- clavier), puis elles se rangent seules 3 secondes après. Cachées dans le menu pause.
-- Fin : les garder à l'écran (ou revenir à « avec la carte »).
-- L'état est gardé par VISE (scripts\.data\faim_soif.json).
-- Si VISE ne peut pas dessiner (génération d'images du jeu en marche, « frame generation safe mode »),
-- le mod le voit tout seul : les messages et les pourcentages passent alors par les messages du jeu.
--
-- Les fonctions VISE utilisées sont dans sa liste officielle (sdk/luau/vise.d.luau). Tout est
-- appelé sous pcall : ce qui manque est dit une fois dans vise.log.

local VERSION = "1.0.0"

local CONFIG = {
	enabled = true,
	langue = "ru",          -- "fr", "en" ou "ru" : les textes à l'écran
	-- Le souffle (stamina) quand la faim OU la soif est basse. Un seul effet, même si les deux le sont.
	effet_stamina = true,   -- false : pas d'effet sur le souffle (les jauges changent quand même de couleur)
	seuil = 33,             -- en %, sous ce chiffre l'effet commence (et la jauge passe à l'orange)
	surcout_stamina = 0.5,  -- 0.5 : on perd 50 % de souffle en plus pendant un effort
	ralenti_recup = 0.5,    -- 0.5 : le souffle revient deux fois moins vite au repos (0 : normal, 1 : ne revient plus)
	-- Ce qu'on mange et boit dans le jeu
	repas_jeu = true,       -- false : seules les touches remplissent les jauges
	jeu_faim = 35,          -- un aliment du jeu fini rend 35 points de faim (et repas_soif de soif)
	jeu_soif = 35,          -- une boisson du jeu finie rend 35 points de soif
	aliments = "",          -- codes d'objets vus dans vise.log, à compter comme aliments ("0x1234ABCD 0x...")
	boissons = "",          -- pareil pour les boissons
	jamais = "",            -- pareil pour ce qui ne doit jamais compter
	inconnus = "moitie",    -- un objet consommé que le mod ne connaît pas : "moitie" (moitié faim, moitié soif) ou "rien"
	-- Les jauges à l'écran
	jauges = "avec_carte",  -- "avec_carte" (avec la carte), "toujours", "bas" (une jauge sous 50 %) ou "jamais"
	duree_carte = 3,        -- secondes d'affichage après la croix bas (comme la carte du jeu)
	position = "carte",     -- "carte" (à droite de la mini-carte), "bas_droite", "bas_gauche", "haut_droite", "haut_gauche"
	touches_carte = "DOWN Z",   -- touches du clavier qui affichent ou cachent la carte du jeu (la croix bas aussi)
	touche_jauges = "END",  -- Fin : garder les jauges à l'écran, ou revenir à « avec la carte »
	vitesse = 1.0,        -- 2.0 : deux fois plus vite ; 0.5 : deux fois moins vite
	mortel = true,          -- false : la vie ne descend pas sous 60 %
	missions = true,        -- pause pendant les missions de l'histoire
	soif_minutes = 45,      -- de 100 % à 0 % en 45 minutes de jeu, au calme
	faim_minutes = 75,
	course = 1.4,
	sprint = 2.0,
	nage_soif = 1.6,
	nage_faim = 1.3,
	repas = 35,
	repas_soif = 5,
	gorgee = 40,
	attente = 15,           -- secondes entre deux repas (ou deux boissons)
	soin = 0.05,
	degats_s = 5,
	degats = 0.02,          -- à 0 : 2 % de vie en moins toutes les degats_s secondes (4 % si les deux sont vides)
	plancher = 0.6,
	apres_mort = 60,
	touche_manger = "PAGEUP",   -- un nom de touche VISE ("F5", "NUMPAD8"...) ou un code Windows (0x21) ; "" : aucune
	touche_boire = "PAGEDOWN",
	manette = true,         -- LB + RB + croix haut = manger, croix bas = boire
}

-- Les réglages du fichier faim_soif_config.luau, posé à côté. Seules les clés connues, du même
-- type que la valeur de départ, sont prises (une touche peut être un nom ou un code).
local DEFAUT = {}
for k, v in pairs(CONFIG) do
	DEFAUT[k] = v
end
local config_vu = nil      -- "lu", "absent" ou "erreur" : dit une fois dans vise.log à chaque changement
-- Réglages d'une ancienne version (remplacés ou retirés) : passés sans rien dire.
local ANCIENS = { hud = true, place = true, jeu_inconnu = true, soin_jeu = true }
local TOUCHES = { touche_manger = true, touche_boire = true, touche_jauges = true }
local function lire_config()
	local ex = vise.exports
	local etat_lu, recu = "absent", nil
	if type(ex) == "table" and type(ex.has) == "function" and type(ex.call) == "function" then
		local ok, a = pcall(ex.has, "faim_soif.config")
		if ok and a == true then
			local ok2, r = pcall(ex.call, "faim_soif.config")
			if ok2 and type(r) == "table" then
				etat_lu, recu = "lu", r
			else
				etat_lu = "erreur"
			end
		end
	end
	local pris, ignores = 0, {}
	for k, v in pairs(DEFAUT) do
		CONFIG[k] = v
	end
	if recu ~= nil then
		for k, v in pairs(recu) do
			local d = DEFAUT[k]
			local touche = TOUCHES[k] == true and (type(v) == "string" or type(v) == "number")
			if d ~= nil and (type(v) == type(d) or touche) then
				CONFIG[k] = v
				pris = pris + 1
			elseif not ANCIENS[k] then
				table.insert(ignores, tostring(k))
			end
		end
	end
	local resume = etat_lu .. "|" .. pris .. "|" .. table.concat(ignores, ",")
	if resume ~= config_vu then
		config_vu = resume
		if etat_lu == "lu" then
			pcall(vise.log, "faim_soif: réglages lus dans faim_soif_config.luau (" .. pris .. " valeurs)"
				.. (#ignores > 0 and (" ; ignorés, nom ou type inconnu : " .. table.concat(ignores, ", ")) or ""))
		elseif etat_lu == "erreur" then
			pcall(vise.log, "faim_soif: faim_soif_config.luau ne répond pas : réglages par défaut")
		else
			pcall(vise.log, "faim_soif: pas de faim_soif_config.luau à côté : réglages par défaut")
		end
	end
end

local TAG = "faim_soif: "
local dit_log = {}
local function log(cle, texte)
	if dit_log[cle] ~= texte then
		dit_log[cle] = texte
		pcall(vise.log, TAG .. texte)
	end
end

-- Natives : un nom peut changer d'un outil à l'autre ; on essaie les noms connus, dans l'ordre,
-- et on garde le premier qui répond.
local NATIVES = {
	ped = { { "PLAYER::PLAYER_PED_ID", "->h" } },
	hp = { { "ENTITY::GET_ENTITY_HEALTH", "h->i32" } },
	max = { { "ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32" } },
	sethp = { { "ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->" } },
	dead = { { "ENTITY::IS_ENTITY_DEAD", "h->b" } },
	sprint = { { "TASK::IS_PED_SPRINTING", "h->b" }, { "PED::IS_PED_SPRINTING", "h->b" } },
	run = { { "TASK::IS_PED_RUNNING", "h->b" }, { "PED::IS_PED_RUNNING", "h->b" } },
	swim = { { "PED::IS_PED_SWIMMING", "h->b" } },
	faded = { { "CAMERA::IS_SCREEN_FADED_OUT", "->b" }, { "CAM::IS_SCREEN_FADED_OUT", "->b" } },
	timer = { { "MISC::GET_GAME_TIMER", "->i32" } },
	-- Le souffle. Ces trois natives ont répondu dans le vrai jeu (autotest de ViceHook, 18/12/2026 :
	-- « refill stamina 20.8 -> 40.8 of 40.8 »). Dans la liste de VISE (profiles/natives.1.0.2.1.json),
	-- la troisième s'appelle PED::CHANGE_PED_STAMINA : même code 0x3F1794613C2B48AB que chez ViceHook.
	stam = { { "PED::_GET_PED_STAMINA", "h->f32" } },
	stam_max = { { "PED::_GET_PED_MAX_STAMINA", "h->f32" } },
	stam_change = { { "PED::CHANGE_PED_STAMINA", "h,f32->b" }, { "0x3F1794613C2B48AB", "h,f32->b" } },
	-- Ce que le joueur tient et utilise. Vu dans le vrai jeu (1.0.2.1, VISE 0.9.7) : voir docs/releves-en-jeu.md.
	-- NE JAMAIS AJOUTER ENTITY::_GET_HELD_ITEM_USES : cette native a fermé le jeu pendant les essais.
	droite = { { "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "h->h" } },
	gauche = { { "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND", "h->h" } },
	modele = { { "ENTITY::GET_ENTITY_MODEL", "h->u32" } },
	objet = { { "TASK::GET_ITEM_INTERACTION_ITEM_ID", "h,b->u32" } },
	etat = { { "TASK::GET_ITEM_INTERACTION_STATE", "h->u32" } },
	compte = { { "OBJECT::_GET_ENTITY_ITEM_USE_COUNT", "h->i32" } },
	limite = { { "OBJECT::_GET_ENTITY_ITEM_USE_LIMIT", "h->i32" } },
}
local choisi = {}
local function N(quoi, ...)
	local liste = NATIVES[quoi]
	if choisi[quoi] == false then
		return nil
	end
	if choisi[quoi] ~= nil then
		local n = liste[choisi[quoi]]
		local ok, r = pcall(vise.native.call, n[1], n[2], ...)
		if ok then
			return r
		end
		return nil
	end
	for i, n in ipairs(liste) do
		local ok, r = pcall(vise.native.call, n[1], n[2], ...)
		if ok then
			choisi[quoi] = i
			return r
		end
		log("n_" .. quoi .. i, n[1] .. " ne répond pas : " .. tostring(r))
	end
	choisi[quoi] = false
	log("n_" .. quoi, "pas de native pour « " .. quoi .. " » : le mod fait sans")
	return nil
end

-- « Personne » pour une native qui demande un personnage : VISE refuse 0, il veut 16 octets (vu en jeu).
local PERSONNE = string.rep("\0", 16)

local function valide(h)
	if h == nil then
		return false
	end
	local ok, v = pcall(vise.native.handle_valid, h)
	return ok and v == true
end

-- L'état, gardé en texte « faim|soif ».
local etat = { faim = 100, soif = 100 }
local function borne(v)
	if v < 0 then
		return 0
	end
	if v > 100 then
		return 100
	end
	return v
end
do
	local ok, texte = pcall(vise.storage.get, "faim_soif_etat")
	if ok and type(texte) == "string" then
		local f, s = string.match(texte, "^([%d%.]+)|([%d%.]+)$")
		if f ~= nil then
			etat.faim, etat.soif = borne(tonumber(f)), borne(tonumber(s))
		end
	end
end
local function garder()
	pcall(vise.storage.set, "faim_soif_etat", string.format("%.1f|%.1f", etat.faim, etat.soif))
end

-- Les jauges, en mode « avec_carte » : affichées « montre » secondes encore. La carte du jeu
-- s'affiche quand on appuie sur la croix bas et se range seule quelques secondes après ; les jauges
-- font pareil (et aussi au chargement, et avec chaque message).
local montre = 3
local epingle = false     -- Fin : jauges gardées à l'écran
local function montrer()
	local d = tonumber(CONFIG.duree_carte) or 3
	if d > montre then
		montre = d
	end
end

-- Les textes à l'écran, en français et en anglais (réglage « langue »).
local TEXTES = {
	fr = {
		titre = "Faim et soif", faim = "Faim", soif = "Soif",
		faim25 = "Tu as faim. Mange quelque chose.", soif25 = "Tu as soif. Bois quelque chose.",
		faim10 = "Tu meurs de faim !", soif10 = "Tu meurs de soif !",
		faim0 = "Tu n'as plus de forces : tu perds de la vie. Mange !",
		soif0 = "Tu es déshydraté : tu perds de la vie. Bois !",
		faible = "Tu t'affaiblis : tu t'essouffles plus vite.",
		mange = "Miam. Faim : %d %%", bu = "Glou. Soif : %d %%",
		deja_mange = "Tu viens de manger. Attends un peu.", deja_bu = "Tu viens de boire. Attends un peu.",
		gardees = "Jauges gardées à l'écran (Fin : les ranger avec la carte)", rangees = "Jauges avec la carte (croix bas)",
		sans_dessin = "Les jauges ne peuvent pas être dessinées : elles s'affichent en texte. Voir LISEZMOI.txt.",
	},
	en = {
		titre = "Hunger and thirst", faim = "Hunger", soif = "Thirst",
		faim25 = "You are hungry. Eat something.", soif25 = "You are thirsty. Drink something.",
		faim10 = "You are starving!", soif10 = "You are dying of thirst!",
		faim0 = "You have no strength left: you are losing health. Eat!",
		soif0 = "You are dehydrated: you are losing health. Drink!",
		faible = "You are getting weak: you run out of breath faster.",
		mange = "Yum. Hunger: %d %%", bu = "Gulp. Thirst: %d %%",
		deja_mange = "You just ate. Wait a little.", deja_bu = "You just drank. Wait a little.",
		gardees = "Gauges kept on screen (End: back with the map)", rangees = "Gauges shown with the map (D-pad down)",
		sans_dessin = "Gauges cannot be drawn: they are shown as text. See README_EN.txt.",
	},
	ru = {
		titre = "Голод и жажда", faim = "Голод", soif = "Жажда",
		faim25 = "Ты голоден. Что-нибудь съешь.", soif25 = "Ты хочешь пить. Что-нибудь выпей.",
		faim10 = "Ты умираешь от голода!", soif10 = "Ты умираешь от жажды!",
		faim0 = "Сил больше нет: ты теряешь здоровье. Ешь!",
		soif0 = "Ты обезвожен: ты теряешь здоровье. Пей!",
		faible = "Ты слабеешь: дыхание тратится быстрее.",
		mange = "Ням. Голод: %d %%", bu = "Глок. Жажда: %d %%",
		deja_mange = "Ты только что ел. Подожди немного.", deja_bu = "Ты только что пил. Подожди немного.",
		gardees = "Шкалы закреплены на экране (End: убрать с картой)", rangees = "Шкалы с картой (крест вниз)",
		sans_dessin = "Шкалы нельзя нарисовать: отображаются текстом. См. LISEZMOI.txt.",
	},
}
local function T(cle)
	return (TEXTES[CONFIG.langue] or TEXTES.fr)[cle]
end

-- Les messages : affichés en haut de l'écran 5 secondes, et dans vise.log. Quand VISE ne dessine pas,
-- ils passent par les messages du jeu (vise.gameui.notice).
local message, message_t = nil, 0
local sans_dessin = false
local function avis(texte)
	local g = vise.gameui
	if type(g) == "table" and type(g.notice) == "function" then
		pcall(g.notice, "toast", T("titre"), texte, nil, 5)
	end
end
local function dire(texte)
	message, message_t = texte, 5
	montrer()
	pcall(vise.log, TAG .. texte)
	if sans_dessin then
		avis(texte)
	end
end

local dit = { faim = etat.faim, soif = etat.soif }
local PALIERS = { 25, 10, 0 }
local function prevenir(quoi)
	local v = etat[quoi]
	local pire = nil
	for _, p in ipairs(PALIERS) do
		if v <= p and dit[quoi] > p then
			pire = p
		end
	end
	if pire ~= nil then
		dire(T(quoi .. pire))
	end
	dit[quoi] = v
end

local horloge = 0         -- secondes de jeu vécues par ce script
local dernier = { faim = -1000, soif = -1000 }

local function soigner()
	local me = N("ped")
	if not valide(me) then
		return
	end
	local hp, max = N("hp", me), N("max", me, false)
	if type(hp) == "number" and type(max) == "number" and hp > 0 and hp < max then
		N("sethp", me, math.floor(math.min(max, hp + max * CONFIG.soin)), PERSONNE, false, false)
	end
end

local function manger()
	if horloge - dernier.faim < CONFIG.attente then
		dire(T("deja_mange"))
		return
	end
	dernier.faim = horloge
	etat.faim = borne(etat.faim + CONFIG.repas)
	etat.soif = borne(etat.soif + CONFIG.repas_soif)
	dit.faim, dit.soif = etat.faim, etat.soif
	soigner()
	dire(string.format(T("mange"), math.floor(etat.faim + 0.5)))
	garder()
end

local function boire()
	if horloge - dernier.soif < CONFIG.attente then
		dire(T("deja_bu"))
		return
	end
	dernier.soif = horloge
	etat.soif = borne(etat.soif + CONFIG.gorgee)
	dit.soif = etat.soif
	soigner()
	dire(string.format(T("bu"), math.floor(etat.soif + 0.5)))
	garder()
end

-- Les touches : vrai à l'image où la touche descend. Un nom ("PAGEUP") passe par vise.input.is_down,
-- un code Windows par vise.input.is_key_down.
local avant_touche = {}
local function tenu(cle)
	local inp = vise.input
	local ok, bas
	if type(cle) == "string" and type(inp.is_down) == "function" then
		ok, bas = pcall(inp.is_down, cle)
	else
		ok, bas = pcall(inp.is_key_down, cle)
	end
	return ok and bas == true
end
local function appui(cle)
	if cle == "" then
		return false   -- touche coupée dans les réglages
	end
	local bas = tenu(cle)
	local neuf = bas and not avant_touche[cle]
	avant_touche[cle] = bas
	return neuf
end
local function pad(bouton)
	local inp = vise.input
	if type(inp.pad_is_down) ~= "function" then
		return false
	end
	local ok, bas = pcall(inp.pad_is_down, bouton)
	return ok and bas == true
end

local function en_mission()
	if not CONFIG.missions or type(vise.story) ~= "table" or type(vise.story.is_mission_active) ~= "function" then
		return false
	end
	local ok, oui = pcall(vise.story.is_mission_active)
	return ok and oui == true
end

-- Ce qu'on mange et boit dans le jeu. Prouvé dans le vrai jeu (voir docs/releves-en-jeu.md) : l'objet que
-- le joueur tient a un compteur d'utilisations, que le jeu augmente à chaque gorgée ou bouchée, et une
-- limite (6 pour une canette). Chaque gorgée rend donc sa part : une canette finie rend jeu_soif.
-- Un objet seulement tenu, posé ou jeté ne rend rien.
-- Manger ou boire ? D'abord les listes des réglages, puis les codes relevés ci-dessous. Un objet consommé
-- que personne ne connaît compte moitié faim, moitié soif (réglage « inconnus »), et son code va dans vise.log.
local function code(v)
	return string.format("0x%08X", math.floor(v) % 4294967296)
end
local function dans_liste(liste, id)
	if type(liste) ~= "string" or id == nil then
		return false
	end
	for mot in string.gmatch(liste, "%w+") do
		if string.upper(mot) == string.upper(id) then
			return true
		end
	end
	return false
end
local function telephone()
	local g = vise.gameui
	local ph = type(g) == "table" and g.phone or nil
	if type(ph) ~= "table" or type(ph.is_open) ~= "function" then
		return false
	end
	local ok, oui = pcall(ph.is_open)
	return ok and oui == true
end

-- La nature des objets, relevée dans le vrai jeu (1.0.2.1). Le jeu ne donne pas leur nom, seulement deux
-- codes : celui de l'objet, et celui de la façon de le tenir (« état »), commun à plusieurs objets.
local NATURES = {
	objets = {
		["0x703BDA1B"] = "manger",   -- chips Quads
		["0x63D38F18"] = "manger",   -- chocolat Candybox
		["0x6D98A2A2"] = "manger",   -- barre Meteorite
		["0x4406FED0"] = "manger",   -- pomme
		["0xBCC97AB7"] = "manger",   -- sandwich sous-marin
		["0x65136655"] = "boire",    -- soda Sprunk
		["0x547DC52A"] = "boire",    -- soda eCola
		["0x2A9057EE"] = "boire",    -- soda Sprunk Fuel
		["0x7936C965"] = "boire",    -- bière Barracho
	},
	etats = {
		["0xE3BF6C8A"] = "manger",   -- un paquet de chips
		["0xB3BE1DD7"] = "manger",   -- une barre
		["0x7DACC751"] = "manger",   -- un fruit
		["0xDB11CD61"] = "manger",   -- un sandwich
		["0xD98F7809"] = "boire",    -- une canette
		["0x65D42F41"] = "boire",    -- une bouteille
	},
}
local function nature(m)
	local id, mod = m.objet and code(m.objet) or nil, code(m.modele)
	if dans_liste(CONFIG.jamais, id) or dans_liste(CONFIG.jamais, mod) then
		return "rien"
	end
	if dans_liste(CONFIG.boissons, id) or dans_liste(CONFIG.boissons, mod) then
		return "boire"
	end
	if dans_liste(CONFIG.aliments, id) or dans_liste(CONFIG.aliments, mod) then
		return "manger"
	end
	return id and NATURES.objets[id] or m.nature_etat
end

local mains = {}           -- par main : { modele, compte } de l'objet à usages qu'elle tient (on peut en tenir deux)
local geste = nil          -- ce que le joueur consomme : { objet, modele, pris, quoi, etats, nature_etat, dit, absent }
local pas_jeu = 0

local function oublier_objet()
	mains, geste = {}, nil
end

local function crediter(m, part)
	local quoi = nature(m) or (CONFIG.inconnus == "moitie" and "inconnu" or "rien")
	m.quoi, m.pris = quoi, m.pris + part
	if quoi == "rien" then
		return
	end
	if quoi == "manger" then
		etat.faim = borne(etat.faim + CONFIG.jeu_faim * part)
		etat.soif = borne(etat.soif + CONFIG.repas_soif * part)
	elseif quoi == "boire" then
		etat.soif = borne(etat.soif + CONFIG.jeu_soif * part)
	else
		etat.faim = borne(etat.faim + CONFIG.jeu_faim * part / 2)
		etat.soif = borne(etat.soif + CONFIG.jeu_soif * part / 2)
	end
	dit.faim, dit.soif = etat.faim, etat.soif
	montrer()
end

-- L'objet est fini, posé ou rangé : le message, et une ligne dans vise.log avec ses codes.
local function finir(m)
	if m == nil or m.dit or m.pris <= 0 then
		return   -- déjà dit, ou seulement tenu
	end
	m.dit = true
	local f, s = math.floor(etat.faim + 0.5), math.floor(etat.soif + 0.5)
	if m.quoi == "manger" then
		dire(string.format(T("mange"), f))
	elseif m.quoi == "boire" then
		dire(string.format(T("bu"), s))
	elseif m.quoi == "inconnu" then
		dire(string.format("%s : %d %%   %s : %d %%", T("faim"), f, T("soif"), s))
	end
	local etats = {}
	for e in pairs(m.etats) do
		table.insert(etats, e)
	end
	table.sort(etats)
	pcall(vise.log, TAG .. string.format("le jeu : objet %s, modèle %s, %s, consommé à %d %%, états %s",
		m.objet and code(m.objet) or "-", code(m.modele), m.quoi, math.floor(m.pris * 100 + 0.5), table.concat(etats, " ")))
	garder()
end

-- Les gorgées ou bouchées prises dans une main depuis la dernière fois : la part de l'objet, son modèle, et
-- vrai si l'objet est fini. Un objet qui vient d'arriver dans la main ne compte pas ce qu'il avait déjà.
local function pris_en_main(cote, me)
	local h = N(cote, me)
	local limite = valide(h) and N("limite", h) or nil
	if type(limite) ~= "number" or limite <= 0 then
		mains[cote] = nil   -- main vide, ou un objet qui ne s'use pas (outil, arme, téléphone)
		return 0
	end
	local modele, compte = N("modele", h), N("compte", h)
	modele = type(modele) == "number" and modele or 0
	compte = type(compte) == "number" and compte or 0
	local avant = mains[cote]
	mains[cote] = { modele = modele, compte = compte }
	if avant == nil or avant.modele ~= modele or compte <= avant.compte then
		return 0
	end
	return math.min(1, (compte - avant.compte) / limite), modele, compte >= limite
end

local function repas_du_jeu(me, s)
	if not CONFIG.repas_jeu then
		oublier_objet()
		return
	end
	pas_jeu = pas_jeu + s
	if pas_jeu < 0.1 then
		return
	end
	local pas = pas_jeu
	pas_jeu = 0
	local d, md, fd = pris_en_main("droite", me)
	local g, mg, fg = pris_en_main("gauche", me)
	if d > 0 and g > 0 and md == mg then
		g = 0   -- un objet tenu à deux mains est vu dans les deux
	end
	local part, modele, fini = d + g, md or mg, fd or fg

	-- L'objet que le joueur utilise : son code vaut pour le geste en cours, quelle que soit la main.
	local objet = N("objet", me, true)
	objet = type(objet) == "number" and objet ~= 0 and objet or nil
	if geste ~= nil then
		-- Entre deux gestes la main paraît vide un instant ; une fois l'objet posé, son code peut rester un moment.
		local vides = mains.droite == nil and mains.gauche == nil
		geste.absent = (objet == nil or vides) and geste.absent + pas or 0
		if (objet ~= nil and objet ~= geste.objet) or geste.absent > (objet == nil and 1 or 3) then
			finir(geste)
			geste = nil
		end
	end
	if geste == nil and (objet ~= nil or part > 0) or (geste ~= nil and geste.dit and part > 0) then
		geste = { objet = objet, pris = 0, etats = {}, absent = 0,
			nature_etat = geste and geste.nature_etat }
	end
	if geste == nil then
		return
	end
	local tenue = N("etat", me)
	if type(tenue) == "number" and tenue ~= 0 then
		local e = code(tenue)
		geste.etats[e] = true
		geste.nature_etat = geste.nature_etat or NATURES.etats[e]
	end
	if part > 0 then
		geste.modele = modele
		crediter(geste, part)
		if fini then
			finir(geste)   -- la canette vide peut rester en main : le message part à la dernière gorgée
		end
	end
end

-- Pause et carte. Le menu pause arrête l'horloge du jeu : jauges cachées dès qu'elle ne bouge plus.
-- La croix bas (flèche bas ou Z au clavier avec vise-mnk) affiche la carte du jeu, qui se range seule
-- quelques secondes après : les jauges restent tant qu'elle est tenue, puis duree_carte secondes.
local fige, avance_a = 0, nil
local ecran_noir = false
local function reel()
	local tm = vise.time
	if type(tm) ~= "table" or type(tm.clock) ~= "function" then
		return nil
	end
	local ok, c = pcall(tm.clock)
	if ok and type(c) == "number" then
		return c
	end
	return nil
end
local function en_pause()
	if fige >= 0.25 or ecran_noir then
		return true
	end
	if avance_a ~= nil then
		local c = reel()
		if c ~= nil and c - avance_a > 0.5 then
			return true
		end
	end
	return false
end
local carte_bas = false
local function suivre_carte()
	if pad("LB") or pad("RB") or en_pause() or telephone() then
		return   -- boire à la manette, roue des armes, menus, téléphone : pas la carte
	end
	local bas = pad("DPAD_DOWN")
	if type(CONFIG.touches_carte) == "string" then
		for nom in string.gmatch(CONFIG.touches_carte, "%S+") do
			bas = bas or tenu(nom)
		end
	end
	if bas then
		montrer()
		if sans_dessin and not carte_bas and CONFIG.jauges ~= "jamais" then
			avis(string.format("%s : %d %%   %s : %d %%", T("faim"), math.floor(etat.faim + 0.5),
				T("soif"), math.floor(etat.soif + 0.5)))
		end
	end
	carte_bas = bas
end

local avant_timer = nil
local degats_cumul, garde_cumul = 0, 0
local vie_ref = nil       -- la vie laissée par la dernière perte
local mort = false

local function activite(me)
	if N("swim", me) == true then
		return CONFIG.nage_faim, CONFIG.nage_soif
	end
	if N("sprint", me) == true then
		return CONFIG.sprint, CONFIG.sprint
	end
	if N("run", me) == true then
		return CONFIG.course, CONFIG.course
	end
	return 1, 1
end

-- Le souffle : le jeu le fait baisser pendant l'effort et remonter au repos. On regarde de combien il a
-- bougé depuis l'image d'avant, puis on en rajoute (effort) ou on en reprend une part (repos).
-- Rien n'est réglé dans le jeu : si le mod s'arrête, le souffle redevient normal tout seul.
local tour = 0
local stam_avant, stam_tour = nil, -1
local faible_dit = false

local function faible()
	return etat.faim < CONFIG.seuil or etat.soif < CONFIG.seuil
end

local function souffle(me)
	if not CONFIG.effet_stamina or not faible() then
		stam_avant = nil
		return
	end
	local cur = N("stam", me)
	if type(cur) ~= "number" then
		stam_avant = nil
		return
	end
	local avant, suivi = stam_avant, stam_tour == tour - 1
	stam_avant, stam_tour = cur, tour
	if avant == nil or not suivi then
		return
	end
	local d = cur - avant
	local max = N("stam_max", me)
	if type(max) ~= "number" or max <= 0 then
		max = 100
	end
	-- Un grand saut d'un coup (un autre mod, une cinématique) n'est pas l'effort du joueur : on le laisse.
	if d == 0 or math.abs(d) > max * 0.2 then
		return
	end
	local change = d < 0 and d * CONFIG.surcout_stamina or -d * CONFIG.ralenti_recup
	N("stam_change", me, change)
	-- Le jeu n'applique cette retouche qu'à l'image suivante (mesuré en jeu) : on la compte d'avance, sinon elle
	-- serait prise pour un effort de plus et l'effet doublerait.
	stam_avant = math.max(0, math.min(max, cur + change))
end

local function avancer(s, me)
	local mf, msoif = activite(me)
	etat.faim = borne(etat.faim - s * CONFIG.vitesse * mf * 100 / (CONFIG.faim_minutes * 60))
	etat.soif = borne(etat.soif - s * CONFIG.vitesse * msoif * 100 / (CONFIG.soif_minutes * 60))
	prevenir("faim")
	prevenir("soif")
	if CONFIG.effet_stamina and faible() and not faible_dit then
		dire(T("faible"))
	end
	faible_dit = faible()

	local vides = (etat.faim <= 0 and 1 or 0) + (etat.soif <= 0 and 1 or 0)
	if vides == 0 then
		degats_cumul, vie_ref = 0, nil
		return
	end
	degats_cumul = degats_cumul + s
	if degats_cumul < CONFIG.degats_s then
		return
	end
	degats_cumul = degats_cumul - CONFIG.degats_s
	local hp, max = N("hp", me), N("max", me, false)
	if type(hp) ~= "number" or type(max) ~= "number" or hp <= 0 or max <= 0 then
		return
	end
	-- Le jeu rend environ 3 % de vie toutes les 5 s au repos (mesuré) : sans manger ni boire, elle ne revient pas.
	-- Un vrai soin (un bond de plus de 8 %) est gardé.
	local base = hp
	if vie_ref ~= nil and hp > vie_ref and hp - vie_ref < max * 0.08 then
		base = vie_ref
	end
	local cible = base - max * CONFIG.degats * vides
	if not CONFIG.mortel then
		cible = math.max(cible, max * CONFIG.plancher)
	end
	if cible < hp then
		cible = math.floor(math.max(0, cible))
		N("sethp", me, cible, PERSONNE, false, false)
		vie_ref = cible
	end
end

-- VISE dessine-t-il ? En « frame generation safe mode » il n'appelle plus on_hud : au bout de 10 s de jeu sans
-- un seul appel, le mod passe aux messages du jeu, et le dit une fois. Si le dessin revient, il s'en sert à nouveau.
local hud_depuis = 0
local function suivre_dessin(dt)
	if en_pause() then
		return
	end
	hud_depuis = hud_depuis + dt
	if hud_depuis > 10 and not sans_dessin then
		sans_dessin = true
		pcall(vise.log, TAG .. "VISE ne dessine pas dans le jeu (génération d'images ?) : jauges en texte."
			.. " Pour les voir, mets « frame_gen_compat = off » dans vise.ini puis relance le jeu.")
		dire(T("sans_dessin"))
	elseif hud_depuis < 1 and sans_dessin then
		sans_dessin = false
		pcall(vise.log, TAG .. "VISE dessine à nouveau : jauges à l'écran.")
	end
end

local config_attente = 0
vise.on_tick(function(dt)
	dt = type(dt) == "number" and dt or 1 / 60
	config_attente = config_attente - dt
	if config_attente <= 0 then
		config_attente = 2
		lire_config()
	end
	if not CONFIG.enabled then
		return
	end
	tour = tour + 1
	if message ~= nil then
		message_t = message_t - dt
		if message_t <= 0 then
			message = nil
		end
	end

	-- Les touches d'abord (elles marchent aussi en mission).
	if appui(CONFIG.touche_manger) then
		manger()
	end
	if appui(CONFIG.touche_boire) then
		boire()
	end
	if CONFIG.manette then
		local combo = pad("LB") and pad("RB")
		local haut, bas = combo and pad("DPAD_UP"), combo and pad("DPAD_DOWN")
		if haut and not avant_touche.pad_haut then
			manger()
		end
		if bas and not avant_touche.pad_bas then
			boire()
		end
		avant_touche.pad_haut, avant_touche.pad_bas = haut, bas
	end
	montre = math.max(0, montre - dt)
	if appui(CONFIG.touche_jauges) then
		epingle = not epingle
		dire(T(epingle and "gardees" or "rangees"))
	end

	-- Le temps : celui du jeu (il s'arrête en pause), au plus 1 seconde d'un coup.
	local t = N("timer")
	local s
	if type(t) == "number" then
		if avant_timer ~= nil and t == avant_timer then
			fige = fige + dt
		else
			fige, avance_a = 0, reel()
		end
		s = avant_timer and (t - avant_timer) / 1000 or 0
		avant_timer = t
	else
		s = dt
	end
	ecran_noir = N("faded") == true
	suivre_carte()
	suivre_dessin(dt)
	if s <= 0 then
		return
	end
	if s > 1 then
		s = 1
	end
	horloge = horloge + s

	local me = N("ped")
	if not valide(me) then
		return
	end
	if N("dead", me) == true then
		mort, vie_ref, degats_cumul = true, nil, 0
		oublier_objet()
		return
	end
	if mort then
		mort = false
		etat.faim = math.max(etat.faim, CONFIG.apres_mort)
		etat.soif = math.max(etat.soif, CONFIG.apres_mort)
		dit.faim, dit.soif = etat.faim, etat.soif
		garder()
	end
	if ecran_noir then
		return
	end
	repas_du_jeu(me, s)   -- un repas du jeu compte aussi en mission
	if en_mission() then
		return
	end

	avancer(s, me)
	souffle(me)

	garde_cumul = garde_cumul + s
	if garde_cumul >= 30 then
		garde_cumul = 0
		garder()
	end
end)

-- Les jauges, dessinées sur l'image du jeu (coordonnées en pixels, couleurs de 0 à 1).
local ecran_w, ecran_h = 1920, 1080
-- Sous le seuil : orange (le texte aussi), à 10 % : rouge.
local function couleur(v, r, g, b)
	if v <= 10 then
		return 0.9, 0.28, 0.3, true
	end
	if v < CONFIG.seuil then
		return 1.0, 0.5, 0.12, true
	end
	return r, g, b, false
end

local function jauge(x, y, w, h, u, nom, v, r, g, b)
	local bas
	r, g, b, bas = couleur(v, r, g, b)
	local tr, tg, tb = 0.95, 0.95, 0.95
	if bas then
		tr, tg, tb = r, g, b
	end
	vise.ui.draw_text(x, y, string.format("%s  %d %%", nom, math.floor(v + 0.5)), tr, tg, tb, 1)
	local by = y + 20 * u
	vise.ui.draw_rect(x, by, w, h, 1, 1, 1, 0.14, h / 2)
	if v > 0 then
		vise.ui.draw_rect(x, by, w * v / 100, h, r, g, b, 1, h / 2)
	end
end

pcall(vise.ui.on_hud, function()
	hud_depuis = 0
	if not CONFIG.enabled or CONFIG.jauges == "jamais" or en_pause() then
		return
	end
	local ok, w, h = pcall(vise.ui.viewport_size)
	if ok and type(w) == "number" and type(h) == "number" and w > 0 and h > 0 then
		ecran_w, ecran_h = w, h
	end
	local u = math.max(0.5, ecran_h / 1080)
	if message ~= nil then
		local tw = #message * 9 * u
		local okm, mw = pcall(vise.ui.measure_text, message)
		if okm and type(mw) == "number" and mw > 0 then
			tw = mw
		end
		local mx, my = (ecran_w - tw) / 2, 60 * u
		vise.ui.draw_rect(mx - 14 * u, my - 8 * u, tw + 28 * u, 36 * u, 0.04, 0.05, 0.07, 0.75, 6 * u)
		vise.ui.draw_text(mx, my, message, 1, 1, 1, 1)
	end
	if CONFIG.jauges == "avec_carte" and not epingle and montre <= 0 then
		return
	end
	if CONFIG.jauges == "bas" and etat.faim > 50 and etat.soif > 50 then
		return
	end
	local bw, bh = 250 * u, 8 * u
	local bloc_w, bloc_h = bw + 28 * u, 84 * u
	local pos = type(CONFIG.position) == "string" and CONFIG.position or "carte"
	local x, y
	if pos == "carte" then
		-- À droite de la mini-carte, en bas à gauche (mesuré sur une image du jeu en 1080p :
		-- la carte va de x 33 à 333 et finit à y 1051).
		x, y = 352 * u, ecran_h - 29 * u - bloc_h
	else
		x = string.find(pos, "droite") and (ecran_w - bloc_w - 24 * u) or 24 * u
		y = string.find(pos, "bas") and (ecran_h - bloc_h - 32 * u) or 32 * u
	end
	vise.ui.draw_rect(x, y, bloc_w, bloc_h, 0.04, 0.05, 0.07, 0.69, 6 * u)
	jauge(x + 14 * u, y + 10 * u, bw, bh, u, T("faim"), etat.faim, 0.91, 0.64, 0.24)
	jauge(x + 14 * u, y + 46 * u, bw, bh, u, T("soif"), etat.soif, 0.24, 0.65, 0.91)
end)

-- Pour les autres mods : vise.exports.call("faim_soif.etat") rend { faim, soif } ;
-- vise.exports.call("faim_soif.ajouter", 20, 10) ajoute 20 de faim et 10 de soif (négatif : enlève).
if type(vise.exports) == "table" and type(vise.exports.provide) == "function" then
	pcall(vise.exports.provide, "faim_soif.etat", function()
		return { faim = etat.faim, soif = etat.soif, version = VERSION }
	end)
	pcall(vise.exports.provide, "faim_soif.ajouter", function(f, s)
		etat.faim = borne(etat.faim + (tonumber(f) or 0))
		etat.soif = borne(etat.soif + (tonumber(s) or 0))
		garder()
		return { faim = etat.faim, soif = etat.soif }
	end)
end

if type(vise.on_unload) == "function" then
	pcall(vise.on_unload, function()
		garder()
	end)
end

pcall(vise.log, TAG .. string.format("version " .. VERSION .. " chargé (faim %d %%, soif %d %%)", math.floor(etat.faim), math.floor(etat.soif)))

-- Perfect Heist, par Raptor Legend : braquez les 8 coffres-forts de Leonida (script VISE Luau, GTA VI 1.0.2.1, mode solo)
-- Copyright (c) 2026 Raptor Legend pour les modifications.
-- Base sur Bank Heist Mod. Copyright (c) 2026 the Bank Heist Mod authors. Licence MIT (voir LICENSE).
-- Necessite VISE 0.9 ou plus recent ; le hook d alarme des coffres-forts est bhm-alarm-guard.asi (Bank Heist Mod).
-- Ne pas renommer ce fichier : bhm-alarm-guard.asi lit scripts\.data\bhm.json.

local RELEASE = true
local MOD_VERSION = "1.0.0"

local CFG = {
	language = "ru",               -- язык мода: русский (было "fr"; 26.12.2026, Лара)
	drill_seconds = 45.0,          -- temps pendant lequel maintenir E pour ouvrir le coffre-fort
	door_radius = 1.5,             -- distance maximale a laquelle Lucia doit se tenir du point de la porte du coffre pour commencer a percer
	cancel_radius = 2.0,           -- si Lucia s eloigne davantage de la porte, le percage s arrete
	alarm_link_radius = 60.0,      -- un boitier d alarme est associe a une porte de coffre-fort situee dans ce rayon
	pc_radius = 1.2,               -- distance maximale a laquelle se tenir du PC de securite pour y desactiver l alarme
	minigames = true,              -- mini-jeux : le circuit au PC de securite, les capteurs avant de percer (false = l alarme se coupe directement, sans capteurs)
	mini_volume = 0.5,             -- volume des sons des mini-jeux, de 0 (muet) a 1
	pc_typing = true,              -- Lucia pianote vraiment devant le PC pendant le circuit (posture du jeu)
	radio_volume = 0.6,            -- radio de la police quand tu es reperee, de 0 (muette) a 1
	pro_clean = 1,                 -- point en plus vers Professionnel si les deux mini-jeux sont faits sans erreur
	wanted_on_alarm = 3,           -- niveau de recherche lorsque le coffre-fort s ouvre alors que l alarme est encore active
	bank_radius = 45.0,            -- considerer que Lucia est  dans la banque  si elle se trouve dans ce rayon autour de la porte du coffre-fort
	leave_radius = 120.0,          -- considerer que Lucia a  quitte la banque  apres le braquage au-dela de cette distance
	jason_model = "0xFBF1DAE41545B75D", -- identifiant du modele de Jason
	weld_scenario = 0xA3A131C9,    -- scenario kneel_weld_wall (solution de secours si l animation de percage ne se joue pas)
	door_ray_length = 4.0,         -- distance vers l avant depuis le point de la porte pour rechercher la porte du coffre-fort
	open_step_back = 0.6,          -- avant que la porte pivote, Lucia doit se trouver a cette distance derriere le point de la porte
	rot_radians = true,            -- les rotations des entites sont exprimees en radians dans cette version du jeu
	door_swing_deg = 95.0,         -- angle d ouverture de la porte lorsqu il est defini directement (degres)
	door_swing_seconds = 1.5,      -- duree de l ouverture progressive de la porte
	door_hold_open = true,         -- reappliquer continuellement la rotation d ouverture si la porte ne reste pas ouverte
	door_hide_fallback = true,     -- en dernier recours, masquer la porte et desactiver sa collision
	door_system = true,            -- ouvrir la porte du coffre-fort avec le systeme de portes du jeu (mouvement fluide et realiste)
	drill_anim = true,             -- jouer l animation de percage du braquage sur Lucia ; utilise la pose de soudure en solution de secours
	status_badges = true,          -- afficher l etat des banques sous forme de badges ronds en haut a droite (ils disparaissent une fois le braquage termine) ; false = anciennes lignes
	badge_dx = 0,                  -- deplacer la rangee de badges vers la gauche (+) / vers la droite (-), en unites d ecran
	badge_dy = 0,                  -- deplacer la rangee de badges vers le bas (+) / vers le haut (-), en unites d ecran
	key_stop = "X",                -- arrete le percage (Retour arriere fonctionne aussi)
	key_drill = "F",               -- demarre la perceuse devant la porte (la commande affichee par le jeu fonctionne egalement)
	key_interact = "E",            -- comptoir de Yasmani, desactivation de l alarme et maintien de la perceuse
	pad_stop = "B",
	pad_drill = "Y",
	pad_interact = "Y",
	drill_sound = true,            -- sons de la perceuse (scripts\bhm_sounds\)
	drill_sound_volume = 0.5,      -- volume du son de la perceuse, de 0 a 1 (egalement disponible dans le menu VISE : Perfect Heist)
	drill_shake = 0.004,           -- intensite des vibrations de la perceuse pendant son fonctionnement, en metres (0 = desactive)
	hold_wanted = true,            -- dans une banque dont vous avez coupe l alarme, aucun niveau de recherche (sauf si un temoin appelle)
	escape_grace = 10.0,           -- apres une fuite parfaite, bloquer encore les etoiles pendant ce delai (secondes)
	heat_enabled = true,           -- chauffe de la perceuse (mode maintenir la touche)
	heat_seconds = 15.0,           -- percage continu avant que la perceuse se bloque
	heat_cool_seconds = 7.0,       -- temps pour refroidir completement
	heat_jam_seconds = 4.0,        -- duree du blocage
	noise_enabled = true,          -- jauge de bruit : a 100 %, quelqu un t entend
	noise_seconds = 12.0,          -- percage continu avant d etre entendue
	noise_calm_seconds = 6.0,     -- temps pour que le bruit retombe completement
	wanted_filmed = 2,             -- etoiles en quittant la banque si les cameras sont intactes
	shot_spots = true,             -- un tir sans silencieux dans la banque te fait reperer (false = les tirs ne comptent jamais)
	witness_breaks = true,         -- si un temoin te voit, le script ne bloque plus les etoiles pour ce braquage
	cooldown_minutes = 60,         -- apres un braquage ou un reperage, coffre impercable pendant ce delai (minutes reelles, 0 = aucun)
	close_failed_bank = true,      -- braquage rate : le jeu ferme la banque comme apres une reussite, une fois que tu es sortie
	jason_can_drill = false,       -- true autorise aussi Jason a percer le coffre-fort (NON TESTE : les animations de percage sont prevues pour Lucia)
	kit_required = true,           -- le percage necessite le kit de coffre-fort de Yasmani et une charge par coffre-fort
	kit_after_story = true,        -- Yasmani ne prend contact qu apres avoir termine la mission de l histoire  VCIA Takedown 
	pause_in_missions = true,      -- pendant une mission du jeu, le mod se met en pause
	npc_attack_spots = true,       -- un PNJ qui s en prend a toi dans la banque : tu es reperee, meme alarme coupee
	npc_combat_seconds = 8.0,      -- un PNJ doit rester en combat contre toi ce temps pour te reperer (une balle qui passe : tout de suite)
	stay_wanted_inside = true,     -- reperee et encore dans la banque : les etoiles ne redescendent pas
	kit_gift_charges = 2,          -- nombre de charges fournies avec le kit
	charge_packs = { { 2, 2500 }, { 4, 4800 }, { 8, 9000 } }, -- liste de Yasmani : { nombre de charges, prix }
	yasmani_text_after = 20.0,     -- delai en secondes avant le message de Yasmani (une seule fois ; avec kit_after_story : apres la mission)
	yasmani_words = "Jai quelque chose pour toi a recuperer au magasin.", -- texte du message de Yasmani
	pro_points = 3,                -- fuite parfaite : points ajoutes au profil criminel du jeu, vers Professionnel (0 = desactive)
	pay_card = true,               -- chez Yasmani : payer par carte (compte en banque) d abord, sinon en liquide
	locker_fill = 0.5,             -- petits casiers vides : chance d y trouver du butin (0 = jamais, 1 = toujours)
	locker_max = 10,               -- petits casiers : nombre maximum de butins ajoutes par braquage
	locker_gems = 0.8,             -- parmi ceux-la : part de pierres precieuses, le reste est en liasses
	shop_radius = 3.0,             -- distance maximale du comptoir de Yasmani pour afficher ses indications
	drill_prop = true,             -- placer la perceuse sur la porte du coffre-fort
	drill_fwd = 0.55,              -- distance en metres devant Lucia a laquelle la perceuse est placee
	drill_up = -0.07,              -- hauteur en metres par rapport aux hanches de Lucia
	drill_side = 0.0,              -- decalage lateral en metres vers la droite de Lucia
	kneel_dist = 0.50,             -- distance a laquelle Lucia s agenouille devant la porte
	walk_in = 0.98,                -- distance vers l avant parcourue par Lucia pendant l animation pour s agenouiller
	anim_back = 0.35,              -- reculer Lucia de cette distance avant l animation de percage
	drill_gap = -0.01,             -- distance a laquelle la perceuse se trouve devant la surface de la porte
	lock_heading = true,           -- garder Lucia face a la porte pendant le percage
	drill_pitch = 0.0,             -- inclinaison de la perceuse vers l avant / l arriere (degres)
	drill_roll = 270.0,            -- inclinaison de la perceuse vers la gauche / la droite (degres)
	drill_yaw = 95.0,              -- orientation de la perceuse par rapport a la direction de Lucia (degres)
}
for _, k in ipairs({ "key_stop", "key_drill", "key_interact" }) do
	CFG[k] = string.upper(tostring(CFG[k] or ""))
end

-- reglages impossibles (0 ou negatif) : ramenes a une valeur qui marche
if CFG.heat_seconds <= 0 then CFG.heat_enabled = false end
if CFG.noise_seconds <= 0 then CFG.noise_enabled = false end
for _, k in ipairs({ "drill_seconds", "heat_seconds", "heat_cool_seconds", "noise_seconds", "noise_calm_seconds", "door_swing_seconds" }) do
	CFG[k] = math.max(0.1, CFG[k])
end
CFG.alarm_link_radius = math.max(20.0, CFG.alarm_link_radius)

local N = {
	SET_CURRENT_WEAPON = { "0xAB6883F352096D4D", "h,u32,b,i32,b,b,i32->" },
	GET_SELECTED_WEAPON = { "0xA8FED2547BDA3A0F", "h->u32" },
	UNARMED_HASH = { "0x12D191DEF700EF66", "h->u32" },
	PLAYER_PED_ID = { "PLAYER::PLAYER_PED_ID", "->h" },
	GET_ENTITY_COORDS = { "ENTITY::GET_ENTITY_COORDS", "h,b->v3" },
	GET_ENTITY_HEADING = { "0x91D0AAF83DCF226A", "h->f32" },
	SET_ENTITY_HEADING = { "0xBA3B9AE430D463F9", "h,f32->" },
	GET_ENTITY_MODEL = { "0x6DEF2C9A2589560C", "h->u64" },
	SET_COORDS = { "0x53E25C7ADC65CCAE", "h,v3,b,b,b,f32->" },
	OBJ_EXISTS = { "OBJECT::DOES_OBJECT_OF_TYPE_EXIST_AT_COORDS", "v3,f32,u64,b->b" },
	SCENARIO = { "0xEDD6EAB0ADB4ABC9", "h,u32,i32,b,u32,f32,b->" },
	CLEAR_TASKS = { "0x834CDF67555CB075", "h,b,b->" },
	EXPLOSION = { "0x27D3446F29D227B9", "i32,v3,f32->b" }, -- FIRE::IS_EXPLOSION_IN_SPHERE
	FOES = { "0xF54FF834CC94C2DF", "h,v3,f32,i32->i32" }, -- PED::COUNT_PEDS_IN_COMBAT_WITH_TARGET_WITHIN_RADIUS
	BULLET = { "0x788D286139AD02CF", "v3,f32,b->b" }, -- MISC::IS_BULLET_IN_AREA
	COPS_SEE = { "0x05963394343308C0", "h,i32->" }, -- PLAYER::REPORT_POLICE_SPOTTED_PLAYER
	SET_WANTED = { "0x88C97E5E37D82C5F", "h,i32->" },
	LOS_PROBE = { "0x5CE1AA79C886F927", "v3,v3,i32,h,i32->i32" },
	SHAPE_RESULT = { "0xAEF704E212175383", "i32,buf,buf,buf,buf,b->i32" },
	GET_ROT = { "0x3CD34B701F635079", "h,i32->v3" },
	SET_ROT = { "0x0121BBE16337CEB2", "h,v3,i32,b->" },
	FREEZE = { "0x294E68AB82610485", "h,b->" },
	INTERIOR_AT = { "0xA3B96F8F322C9361", "v3->i32" },
	PIN_INTERIOR = { "0x4097FE9742C2CC15", "i32->" },
	INTERIOR_READY = { "0x2BA240376BEA9F2D", "i32->b" },
	GET_WANTED = { "0xF6740262543ACD06", "h->i32" },
	CLEAR_WANTED = { "0x6D738559B1B46693", "h->" },
	WITNESSES = { "0xD7790B74961E7E88", "h->b" },
	DAMAGED_BY_PED = { "0xD2AD278166CB163B", "h->b" },
	ABSOLVE = { "0x18C604751D80CE34", "h,i32,b->" },
	CAM_COORD = { "0xF467A691A6ACDFDF", "->v3" },
	CAM_ROT = { "0xA7D6A859FDAD2D4A", "i32->v3" },
	SHOOTING = { "0x32F80E5ECB9E97D7", "h->b" },
	WANTED_SCORE = { "0xB7E09B7422A029FE", "h->i32" },
	CLOSEST_OBJ = { "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h" },
	REQ_ANIM_DICT = { "0xCDE06B4B579D5D52", "u32->" },
	ANIM_DICT_LOADED = { "0xFF64BF35D8009017", "u32->b" },
	PLAY_SCRIPTED_ANIM = { "0xB818030E885E113A", "h,buf->" },
	IS_PLAYING_ANIM = { "0x593B6EB7211B62A3", "h,u32,u32,i32->b" },
	STOP_ANIM_TASK = { "0x2BF15FF56800C95E", "h,u32,u32,f32->" },
	PRO_WHO = { "0x726FFB7950D1EB82", "->u32" }, -- personnage joue (jason / lucia)
	PRO_GET = { "0xDBC5FD94E329B1B7", "u32->f32" }, -- profil criminel : -100 .. 10, Professionnel a partir de -10
	PRO_SET = { "0x4FA3A918D3A62600", "u32,f32->" },
	PRO_BROKEN = { "0x8E7E5529D775CC9F", "u32->i32" }, -- 3 = irrecuperable
	LOOTED = { "0xFD17A8A9721BE166", "h->b" },
	LOOT_TARGET = { "0x1BAF6545A8D34CFD", "h->h" },
	CTRL_OFF = { "0xF863094301664992", "i32,u32,b->" },
	RAGDOLL = { "0xA7E3A4AAB81B1688", "h->b" },
	DOOR_FROM_ENTITY = { "0x00D31BCE46639701", "h->u64" },
	DOOR_FLAGS = { "0x395269F19E3F424E", "u64,b,i32,i32,i32->" },
	DOOR_SET_RATIO = { "0xD86113579EC79365", "u64,f32,b,i32->" },
	DOOR_GET_RATIO = { "0x568293CB26F4DBBC", "u64->f32" },
	NEAREST_SITE = { "0x9CC1940246AC4957", "v3,f32,b,b->u32" }, -- sites de braquage du jeu
	SITE_INFO = { "0x31A680B23ADA811A", "u32,buf->b" },
	SITE_STATE = { "0x4BE4B4294A8DD724", "u32,i32->" },
	ADD_CASH = { "VISE::_ADD_CASH", "u32,i64->i64" },
	CREATE_OBJECT = { "VISE::_CREATE_OBJECT", "u64,v3,b->i32" },
	REQ_MODEL = { "0x9DB903CF05D701C5", "u64,b->" },
	MODEL_LOADED = { "0x622A2E49ED7C4747", "u64->b" },
	OFFSET_IN_WORLD = { "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3" },
	DELETE_OBJECT = { "OBJECT::DELETE_OBJECT", "buf->" },
	ENTITY_EXISTS = { "ENTITY::DOES_ENTITY_EXIST", "h->b" },
	SET_VISIBLE = { "0x37B27ED0E86B4B03", "h,b->" },
	SET_COLLISION = { "0xF6BAC47309907DF6", "h,b,b,b->" },
	SILENCED = { "0x272EFAD142263DCA", "h->b" }, -- WEAPON::_IS_PED_CURRENT_WEAPON_SILENCED
	DEAD = { "0x18AFB44582A4E077", "h->b" }, -- ENTITY::IS_ENTITY_DEAD
}
local NAMES_RESOLVED = false
local function resolve_names(): ()
	if NAMES_RESOLVED then return end
	NAMES_RESOLVED = true
	for _, e in pairs(N) do
		if type(e) == "table" and type(e[1]) == "string" and string.find(e[1], "::", 1, true) then
			local ok, h = pcall(vise.native.resolve, e[1])
			if ok and type(h) == "string" and #h > 2 then e[1] = h else NAMES_RESOLVED = false end
		end
	end
end
pcall(resolve_names)

local LOGN = 0
local function log_(msg: string): ()
	LOGN = LOGN + 1
	if LOGN > 8 then return end
	vise.log("[bhm] " .. msg)
end

local function nat(entry, ...)
	local ok, a, b, c = pcall(vise.native.call, entry[1], entry[2], ...)
	if not ok then
		log_("native " .. entry[1] .. " failed: " .. tostring(a))
		return nil
	end
	return a, b, c
end

local function dist(ax: number, ay: number, az: number, bx: number, by: number, bz: number): number
	local dx, dy, dz = ax - bx, ay - by, az - bz
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local VAULTS = {}

local BUILTIN = {
	{
	  door = { x = -947.54, y = -1089.72, z = 2.58, h = 1.3422 },
	  server = { x = -940.83, y = -1080.94, z = 2.58, h = 6.0457, hit = { x = -940.64, y = -1080.16, z = 3.08 } },
	  pc = { x = -941.61, y = -1082.14, z = 2.58, h = 1.1855 },
	  area = { { x = -938.91, y = -1102.26, z = 2.79 }, { x = -946.25, y = -1099.54, z = 2.65 },
		{ x = -947.12, y = -1088.45, z = 2.16 }, { x = -942.06, y = -1079.73, z = 2.31 },
		{ x = -935.39, y = -1072.39, z = 2.38 }, { x = -928.80, y = -1075.13, z = 2.11 },
		{ x = -929.72, y = -1076.96, z = 2.22 }, { x = -936.43, y = -1091.50, z = 2.65 },
		{ x = -935.41, y = -1092.65, z = 2.10 }, { x = -939.08, y = -1102.37, z = 2.68 } },
	},
	{
	  door = { x = 1704.29, y = 61.10, z = 3.30, h = 0.0486 },
	  server = { x = 1722.99, y = 61.21, z = 3.30, h = 4.7143, hit = { x = 1723.77, y = 61.21, z = 3.80 } },
	  pc = { x = 1722.01, y = 61.50, z = 3.30, h = 0.1092 },
	  area = { { x = 1681.35, y = 60.97, z = 3.27 }, { x = 1680.49, y = 66.35, z = 3.58 },
		{ x = 1684.16, y = 66.18, z = 3.40 }, { x = 1685.14, y = 63.32, z = 3.56 },
		{ x = 1685.43, y = 62.13, z = 3.56 }, { x = 1690.97, y = 62.32, z = 3.38 },
		{ x = 1690.42, y = 65.87, z = 3.24 }, { x = 1712.51, y = 66.37, z = 2.87 },
		{ x = 1713.05, y = 62.53, z = 2.95 }, { x = 1716.85, y = 62.67, z = 3.24 },
		{ x = 1718.65, y = 62.32, z = 3.32 }, { x = 1723.15, y = 62.32, z = 3.44 },
		{ x = 1723.41, y = 59.52, z = 3.44 }, { x = 1728.75, y = 59.49, z = 3.27 },
		{ x = 1729.08, y = 57.04, z = 3.23 }, { x = 1718.39, y = 56.76, z = 2.56 },
		{ x = 1717.08, y = 57.56, z = 2.66 }, { x = 1714.61, y = 57.63, z = 3.15 },
		{ x = 1713.39, y = 57.60, z = 3.11 }, { x = 1712.90, y = 55.12, z = 2.93 },
		{ x = 1707.28, y = 54.76, z = 3.02 }, { x = 1701.86, y = 54.45, z = 2.84 },
		{ x = 1695.32, y = 53.14, z = 2.74 }, { x = 1695.44, y = 49.01, z = 3.38 },
		{ x = 1682.15, y = 49.61, z = 3.09 }, { x = 1682.81, y = 55.43, z = 3.03 },
		{ x = 1682.11, y = 60.26, z = 2.78 }, { x = 1681.59, y = 60.96, z = 2.73 },
		{ x = 1680.88, y = 60.37, z = 2.80 } },
	},
	{
	  door = { x = 1626.97, y = 39.61, z = 3.10, h = 0.1175 },
	  server = { x = 1618.12, y = 48.17, z = 3.13, h = 0.0328, hit = { x = 1618.09, y = 49.02, z = 3.63 } },
	  pc = { x = 1619.15, y = 27.12, z = 3.10, h = 3.3733 },
	  area = { { x = 1650.11, y = 30.65, z = 3.01 }, { x = 1650.21, y = 29.88, z = 3.01 },
		{ x = 1653.68, y = 30.40, z = 3.06 }, { x = 1653.79, y = 25.60, z = 3.20 },
		{ x = 1622.15, y = 23.04, z = 2.60 }, { x = 1621.85, y = 25.98, z = 2.61 },
		{ x = 1610.29, y = 21.87, z = 3.30 }, { x = 1607.65, y = 51.33, z = 2.50 },
		{ x = 1643.68, y = 51.99, z = 1.91 }, { x = 1643.44, y = 40.31, z = 1.18 },
		{ x = 1641.43, y = 42.60, z = 3.11 }, { x = 1643.83, y = 39.85, z = 2.77 },
		{ x = 1645.78, y = 39.49, z = 2.55 }, { x = 1648.72, y = 35.36, z = 2.81 },
		{ x = 1648.93, y = 34.64, z = 2.81 }, { x = 1652.88, y = 35.38, z = 3.31 },
		{ x = 1653.10, y = 33.81, z = 3.40 }, { x = 1649.94, y = 33.53, z = 2.88 },
		{ x = 1650.60, y = 30.70, z = 2.63 } },
	},
	{
	  door = { x = 1398.60, y = 371.78, z = 3.66, h = 1.5694 },
	  server = { x = 1400.57, y = 367.75, z = 3.66, h = 4.5129, hit = { x = 1401.37, y = 367.59, z = 4.16 } },
	  pc = { x = 1396.23, y = 367.72, z = 3.66, h = 0.0600 },
	  fit = { side = 0, up = -0.07, gap = -0.01, yaw = 95, pitch = 0, roll = 270 },
	  area = { { x = 1392.69, y = 352.99, z = 3.88 }, { x = 1403.63, y = 354.20, z = 3.09 },
		{ x = 1407.17, y = 356.92, z = 3.21 }, { x = 1408.93, y = 360.04, z = 3.48 },
		{ x = 1408.60, y = 372.31, z = 3.20 }, { x = 1402.92, y = 371.81, z = 3.36 },
		{ x = 1401.95, y = 373.59, z = 3.21 }, { x = 1392.56, y = 373.39, z = 3.17 },
		{ x = 1393.05, y = 369.70, z = 2.79 }, { x = 1397.49, y = 369.78, z = 3.00 },
		{ x = 1399.29, y = 369.41, z = 3.47 }, { x = 1395.67, y = 368.74, z = 3.56 },
		{ x = 1395.83, y = 363.26, z = 3.61 }, { x = 1395.97, y = 358.17, z = 3.20 },
		{ x = 1395.49, y = 357.16, z = 3.18 }, { x = 1394.85, y = 357.52, z = 3.19 },
		{ x = 1394.79, y = 358.73, z = 3.24 }, { x = 1391.31, y = 358.75, z = 3.63 },
		{ x = 1391.92, y = 352.85, z = 3.65 } },
	},
	{
	  door = { x = 1786.91, y = 1166.22, z = 4.03, h = 0.0847 },
	  server = { x = 1785.20, y = 1160.98, z = 4.05, h = 1.0845, hit = { x = 1784.57, y = 1161.32, z = 4.55 } },
	  pc = { x = 1785.40, y = 1159.04, z = 4.03, h = 1.4474 },
	  area = { { x = 1770.55, y = 1144.03, z = 4.15 }, { x = 1766.49, y = 1148.93, z = 3.77 },
		{ x = 1765.74, y = 1149.58, z = 3.64 }, { x = 1769.13, y = 1152.17, z = 3.65 },
		{ x = 1769.15, y = 1155.44, z = 3.41 }, { x = 1765.26, y = 1156.40, z = 3.47 },
		{ x = 1764.93, y = 1158.98, z = 3.54 }, { x = 1769.39, y = 1158.97, z = 3.66 },
		{ x = 1769.34, y = 1161.59, z = 3.35 }, { x = 1769.29, y = 1165.47, z = 3.54 },
		{ x = 1767.41, y = 1166.94, z = 3.34 }, { x = 1767.33, y = 1168.89, z = 3.52 },
		{ x = 1769.99, y = 1169.10, z = 3.78 }, { x = 1770.22, y = 1174.14, z = 4.08 },
		{ x = 1775.43, y = 1174.65, z = 3.84 }, { x = 1775.43, y = 1170.12, z = 3.92 },
		{ x = 1785.51, y = 1171.19, z = 3.83 }, { x = 1788.02, y = 1171.27, z = 3.94 },
		{ x = 1788.81, y = 1166.48, z = 4.10 }, { x = 1788.81, y = 1147.35, z = 3.79 },
		{ x = 1782.36, y = 1147.10, z = 3.50 }, { x = 1782.30, y = 1142.49, z = 3.82 },
		{ x = 1778.44, y = 1142.70, z = 3.59 }, { x = 1779.00, y = 1146.66, z = 3.47 },
		{ x = 1773.17, y = 1147.15, z = 3.67 }, { x = 1770.68, y = 1144.19, z = 3.72 } },
	},
	{
	  door = { x = -606.76, y = -292.14, z = 3.39, h = 3.1026 },
	  server = { x = -614.00, y = -297.05, z = 3.39, h = 1.7390, hit = { x = -614.79, y = -297.18, z = 3.89 } },
	  pc = { x = -610.19, y = -297.43, z = 3.39, h = 3.1694 },
	  area = { { x = -600.86, y = -308.93, z = 3.28 }, { x = -595.75, y = -311.55, z = 3.15 },
		{ x = -594.30, y = -308.45, z = 3.30 }, { x = -589.22, y = -311.28, z = 3.41 },
		{ x = -588.76, y = -309.17, z = 3.28 }, { x = -586.69, y = -307.07, z = 3.11 },
		{ x = -583.70, y = -306.30, z = 2.97 }, { x = -583.73, y = -304.27, z = 2.89 },
		{ x = -586.72, y = -302.00, z = 3.14 }, { x = -584.19, y = -300.26, z = 2.90 },
		{ x = -583.72, y = -298.10, z = 2.85 }, { x = -586.41, y = -295.64, z = 3.19 },
		{ x = -586.44, y = -293.77, z = 3.00 }, { x = -583.16, y = -293.82, z = 3.17 },
		{ x = -583.99, y = -291.42, z = 3.22 }, { x = -586.37, y = -288.48, z = 3.14 },
		{ x = -586.89, y = -286.97, z = 3.16 }, { x = -591.43, y = -287.29, z = 3.34 },
		{ x = -602.85, y = -287.21, z = 3.55 }, { x = -608.56, y = -287.81, z = 3.19 },
		{ x = -610.70, y = -285.89, z = 3.34 }, { x = -619.43, y = -286.25, z = 3.37 },
		{ x = -619.65, y = -293.51, z = 3.65 }, { x = -614.92, y = -293.04, z = 3.54 },
		{ x = -614.39, y = -298.51, z = 3.50 }, { x = -620.32, y = -299.35, z = 3.34 },
		{ x = -620.26, y = -300.70, z = 3.10 }, { x = -602.24, y = -302.45, z = 3.17 },
		{ x = -599.40, y = -301.97, z = 3.04 }, { x = -597.30, y = -303.54, z = 2.78 },
		{ x = -601.27, y = -304.15, z = 3.17 }, { x = -601.33, y = -309.15, z = 3.30 } },
	},
	{
	  door = { x = -725.24, y = -157.03, z = 2.94, h = 1.6495 },
	  server = { x = -723.98, y = -143.84, z = 2.94, h = 1.3767, hit = { x = -724.76, y = -143.69, z = 3.44 } },
	  pc = { x = -723.04, y = -144.13, z = 2.94, h = 3.4245 },
	  area = { { x = -720.89, y = -173.81, z = 3.25 }, { x = -724.89, y = -173.20, z = 2.77 },
		{ x = -725.96, y = -173.34, z = 2.74 }, { x = -725.30, y = -177.82, z = 2.80 },
		{ x = -730.40, y = -178.27, z = 3.14 }, { x = -729.02, y = -164.82, z = 2.62 },
		{ x = -730.24, y = -163.16, z = 2.80 }, { x = -730.33, y = -141.95, z = 1.57 },
		{ x = -726.71, y = -140.40, z = 2.80 }, { x = -726.67, y = -136.13, z = 3.11 },
		{ x = -722.08, y = -136.12, z = 2.90 }, { x = -722.44, y = -144.58, z = 2.58 },
		{ x = -721.33, y = -145.71, z = 2.34 }, { x = -720.37, y = -148.08, z = 2.56 },
		{ x = -719.29, y = -154.07, z = 2.56 }, { x = -721.00, y = -154.42, z = 2.57 },
		{ x = -720.93, y = -158.33, z = 2.87 }, { x = -720.75, y = -173.71, z = 2.93 } },
	},
	{
	  door = { x = -1740.97, y = -497.27, z = 4.65, h = 1.4768 },
	  server = { x = -1737.90, y = -492.57, z = 4.65, h = 1.6285, hit = { x = -1739.05, y = -492.64, z = 5.15 } },
	  pc = { x = -1737.83, y = -492.58, z = 4.65, h = 1.2775 },
	  area = { { x = -1718.36, y = -490.52, z = 4.83 }, { x = -1719.96, y = -497.82, z = 4.41 },
		{ x = -1716.38, y = -499.78, z = 4.50 }, { x = -1717.10, y = -505.56, z = 4.69 },
		{ x = -1720.46, y = -506.83, z = 4.39 }, { x = -1723.26, y = -513.78, z = 4.77 },
		{ x = -1736.83, y = -510.05, z = 4.15 }, { x = -1742.64, y = -508.98, z = 4.45 },
		{ x = -1738.24, y = -504.77, z = 4.57 }, { x = -1737.15, y = -502.38, z = 4.39 },
		{ x = -1741.68, y = -499.92, z = 4.34 }, { x = -1739.95, y = -493.71, z = 4.73 },
		{ x = -1738.38, y = -493.30, z = 4.24 }, { x = -1738.11, y = -490.29, z = 4.56 },
		{ x = -1729.65, y = -488.34, z = 4.74 }, { x = -1718.11, y = -490.40, z = 4.54 } },
	},
}

local function load_vaults(): ()
	VAULTS = {}
	for _, b in ipairs(BUILTIN) do
		-- bornes en hauteur de la zone de chaque banque, calculees une seule fois
		local lo, hi = math.huge, -math.huge
		for _, p in ipairs(b.area) do lo, hi = math.min(lo, p.z), math.max(hi, p.z) end
		b.lo, b.hi = lo - 1.5, hi + 6.0
		VAULTS[#VAULTS + 1] = b
	end
end

local function nearest_vault(x: number, y: number, z: number, maxd: number)
	local best, bi, bd = nil, nil, maxd
	for i = 1, #VAULTS do
		local d = VAULTS[i].door
		local dd = dist(x, y, z, d.x, d.y, d.z)
		if dd < bd then best, bi, bd = VAULTS[i], i, dd end
	end
	return best, bi, bd
end

local save_state: () -> ()

local S = {
	mode = "idle",
	progress = 0.0,
	vault = nil,
	alarm_off = {},
	footage_off = {},
	robbed = {},
	server_ent = {},
	server_tries = {},
	server_next = {},
	toast = nil,
	toast_t = 0.0,
	heat = 0.0,
	noise = 0.0,
	jam = 0.0,
}

local UI: any = nil
do
	local ok, kit = pcall(require, "ui_kit")
	if ok and type(kit) == "table" then
		UI = kit
		pcall(UI.input.bind, "extra", { CFG.key_interact }, { CFG.pad_interact }, CFG.key_interact, CFG.pad_interact)
	end
end
-- ===== langues : textes dans lib/perfect_heist_lang.luau, lettres absentes de la police du jeu dans bhm_images/letters.png =====
local TX = { choice = CFG.language, lang = "", rev = 0, map = {} :: any, tab = nil :: any, font = nil :: any, idx = {} :: any, pic = nil :: any,
	tries = 0, wait = 0.0, cache = {} :: any, n = 0, asked = 0 }
do
	local ok, t = pcall(require, "perfect_heist_lang")
	if ok and type(t) == "table" and type(t.rows) == "table" then TX.tab = t end
	local okf, f = pcall(require, "perfect_heist_font")
	if okf and type(f) == "table" and type(f.faces) == "table" then
		TX.font = f
		for name, face in pairs(f.faces) do
			local m = {}
			for i = 1, #face.glyphs, 6 do m[face.glyphs[i]] = i end
			TX.idx[name] = m
		end
	end
end
function TX.use(lang: string): ()
	if not TX.tab or TX.lang == lang then return end
	local col = table.find(TX.tab.order, lang)
	if not col then return end
	TX.lang, TX.rev, TX.map = lang, TX.rev + 1, {}
	for _, r in ipairs(TX.tab.rows) do TX.map[r[1]] = r[col + 1] or r[3] end
end
function TX.L(key: string): string
	return TX.map[key] or key
end
function TX.F(key: string, ...: any): string
	return string.format(TX.L(key), ...)
end
TX.use(CFG.language ~= "auto" and CFG.language or "en")
if UI then
	local D = UI.draw
	local UV, IMG = { 0, 0, 0, 0 }, { key = "", name = "bhm_letters" }
	local function face_of(f: any): string
		return f == "condensed" and "condensed" or (f == "heavy" or f == "bold" or f == true) and "heavy" or "plain"
	end
	local function scale_of(size: number, f: any): number
		local cap = D.cap_height and D.cap_height(size, f) or size * 0.7
		return cap / TX.font.faces[face_of(f)].cap
	end
	local function width_of(c: any, face: string, k: number, track: number): number
		local F, m, w = TX.font.faces[face], TX.idx[face], 0
		for _, code in ipairs(c) do
			local i = m[code]
			w += (code == 32 and F.space or i and F.glyphs[i + 5] or F.space) * k + track
		end
		return w - (#c > 0 and track or 0)
	end
	TX.Draw = setmetatable({
		text = function(text: string, x: number, y: number, o: any): (number, number)
			local c = TX.codes(text)
			if not (c.own and TX.font) then return D.text(text, x, y, o) end
			if not TX.pic then return 0, 0 end -- la planche arrive
			local size = o.size or 24
			local face = face_of(o.face or o.bold)
			local k, track = scale_of(size, o.face or o.bold), o.tracking or 0
			local F, m = TX.font.faces[face], TX.idx[face]
			local w = width_of(c, face, k, track)
			local px = o.align == "center" and x - w / 2 or o.align == "right" and x - w or x
			local top = y - (TX.font.base - F.cap) * k + (o.capline and 0 or size * 0.2)
			IMG.key = TX.pic
			for _, code in ipairs(c) do
				local i = m[code]
				if i then
					local g = F.glyphs
					UV[1], UV[2], UV[3], UV[4] = g[i + 1] / TX.font.width, g[i + 2] / TX.font.height,
						(g[i + 1] + g[i + 3]) / TX.font.width, (g[i + 2] + TX.font.line) / TX.font.height
					D.image(IMG, px + g[i + 4] * k, top, g[i + 3] * k, TX.font.line * k, o.color, UV)
				end
				px += (i and F.glyphs[i + 5] or F.space) * k + track
			end
			return w, size
		end,
		measure = function(text: string, size: number, f: any, track: number?): number
			local c = TX.codes(text)
			if not (c.own and TX.font) then return D.measure(text, size, f, track) end
			return width_of(c, face_of(f), scale_of(size, f), track or 0)
		end,
	}, { __index = D })
	-- la planche se charge au premier texte qui en a besoin ; introuvable : anglais, plutot que des trous
	function TX.load(dt: number): ()
		if TX.pic or TX.lang == "" or TX.lang == "en" or TX.tries >= 5 then return end
		TX.wait -= dt
		if TX.wait > 0 then return end
		TX.wait, TX.tries = 1.0, TX.tries + 1
		local g = (vise :: any).gameui
		local ok, key = false, nil
		if TX.font and g and g.picture_load then ok, key = pcall(g.picture_load, "bhm_images/letters.png", "bhm_letters") end
		if ok and type(key) == "string" then TX.pic = key
		elseif TX.tries >= 5 then
			log_("language: letters.png not loaded, back to English")
			TX.bad = true
			if TX.lang ~= "fr" then TX.use("en") end
		end
	end
end
-- langue du jeu ; demandee une fois les commandes du jeu disponibles
function TX.auto(): boolean
	if TX.choice ~= "auto" or TX.asked >= 3 then return false end
	TX.asked += 1
	local ok, id = pcall(vise.native.call, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->u32")
	if not ok or type(id) ~= "number" then return false end
	TX.asked = 3
	local before = TX.lang
	if TX.tab then
		for _, code in ipairs(TX.tab.order) do
			if vise.joaat(code) % 4294967296 == id % 4294967296 then TX.game = code end
		end
	end
	log_(string.format("language: the game says 0x%08X -> %s", id % 4294967296, tostring(TX.game or "not known, English")))
	TX.use(TX.game or "en")
	return TX.lang ~= before
end
-- textes dessines par le kit VISE lui-meme : anglais si sa police n a pas les lettres
function TX.kit(key: string, ...: any): string
	if TX.lang ~= "ru" or not TX.tab then return TX.F(key, ...) end
	for _, r in ipairs(TX.tab.rows) do if r[1] == key then return string.format(r[3], ...) end end
	return string.format(key, ...)
end
function TX.codes(text: string): any
	local c = TX.cache[text]
	if c then return c end
	if TX.n > 300 then TX.cache, TX.n = {}, 0 end
	c = { own = false }
	for _, code in utf8.codes(text) do
		c[#c + 1] = code
		if code > 126 and not TX.SAFE[code] then c.own = true end
	end
	TX.cache[text], TX.n = c, TX.n + 1
	return c
end
-- lettres accentuees que la police du jeu sait afficher
TX.SAFE = {} :: any
for _, code in ipairs({ 0xE0, 0xE4, 0xE7, 0xE8, 0xE9, 0xF1, 0xF6, 0xFC, 0x2019, 0x2026 }) do TX.SAFE[code] = true end
function TX.up(text: string): string
	if TX.lang == "fr" then
		text = string.gsub(text, "\u{E9}", "e")
		text = string.gsub(text, "\u{C9}", "e")
		text = string.gsub(text, "\u{E8}", "e")
		text = string.gsub(text, "\u{EA}", "e")
		text = string.gsub(text, "\u{E0}", "a")
		text = string.gsub(text, "\u{C0}", "a")
		text = string.gsub(text, "\u{E7}", "c")
		text = string.gsub(text, "\u{C7}", "c")
	else
		text = string.gsub(text, "\u{DF}", "SS")
		text = string.gsub(text, "[\xC3\xD0\xD1][\x80-\xBF]", function(s: string): string
			local a, z = string.byte(s, 1, 2)
			local code = (a - 0xC0) * 64 + z - 0x80
			if code >= 0xE0 and code <= 0xFE and code ~= 0xF7 or code >= 0x430 and code <= 0x44F then code -= 32
			elseif code == 0x451 then code = 0x401 end
			return utf8.char(code)
		end)
	end
	return string.upper(text)
end
local OBJ: any = nil
local PANEL: any = nil
local STATUS = { lines = {} :: { any }, badges = nil :: any, badge_h = 0 }
if UI then
	pcall(function()
		local Draw, Look = TX.Draw, UI.look
		local H, C = Look.hud, Look.colors
		local PLATE, LABEL, VALUE = { 16, 14, 20, 0.55 }, { 178, 176, 186, 1 }, { 244, 244, 248, 1 }
		local FACE, TRACK = "condensed", 1.1
		local wide = {} :: { [string]: number } -- largeur de chaque texte, mesuree une seule fois
		local count = 0
		local caps = {} :: { [string]: string }
		local rev = -1
		local function upper(t: any): string
			t = tostring(t)
			if rev ~= TX.rev then rev, caps, wide, count = TX.rev, {}, {}, 0 end
			local c = caps[t]
			if not c then
				if count > 80 then caps = {} end
				c = TX.up(TX.L((string.gsub(t, "%.$", ""))))
				caps[t] = c
			end
			return c
		end
		local function width(t: string, size: number): number
			local w = wide[t]
			if not w then
				if count > 80 then wide, count = {}, 0 end
				w = Draw.measure(t, size, FACE, TRACK)
				wide[t], count = w, count + 1
			end
			return w
		end
		PANEL = UI.hud(function(_dt: number)
			local rows = STATUS.lines
			if #rows == 0 or (UI.busy and UI.busy()) then return end
			local step, cap, padx = 28, 14, 14
			local right = Draw.width() - H.margin
			local y = H.margin + H.panel_below + (STATUS.badge_h or 0) + (CFG.badge_dy or 0) * (STATUS.badge_h > 0 and 1 or 0)
			local size = Draw.cap_size(cap, FACE)
			local most = 0
			for i, r in ipairs(rows) do
				local two = type(r) == "table"
				local a = upper(two and r[1] or r)
				local b = two and upper(r[2]) or ""
				most = math.max(most, width(a, size) + (two and 16 + width(b, size) or 0))
			end
			Draw.round_rect(right - most - padx * 2, y, most + padx * 2, #rows * step + 8, 8, PLATE)
			for i, r in ipairs(rows) do
				local two = type(r) == "table"
				local a = upper(two and r[1] or r)
				local ry = y + 4 + (i - 1) * step + (step - cap) / 2
				local o = { size = size, face = FACE, capline = true, tracking = TRACK, align = "right",
					color = two and r[3] and C.pink or VALUE }
				Draw.text(two and upper(r[2]) or a, right - padx, ry, o)
				if two then
					o.align, o.color = nil, LABEL
					Draw.text(a, right - most - padx, ry, o)
				end
			end
		end)
	end)
end

if UI then
	pcall(function()
		local Draw, Look = TX.Draw, UI.look
		local H = Look.hud
		local B = { pic = nil :: any, tries = 0, wait = 0.0, a = { alarm = 0.0, cctv = 0.0, drill = 0.0 } }
		local RIM, RED, GREY, WHITE = { 22, 20, 26, 0.95 }, { 150, 24, 34, 1 }, { 64, 62, 70, 1 }, { 255, 255, 255, 1 }
		local CELL = { alarm = 0, cctv = 1, drill = 2 }
		local WANT = { alarm = false, cctv = false, drill = false }
		local ORDER = { "drill", "cctv", "alarm" }
		local F1, F2, F3, F4 = { 0, 0, 0, 1 }, { 0, 0, 0, 1 }, { 0, 0, 0, 1 }, { 0, 0, 0, 1 }
		local BUV = { 0, 0, 0, 0 }
		local CHIP = { size = 12 / 0.7, face = "heavy", align = "center", capline = true, color = F4 }
		local function fade(o: { number }, c: { number }, a: number): { number }
			o[1], o[2], o[3], o[4] = c[1], c[2], c[3], (c[4] or 1) * a
			return o
		end
		local function pic(dt: number): any
			if B.pic or B.tries >= 5 then return B.pic end
			local g = (vise :: any).gameui
			if not (g and g.picture_load) then return nil end
			B.wait -= dt
			if B.wait > 0 then return nil end
			B.wait, B.tries = 1.0, B.tries + 1
			local ok, key, why = pcall(g.picture_load, "bhm_images/badges.png", "bhm_badges_2x2")
			if ok and type(key) == "string" then B.pic = { key = key, name = "bhm_badges_2x2" }
			elseif B.tries == 1 then log_("badges picture not loaded: " .. tostring(ok and why or key)) end
			return B.pic
		end
		UI.hud(function(dt: number)
			local st = STATUS.badges
			local want = WANT
			want.alarm = st ~= nil and st.alarm == true
			want.cctv = st ~= nil and st.cctv == true
			want.drill = st ~= nil and st.drill ~= nil
			local any = false
			for k, on in want do
				B.a[k] = math.clamp(B.a[k] + (on and 1 or -1) * (dt or 0) * 4, 0, 1)
				if B.a[k] > 0.01 then any = true end
			end
			local size, gap = 30, 6
			if not any or (UI.busy and UI.busy()) then STATUS.badge_h = 0 return end
			local p = pic(dt or 0)
			STATUS.badge_h = size + 12
			local x = Draw.width() - H.margin - size - (CFG.badge_dx or 0)
			local y = H.margin + H.panel_below + (CFG.badge_dy or 0)
			for _, k in ORDER do
				local a = B.a[k]
				if a > 0.01 then
					if st then B.charges, B.blocked = st.drill, st.blocked end -- garde le dernier nombre pendant que le badge s efface
					local charges = B.charges
					local disc = (k == "drill" and type(charges) == "number" and charges > 0 and not B.blocked) and GREY or RED
					Draw.shape("circle", x, y, size, size, fade(F1, RIM, a))
					Draw.shape("circle", x + 2, y + 2, size - 4, size - 4, fade(F2, disc, a))
					local gs = size * 0.78
					if p then
						local u, v = (CELL[k] % 2) / 2, (CELL[k] // 2) / 2
						BUV[1], BUV[2], BUV[3], BUV[4] = u, v, u + 0.5, v + 0.5
						Draw.image(p, x + (size - gs) / 2, y + (size - gs) / 2, gs, gs, fade(F3, WHITE, a), BUV)
					end
					if k == "drill" and type(charges) == "number" then
						local cs = 19
						local chx, chy = x + size - cs + 3, y + size - cs + 3
						Draw.shape("circle", chx, chy, cs, cs, fade(F1, RIM, a))
						Draw.shape("circle", chx + 1.5, chy + 1.5, cs - 3, cs - 3, fade(F3, WHITE, a))
						fade(F4, RIM, a)
						Draw.text(charges < 0 and "-" or tostring(charges), chx + cs / 2, chy + cs / 2 - 6, CHIP)
					end
					x -= (size + gap) * a
				end
			end
		end)
	end)
end

local PromptLib: any = nil
do
	local ok, m = pcall(require, "prompt_helpers")
	if ok and type(m) == "table" then PromptLib = m end
end
if not UI or not PromptLib then
	vise.log("[bhm] Perfect Heist needs VISE 0.9 or newer (its ui_kit / prompt_helpers scripts are missing) - not started.")
	return
end
local WP: { [string]: any } = {
	drill = { id = nil, vi = 0, text = "", want = false, failed = 0.0 },
	pc = { id = nil, vi = 0, text = "", want = false, failed = 0.0 },
	kit = { id = nil, vi = 0, text = "", want = false, failed = 0.0 },
	box = { id = nil, vi = 0, text = "", want = false, failed = 0.0, pos = nil :: any },
	buy = { id = nil, vi = 0, text = "", want = false, failed = 0.0 },
}
local DRILL_P = WP.drill
local function wp_drop(slot: string): ()
	local P = WP[slot]
	if P.id and PromptLib then pcall(PromptLib.remove, P.id) end
	P.id, P.vi, P.text = nil, 0, ""
end
local function world_prompt(slot: string, vi: number, spot: any, ahead: number, up: number, text: string, dt: number): boolean
	local P = WP[slot]
	text = TX.L(text)
	P.want = true
	if not PromptLib or not spot or not spot.z then return false end
	if P.id and (P.vi ~= vi or not PromptLib.exists(P.id)) then wp_drop(slot) end
	if not P.id then
		P.failed -= dt
		if P.failed > 0 then return false end
		local h = spot.h or 0.0
		local px, py = spot.x - math.sin(h) * ahead, spot.y + math.cos(h) * ahead
		local ok, id = pcall(PromptLib.at, px, py, spot.z + up, text)
		if ok and type(id) == "number" then
			P.id, P.vi, P.text = id, vi, text
		else
			P.failed = 2.0
			return false
		end
	elseif P.text ~= text then
		pcall(PromptLib.set_text, P.id, text)
		P.text = text
	end
	local ok, pressed = pcall(PromptLib.pressed, P.id)
	return ok and pressed == true
end
local function drill_prompt(vi: number, door: any, text: string, dt: number): boolean
	return world_prompt("drill", vi, door, 0.7, 0.35, text, dt)
end

local ACQ = { t = 0.0, len = 3.2, title = "", sub = "",
	m = { t = 0.0, len = 3.0, title = "", sub = "", warn = false } }
function ACQ.say(title: string, sub: string?, warn: boolean?): ()
	ACQ.m.title, ACQ.m.sub, ACQ.m.warn = TX.up(TX.L(title)), sub and TX.up(TX.L(sub)) or "", warn == true
	ACQ.m.len = 3.0
	ACQ.m.t = ACQ.m.len
end

local function toast(msg: string): ()
	log_(msg)
	if UI then
		local ok = pcall(function()
			if OBJ then OBJ:set(msg, 5) else OBJ = UI.objective(msg, { time = 5 }) end
		end)
		if ok then
			S.obj_t = 5.5
			return
		end
	end
	S.toast = msg
	S.toast_t = 4.0
end
function ACQ.tell(title: string, sub: string?, warn: boolean?, plain: string): ()
	if UI then
		log_(plain)
		ACQ.say(title, sub, warn)
	else
		toast(plain)
	end
end

local KIT = { drill = false, charges = 0, texted = false }
local KIT_T = 0.0
local SHOP = nil
local WALLET = 0x96F2DE61

local function save_kit(): ()
	pcall(vise.storage.set, "kit", KIT)
	if SHOP then pcall(vise.storage.set, "shop", SHOP) end
end

local function load_kit(): ()
	local ok, k = pcall(vise.storage.get, "kit")
	if ok and type(k) == "table" then
		KIT.drill = k.drill == true
		KIT.charges = tonumber(k.charges) or 0
		KIT.texted = k.texted == true
	end
	local ok2, sh = pcall(vise.storage.get, "shop")
	if ok2 and type(sh) == "table" and type(sh.x) == "number" then SHOP = sh end
	if SHOP == nil or SHOP.sign then SHOP = { x = -1220.53, y = 84.14, z = 1.06 } end
end

local UI_KEEP = 0.0
local function notice(title: string, text: string): ()
	local shown = false
	text = TX.L(text)
	if UI and TX.lang == "ru" and not TX.bad then -- les avis du jeu n ont pas forcement les lettres russes : notre bandeau
		ACQ.say(title, text)
		ACQ.m.len, ACQ.m.t = 7.0, 7.0
		UI_KEEP = 9.0
		return
	end
	if UI then
		local okn, id = pcall(UI.notify, text, { title = title, seconds = 8 })
		shown = okn and id ~= false and id ~= nil
		if shown then UI_KEEP = 9.0 end
	end
	if not shown and type(vise.gameui) == "table" then
		local ok, avail = pcall(vise.gameui.available)
		if ok and avail then
			local ok2, id = pcall(vise.gameui.notice, "tip", title, text, nil, 8)
			shown = ok2 and type(id) == "number"
		end
	end
	if not shown then
		S.toast = title .. ": " .. text
		S.toast_t = 8.0
	end
	log_(title .. ": " .. text)
end

local YAS = { take = nil :: any, buy = nil :: any, talk = nil :: any, greeted = false, list = nil :: any, pick = false, at_counter = false,
	packs = nil :: any, row = 1, was_up = true, was_down = true, still = 0 } -- row : ligne suivie dans la liste du jeu

local function money(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return "$" .. out
end

local function yas_say(line: string): ()
	line = TX.L(line)
	local sub = (vise :: any).subtitle
	if type(sub) == "table" and type(sub.show) == "function" then
		local ms = math.clamp(#line * 70, 3000, 9000)
		local ok, handle = pcall(sub.show, "Yasmani: " .. line, ms)
		if ok and type(handle) == "number" and handle ~= 0 then return end
		log_("native subtitle refused: " .. tostring(handle))
	else
		log_("Yasmani (no native subtitles in this VISE): " .. line)
	end
end

local function yas_give(): ()
	if KIT.drill then return end
	KIT.drill = true
	KIT.charges = KIT.charges + CFG.kit_gift_charges
	KIT.texted = true
	save_kit()
	if YAS.at_counter then
		YAS.pick = true
		return
	end
	yas_say("Tiens. La perceuse est a toi. Quand tu nauras plus de charges, reviens me voir.")
	pcall(function()
		local ped = nat(N.PLAYER_PED_ID)
		local px, py, pz = nat(N.GET_ENTITY_COORDS, ped, true)
		if type(px) == "number" and type(vise.audio) == "table" and type(vise.audio.play_at) == "function" then
			vise.audio.play_at("bhm_sounds/drill_start.wav", px, py, pz, { near = 2, far = 20, volume = 0.8 })
		end
	end)
	if UI then
		ACQ.title, ACQ.sub = TX.L("KIT DE PERCAGE OBTENU"), TX.F("PERCEUSE + %d CHARGES", CFG.kit_gift_charges)
		ACQ.t = ACQ.len
	else
		toast(string.format("Tu as obtenu la **perceuse de coffre-fort** et **%d charges**.", CFG.kit_gift_charges))
	end
end

local function yas_buy(i: number): ()
	local pack = CFG.charge_packs[i]
	if not pack then return end
	local n, price = pack[1], pack[2]
	-- par carte d abord (compte en banque), sinon en liquide
	local from, card = nil, false
	local cash = nat(N.ADD_CASH, WALLET, 0)
	local bank = CFG.pay_card and nat(N.ADD_CASH, 0x545AA73A, 0) or nil
	if type(bank) == "number" and bank >= price then from, card = 0x545AA73A, true
	elseif type(cash) == "number" and cash >= price then from = WALLET end
	if not from then
		if (type(cash) ~= "number" or cash < 0) and (type(bank) ~= "number" or bank < 0) then
			ACQ.tell("ACHAT IMPOSSIBLE", "Impossible de verifier ton argent", true, "Impossible de verifier ton argent.")
			return
		end
		yas_say(TX.F("Ca fait %s. Reviens quand tu auras largent.", money(price)))
		ACQ.tell("ARGENT INSUFFISANT", TX.F("%s necessaires", money(price)), true, "Argent insuffisant, carte et liquide : " .. money(price) .. " necessaires.")
		return
	end
	local after = nat(N.ADD_CASH, from, -price)
	if type(after) == "number" and after >= 0 then
		KIT.charges = KIT.charges + n
		save_kit()
		yas_say("Ravi de faire affaire avec toi.")
		ACQ.tell(TX.F("%d charges de percage achetees", n), TX.F(card and "Paye par carte - tu en possedes %d" or "Paye en liquide - tu en possedes %d", KIT.charges), false,
			string.format("%d charges achetees (%s, %s). Tu en possedes maintenant %d.", n, money(price), card and "carte" or "liquide", KIT.charges))
	else
		ACQ.tell("ACHAT IMPOSSIBLE", nil, true, "Lachat na pas abouti.")
	end
end

local function yas_shop_close(): ()
	if type(YAS.list) == "table" then pcall(YAS.list.close) end -- la liste du jeu
	if YAS.packs then
		for _, h in ipairs(YAS.packs) do pcall(function() h:hide() end) end
	end
	YAS.list = nil
end

-- la liste du jeu ne lit pas toutes les commandes qui deplacent la surbrillance a l ecran (Z S, stick...) : on pouvait
-- eclairer 8 charges et en acheter 2. Le mod suit donc la ligne lui meme, la remet a l ecran et achete celle-la.
function YAS.nav(up: boolean): boolean
	local arrow, key, dpad = up and "UP" or "DOWN", up and "Z" or "S", up and "DPAD_UP" or "DPAD_DOWN"
	local function key_on(k: string): boolean
		local ok, down = pcall(vise.input.is_down, k)
		return ok and down == true
	end
	if key_on(arrow) or key_on(key) or (up and key_on("W")) then return true end
	local okp, pad = pcall(vise.input.pad_is_down, dpad)
	if okp and pad == true then return true end
	local oka, ly = pcall(vise.input.pad_axis, "LY")
	if oka and type(ly) == "number" and ((up and ly > 0.6) or (not up and ly < -0.6)) then return true end
	local okc, ctl = pcall(vise.native.call, "PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0,
		vise.joaat(up and "INPUT_GAME_MENU_UP" or "INPUT_GAME_MENU_DOWN"))
	return okc and ctl == true
end

function YAS.follow(): ()
	if type(YAS.list) ~= "table" then return end
	local up, down = YAS.nav(true), YAS.nav(false)
	local n = #CFG.charge_packs + 1
	if up and not YAS.was_up then YAS.row = (YAS.row - 2) % n + 1 end
	if down and not YAS.was_down then YAS.row = YAS.row % n + 1 end
	YAS.was_up, YAS.was_down = up, down
	YAS.still = (up or down) and 0 or YAS.still + 1
end

-- boutons laches : la surbrillance du jeu revient sur la ligne suivie
function YAS.show(): ()
	if type(YAS.list) ~= "table" or YAS.still < 2 or YAS.still % 3 ~= 2 then return end
	pcall(vise.native.call, "HUD::_SET_ENTITY_LIST_MENU_HIGHLIGHT", "i32->", YAS.row - 1)
end

local function yas_game_list(): boolean
	local rows = {}
	for _, pk in ipairs(CFG.charge_packs) do
		rows[#rows + 1] = TX.F("%d charges de percage   %s", pk[1], money(pk[2]))
	end
	rows[#rows + 1] = TX.L("Quitter")
	local g = (vise :: any).gameui
	if type(g) == "table" and type(g.text_set) == "function" then
		local hashed, all = {}, true
		for i, words in ipairs(rows) do
			local hsh = vise.joaat("bhm_charge_row_" .. i)
			local okt, set = pcall(g.text_set, hsh, TX.up(words))
			if okt and set ~= false and set ~= nil then hashed[i] = hsh else all = false break end
		end
		if all then
			rows = hashed
		else
			log_("charges list: text_set refused - trying the label route")
		end
	end
	local ok, h, why = pcall(UI.list, {
		rows = rows,
		on_select = function(i: number)
			local row = YAS.row
			log_(string.format("liste de Yasmani : ligne %d choisie (la liste du jeu disait %d)", row, i))
			YAS.list = nil
			if row <= #CFG.charge_packs then yas_buy(row) end
		end,
		on_back = function() YAS.list = nil end,
	})
	if ok and h then
		YAS.list = h
		YAS.row, YAS.was_up, YAS.was_down, YAS.still = 1, true, true, 0
		return true
	end
	log_("charges list: the game's list did not open (" .. tostring(ok and why or h) .. ") - using the hint rows")
	return false
end

local function yas_open_list(): ()
	if not UI or YAS.list then return end
	if yas_game_list() then
		yas_say(TX.F("Quest-ce quil te faut ? Il te reste %d charge%s.", KIT.charges, KIT.charges == 1 and "" or "s"))
		return
	end
	local ok, err = pcall(function()
		if not YAS.packs then
			local keys, pads = { "1", "2", "3" }, { "A", "X", "Y" }
			local H = UI.look.hints
			local up = (H.cap_top or 991) - 220
			local gap = (H.cap or 30) + 40
			local n = math.min(3, #CFG.charge_packs)
			YAS.packs = {}
			for i = 1, n do
				local act = "bhm_pack" .. i
				UI.input.bind(act, { keys[i] }, { pads[i] }, keys[i], pads[i])
				local pk = CFG.charge_packs[i]
				YAS.packs[i] = UI.hold(act, TX.kit("%d charges de percage   %s", pk[1], money(pk[2])), {
					time = 0.5, block = true, cap_top = up - (n - i + 1) * gap,
					on_done = function()
						yas_shop_close()
						yas_buy(i)
					end,
				})
			end
			YAS.packs[n + 1] = UI.hold("back", TX.kit("Quitter"), { time = 0.3, block = true, cap_top = up, on_done = yas_shop_close })
		end
		for _, h in ipairs(YAS.packs) do
			h:show()
			h.progress, h.armed = 0, false
		end
	end)
	if not ok then
		log_("charges rows did not open: " .. tostring(err))
		ACQ.tell("La liste de Yasmani ne sest pas ouverte", nil, true, "La liste des charges de Yasmani ne sest pas ouverte (" .. tostring(err) .. ").")
		return
	end
	YAS.list = "packs"
	yas_say(TX.F("Quest-ce quil te faut ? Il te reste %d charge%s.", KIT.charges, KIT.charges == 1 and "" or "s"))
end

local function yas_tick(near: boolean, at_spot: boolean, buy_hold: boolean): ()
	if not UI then return end
	pcall(function()
		local up = (UI.look.hints.cap_top or 991) - 220
		YAS.take = YAS.take or UI.hold("extra", TX.kit("Recuperer le kit de percage"), { time = 1.0, on_done = yas_give, cap_top = up })
		YAS.buy = YAS.buy or UI.hold("extra", TX.kit("Acheter des charges de percage"), { time = 0.6, on_done = yas_open_list, cap_top = up })
		local want_take = near and at_spot and KIT.texted and not KIT.drill
		local want_buy = near and buy_hold and KIT.drill and YAS.list == nil and not YAS.pick and ACQ.t <= 0
		if want_take then YAS.take:show() else YAS.take:hide() end
		if want_buy then YAS.buy:show() else YAS.buy:hide() end
		if near and not YAS.greeted and KIT.texted then
			YAS.greeted = true
			yas_say(KIT.drill and "Encore toi. Besoin de nouvelles charges ?" or "Te voila. Jai quelque chose de special pour toi a larriere.")
		elseif not near then
			YAS.greeted = false
		end
		if not near and YAS.list == "packs" then yas_shop_close() end
	end)
end

local function player(): unknown
	local h = nat(N.PLAYER_PED_ID)
	if h ~= nil and vise.native.handle_valid(h) then return h end
	return nil
end

local SLOW = { t = 0.0, ptext_n = -999, ptext = "", jn = 0, jv = false,
	lines = {} :: { any }, badges = { alarm = false, cctv = false, drill = nil :: number? } }
local function is_jason(ped): boolean
	SLOW.jn -= 1
	if SLOW.jn > 0 then return SLOW.jv end
	SLOW.jn = 30
	local m = nat(N.GET_ENTITY_MODEL, ped)
	SLOW.jv = type(m) == "string" and string.upper(string.sub(m, 3)) == string.upper(string.sub(CFG.jason_model, 3))
	return SLOW.jv
end

local DOOR_KEYS = { "0x6019027016986FC1", "0xEE9320A659DC5F42", "0x88F8E77793317CE0", "0xAC811E2FB2108556" }

local LAST_HIT = nil
local DOOR_RAY_FLAGS: number? = nil

local function find_door(ped, door)
	local rad = type(door.h) == "number" and door.h or 0
	local fx, fy = -math.sin(rad), math.cos(rad)
	local sx, sy, sz = door.x, door.y, door.z + 0.5
	local ex, ey, ez = sx + fx * CFG.door_ray_length, sy + fy * CFG.door_ray_length, sz
	local flags = DOOR_RAY_FLAGS or 16
	local probe = nat(N.LOS_PROBE, sx, sy, sz, ex, ey, ez, flags, ped, 4)
	if type(probe) ~= "number" or probe == 0 then
		log_("door ray: no probe handle")
		return nil
	end
	local hit = buffer.create(64)
	local hpos = buffer.create(64)
	local hnorm = buffer.create(64)
	local hent = buffer.create(16)
	local status = nat(N.SHAPE_RESULT, probe, hit, hpos, hnorm, hent, false)
	local did = buffer.readi32(hit, 0)
	local ent = buffer.tostring(hent)
	log_(string.format("door ray flags=" .. tostring(flags) .. ": status=%s hit=%d at (%.2f, %.2f, %.2f) entity_valid=%s",
		tostring(status), did, buffer.readf32(hpos, 0), buffer.readf32(hpos, 4), buffer.readf32(hpos, 8),
		tostring(vise.native.handle_valid(ent))))
	LAST_HIT = { buffer.readf32(hpos, 0), buffer.readf32(hpos, 4), buffer.readf32(hpos, 8) }
	if did ~= 0 and vise.native.handle_valid(ent) then
		local model = nat(N.GET_ENTITY_MODEL, ent)
		log_("door ray: hit entity model " .. tostring(model))
		return ent, model
	end
	return nil
end

local function aim_ray(ped)
	local cx, cy, cz = nat(N.CAM_COORD)
	local rx, _, rz = nat(N.CAM_ROT, 2)
	if type(cx) ~= "number" or type(rx) ~= "number" then return nil end
	if math.abs(rx) > 6.3 or math.abs(rz) > 6.3 then rx, rz = math.rad(rx), math.rad(rz) end
	local dx, dy, dz = -math.sin(rz) * math.cos(rx), math.cos(rz) * math.cos(rx), math.sin(rx)
	local probe = nat(N.LOS_PROBE, cx, cy, cz, cx + dx * 40, cy + dy * 40, cz + dz * 40, -1, ped, 4)
	if type(probe) ~= "number" or probe == 0 then return nil end
	local hit, hpos, hnorm, hent = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(16)
	nat(N.SHAPE_RESULT, probe, hit, hpos, hnorm, hent, false)
	if buffer.readi32(hit, 0) == 0 then return nil end
	local pos = { x = buffer.readf32(hpos, 0), y = buffer.readf32(hpos, 4), z = buffer.readf32(hpos, 8) }
	local ent = buffer.tostring(hent)
	local model = vise.native.handle_valid(ent) and nat(N.GET_ENTITY_MODEL, ent) or nil
	return model, pos, ent
end

-- petits casiers : quand Lucia en ouvre un vide, une chance d y trouver du vrai butin (liasse, parfois des pierres)
SLOW.FILL = { q = {} :: { any }, spots = {} :: { any }, made = {} :: { any }, asked = false,
	wall = "0xAC811E2FB2108556", boxes = { "0xE4A78CEC641A1112", "0xA46BCC5B8CC063F4" },
	cash = "0xCD618C56171950A2", gems = "0x69C287D1C3AEC28E",
	-- butin que le jeu peut deja avoir mis : ces casiers-la, on n y touche pas
	loot = { 
		"0xC7C9683ED955DFAE", "0x30310B5AE0CB1AA4", "0xC5A418B61A19EE87", "0xD9D20D66C1F566C0", "0xD3D3CFCA17D54A6D", "0x7C2A6834E8126EBC",
		"0xCFC2061A2F863A6C", "0x04AEB13B59C6E82E", "0x5BB1AE42914D08D8", "0x431D7D57B87B378B", "0x2575665343C693A1", "0x027F7D402D6E72C6",
		"0x511584C421A8E33D", "0xABBC0CD7075A8806", "0x1C98EAD6BDF2E1C0", "0x157AF4612453B94D", "0xE80FA4F45C021B76", "0x5470C83CD5D34AB5",
		"0xEFFFD54F1D2716A5", "0x87404901322AE615", "0xB8F7F201163058E3", "0x02F0A54EDC3001D2", "0xA696888355E27D7A", "0x835467D409DEC45F",
		"0xA52EB6EE3D6D2989", "0x4AC0C875D0CA22B7", "0x6AEB78E1D02E5460", "0x7B6FEE9FCA26241B", "0x8670CFF00E6A21A2", "0x12607DC663ABA62B",
		"0x553E0B96439B7133", "0xA58F01EEDEA115E1", "0x36B249628227C613", "0xC8EBED70ABE6C7A3", "0x6E0051F4509277B7", "0x96CBFC2474941578",
		"0xBDC9610CA967B2BB", "0xCD618C56171950A2", "0xBD2A16E130122F21", "0x12ED3C80EFE31982", "0xDFBAD4AE3DE8D159", "0xC245A457A083B27E",
		"0xD272163847A7E566", "0x700A7B9C80F38305", "0x016D1AEB8A3E48D9", "0xE9B93D92C153ECB5", "0x3599C138B724163D", "0xC02B1330023C3C80",
		"0x33812FEADA58AB2F", "0xCBB396010E97BBD7", "0x53F5C08B01E85891", "0x9DD354F039C69EC7", "0xDDDCF9C971EFC8D6", "0x43D7F2A355812703",
		"0x99B4D5245434442A", "0x984F3DE9F93EE2CD", "0x4622341466E1FC28", "0x6CE1C77FC589BB0A", "0xAB291F1A62BEA86E", "0xB70B0947AD626E7B",
		"0xFD9524DB2F9E8205", "0x4BE895B7477AA36D", "0xDB571EC1D236377B", "0x6617D8869E9FB710", "0x69C287D1C3AEC28E", "0xEDE127ABF12E9D32",
		"0x829A6A27DD16B256", "0xEAC5CEF31D1D305D", "0x61BB9BF638014684", "0xC6A6113C2A8959A1", "0xAC5D0B28C1F6FA64", "0x45075705CC9B5130",
		"0x74EFFD6EDC188807", "0xE469D8051CD462C4", "0xF1F19320D4AE81EE", "0xB1DD460FE6E62BEF", "0xFA161DCB900A9258", "0xC8BBEB480E43AB44",
		"0x948126A18D535287", "0x6B8A49D58760F47B", "0x874395619D7154EA", "0x65D943A461954265", "0xCD54D8DFD62038EC", "0x5C326CD71A2E708D",
		"0xE6CF196F34C8891E", "0xE3827BCEDEDAF9E6", "0x62A5397F8EF19F47", "0xFEB687F05F668B2D", "0x3ACB277CF79A37B2", "0x39C1F616D04E11E6",
		"0xEC2CD56AA352595B", "0xC2AF22DA1DFBF013", "0xC25BCF927B3C3022", "0xE8F3AE49843C38A3", "0x2DA4072112343E0F", "0xAE5B79177A968498",
		"0x4C2D6B9B0289C890", "0x0B3602A3CBB4B3C7", "0xBFBE1F3F93A833CE", "0xFF8B3E411C1167FA", "0xC96D64D0BC1F5C56", "0x213AA1F7B0845B0B",
		"0x4A543B4CBC6C0C83", "0x7D70BEC5A5387907", "0xDE13AF301EE7E397", "0x411529DFA70F0826", "0x2BB078243368D79B", "0x9BC373C8FACDF075",
		"0x1C2DD82D1452E9FB", "0x925FE2D690EE519F", "0xC14E0D0278ACCDA4", "0x95AF6A8E855DF338", "0x6035749AC4139137", "0x41054BB62A72C184",
		"0x7C5A02ED6570C399", "0x1E9400161524EE6D", "0x1C855826A2F5AFD2", "0xAC1E7338AB198C8E", "0xE26DFC73F93B57C0", "0x2404839A23947A30",
		"0x9BCBE90817360D1A", "0x236919E55A2F6956", "0x30F7B02D4308A168", "0x98D776DCAB6FE0ED", "0x9AFAF447BC1C96CE", "0xFBE7A0A7D75D8BCB",
		"0xFBC74DA20F40423A", "0x6BE6672496CB1ADA", "0xEDF226BDECAD13E9", "0x9DC39A3EE8BFF591", "0x7028CDB93BB82548", "0xEE2D64A931532A79",
		"0xAC0D7BEF9C9804C7", "0x3262AF799F4256B0", "0x780D34CA17DD268C", "0xCED5A017FA6A2C9F", "0x9BDEAD2FDBB494AB", "0x52D38534A0CBDA9D",
		"0x87158C198ED5847D", "0xB8332A1FE58BBBE5", "0xF638699B0D21B98E", "0x767D8C9098EBA3AE", "0x0B27F31D60A35201", "0x8BC412577E254F4D",
		"0x3CD0FB9012983D63", "0x573170C776ED1B37", "0x2695DBAD08642C13", "0xCD9EBF3EB5AFC126", "0x3599B79B4F0E2AB1", "0xF1245EA5F5417FCB",
		"0xABAA2C79CB0F5EDC", "0xABAA27E4E327F32C", "0x74755A92DD1AF8E8", "0xA518D6DC1179B9BE", "0xBB5ED1E0C1B81E14", "0x9299CB3BAF0623E0",
		"0x10971A2D91887CE8", "0xECB750FA16E48A15", "0xCA3D1140C610471F", "0x80939A7D642026F0", "0xCF401F1574C4DCCC", "0xEA25E4FF5818FB02",
		"0x6015259DC161C3B1", "0x381ABB59DEFECB36", "0xDEBC49E32D51FEA7", "0x81D1446432C248DA", "0x15139100C3264604", "0xA9D07EFF4C8C2BD3",
		"0xFBD6767189E79FD7", "0xCC49653CA89E7856", "0x0C8BD86BA2414B35", "0x6ECA459002E6AB17", "0xB133DD68681E47E6", "0x00F9A4E7D615EFAB",
		"0x52A8146D048E377F", "0x3678CF35C3A425B8", "0x6C00709E9E7EA450", "0xE0E79A942FE47901", "0xEB20CCF9E20A45E8", "0x487BEFFAF4956610",
		"0x02EE69B8D83DC9AD", "0xEAE8E3A3756BD62E", "0x416271DB8B6E1F37", "0x5ED0DE1F61F75D51", "0xA6F23023D0252F8E", "0xAF67CE8A6A4FDB04",
		"0xC1E86424F1CECDCB", "0xB3378AB85DE9E166", "0xB2C19A7049F9C5AB", "0x50FFEDFD1E072396", "0xF13972907929244D", "0xF40688934D08F508",
		"0x8F60140FF705A341", "0xFAC30A996732A3F1", "0xC278E526D92A4F0C", "0xEAC83181A182AAAE", "0x469760037144CCB4", "0x482B36F9313E2381",
		"0x32A76E4D3DC29C0E", "0xBB57A5ECE4B7BDC1", "0xA72C773CC75195F6", "0xEC04EA63BEC22302", "0x47F147C481712832", "0x44E32B2C09F77DEE",
		"0x9A4384230EBB2B11", "0x3AF8F7FDB4624662", "0xB5830C0B19B19B15", "0x31A39E901CF8A1E0", "0x3D4E6BAB298C4404", "0x6400BAAC1F0E6FCC",
		"0xDF1B1A0786278C9C", "0xE8FDDEEB91AE4AF3", "0x6141F469A30D7A68", "0xD39A6963F2650FB5", "0xE21E936483AAA52E", "0x7475CF12A70F63A0",
		"0xBD1A9B240250278D", "0x550AFCF066DFCD33", "0xB99790C7B0BD7BE9", "0x7795F744C7EA9EAB", "0x1B5C3BB49E81530B", "0x5C9FFF05286B9054",
		"0x5028F5B83E364D18", "0x6B58CA7138F6819A", "0x7A14F2F38548AEB7", "0x6B9EF4A0594238CC", "0x4D59533840BD4C6D", "0x6F30E2D2D291506E",
		"0xCD86B441BF06884A", "0x7DAF62A15C4762F4", "0x89BFA0CC9F8FEE26", "0xE021D46233012D51", "0x19B6868FF30B2A5C", "0x38D594D67231B5E3",
		"0xBE5DF6901672317A", "0x892FA7F8E9AF9CA9", "0xBEE66D3D1E04FBD2", "0x2ED3EE33ED341BB8", "0x0A72316A154ED3DC", "0x0BFF230EA48D183A",
		"0x75E5091F00937DAB", "0x9B3B085FA81A1E2C", "0xEF0E41BF77FF0880", "0xF39C66B122D440B1", "0x0F9AD4AE26839A80", "0x88D08EC933D1A04C",
		"0x43B79C4FE23EC459", "0xA3C3545CDECDAA3C", "0x01562FD6ACE829C9", "0xE2DE160ED8CD10C7", "0xA1D4316986F67948", "0x3C9505901757566A",
		"0x3CE38E8B9614E598", "0x5F99F9E7ED86C391", "0xDC7CE92A3A44B3DE", "0x2035B2DB76704308", "0xD7A291FA6F10405B", "0x9D2F2608BEE30465",
		"0x4F90BA394C93F049", "0x1BA065CABD498193", "0xD2CC05B1FD0C4990", "0xDB074155EC59BB12", "0x084A601BAD8B21BA", "0x684E9E02C2D3DADF",
		"0x65DD0D4A9217254B", "0xFAD3AA4D58CAA593", "0x66F7326C4DA64C21", "0x1CF5FF086CF6A253", "0x27D177B62588F5C5", "0xF3A314AE974B8C75",
	 } }
function SLOW.fill_clear(): ()
	for _, o in ipairs(SLOW.FILL.made) do
		if o.ent and vise.native.handle_valid(o.ent) and nat(N.ENTITY_EXISTS, o.ent) == true then nat(N.DELETE_OBJECT, buffer.fromstring(o.ent)) end
	end
	SLOW.FILL.q, SLOW.FILL.spots, SLOW.FILL.made = {}, {}, {}
end
function SLOW.fill_near(p: any, r: number, key: string): any
	local e = nat(N.CLOSEST_OBJ, p.x, p.y, p.z, r, key, "0x0000000000000000", false)
		or nat(N.CLOSEST_OBJ, p.x, p.y, p.z, r, key, "0x0000000000000000", true)
	return e and vise.native.handle_valid(e) and e or nil
end
-- une balle dans le mur de casiers : on regarde un peu apres, le temps que le casier s ouvre
function SLOW.fill_shot(p: any): ()
	local F = SLOW.FILL
	if #F.q < 20 then F.q[#F.q + 1] = { x = p.x, y = p.y, z = p.z, t = 1.0, tries = 0 } end
	if not F.asked then
		F.asked = true
		nat(N.REQ_MODEL, F.cash, false)
		nat(N.REQ_MODEL, F.gems, false)
	end
end
-- un rayon de Lucia vers l impact : une fois le casier ouvert, il touche le casier et plus le mur
function SLOW.fill_ray(ped, q: any, x: number, y: number, z: number): (string?, any, any)
	local dx, dy, dz = q.x - x, q.y - y, q.z - (z + 0.5)
	local k = 1 + 0.4 / math.max(0.3, math.sqrt(dx * dx + dy * dy + dz * dz))
	local probe = nat(N.LOS_PROBE, x, y, z + 0.5, x + dx * k, y + dy * k, z + 0.5 + dz * k, -1, ped, 4)
	if type(probe) ~= "number" or probe == 0 then return nil, nil, nil end
	local hit, hpos, hnorm, hent = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(16)
	nat(N.SHAPE_RESULT, probe, hit, hpos, hnorm, hent, false)
	local e = buffer.tostring(hent)
	if buffer.readi32(hit, 0) == 0 or not vise.native.handle_valid(e) then return nil, nil, nil end
	local m = nat(N.GET_ENTITY_MODEL, e)
	return type(m) == "string" and "0x" .. string.upper(string.sub(m, 3)) or nil,
		{ x = buffer.readf32(hpos, 0), y = buffer.readf32(hpos, 4), z = buffer.readf32(hpos, 8) }, e
end
function SLOW.fill_open(ped, q: any, x: number, y: number, z: number): boolean
	local F = SLOW.FILL
	if not q.at then
		-- la petite porte pivote : apres un tir, le rayon touche soit elle, soit le fond du trou (qui fait partie du mur)
		local m, at, e = SLOW.fill_ray(ped, q, x, y, z)
		for _, k in ipairs(F.loot) do
			if k == m then log_("locker: already full, seen " .. k) return true end
		end
		local box = m == F.boxes[1] or m == F.boxes[2]
		if not at or (m ~= F.wall and not box) then -- Lucia ou un meuble gene : on reessaie
			q.tries += 1
			q.t = 0.5
			if q.tries >= 8 then log_("locker: view blocked by " .. tostring(m)) return true end
			return false
		end
		for _, s in ipairs(F.spots) do
			if dist(s.x, s.y, s.z, q.x, q.y, q.z) < 0.2 then return true end -- deja traite
		end
		F.spots[#F.spots + 1] = q
		local deep = dist(q.x, q.y, q.z, at.x, at.y, at.z)
		q.at = { x = q.x, y = q.y, z = q.z }
		q.hole = m == F.wall and deep > 0.08 and deep < 0.8 and { x = at.x, y = at.y, z = at.z } or nil
		log_(string.format("locker %d: ray hits %s, %.2f m behind the shot", #F.spots, box and "its door" or "the wall", deep))
	end
	local at = q.at
	local where = string.format("shot (%.2f, %.2f, %.2f)", q.x, q.y, q.z)
	local from = q.k or 1
	for i = from, math.min(#F.loot, from + 44) do -- 45 modeles par image, pour ne pas faire ramer le jeu
		local k = F.loot[i]
		if nat(N.OBJ_EXISTS, at.x, at.y, at.z, 0.25, k, false) == true then
			log_("locker: already full, " .. k .. ", " .. where)
			return true
		end
	end
	q.k = from + 45
	if q.k <= #F.loot then return false end
	if q.roll == nil then q.roll, q.gems = math.random() < CFG.locker_fill, math.random() < CFG.locker_gems end
	if #F.made >= CFG.locker_max then log_("locker: enough loot for this vault") return true end
	if not q.roll then log_("locker: stays empty, " .. where) return true end
	local gems = q.gems
	local key = gems and F.gems or F.cash
	if nat(N.MODEL_LOADED, key) ~= true then log_("locker: model not loaded yet") q.t = 0.5 q.tries += 1 return q.tries >= 8 end
	-- entre le casier et Lucia, juste au bord : s il ne tient pas, il tombe a ses pieds
	local dx, dy = x - at.x, y - at.y
	local d = math.max(0.1, math.sqrt(dx * dx + dy * dy))
	local o = { x = at.x + dx / d * 0.15, y = at.y + dy / d * 0.15, z = at.z + 0.05, key = key, t = 0.3, n = 0 } :: any
	if q.hole then o.x, o.y, o.z = (at.x + q.hole.x) / 2, (at.y + q.hole.y) / 2, at.z end -- dans le trou
	local ok = nat(N.CREATE_OBJECT, key, o.x, o.y, o.z, false) == 1
	log_("locker: " .. (gems and "gems" or "cash") .. " created=" .. tostring(ok) .. ", " .. where)
	if ok then F.made[#F.made + 1] = o end
	return true
end
function SLOW.fill_tick(ped, x: number, y: number, z: number, dt: number): ()
	local F = SLOW.FILL
	for i = #F.q, 1, -1 do
		local q = F.q[i]
		q.t -= dt
		if q.t <= 0 and SLOW.fill_open(ped, q, x, y, z) then table.remove(F.q, i) end
	end
	for _, o in ipairs(F.made) do -- ou l objet s est pose, puis s il a ete ramasse
		if not o.done then
			o.t -= dt
			if o.t <= 0 then
				o.t = 1.0
				if not o.ent then
					o.ent = SLOW.fill_near(o, 0.8, o.key)
					o.n += 1
					if not o.ent and o.n >= 5 then o.done = true log_("locker: object not found") end
				elseif not vise.native.handle_valid(o.ent) or nat(N.ENTITY_EXISTS, o.ent) ~= true then
					o.ent, o.done = nil, true
					log_("locker: object taken")
				elseif not o.told then
					o.told = true
					local ex, ey, ez = nat(N.GET_ENTITY_COORDS, o.ent, true)
					if type(ex) == "number" then log_(string.format("locker: object asked (%.2f, %.2f, %.2f), rests at (%.2f, %.2f, %.2f)", o.x, o.y, o.z, ex, ey, ez)) end
				end
			end
		end
	end
end

local OPENED = {}
-- la porte du coffre se referme quand tu as quitte la banque : sinon on revient se servir sans percer
function SLOW.shut(vi: number): ()
	for _, r in ipairs(OPENED) do
		if r.vault == VAULTS[vi] then
			if r.door_id then
				r.sign = 0 -- ce qui tenait la porte ouverte la tient maintenant fermee
				nat(N.DOOR_SET_RATIO, r.door_id, 0.0, false, 2)
			elseif r.hold then
				r.hold = nil
				nat(N.SET_ROT, r.ent, r.rot[1], r.rot[2], r.rot[3], 2, true)
				nat(N.SET_COLLISION, r.ent, true, true, true)
			elseif r.hidden then
				nat(N.SET_VISIBLE, r.ent, true)
				nat(N.SET_COLLISION, r.ent, true, true, true)
			end
			r.vault, r.shut_for = nil, r.vault
			log_("vault " .. vi .. ": door shut again")
			SLOW.fill_clear() -- le butin non ramasse ne reste pas pour la prochaine fois
		end
	end
end

local function load_vault_interior(v): ()
	local ix, iy, iz
	if v.inside then
		ix, iy, iz = v.inside.x, v.inside.y, v.inside.z
	else
		local rad = type(v.door.h) == "number" and v.door.h or 0
		ix, iy, iz = v.door.x - math.sin(rad) * 3.0, v.door.y + math.cos(rad) * 3.0, v.door.z
	end
	local int = nat(N.INTERIOR_AT, ix, iy, iz)
	log_(string.format("vault interior at (%.1f, %.1f, %.1f) = %s", ix, iy, iz, tostring(int)))
	if type(int) ~= "number" or int == 0 then return end
	nat(N.PIN_INTERIOR, int)
	for t = 1, 90 do
		if nat(N.INTERIOR_READY, int) == true then
			log_("vault interior ready after " .. t .. " tick(s)")
			return
		end
		vise.wait(0)
	end
	log_("vault interior not ready after 90 ticks")
end

local function find_door_by_model(door)
	for i = 1, #DOOR_KEYS do
		local k = DOOR_KEYS[i]
		if nat(N.OBJ_EXISTS, door.x, door.y, door.z, 5.0, k, false) == true then
			local ent = nat(N.CLOSEST_OBJ, door.x, door.y, door.z, 5.0, k, "0x0000000000000000", false)
			log_("door by model " .. k .. ": present, handle_valid=" .. tostring(ent ~= nil and vise.native.handle_valid(ent)))
			if ent ~= nil and vise.native.handle_valid(ent) then return ent, k end
		end
	end
	return nil
end

local function find_server(ped, v)
	if not v.server then return nil end
	DOOR_RAY_FLAGS = -1
	local ent = find_door(ped, v.server)
	DOOR_RAY_FLAGS = nil
	return ent
end

local SWING_DEFAULT = -1
local DOOR_KEEP_T = 0

local function open_door(ped, door, v): boolean
	local sign = (v and v.swing) or SWING_DEFAULT
	DOOR_RAY_FLAGS = -1
	local ent, model = find_door(ped, door)
	DOOR_RAY_FLAGS = nil
	if not ent then
		if v then load_vault_interior(v) end
		ent, model = find_door_by_model(door)
	end
	if not ent then
		ACQ.tell("Porte du coffre-fort introuvable", "Devant lemplacement de la porte", true, "Impossible de trouver la porte du coffre-fort a lemplacement indique.")
		return false
	end
	local rx, ry, rz = nat(N.GET_ROT, ent, 2)
	if type(rx) ~= "number" then rx, ry, rz = 0.0, 0.0, 0.0 end
	local rec = { ent = ent, rot = { rx, ry, rz }, hidden = false }
	for j = #OPENED, 1, -1 do
		if v and OPENED[j].shut_for == v then table.remove(OPENED, j) end -- ne pas la refermer pendant qu on l ouvre
	end
	OPENED[#OPENED + 1] = rec

	if CFG.door_system then
		local id = nat(N.DOOR_FROM_ENTITY, ent)
		if type(id) == "string" and id ~= "0x0000000000000000" and id ~= "0" then
			nat(N.DOOR_FLAGS, id, true, 1, 0, 0)
			vise.wait(0)
			vise.wait(0)
			local r0 = nat(N.DOOR_GET_RATIO, id)
			if type(r0) ~= "number" then r0 = 0.0 end
			nat(N.DOOR_SET_RATIO, id, sign * 1.0, false, 2)
			local moved_ds, r = false, r0
			for _ = 1, 240 do
				vise.wait(0)
				local rr = nat(N.DOOR_GET_RATIO, id)
				if type(rr) == "number" then r = rr end
				if math.abs(r - r0) > 0.02 then moved_ds = true break end
			end
			log_(string.format("door system: id %s ratio %.2f -> %.2f (target %.0f) moved=%s", id, r0, r, sign, tostring(moved_ds)))
			if moved_ds then
				rec.door_id = id
				rec.sign = sign
				rec.vault = v
				return true
			end
			nat(N.DOOR_SET_RATIO, id, r0, false, 2)
		else
			log_("door system: no door id for this entity (" .. tostring(id) .. ")")
		end
	end

	log_(string.format("door swing: by hand, yaw %.1f, model %s", rz, tostring(model)))
	if CFG.door_hold_open then
		rec.hold = { rx, ry, rz }
		rec.target = rz + sign * (CFG.rot_radians and math.rad(CFG.door_swing_deg) or CFG.door_swing_deg)
		rec.base = rz
		rec.vault = v
		nat(N.SET_COLLISION, ent, false, false, false)
		log_("door: holding it open by re-applying the rotation every tick (test)")
		return true
	end
	if CFG.door_hide_fallback then
		nat(N.SET_COLLISION, ent, false, false, false)
		nat(N.SET_VISIBLE, ent, false)
		rec.hidden, rec.vault = true, v
		log_("door: swing did not stick - hidden and collision off")
	end
	return true
end

local DRILL_DICT = "scripted@contact_interaction@ci_up_hcrbpr@ig1_safe_cracking"
local DRILL_CLIPS = { "drill_loop_lucia", "drill_use_idle_lucia", "drill_base_idle_lucia" }
local DRILL_ENTER = "drill_enter_lucia"
local DRILL_EXIT = "drill_exit_lucia"

local function j32(str: string): number
	local h = vise.joaat(str)
	if h < 0 then h = h + 4294967296 end
	return h
end

local ANIM_VARIANTS = {
	{ name = "loop", dur = -1, flags = 1 },
	{ name = "hold", dur = -1, flags = 2 },
}
local ANIM_BLEND = 0.25

local function anim_params(dict: number, clip: number, var): buffer
	local p = buffer.create(0x200)
	buffer.writeu32(p, 0x08, dict)
	buffer.writeu32(p, 0x0C, clip)
	buffer.writef32(p, 0x10, 0.0)
	buffer.writef32(p, 0x14, 1.0)
	buffer.writef32(p, 0x18, 1.0)
	buffer.writef32(p, 0x20, ANIM_BLEND)
	buffer.writef32(p, 0x24, ANIM_BLEND)
	buffer.writei32(p, 0x28, var.dur)
	buffer.writeu32(p, 0x38, var.flags)
	buffer.writef32(p, 0x50, ANIM_BLEND)
	return p
end

local ANIM_STATE = { playing = false, tried = false, clip = "" }

local function play_drill_anim(ped): boolean
	ANIM_STATE.playing = false
	if not CFG.drill_anim then return false end
	local dh = j32(DRILL_DICT)
	nat(N.REQ_ANIM_DICT, dh)
	local loaded = false
	for _ = 1, 120 do
		if nat(N.ANIM_DICT_LOADED, dh) == true then loaded = true break end
		vise.wait(0)
	end
	if not loaded then
		log_("drill anim: dict did not load")
		return false
	end
	local order = {}
	local ok, saved = pcall(vise.storage.get, "anim_variant3")
	if ok and type(saved) == "string" then
		for _, var in ipairs(ANIM_VARIANTS) do if var.name == saved then order[#order + 1] = var end end
	end
	if ANIM_STATE.tried and #order == 0 then return false end
	if #order == 0 then order = ANIM_VARIANTS end
	local eh = j32(DRILL_ENTER)
	nat(N.PLAY_SCRIPTED_ANIM, ped, anim_params(dh, eh, { name = "enter", dur = -1, flags = 2 }))
	for _ = 1, 12 do vise.wait(0) end
	local entered = nat(N.IS_PLAYING_ANIM, ped, dh, eh, 3) == true
	log_("drill anim: " .. DRILL_ENTER .. " playing=" .. tostring(entered))
	if entered then for _ = 1, 90 do vise.wait(0) end end
	for _, clip in ipairs(DRILL_CLIPS) do
		local chash = j32(clip)
		for _, var in ipairs(order) do
			nat(N.PLAY_SCRIPTED_ANIM, ped, anim_params(dh, chash, var))
			for _ = 1, 12 do vise.wait(0) end
			if nat(N.IS_PLAYING_ANIM, ped, dh, chash, 3) == true then
				log_("drill anim: " .. clip .. " playing (variant " .. var.name .. ")")
				pcall(vise.storage.set, "anim_variant3", var.name)
				ANIM_STATE.playing = true
				ANIM_STATE.clip = clip
				ANIM_STATE.heading = nat(N.GET_ENTITY_HEADING, ped)
				return true
			end
		end
		log_("drill anim: " .. clip .. " did not play")
	end
	ANIM_STATE.tried = true
	return false
end

local DRILL_PROP_KEY = "0x608107FCED69F20E"
local DRILL_PROP_CLIP = "drill_loop_drill"
local PROP = { ent = nil, at = nil }
local ANCHOR = nil
local function anchor_offset(side: number, fwd: number, up: number): (number, number, number)
	local a = ANCHOR :: any
	local fx, fy = -math.sin(a.h), math.cos(a.h)
	local rx, ry = math.cos(a.h), math.sin(a.h)
	return a.x + rx * side + fx * fwd, a.y + ry * side + fy * fwd, a.z + up
end

local ROT_DEG: boolean? = nil
do
	local ok, u = pcall(vise.storage.get, "rot_unit")
	if ok and u == "deg" then ROT_DEG = true else ROT_DEG = false end
end
local function apply_drill_rot(h, ped_heading: number): ()
	local yaw = ped_heading + math.rad(CFG.drill_yaw)
	nat(N.SET_ENTITY_HEADING, h, yaw)
	if CFG.drill_pitch == 0 and CFG.drill_roll == 0 then return end
	if ROT_DEG == nil then
		vise.wait(0)
		local _, _, rz0 = nat(N.GET_ROT, h, 2)
		local yd = math.deg(yaw)
		if type(rz0) == "number" then
			local dd = (rz0 - yd) % 360
			if math.abs(rz0) > 6.3 or ((dd < 2 or dd > 358) and math.abs(yd) > 20) then
				ROT_DEG = true
			elseif math.abs(math.abs((rz0 - yaw + math.pi) % (2 * math.pi) - math.pi)) < 0.03 and math.abs(yaw) > 0.4 then
				ROT_DEG = false
			end
			if ROT_DEG ~= nil then
				pcall(vise.storage.set, "rot_unit", ROT_DEG and "deg" or "rad")
				log_("drill rotation unit: " .. (ROT_DEG and "degrees" or "radians"))
			end
		end
	end
	local degrees = ROT_DEG ~= false
	local rz = degrees and math.deg(yaw) or yaw
	local pt, rl = CFG.drill_pitch, CFG.drill_roll
	if not degrees then pt, rl = math.rad(pt), math.rad(rl) end
	pcall(vise.native.call, N.SET_ROT[1], N.SET_ROT[2], h, pt, rl, rz, 2, true)
end

local function spawn_drill_prop(ped): ()
	if not CFG.drill_prop then return end
	LOGN = 0
	local okr, res = pcall(vise.native.resolve, "VISE::_CREATE_OBJECT")
	if not okr or not res then
		log_("drill prop: VISE::_CREATE_OBJECT not available (VISE older than 0.5.2)")
		return
	end
	do
		local ax, ay, az = nat(N.GET_ENTITY_COORDS, ped, true)
		if type(ax) ~= "number" then return end
		local hh = ANCHOR and ANCHOR.h or (nat(N.GET_ENTITY_HEADING, ped) or 0.0)
		ANCHOR = { x = ax, y = ay, z = az, h = hh }
	end
	local px, py, pz = anchor_offset(CFG.drill_side, CFG.drill_fwd, CFG.drill_up)
	local ox, oy, oz = ANCHOR.x, ANCHOR.y, ANCHOR.z
	do
		LAST_HIT = nil
		DOOR_RAY_FLAGS = -1
		find_door(ped, { x = ox, y = oy, z = oz, h = ANCHOR.h })
		DOOR_RAY_FLAGS = nil
		local hp = LAST_HIT
		if hp and (hp[1] ~= 0 or hp[2] ~= 0) then
			local dx, dy = hp[1] - ox, hp[2] - oy
			local d = math.sqrt(dx * dx + dy * dy)
			if d > 0.1 and d < 2.5 then
				px, py = hp[1] - dx / d * CFG.drill_gap, hp[2] - dy / d * CFG.drill_gap
				if CFG.kneel_dist and math.abs(d - CFG.kneel_dist) > 0.15 then
					local kx, ky = hp[1] - dx / d * CFG.kneel_dist, hp[2] - dy / d * CFG.kneel_dist
					nat(N.SET_COORDS, ped, kx, ky, oz, false, false, false, 0.0)
					nat(N.SET_ENTITY_HEADING, ped, ANCHOR.h)
					ANCHOR.x, ANCHOR.y = kx, ky
					if ANIM_STATE.playing and ANIM_STATE.clip ~= "" then
						nat(N.PLAY_SCRIPTED_ANIM, ped, anim_params(j32(DRILL_DICT), j32(ANIM_STATE.clip), { name = "loop", dur = -1, flags = 1 }))
					end
					log_(string.format("kneel: moved from %.2f to %.2f m", d, CFG.kneel_dist))
				end
				px, py = px + math.cos(ANCHOR.h) * CFG.drill_side, py + math.sin(ANCHOR.h) * CFG.drill_side
				log_(string.format("drill prop: surface %.2f m ahead", d))
			end
		end
	end
	if nat(N.CREATE_OBJECT, DRILL_PROP_KEY, px, py, pz, false) ~= 1 then
		log_("drill prop: spawn request refused")
		return
	end
	for _ = 1, 180 do
		vise.wait(0)
		local h = nat(N.CLOSEST_OBJ, px, py, pz, 0.3, DRILL_PROP_KEY, "0x0000000000000000", true)
			or nat(N.CLOSEST_OBJ, px, py, pz, 0.3, DRILL_PROP_KEY, "0x0000000000000000", false)
		if h and vise.native.handle_valid(h) then
			PROP.ent, PROP.at = h, { px, py, pz }
			nat(N.FREEZE, h, true)
			apply_drill_rot(h, ANCHOR.h)
			nat(N.SET_COLLISION, h, false, false, false)
			nat(N.PLAY_SCRIPTED_ANIM, h, anim_params(j32(DRILL_DICT), j32(DRILL_PROP_CLIP), { name = "loop", dur = -1, flags = 1 }))
			log_(string.format("drill prop: placed at (%.2f, %.2f, %.2f)", px, py, pz))
			for _ = 1, 10 do vise.wait(0) end
			log_("drill prop: own clip playing=" .. tostring(nat(N.IS_PLAYING_ANIM, h, j32(DRILL_DICT), j32(DRILL_PROP_CLIP), 3)))
			return
		end
	end
	log_("drill prop: spawned object not found")
end

local DEFAULT_FIT = {}
local function load_drill_fit(): ()
	DEFAULT_FIT = { side = CFG.drill_side, up = CFG.drill_up, gap = CFG.drill_gap, yaw = CFG.drill_yaw,
		pitch = CFG.drill_pitch, roll = CFG.drill_roll }
end
local function use_drill_fit(v): ()
	local f = (v and type(v.fit) == "table") and v.fit or DEFAULT_FIT
	for k, c in pairs({ side = "drill_side", up = "drill_up", gap = "drill_gap", yaw = "drill_yaw", pitch = "drill_pitch", roll = "drill_roll" }) do
		local x = f[k]
		CFG[c] = type(x) == "number" and x or DEFAULT_FIT[k]
	end
end

local function remove_drill_prop(): ()
	local h = PROP.ent
	PROP.ent = nil
	if h and vise.native.handle_valid(h) and nat(N.ENTITY_EXISTS, h) == true then
		nat(N.DELETE_OBJECT, buffer.fromstring(h))
	end
end

local function stop_drill_anim(ped, finished: boolean?): ()
	remove_drill_prop()
	if ANIM_STATE.playing and ped then
		local dh = j32(DRILL_DICT)
		nat(N.STOP_ANIM_TASK, ped, dh, j32(ANIM_STATE.clip), ANIM_BLEND)
		if finished then
			nat(N.PLAY_SCRIPTED_ANIM, ped, anim_params(dh, j32(DRILL_EXIT), { name = "exit", dur = -1, flags = 2 }))
			for _ = 1, 90 do vise.wait(0) end
		end
	end
	ANIM_STATE.playing = false
	ANIM_STATE.heading = nil
	ANCHOR = nil
end

local RNG = 12345
local function rnd(): number
	RNG = (RNG * 1103515245 + 12345) % 2147483648
	return RNG / 2147483648
end

local function key_name(name: string): boolean
	local ok, down = pcall(vise.input.is_down, name)
	return ok and down == true
end
local function pad_on(): boolean
	local ok, c = pcall(vise.input.pad_connected)
	return ok and c == true
end
local function pad_down(b: string): boolean
	if not pad_on() then return false end
	local ok, d = pcall(vise.input.pad_is_down, b)
	return ok and d == true
end
local function pad_just(b: string): boolean
	if not pad_on() then return false end
	local ok, d = pcall(vise.input.pad_just_pressed, b)
	return ok and d == true
end
local function pad_axis(a: string): number
	if not pad_on() then return 0 end
	local ok, v = pcall(vise.input.pad_axis, a)
	return (ok and type(v) == "number") and v or 0
end
function SLOW.pad_val(b: string): number
	if b == "LT" or b == "RT" or b == "L2" or b == "R2" then return math.clamp(pad_axis(b), 0, 1) end
	return pad_down(b) and 1 or 0
end
SLOW.PS = { A = "Cross", B = "Circle", X = "Square", Y = "Triangle", LB = "L1", RB = "R1", LT = "L2", RT = "R2",
	LS = "L3", RS = "R3", BACK = "Create", START = "Options" }
function SLOW.pad_label(b: string): string
	local okt, t = pcall((vise.input :: any).pad_type)
	if okt and (t == "dualsense" or t == "dualshock") and SLOW.PS[b] then return SLOW.PS[b] end
	return b
end
local function btn(key: string, pad: string): string
	return pad_on() and SLOW.pad_label(pad) or key
end

-- ===== mini-jeux : le circuit (alarme, au PC) et les capteurs (coffre, avant de percer) =====
-- le jeu continue pendant ce temps ; 3 erreurs = 3 etoiles
local MG = { on = false, kind = "alarm", vi = 0, state = "count", rec = {} :: { [number]: any }, keys = {} :: any, prev = {} :: any,
	recent = {} :: any, tap = "", tap_t = 0.0, cd = 0.0, go_t = 0.0, end_t = 0.0, time = 0.0, flash = 0.0, note = "", note_t = 0.0,
	hard = false, ped = nil :: any, at = nil :: any, G = {} :: any, shown = 0.0 }
MG.SCAN, MG.HOLD = 0.9, 2.5
MG.DIRS = { "UP", "DOWN", "LEFT", "RIGHT" }
MG.STEP = { UP = -13, DOWN = 13, LEFT = -1, RIGHT = 1 }
MG.VK = { LEFT = 0x25, UP = 0x26, RIGHT = 0x27, DOWN = 0x28 }
-- sous le decompte
MG.BOOT = {
	alarm = { "Acc\u{E8}s au r\u{E9}seau...", "Contournement du mot de passe...", "Connexion au terminal..." },
	vault = { "Signal trouv\u{E9}...", "Calibrage...", "Branchement sur les capteurs..." },
}
-- message de fin, selon le mini-jeu
MG.END = {
	alarm = { won = "Alarme d\u{E9}sactiv\u{E9}e", lost = "Lancement du syst\u{E8}me de verrouillage" },
	vault = { won = "Capteurs d\u{E9}sactiv\u{E9}s", lost = "Intrusion signal\u{E9}e au syst\u{E8}me" },
}
-- commandes du jeu derriere chaque fleche (releve de Status HUD), coupees tant que la fleche sert au mini-jeu : ni telephone, ni arme
MG.BLOCK = {
	UP = { 0x4cf871d0, 0x59e9dc49, 0x360f061b, 0x3076e97c, 0x733901f3, 0x760a9c6f, 0xf3b879f1, 0x0dc15add, 0x6319db71, 0x125a70e5, 0x911cb09e, 0x5641487b, 0x9352939d, 0xcb73efb9, 0xb341e812, 0xabe6ca70, 0x7232bab3, 0x0a51c67e, 0x9ca97399, 0x8cffe0a1, 0x16c4fd80, 0xfd8d64a7, 0x54a852aa },
	DOWN = { 0x0f39b3d4, 0x548b5c3f, 0xcf8a4eca, 0x7dbcd016, 0x293bf09c, 0x84543902, 0xb1da5574, 0x05ca7c52, 0xf8480eed, 0x4403f97f, 0x29502fe5, 0x57260f88, 0x6e1f639b, 0xd1887b3f, 0x428d5f39, 0x585e942d, 0x084dff95, 0x658c5d4e, 0x63898d36, 0x78114ab3, 0x377fa74f, 0xd155cccb },
	RIGHT = { 0x9e9c0ee4, 0x953b1c10, 0xeed15f18, 0x50ba1a77, 0xc1989f95, 0x52be9169, 0x82a9b758, 0x35fe20e3, 0x83a3cd53, 0x3e7cf9a4, 0xb985aa5e, 0x5d1bfa76, 0x41e80497, 0xc870b7ed, 0xf1301666, 0xdeb34313, 0x28725e5d, 0x65f9ec5b, 0x5909b64b, 0xcd8e8a8e, 0x20190ab4, 0x4ce9b3cb, 0x6d1319be, 0x8e0362ed, 0x51b5b887, 0x619669d1, 0x5bdbe841, 0x08bd758c, 0x3f8d1351, 0x69723d06, 0xbd143fc6, 0x74906321, 0xf431d57a, 0xf742c141, 0xd8dfcab3, 0xf9780dfb, 0xf1e2852c },
	LEFT = { 0x3a87b2d8, 0xf19be385, 0x80f28e95, 0x540b2c5c, 0x7851fb31, 0x1af81d9e, 0x1c69712e, 0x73ae2036, 0xf2b5002a, 0xb727b129, 0xe4fba92e, 0x7d7cf35a, 0x9046260a, 0xcd5e4ff4, 0x1036a436, 0xa65ebab4, 0x9edc8d65, 0xe0d75b00, 0xad7fcc5b, 0xb67162ed, 0x1560354b, 0xc97792b7, 0xd0910414, 0x1c698089, 0x532dc05e, 0x06c089d4, 0x877f1027, 0x31dd5833, 0xcbbcb0cb, 0x31589ad1, 0xa8d423c5, 0x5bed7c91 },
}
for d, names in pairs({ UP = { "PHONE_RESPOND", "SCRIPT_PAD_UP", "HUD_QUICK_SELECT_TOGGLE_FLASHLIGHT", "HUD_QUICK_SELECT_AUDIO_UP" },
	RIGHT = { "SCRIPT_PAD_RIGHT", "HUD_QUICK_SELECT_TRAY_RIGHT" }, DOWN = { "SCRIPT_PAD_DOWN", "HUD_QUICK_SELECT_AUDIO_DOWN" },
	LEFT = { "ITEM_HAND_SWAP", "SCRIPT_PAD_LEFT", "HUD_QUICK_SELECT_TRAY_LEFT", "WEAPON_HOMING_NEW_TARGET" } }) do
	for _, nm in ipairs(names) do table.insert(MG.BLOCK[d], vise.joaat("INPUT_" .. nm)) end
end

-- son joue la ou se tient Lucia ; un fichier qui manque ne coupe que ce son
function MG.snd(name: string, from: any, far: number?): ()
	local a, at = (vise :: any).audio, from or MG.at
	if CFG.mini_volume <= 0 or not at or type(a) ~= "table" or type(a.play_at) ~= "function" then return end
	pcall(a.play_at, "bhm_sounds/mg_" .. name .. ".wav", at[1], at[2], at[3], { near = 3, far = far or 25, volume = CFG.mini_volume })
end
-- la sirene du verrouillage continue un moment, meme terminal ferme
function MG.siren(dt: number): ()
	if (MG.siren_n or 0) <= 0 then return end
	MG.siren_t -= dt
	if MG.siren_t <= 0 then
		MG.siren_n, MG.siren_t = MG.siren_n - 1, 2.2
		MG.snd("lock", MG.siren_at, 60)
	end
end
-- radio de la police, 2,5 s apres le reperage
function MG.radio(x: number, y: number, z: number, dt: number): ()
	if not MG.radio_t then return end
	MG.radio_t -= dt
	if MG.radio_t > 0 then return end
	MG.radio_t = nil
	MG.radio_n = (MG.radio_n or math.random(0, 2)) % 3 + 1
	local a = (vise :: any).audio
	if CFG.radio_volume <= 0 or type(a) ~= "table" or type(a.play_at) ~= "function" then return end
	pcall(a.play_at, "bhm_sounds/radio_" .. MG.radio_n .. ".wav", x, y, z, { near = 12, far = 80, volume = CFG.radio_volume })
end
-- devant le PC : l arme rangee, face au bureau, les mains sur le clavier
MG.POSE = "ambient@scenarios@stand@counter@computer@female_a@average@base" -- debout, les mains sur le clavier
function MG.type_on(ped, vi: number): ()
	local pc = VAULTS[vi] and VAULTS[vi].pc
	if not CFG.pc_typing or not pc then return end
	local gun = nat(N.GET_SELECTED_WEAPON, ped)
	if type(gun) == "number" and gun ~= 0 and gun ~= 0xA2719263 then
		MG.gun = gun
		nat(N.SET_CURRENT_WEAPON, ped, 0xA2719263, true, 0, false, false, 0)
	end
	nat(N.SET_COORDS, ped, pc.x, pc.y, pc.z, false, false, false, 0.0)
	nat(N.SET_ENTITY_HEADING, ped, pc.h)
	nat(N.REQ_ANIM_DICT, j32(MG.POSE))
	MG.typing, MG.type_t, MG.posed = true, 3.0, false
end
function MG.record(vi: number): any
	local r = MG.rec[vi]
	if not r then
		r = { alarm = 0, vault = 0, total = 0, alarm_ok = false, vault_ok = false }
		MG.rec[vi] = r
	end
	return r
end
function MG.read(dt: number): ()
	for _, d in ipairs(MG.DIRS) do
		local ok, down = pcall((vise.input :: any).is_key_down, MG.VK[d])
		local held = (ok and down == true) or key_name(d) or pad_down("DPAD_" .. d)
		if held and not MG.prev[d] then MG.tap, MG.tap_t = d, 0.3 end -- un appui un peu tot compte quand meme
		MG.prev[d], MG.keys[d] = held, held
		MG.recent[d] = held and 0.4 or (MG.recent[d] or 0) - dt
		if MG.recent[d] > 0 then
			for _, h in ipairs(MG.BLOCK[d]) do pcall(vise.native.call, N.CTRL_OFF[1], N.CTRL_OFF[2], 0, h, false) end
		end
	end
end
-- le circuit : 13 x 7 points relies ; un lien est note par son point de depart et 1 (droite) ou 13 (bas)
function MG.key(a: number, b: number): number
	return math.min(a, b) * 2 + (math.abs(a - b) == 13 and 1 or 0)
end
function MG.near(n: number): { number }
	local r, c, l = {}, n % 13, n // 13
	if l > 0 then r[#r + 1] = n - 13 end
	if l < 6 then r[#r + 1] = n + 13 end
	if c > 0 then r[#r + 1] = n - 1 end
	if c < 12 then r[#r + 1] = n + 1 end
	return r
end
function MG.maze(): any
	local links, list, seen, st = {}, {}, { [0] = true }, { 0 }
	local function link(a: number, b: number)
		local k = MG.key(a, b)
		if not links[k] then links[k] = true list[#list + 1] = { a = math.min(a, b), b = math.max(a, b), k = k } end
	end
	while #st > 0 do
		local n, o = st[#st], {}
		for _, m in ipairs(MG.near(n)) do if not seen[m] then o[#o + 1] = m end end
		if #o == 0 then st[#st] = nil
		else
			local m = o[math.random(#o)]
			link(n, m)
			seen[m] = true
			st[#st + 1] = m
		end
	end
	for _ = 1, 22 do
		local n = math.random(0, 90)
		local o = MG.near(n)
		link(n, o[math.random(#o)])
	end
	local G: any = { links = links, start = 39, exit = 51, keys = {}, got = 0, gates = {}, gate = {}, p = 39, from = 39, m = 1.0,
		v = nil, vf = 39, vm = 1.0, vt = 3.0, trail = { 39 }, runs = {}, dots = {} }
	for _, z in ipairs({ { 2, 4 }, { 5, 7 }, { 8, 11 } }) do -- une cle par tiers du circuit
		local n
		repeat n = math.random(0, 6) * 13 + math.random(z[1], z[2]) until not G.keys[n]
		G.keys[n] = true
	end
	for _ = 1, MG.hard and 13 or 8 do
		local e = list[math.random(#list)]
		if not G.gate[e.k] and e.a ~= 39 and e.b ~= 39 then
			local g = { a = e.a, b = e.b, t = math.random() * 3, p = MG.hard and 2.2 or 2.8 }
			G.gate[e.k] = g
			G.gates[#G.gates + 1] = g
		end
	end
	-- traits d un seul tenant : moins de pieces a dessiner
	for l = 0, 6 do
		local a = nil
		for c = 0, 12 do
			local n = l * 13 + c
			if c < 12 and links[MG.key(n, n + 1)] then a = a or n
			elseif a then G.runs[#G.runs + 1] = { a, n } a = nil end
		end
	end
	for c = 0, 12 do
		local a = nil
		for l = 0, 6 do
			local n = l * 13 + c
			if l < 6 and links[MG.key(n, n + 13)] then a = a or n
			elseif a then G.runs[#G.runs + 1] = { a, n } a = nil end
		end
	end
	-- un point seulement aux virages, aux carrefours et aux bouts
	for n = 0, 90 do
		local h = (n % 13 > 0 and links[MG.key(n, n - 1)] and 1 or 0) + (n % 13 < 12 and links[MG.key(n, n + 1)] and 1 or 0)
		local u = (n > 12 and links[MG.key(n, n - 13)] and 1 or 0) + (n < 78 and links[MG.key(n, n + 13)] and 1 or 0)
		if not ((h == 2 and u == 0) or (u == 2 and h == 0)) then G.dots[#G.dots + 1] = n end
	end
	return G
end
function MG.shut(g: any): boolean
	return (g.t % g.p) > g.p * 0.52
end
function MG.route(G: any, a: number, b: number): number
	if a == b then return a end
	local prev, q, i = { [a] = a }, { a }, 1
	while i <= #q and not prev[b] do
		local n = q[i]
		i += 1
		for _, m in ipairs(MG.near(n)) do
			if not prev[m] and G.links[MG.key(n, m)] then prev[m] = n q[#q + 1] = m end
		end
	end
	local n = b
	while prev[n] and prev[n] ~= a do n = prev[n] end
	return n
end
-- les capteurs : 1 = hauteur, 2 = vitesse, 3 = les deux
function MG.sensor(G: any): ()
	local function far(): number return (math.random() < 0.5 and 0.15 or 0.7) + math.random() * 0.15 end
	local ua, uf = G.i ~= 2, G.i ~= 1
	G.ta, G.tf = ua and far() or 0.5, uf and far() or 0.4
	G.a, G.f = ua and 0.5 or G.ta, uf and 0.5 or G.tf
	G.ba, G.bf, G.hold, G.out, G.safe, G.hit, G.ph = G.ta, G.tf, 0.0, 0.0, 0.0, false, 0.0
	G.left = MG.hard and 22.0 or 30.0
	G.sc = (G.i == 1 and not MG.hard) and 99.0 or 2.4 -- prochain controle
	G.tol = MG.hard and 0.12 or 0.15
end
-- l aide en direct : la fleche a tenir pour rejoindre l onde
function MG.hint(G: any): string
	local a = math.abs(G.a - G.ta) >= G.tol and (G.a < G.ta and "Haut" or "Bas") or nil
	local f = math.abs(G.f - G.tf) >= G.tol and (G.f < G.tf and "Droite" or "Gauche") or nil
	if a and f then return TX.F("Maintiens la fl\u{E8}che %s, puis %s", TX.L(a), TX.L(f)) end
	return TX.F("Maintiens la fl\u{E8}che %s", TX.L(a or f or ""))
end
function MG.start(kind: string, vi: number, ped): ()
	local r = MG.record(vi)
	MG.on, MG.kind, MG.vi, MG.ped, MG.state = true, kind, vi, ped, "count"
	MG.hard = VAULTS[vi] ~= nil and VAULTS[vi].big == true
	MG.cd, MG.go_t, MG.end_t, MG.flash, MG.note_t, MG.tap_t = 3.0, 0.0, 0.0, 0.0, 0.0, 0.0
	if r[kind] >= 3 then r[kind] = 0 end -- apres un echec on repart avec 3 essais
	if kind == "alarm" then MG.type_on(ped, vi) end
	local x, y, z = nat(N.GET_ENTITY_COORDS, ped, true)
	MG.at = type(x) == "number" and { x, y, z } or nil
	if kind == "alarm" then MG.G = MG.maze() else MG.G = { i = 1 } MG.sensor(MG.G) end
	nat(N.FREEZE, ped, true)
	MG.beat = 0.0
	MG.snd("keys") -- elle pianote pendant le decompte
	log_(string.format("minigame %s at vault %d (%s)", kind, vi, MG.hard and "hard" or "easy"))
end
function MG.release(): ()
	if MG.ped then
		if MG.typing and MG.posed then pcall(vise.native.call, N.STOP_ANIM_TASK[1], N.STOP_ANIM_TASK[2], MG.ped, j32(MG.POSE), j32("base"), ANIM_BLEND) end
		if MG.typing then pcall(vise.native.call, N.CLEAR_TASKS[1], N.CLEAR_TASKS[2], MG.ped, false, false) end
		if MG.gun then pcall(vise.native.call, N.SET_CURRENT_WEAPON[1], N.SET_CURRENT_WEAPON[2], MG.ped, MG.gun, true, 0, false, false, 0) end -- son arme revient
		MG.typing, MG.gun = nil, nil
		pcall(vise.native.call, N.FREEZE[1], N.FREEZE[2], MG.ped, false)
		MG.ped = nil
	end
end
function MG.stop(): ()
	MG.release()
	MG.on = false
end
function MG.fail(why: string): ()
	local r = MG.record(MG.vi)
	r[MG.kind] = r[MG.kind] + 1
	r.total += 1
	MG.flash, MG.note, MG.note_t = 1.0, why, 1.6
	if r[MG.kind] >= 3 then MG.siren_n, MG.siren_t, MG.siren_at = 6, 0.0, MG.at -- environ 13 s
	else MG.snd("error") end
	if r[MG.kind] >= 3 then
		MG.state, MG.end_t = "lost", 3.0
		MG.release() -- elle peut deja courir
		log_("minigame " .. MG.kind .. " lost")
	end
end
function MG.cut(vi: number): ()
	S.alarm_off[vi] = true
	save_state()
	log_("alarm disabled at the security PC, vault " .. vi)
end
function MG.win(): ()
	local r = MG.record(MG.vi)
	MG.state, MG.end_t = "won", 2.2
	MG.snd("win")
	MG.release()
	r[MG.kind .. "_ok"] = true
	log_(string.format("minigame %s won, %d error(s)", MG.kind, r[MG.kind]))
	if MG.kind == "alarm" then
		MG.cut(MG.vi)
	end
end
function MG.circuit(dt: number): ()
	local G = MG.G
	for _, g in ipairs(G.gates) do g.t += dt end
	G.m = math.min(1, G.m + dt / 0.13)
	if G.m >= 1 then
		if G.keys[G.p] then G.keys[G.p] = nil
			G.got += 1
			MG.snd("key")
		end
		if G.p == G.exit and G.got == 3 then MG.win() return end
		for i = 0, 4 do -- l appui le plus recent d abord, puis les fleches tenues
			local d = i == 0 and (MG.tap_t > 0 and MG.tap or "") or MG.DIRS[i]
			if d ~= "" and (i == 0 or MG.keys[d]) then
				local n = G.p + MG.STEP[d]
				if n >= 0 and n <= 90 and (math.abs(MG.STEP[d]) == 13 or n // 13 == G.p // 13) then
					local k = MG.key(G.p, n)
					if G.links[k] and not (G.gate[k] and MG.shut(G.gate[k])) then
						MG.tap_t, G.from, G.p, G.m = 0.0, G.p, n, 0.0
						MG.snd("move")
						G.trail[#G.trail + 1] = n
						if #G.trail > 7 then table.remove(G.trail, 1) end
						break
					end
				end
			end
		end
	end
	if G.v == nil then
		G.vt -= dt
		if G.vt <= 0 then
			local function far(n: number): number return math.abs(n % 13 - G.p % 13) + math.abs(n // 13 - G.p // 13) end
			G.v = far(G.start) > 4 and G.start or far(G.exit) > 4 and G.exit or 0
			if G.v == G.p then G.v = 90 end
			G.vf, G.vm = G.v, 1.0
			MG.snd("virus")
		end
		return
	end
	G.vm += dt / ((MG.hard and 0.38 or 0.54) - G.got * 0.03)
	if G.vm >= 1 and G.v ~= G.p then G.vf, G.v, G.vm = G.v, MG.route(G, G.v, G.p), 0.0 end
	-- le coeur s emballe quand l antivirus approche
	local gap = math.abs(G.v % 13 - G.p % 13) + math.abs(G.v // 13 - G.p // 13)
	MG.beat -= dt
	if gap <= 6 and MG.beat <= 0 then
		MG.beat = 0.38 + gap * 0.11
		MG.snd("heart")
	end
	local ax, ay = MG.spot(G.vf, G.v, G.vm)
	local bx, by = MG.spot(G.from, G.p, G.m)
	if math.abs(ax - bx) + math.abs(ay - by) < 26 then
		G.v, G.vt = nil, 3.0 -- elle garde sa place et ses cles
		MG.fail("L'antivirus t'a eue")
	end
end
-- position a l ecran, en pixels du panneau
function MG.spot(a: number, b: number, t: number): (number, number)
	t = math.min(1, t)
	return (a % 13 + (b % 13 - a % 13) * t) * 66 + 244, (a // 13 + (b // 13 - a // 13) * t) * 66 + 196
end
function MG.sensors(dt: number): ()
	local G = MG.G
	G.left -= dt
	if G.sc > 1.2 and G.sc - dt <= 1.2 then MG.snd("scan") end
	G.sc -= dt
	G.safe -= dt
	if G.sc < -MG.SCAN then G.sc, G.hit = (MG.hard and 4 or 6) + math.random() * 2, false end
	local K = MG.keys
	if G.sc <= 0 then -- controle : la moindre fleche le declenche
		if not G.hit and G.safe <= 0 and G.sc < -0.25 and (K.UP or K.DOWN or K.LEFT or K.RIGHT) then
			G.hit, G.hold, G.out, G.safe = true, G.hold / 2, 0.0, 1.5
			MG.fail("Tu as touch\u{E9} pendant le scan")
		end
	else
		G.ph += dt
		local s = 0.34 * dt
		if G.i ~= 2 then G.a = math.clamp(G.a + ((K.UP and s or 0) - (K.DOWN and s or 0)), 0, 1) end
		if G.i ~= 1 then G.f = math.clamp(G.f + ((K.RIGHT and s or 0) - (K.LEFT and s or 0)), 0, 1) end
		local d = G.i == 3 and (MG.hard and 0.1 or 0.06) or MG.hard and 0.05 or 0
		if G.i ~= 2 then G.ta = math.clamp(G.ba + math.sin(G.ph * 0.6) * d, 0.05, 0.95) end
		if G.i ~= 1 then G.tf = math.clamp(G.bf + math.sin(G.ph * 0.45) * d, 0.05, 0.95) end
	end
	G.ok = math.abs(G.a - G.ta) < G.tol and math.abs(G.f - G.tf) < G.tol
	if G.ok then
		G.hold, G.out = G.hold + dt, 0.0
	elseif G.hold > 0.5 then
		G.out += dt
		if G.out > 1.2 then
			G.hold, G.out = G.hold / 2, 0.0
			if G.safe <= 0 then G.safe = 1.5 MG.fail("Signal perdu") end
		end
	else
		G.hold = math.max(0, G.hold - dt)
	end
	if MG.state ~= "play" then return end
	if G.hold >= MG.HOLD then
		if G.i >= 3 then MG.win() return end
		G.i += 1
		MG.snd("key")
		MG.sensor(G)
		MG.note, MG.note_t = "", 1.4
	elseif G.left <= 0 then
		MG.fail("Trop lent")
		if MG.state == "play" then MG.sensor(G) end
	end
end
function MG.tick(ped, x: number, y: number, z: number, dt: number, dead: boolean): ()
	MG.siren(dt)
	MG.radio(x, y, z, dt)
	if not MG.on then return end
	if MG.state == "won" or MG.state == "lost" then
		MG.end_t -= dt
		MG.read(dt)
		if MG.end_t <= 0 or dead then
			local lost, kind = MG.state == "lost" and not dead, MG.kind
			MG.stop()
			if lost then SLOW.spot(ped, kind == "alarm" and "Systeme de verrouillage lance" or "Intrusion signalee au systeme", CFG.wanted_on_alarm, MG.vi) end
		end
		return
	end
	local down = dead or nat(N.RAGDOLL, ped) == true
	if down then MG.typing, MG.gun = nil, nil end -- deja sortie de la posture
	if down or (MG.at and dist(x, y, z, MG.at[1], MG.at[2], MG.at[3]) > 2.0) then
		MG.stop()
		if not dead then ACQ.tell("Piratage interrompu", "Tu as lache le clavier", true, "Piratage interrompu.") end
		return
	end
	if UI and UI.busy and UI.busy() then return end -- un menu est ouvert : le mini-jeu attend
	dt = math.min(dt, 0.05)
	MG.read(dt)
	MG.time += dt
	MG.note_t -= dt
	MG.go_t -= dt
	MG.tap_t -= dt
	MG.flash = math.max(0, MG.flash - dt * 2)
	if key_name(CFG.key_stop) or pad_down(CFG.pad_stop) then -- quitter : les erreurs restent
		MG.stop()
		ACQ.tell("Piratage interrompu", "Tes erreurs restent", true, "Piratage interrompu.")
		return
	end
	if MG.typing and MG.type_t then
		MG.type_t -= dt
		local dh = j32(MG.POSE)
		if not MG.posed and nat(N.ANIM_DICT_LOADED, dh) == true then
			MG.posed, MG.type_t = true, 1.0
			nat(N.PLAY_SCRIPTED_ANIM, ped, anim_params(dh, j32("base"), { name = "loop", dur = -1, flags = 1 }))
		elseif MG.type_t <= 0 then
			MG.type_t = nil
			log_("typing at the PC: loaded=" .. tostring(MG.posed) .. " playing=" .. tostring(MG.posed and nat(N.IS_PLAYING_ANIM, ped, dh, j32("base"), 3)))
		end
	end
	if MG.state == "count" then
		local before = MG.cd
		MG.cd -= dt
		if MG.cd <= 0 then
			MG.state, MG.go_t = "play", 0.8
			MG.snd("go")
		elseif before == 3 or math.ceil(MG.cd) < math.ceil(before) then MG.snd("count") end
		return
	end
	if MG.kind == "alarm" then MG.circuit(dt) else MG.sensors(dt) end
end
-- faut-il d abord neutraliser les capteurs ? deja reperee : plus personne a tromper, on perce
function MG.armed(vi: number): boolean
	return CFG.minigames and UI ~= nil and not S.seen and not MG.record(vi).vault_ok and MG.record(vi).vault < 3 -- reussi ou rate : on passe au percage
end
function MG.gate(vi: number, ped): boolean
	if not MG.armed(vi) then return true end
	MG.start("vault", vi, ped)
	return false
end

local SND = { id = nil :: number?, cur = "", ok = nil :: boolean? }
local function snd_ok(): boolean
	if SND.ok == nil then
		SND.ok = CFG.drill_sound and type(vise.audio) == "table" and type(vise.audio.play_at) == "function"
	end
	return SND.ok == true
end
local function snd_at(): (number?, number?, number?)
	local p = PROP.at
	if p then return p[1], p[2], p[3] end
	return nil, nil, nil
end
local function snd_stop(): ()
	if SND.id then pcall(vise.audio.stop, SND.id) end
	SND.id, SND.cur = nil, ""
end
local function snd_once(name: string): ()
	if not snd_ok() then return end
	local x, y, z = snd_at()
	if not x then return end
	pcall(vise.audio.play_at, "bhm_sounds/" .. name .. ".wav", x, y, z, { near = 3, far = 35, volume = CFG.drill_sound_volume })
end
local function snd_loop(name: string): ()
	if not snd_ok() then return end
	if name == "" then snd_stop() return end
	local playing = false
	if SND.id then
		local okp, pl = pcall(vise.audio.playing, SND.id)
		playing = okp and pl == true
	end
	if SND.cur == name and playing then return end
	if SND.cur ~= name then snd_stop() end
	local x, y, z = snd_at()
	if not x then return end
	local okp, id = pcall(vise.audio.play_at, "bhm_sounds/" .. name .. ".wav", x, y, z,
		{ near = 3, far = 35, volume = CFG.drill_sound_volume })
	if okp and id then
		SND.id, SND.cur = id, name
	else
		if SND.ok ~= false then log_("drill sound: could not play bhm_sounds/" .. name .. ".wav (copied the folder?)") end
		SND.ok = false
	end
end
local function snd_listener(): ()
	if not snd_ok() then return end
	local cx, cy, cz = nat(N.CAM_COORD)
	local _, _, hz = nat(N.CAM_ROT, 2)
	if type(cx) == "number" and type(hz) == "number" then pcall(vise.audio.listener, cx, cy, cz, hz) end
end
local SHAKING = false
local function shake_drill(on: boolean): ()
	local h, p = PROP.ent, PROP.at
	if not (h and p) or CFG.drill_shake <= 0 or not (on or SHAKING) then return end
	SHAKING = on
	local a = on and CFG.drill_shake or 0
	local ox = (rnd() - 0.5) * 2 * a
	local oy = (rnd() - 0.5) * 2 * a
	local oz = (rnd() - 0.5) * 2 * a
	nat(N.SET_COORDS, h, p[1] + ox, p[2] + oy, p[3] + oz, false, false, false, 0.0)
end

local GAME_HUD_SET = "0xF8BC25F8571FC0C1"
local GAUGE = { set = false, held = false, retry = 0.0 }
if UI then
	pcall(function()
		local Draw = TX.Draw
		local PINK, PINK_FILL = { 236, 96, 160, 1 }, { 246, 150, 200, 1 }
		local TRACK = { 118, 110, 118, 0.88 }
		local WHITE = { 255, 255, 255, 1 }
		local function at(cx: number, cy: number, r: number, f: number): (number, number)
			local a = f * 2 * math.pi
			return cx + r * math.sin(a), cy - r * math.cos(a)
		end
		local GRING = { fill = nil :: any, drill = nil :: any, tries = 0, wait = 0.0, steps = 32 }
		local function ring_ready(dt: number): boolean
			if GRING.fill and GRING.drill then return true end
			local g = (vise :: any).gameui
			if GRING.tries >= 5 or not (g and g.picture_load) then return false end
			GRING.wait = GRING.wait - dt
			if GRING.wait > 0 then return false end
			GRING.wait, GRING.tries = 1.0, GRING.tries + 1
			for _, n in { "fill", "drill" } do
				if not GRING[n] then
					local file = n == "drill" and "bhm_images/drill.png" or ("bhm_images/ring_" .. n .. ".png")
					local ok, key = pcall(g.picture_load, file, "bhm_ring_" .. n)
					if ok and type(key) == "string" then GRING[n] = { key = key, name = "bhm_ring_" .. n } end
				end
			end
			return GRING.fill ~= nil
		end
		local RQ_C, RQ_UV = { 0, 0, 0, 1 }, { 0, 0, 0, 0 }
		local function rq_cell(pic: any, x: number, y: number, R: number, q: number, anchor: number, n: number, kk: number, a: number, c: any)
			if kk < 1 then return end
			local idx = (q * 2 + anchor) * n + (kk - 1)
			local u1, v1 = ((idx % 16) * 128 + 2) / 2048, ((idx // 16) * 128 + 2) / 2048
			RQ_C[1], RQ_C[2], RQ_C[3], RQ_C[4] = c[1], c[2], c[3], (c[4] or 1) * a
			RQ_UV[1], RQ_UV[2], RQ_UV[3], RQ_UV[4] = u1, v1, u1 + 124 / 2048, v1 + 124 / 2048
			Draw.image(pic, x, y, R, R, RQ_C, RQ_UV)
		end
		local function ring_quarter(pic: any, cx: number, cy: number, R: number, q: number, anchor: number, len: number, c: any)
			local n = GRING.steps
			local f = len * n
			local k = math.floor(f)
			local frac = f - k
			local x = (q == 2 or q == 3) and cx - R or cx
			local y = (q == 0 or q == 3) and cy - R or cy
			rq_cell(pic, x, y, R, q, anchor, n, math.min(k, n), 1, c)
			if frac > 0.01 and k < n then rq_cell(pic, x, y, R, q, anchor, n, k + 1, frac, c) end
		end
		local function ring_arc(pic: any, cx: number, cy: number, R: number, f0: number, f1: number, c: any)
			for q = 0, 3 do
				local qa = q * 0.25
				local s, e = math.max(f0, qa), math.min(f1, qa + 0.25)
				if e - s > 1e-4 then
					ring_quarter(pic, cx, cy, R, q, (s <= qa + 1e-6) and 0 or 1, (e - s) * 4, c)
				end
			end
		end
		local function set_ready(dt: number): boolean
			local g = (vise :: any).gameui
			if GAUGE.set or not (g and g.texture_set) then return GAUGE.set end
			GAUGE.retry = GAUGE.retry - dt
			if GAUGE.retry > 0 then return false end
			local ok, ready = pcall(g.texture_set, GAME_HUD_SET)
			if ok and ready ~= nil then GAUGE.held = true end
			GAUGE.set = ok and ready == true
			if not GAUGE.set then GAUGE.retry = (ok and ready == false) and 0.0 or 1.0 end
			return GAUGE.set
		end
		UI.hud(function(dt: number)
			dt = dt or 0
			if ACQ.t <= 0 then return end
			if UI.busy and UI.busy() then return end
			ACQ.t = math.max(0, ACQ.t - dt)
			set_ready(dt)
			ring_ready(dt)
			local age = ACQ.len - ACQ.t
			local a_in = math.clamp(age / 0.25, 0, 1)
			local a_out = math.clamp(ACQ.t / 0.5, 0, 1)
			local fade = math.min(a_in, a_out)
			local function fa(c: any, m: number?): any return { c[1], c[2], c[3], (c[4] or 1) * fade * (m or 1) } end
			local k = math.clamp(age / 0.4, 0, 1)
			local scale = k < 0.6 and (0.7 + 0.38 * (k / 0.6)) or (1.08 - 0.08 * ((k - 0.6) / 0.4))
			local sweep = math.clamp((age - 0.1) / 0.5, 0, 1)
			sweep = 1 - (1 - sweep) * (1 - sweep)
			local cx, cy = Draw.width() / 2, 1080 * 0.42
			local D = 112 * scale
			local B = D * 5 / 64 * 0.8
			if GAUGE.set then
				local ga = 0.25 + 0.45 * math.clamp(1 - math.abs(age - 0.6) / 0.6, 0, 1)
				local gw = D * 1.7
				Draw.image({ key = GAME_HUD_SET, name = "hud_i8d3" }, cx - gw / 2, cy - gw / 2, gw, gw, fa({ 255, 140, 200, ga }))
			end
			local ri = D / 2 - 2 * B
			Draw.shape("circle", cx - ri, cy - ri, ri * 2, ri * 2, fa({ 10, 10, 14, 0.75 }))
			if GRING.fill then
				local R = 60 * D / 104
				ring_arc(GRING.fill, cx, cy, R, 0, 1, fa(TRACK))
				if sweep > 0 then ring_arc(GRING.fill, cx, cy, R, 0, sweep, fa(PINK_FILL)) end
			else
				Draw.shape("ring", cx - D / 2, cy - D / 2, D, D, fa(PINK_FILL))
			end
			if GRING.drill then
				local ds = D * 0.5
				Draw.image(GRING.drill, cx - ds / 2, cy - ds / 2, ds, ds, fa(WHITE))
			end
			local ty = cy + 112 / 2 + 24
			local cap = 20
			local size = Draw.cap_size and Draw.cap_size(cap, "condensed") or cap / 0.7
			local o = { size = size, face = "condensed", align = "center", capline = true, tracking = 1.4, color = fa(WHITE) }
			local sh = table.clone(o)
			sh.color = fa({ 0, 0, 0, 0.55 })
			Draw.text(ACQ.title, cx + 1.5, ty + 1.5, sh)
			Draw.text(ACQ.title, cx, ty, o)
			local cap2 = 13
			local size2 = Draw.cap_size and Draw.cap_size(cap2, "heavy") or cap2 / 0.7
			local o2 = { size = size2, face = "heavy", align = "center", capline = true, tracking = 1.0, color = fa(PINK) }
			local sh2 = table.clone(o2)
			sh2.color = fa({ 0, 0, 0, 0.55 })
			Draw.text(ACQ.sub, cx + 1.2, ty + cap + 12 + 1.2, sh2)
			Draw.text(ACQ.sub, cx, ty + cap + 12, o2)
		end)
		UI.hud(function(dt: number)
			local M = ACQ.m
			if M.t <= 0 or ACQ.t > 0 then return end
			if UI.busy and UI.busy() then return end
			M.t = math.max(0, M.t - (dt or 0))
			local age = M.len - M.t
			local fade = math.min(math.clamp(age / 0.2, 0, 1), math.clamp(M.t / 0.5, 0, 1))
			local function fa(c: any): any return { c[1], c[2], c[3], (c[4] or 1) * fade } end
			local cx, ty = Draw.width() / 2, MG.on and 130 or 1080 * 0.30 -- au-dessus du terminal
			local cap = 22
			local size = Draw.cap_size and Draw.cap_size(cap, "condensed") or cap / 0.7
			local o = { size = size, face = "condensed", align = "center", capline = true, tracking = 1.4, color = fa(WHITE) }
			local sh = table.clone(o)
			sh.color = fa({ 0, 0, 0, 0.55 })
			Draw.text(M.title, cx + 1.5, ty + 1.5, sh)
			Draw.text(M.title, cx, ty, o)
			local lw = 46
			Draw.rect(cx - lw / 2, ty + cap + 10, lw, 3, fa(M.warn and { 226, 52, 52, 1 } or PINK))
			if M.sub ~= "" then
				local cap2 = 13
				local size2 = Draw.cap_size and Draw.cap_size(cap2, "heavy") or cap2 / 0.7
				local o2 = { size = size2, face = "heavy", align = "center", capline = true, tracking = 1.0,
					color = fa({ 235, 235, 240, 0.92 }) }
				local sh2 = table.clone(o2)
				sh2.color = fa({ 0, 0, 0, 0.55 })
				Draw.text(M.sub, cx + 1.2, ty + cap + 26 + 1.2, sh2)
				Draw.text(M.sub, cx, ty + cap + 26, o2)
			end
		end)
		local SHADOW = { 0, 0, 0, 0.55 }
		local SH_O, SH_C = {} :: any, { 0, 0, 0, 1 }
		local function shadowed(text: string, x: number, y: number, o: any)
			table.clear(SH_O)
			for k2, v2 in o do SH_O[k2] = v2 end
			SH_C[4] = SHADOW[4] * ((o.color and o.color[4]) or 1)
			SH_O.color = SH_C
			Draw.text(text, x + 1.5, y + 1.5, SH_O)
			Draw.text(text, x, y, o)
		end
		-- les mini-jeux
		local MC = { plate = { 16, 14, 20, 0.95 }, dim = { 167, 161, 179, 1 }, bar = { 74, 70, 82, 1 }, red = { 255, 77, 61, 1 }, green = { 79, 208, 138, 1 },
			gold = { 255, 200, 69, 1 }, node = { 115, 108, 130, 1 }, link = { 91, 85, 104, 1 }, dark = { 23, 19, 28, 1 }, off = { 138, 64, 56, 1 },
			halo = { 236, 96, 160, 0.25 }, veil = { 16, 14, 20, 0.55 }, flash = { 255, 77, 61, 0 }, scan = { 255, 77, 61, 0.16 }, wave = { 141, 134, 155, 1 },
			trail = { { 236, 96, 160, 0.15 }, { 236, 96, 160, 0.25 }, { 236, 96, 160, 0.35 }, { 236, 96, 160, 0.5 }, { 236, 96, 160, 0.65 }, { 236, 96, 160, 0.8 } },
			o = { capline = true } :: any }
		local function mt(t: string, x: number, y: number, size: number, c: any, align: string?, face: string?)
			local o = MC.o
			o.size, o.color, o.align, o.face = size, c, align, face or "condensed"
			Draw.text(TX.L(t), x, y - size * 0.35, o)
		end
		local function mc(x: number, y: number, r: number, c: any) Draw.shape("circle", x - r, y - r, r * 2, r * 2, c) end
		local function mcircuit(ox: number, oy: number)
			local G = MG.G
			for _, r in ipairs(G.runs) do
				local ax, ay = MG.spot(r[1], r[1], 0)
				local bx, by = MG.spot(r[2], r[2], 0)
				Draw.rect(ox + ax - 3, oy + ay - 3, bx - ax + 6, by - ay + 6, MC.link)
			end
			for _, n in ipairs(G.dots) do
				local x, y = MG.spot(n, n, 0)
				mc(ox + x, oy + y, 7, MC.node)
			end
			for i = 2, #G.trail do
				local ax, ay = MG.spot(G.trail[i - 1], G.trail[i - 1], 0)
				local bx, by = MG.spot(G.trail[i], G.trail[i], 0)
				Draw.rect(ox + math.min(ax, bx) - 3, oy + math.min(ay, by) - 3, math.abs(bx - ax) + 6, math.abs(by - ay) + 6, MC.trail[math.min(6, i + 6 - #G.trail)])
			end
			for _, g in ipairs(G.gates) do
				local x, y = MG.spot(g.a, g.b, 0.5)
				x, y = ox + x, oy + y
				local flat = g.b - g.a == 13 -- lien vertical : barre couchee
				if MG.shut(g) then
					if flat then Draw.rect(x - 19, y - 5, 38, 10, MC.red) else Draw.rect(x - 5, y - 19, 10, 38, MC.red) end
				else
					local c = (g.t % g.p) > g.p * 0.36 and MC.gold or MC.off -- dore : va se fermer
					if flat then Draw.rect(x - 19, y - 4, 9, 8, c) Draw.rect(x + 10, y - 4, 9, 8, c)
					else Draw.rect(x - 4, y - 19, 8, 9, c) Draw.rect(x - 4, y + 10, 8, 9, c) end
				end
			end
			for n in pairs(G.keys) do
				local x, y = MG.spot(n, n, 0)
				x, y = ox + x, oy + y
				mc(x, y, 17, MC.dark)
				mc(x - 6, y, 7, MC.gold)
				mc(x - 6, y, 3, MC.dark)
				Draw.rect(x, y - 2, 13, 4, MC.gold)
				Draw.rect(x + 7, y, 3, 6, MC.gold)
			end
			local x, y = MG.spot(G.exit, G.exit, 0)
			x, y = ox + x, oy + y
			Draw.rect(x - 20, y - 24, 40, 48, MC.dark)
			for i = 0, 2 do Draw.rect(x - 16, y - 20 + i * 14, 32, 11, G.got == 3 and MC.green or MC.bar) end
			x, y = MG.spot(G.from, G.p, G.m)
			mc(ox + x, oy + y, 22, MC.halo)
			mc(ox + x, oy + y, 13, PINK)
			mc(ox + x, oy + y, 5, WHITE)
			if G.v then
				x, y = MG.spot(G.vf, G.v, G.vm)
				x, y = ox + x, oy + y
				for i = 0, 3 do
					local a = MG.time * 4 + i * math.pi / 2
					mc(x + math.cos(a) * 16, y + math.sin(a) * 16, 5, MC.red)
				end
				mc(x, y, 13, MC.red)
				mc(x, y, 5, MC.dark)
			end
		end
		-- que des rectangles droits : dans le jeu, une piece tournee sort inversee et deformee
		local function mwave(ox: number, oy: number, a: number, f: number, c: any, w: number)
			local function at(i: number): number
				return oy + 318 + math.sin(i / 60 * math.pi * 2 * (1.5 + f * 5.5) + MG.time * 2) * (18 + a * 92)
			end
			local y0 = at(0)
			for i = 0, 59 do
				local y1 = at(i + 1)
				Draw.rect(ox + 188 + i * 15, math.min(y0, y1) - w / 2, 15, math.abs(y1 - y0) + w, c)
				y0 = y1
			end
		end
		-- une touche flechee a chaque bout de la barre ; celle qu il faut tenir s allume
		local function mkey(cx: number, cy: number, dx: number, dy: number, on: boolean)
			Draw.rect(cx - 18, cy - 18, 36, 36, on and PINK or MC.bar)
			local c = on and MC.dark or WHITE
			if dx ~= 0 then Draw.rect(cx - 11 + (dx < 0 and 4 or 0), cy - 2, 18, 4, c) else Draw.rect(cx - 2, cy - 11 + (dy < 0 and 4 or 0), 4, 18, c) end
			for i = 0, 4 do -- la pointe, en marches de 2 pixels
				local h, d = 2 + i * 4, 10 - i * 2
				if dx ~= 0 then Draw.rect(cx + dx * d - 1, cy - h / 2, 2, h, c) else Draw.rect(cx - h / 2, cy + dy * d - 1, h, 2, c) end
			end
		end
		local function mgauge(x: number, y: number, label: string, val: number, want: number, tol: number, up: boolean)
			local ok, w = math.abs(val - want) < tol, 330
			mt(label, x + 50, y - 22, 20, MC.dim)
			mkey(x + 18, y + 7, up and 0 or -1, up and 1 or 0, not ok and val > want)
			mkey(x + 412, y + 7, up and 0 or 1, up and -1 or 0, not ok and val < want)
			x += 50
			Draw.rect(x, y, w, 14, MC.bar)
			local a, b = math.max(0, want - tol) * w, math.min(1, want + tol) * w
			Draw.rect(x + a, y, b - a, 14, ok and MC.green or MC.wave)
			Draw.rect(x + val * w - 4, y - 8, 8, 30, WHITE)
		end
		local function msensors(ox: number, oy: number)
			local G = MG.G
			mt(TX.F("Capteur %d sur 3", G.i), ox + 186, oy + 160, 22, WHITE)
			mt(math.ceil(math.max(0, G.left)) .. " s", ox + 1090, oy + 160, 22, G.left < 5 and MC.red or MC.dim, "right")
			Draw.rect(ox + 186, oy + 190, 904, 256, MC.dark)
			mwave(ox, oy, G.ta, G.tf, MC.wave, 9)
			mwave(ox, oy, G.a, G.f, G.ok and MC.green or PINK, 4)
			if G.sc <= 1.2 then
				local on = G.sc <= 0
				local c = on and MC.red or MC.gold
				if on then
					Draw.rect(ox + 186, oy + 190, 904, 256, MC.scan)
					Draw.rect(ox + 183 + 904 * math.min(1, -G.sc / MG.SCAN), oy + 190, 6, 256, MC.red)
				end
				Draw.rect(ox + 184, oy + 188, 908, 5, c)
				Draw.rect(ox + 184, oy + 443, 908, 5, c)
				Draw.rect(ox + 184, oy + 188, 5, 260, c)
				Draw.rect(ox + 1087, oy + 188, 5, 260, c)
				Draw.rect(ox + 478, oy + 206, 320, 44, c)
				mt(on and "Ne touche \u{E0} rien !" or "Scan imminent", ox + 638, oy + 229, 24, MC.dark, "center")
			end
			if G.i ~= 2 then mgauge(ox + (G.i == 3 and 186 or 423), oy + 506, "Hauteur", G.a, G.ta, G.tol, true) end
			if G.i ~= 1 then mgauge(ox + (G.i == 3 and 660 or 423), oy + 506, "Vitesse", G.f, G.tf, G.tol, false) end
			mt(G.out > 0 and "Tu perds le signal !" or G.ok and "C'est bon, garde-la verte" or MG.hint(G), ox + 186, oy + 570, 22, G.out > 0 and MC.red or G.ok and MC.green or WHITE)
			Draw.rect(ox + 186, oy + 590, 904, 14, MC.bar)
			if G.hold > 0 then Draw.rect(ox + 186, oy + 590, 904 * math.min(1, G.hold / MG.HOLD), 14, MC.green) end
		end
		UI.hud(function()
			if not MG.on or (UI.busy and UI.busy()) then return end
			local ox, oy = Draw.width() / 2 - 640, 180
			if MG.flash > 0.3 then -- l image saute a chaque erreur
				ox += (math.random() - 0.5) * 22 * MG.flash
				oy += (math.random() - 0.5) * 12 * MG.flash
			end
			local alarm, errs, state = MG.kind == "alarm", MG.record(MG.vi)[MG.kind], MG.state
			if state == "won" or state == "lost" then
				Draw.round_rect(ox + 150, oy + 290, 980, 140, 16, MC.plate)
				mt(MG.END[MG.kind][state], ox + 640, oy + 360, 46, state == "lost" and MC.red or MC.green, "center", "heavy")
				return
			end
			Draw.round_rect(ox + 150, oy + 34, 980, 652, 16, MC.plate)
			mt(alarm and "COUPER L'ALARME" or "DESACTIVER LES CAPTEURS LASER", ox + 186, oy + 74, 32, WHITE, nil, "heavy")
			mt(alarm and "Ramasse les 3 cl\u{E9}s, puis rejoins le serveur" or "Mets ton onde rose sur la grise", ox + 186, oy + 108, 20, MC.dim)
			for i = 0, 2 do mc(ox + 1026 + i * 30, oy + 74, 10, i < errs and MC.red or MC.bar) end
			mt("Erreurs", ox + 1000, oy + 74, 20, MC.dim, "right")
			if alarm then
				mt(TX.F("%d / 3 cl\u{E9}s", MG.G.got), ox + 1096, oy + 108, 20, MG.G.got == 3 and MC.green or MC.gold, "right")
				mcircuit(ox, oy)
			elseif state ~= "count" then msensors(ox, oy) end
			if state == "count" then
				if alarm then Draw.rect(ox + 150, oy + 130, 980, 540, MC.veil)
				else
					mt("1. Avec les fl\u{E8}ches, mets ton onde rose sur la grise", ox + 640, oy + 170, 24, WHITE, "center")
					mt("2. Quand elle devient verte, garde-la jusqu'au bout", ox + 640, oy + 210, 24, WHITE, "center")
					mt("3. Pendant le scan rouge, ne touche \u{E0} rien", ox + 640, oy + 250, 24, WHITE, "center")
				end
				mc(ox + 640, oy + 400, 92, PINK)
				mc(ox + 640, oy + 400, 84, MC.dark)
				mt(tostring(math.ceil(MG.cd)), ox + 640, oy + 400, 96, WHITE, "center", "heavy")
				mt(MG.BOOT[MG.kind][math.clamp(math.ceil(MG.cd), 1, 3)], ox + 640, oy + 524, 30, WHITE, "center")
				return
			end
			if MG.go_t > 0 then
				Draw.rect(ox + 430, oy + 340, 420, 120, PINK)
				mt("PIRATER !", ox + 640, oy + 400, 76, MC.dark, "center", "heavy")
			end
			if MG.flash > 0 then
				MC.flash[4] = MG.flash * 0.35
				Draw.rect(ox + 150, oy + 34, 980, 652, MC.flash)
			end
			if MG.note_t > 0 and MG.note ~= "" then mt(TX.L(MG.note) .. (TX.lang == "fr" and " : " or ": ") .. errs .. " / 3", ox + 640, oy + 652, 24, MC.red, "center")
			elseif alarm and MG.G.v == nil then mt(TX.F("Antivirus dans %d s", math.ceil(MG.G.vt)), ox + 640, oy + 652, 20, MC.dim, "center")
			else mt(TX.F("%s : abandonner", string.upper(CFG.key_stop ~= "" and btn(CFG.key_stop, CFG.pad_stop) or "")), ox + 640, oy + 652, 20, MC.dim, "center") end
		end)
		local DG = {
			l = { size = 15, face = "condensed", capline = true, tracking = 1.2, color = WHITE },
			r = { size = 15, face = "condensed", capline = true, tracking = 1.2, align = "right", color = WHITE },
			pct = -1, pct_s = "0%", t = 0.0,
			pic = nil :: any, tries = 0, wait = 0.0, uv = { 0, 0, 0, 0 },
			rim = { 16, 14, 20, 0.8 }, bar = { 74, 70, 82, 0.9 }, ice = { 130, 205, 255, 1 },
			glow = { 0, 0, 0, 0 }, shine = { 255, 255, 255, 0.22 }, mark = { 255, 255, 255, 0.35 },
			letter = { size = 18, face = "heavy", align = "center", capline = true, color = WHITE },
			cool = { 236, 236, 240, 1 }, warm = { 255, 150, 60, 1 }, hot = { 240, 40, 30, 1 },
			mixed = { 0, 0, 0, 1 },
			mix = nil :: any,
		}
		DG.mix = function(a: any, b: any, f: number): any
			local m = DG.mixed
			m[1], m[2], m[3], m[4] = a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f, 1
			return m
		end
		-- une jauge : capsule verticale, repere a 70 %, pastille avec son icone ; elle bat quand ca devient dangereux
		DG.gauge = function(x: number, top: number, val: number, cell: number, cold: boolean, letter: string): ()
			local w, h, d = 14, 96, 36
			local v = math.clamp(val, 0, 1)
			local c = cold and DG.ice or v < 0.5 and DG.mix(DG.cool, DG.warm, v / 0.5) or DG.mix(DG.warm, DG.hot, (v - 0.5) / 0.5)
			local beat = v > 0.7 and not cold and 0.5 + 0.5 * math.sin(DG.t * 12) or 0
			if beat > 0 then
				local gl = DG.glow
				gl[1], gl[2], gl[3], gl[4] = c[1], c[2], c[3], 0.2 + 0.35 * beat
				local gy, gs = top + h + 10 + d / 2, d * 2.1
				Draw.shape("soft", x - gs / 2, gy - gs / 2, gs, gs, gl)
			end
			Draw.round_rect(x - w / 2 - 2, top - 2, w + 4, h + 4, w / 2 + 2, DG.rim)
			Draw.round_rect(x - w / 2, top, w, h, w / 2, DG.bar)
			if v > 0.01 then
				local fh = math.max(w, h * v)
				Draw.round_rect(x - w / 2, top + h - fh, w, fh, w / 2, c)
				if fh > w + 4 then Draw.rect(x - w / 2 + 3, top + h - fh + w / 2, 2, fh - w, DG.shine) end
			end
			Draw.rect(x - w / 2, top + h * 0.3, w, 1.5, DG.mark)
			local iy = top + h + 10
			Draw.shape("circle", x - d / 2, iy, d, d, DG.rim)
			local ic = (v > 0.05 or cold) and c or WHITE
			if DG.pic then
				local uv, gs = DG.uv, d * 0.76 + 2 * beat
				uv[1], uv[2] = (cell % 2) / 2, (cell // 2) / 2
				uv[3], uv[4] = uv[1] + 0.5, uv[2] + 0.5
				Draw.image(DG.pic, x - gs / 2, iy + (d - gs) / 2, gs, gs, ic, uv)
			else
				DG.letter.color = ic
				Draw.text(letter, x, iy + d / 2 - 6, DG.letter)
			end
		end
		UI.hud(function(dt: number)
			if (SLOW.hold_t or 0) <= 0 then return end
			SLOW.hold_t -= (dt or 0)
			if S.mode ~= "drilling" then return end
			if UI.busy and UI.busy() then return end
			local cx, by, bw = Draw.width() / 2, 1080 * 0.64 - 104, 300
			local p = math.clamp(S.progress, 0, 1)
			local cap = 15
			local size = Draw.cap_size and Draw.cap_size(cap, "condensed") or cap / 0.7
			DG.l.size, DG.r.size = size, size
			local jam = S.jam > 0
			DG.l.color = jam and DG.ice or WHITE
			local pct = math.floor(p * 100)
			if pct ~= DG.pct then DG.pct, DG.pct_s = pct, string.format("%d%%", pct) end
			local title = jam and TX.L("PERCEUSE BLOQUEE") or SLOW.hold_paused and TX.F("EN PAUSE - MAINTIENS %s", string.upper(btn(CFG.key_interact, CFG.pad_interact))) or TX.L("PERCAGE")
			shadowed(title, cx - bw / 2, by - cap - 11, DG.l)
			shadowed(DG.pct_s, cx + bw / 2, by - cap - 11, DG.r)
			Draw.round_rect(cx - bw / 2 - 2, by - 2, bw + 4, 12, 6, DG.rim)
			Draw.round_rect(cx - bw / 2, by, bw, 8, 4, DG.bar)
			if p > 0 then Draw.round_rect(cx - bw / 2, by, math.max(8, bw * p), 8, 4, PINK) end

			-- jauges verticales : chauffe (flamme, flocon quand elle refroidit) et bruit (oreille)
			local g = (vise :: any).gameui
			if not DG.pic and DG.tries < 5 and g and g.picture_load then
				DG.wait -= (dt or 0)
				if DG.wait <= 0 then
					DG.wait, DG.tries = 1.0, DG.tries + 1
					local okp, key = pcall(g.picture_load, "bhm_images/gauges.png", "bhm_gauges_2x2")
					if okp and type(key) == "string" then DG.pic = { key = key, name = "bhm_gauges_2x2" }
					elseif DG.tries == 1 then log_("bhm_images/gauges.png not loaded: icons replaced by letters") end
				end
			end
			DG.t = (DG.t + (dt or 0)) % 1000
			if CFG.heat_enabled then DG.gauge(cx - (CFG.noise_enabled and 42 or 0), by + 24, S.heat, jam and 2 or 0, jam, "C") end
			if CFG.noise_enabled then DG.gauge(cx + (CFG.heat_enabled and 42 or 0), by + 24, S.noise, 1, false, "B") end
		end)
		-- rend au jeu ses images de lueur quand plus rien ne les affiche
		UI.hud(function()
			if GAUGE.held and ACQ.t <= 0 then
				local g = (vise :: any).gameui
				if g and g.texture_set_release then pcall(g.texture_set_release, GAME_HUD_SET) end
				GAUGE.held, GAUGE.set = false, false
			end
		end)
	end)
end

local function stop_drilling(ped, reason: string): ()
	snd_stop()
	stop_drill_anim(ped)
	if ped then nat(N.CLEAR_TASKS, ped, false, false) end
	S.mode = "idle"
	S.vault = nil
	if reason ~= "" then
		local why = string.match(reason, " %- (.+)%.?$")
		ACQ.tell("Percage interrompu", why and string.gsub(why, "%.$", "") or nil, false, reason)
	end
end

local function open_vault(ped, vi: number): ()
	-- l etat d abord : les animations qui suivent durent plusieurs images
	S.mode, S.vault, S.progress = "idle", nil, 0.0
	S.robbed[vi] = true
	snd_stop()
	stop_drill_anim(ped, true)
	if CFG.drill_anim then
		nat(N.STOP_ANIM_TASK, ped, j32(DRILL_DICT), j32(DRILL_EXIT), ANIM_BLEND)
	else
		nat(N.CLEAR_TASKS, ped, false, false)
	end
	SLOW.paid, SLOW.live = nil, nil
	SLOW.cd_start(vi, "vault opened")
	if not S.alarm_off[vi] then
		SLOW.spot(ped, "Alarme active", CFG.wanted_on_alarm)
		ACQ.tell("Coffre-fort ouvert", "Lalarme sest declenchee : recule", true, "Lalarme du coffre-fort sest declenchee ! Recule : la porte va souvrir.")
	elseif S.seen then
		ACQ.tell("Coffre-fort ouvert", "Tu es reperee : recule", true, "Coffre-fort ouvert, tu es reperee. Recule : la porte va souvrir.")
	else
		ACQ.tell("Coffre-fort ouvert", "Discretion reussie : recule, la porte va souvrir", false, "Le coffre-fort est ouvert. Lalarme ne sest pas declenchee. Recule : la porte va souvrir.")
	end
	S.pending_open = vi
end

local RACK_KEYS = { "0x1D76C3A09945F3A7" }

local function in_area(v: any, x: number, y: number, z: number): boolean
	if z < v.lo or z > v.hi then return false end
	local area = v.area
	local inside, j = false, #area
	for i = 1, #area do
		local a, b = area[i], area[j]
		if (a.y > y) ~= (b.y > y) and x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x then inside = not inside end
		j = i
	end
	return inside
end

local function in_bank_interior(v: any, x: number, y: number, z: number): boolean
	return in_area(v, x, y, z) or dist(x, y, z, v.door.x, v.door.y, v.door.z) <= 4.0
end

local D_HD2 = "ambient@iteminteraction@inspection@misc@harddrive@righthand@female@2h"
N.ANIM_TIME = { "0x61D7758C9D8ADFC7", "h,u32,u32->f32" }
local function anim_once(ped, dict: string, clip: string, at: number?, fn: (() -> ())?, cut: boolean?): (boolean, number)
	local dh, ch = j32(dict), j32(clip)
	nat(N.REQ_ANIM_DICT, dh)
	for _ = 1, 120 do
		if nat(N.ANIM_DICT_LOADED, dh) == true then break end
		vise.wait(0)
	end
	nat(N.PLAY_SCRIPTED_ANIM, ped, anim_params(dh, ch, { name = "once", dur = -1, flags = 0 }))
	local n, seen, done = 0, false, fn == nil
	for f = 1, 480 do
		vise.wait(0)
		local on = nat(N.IS_PLAYING_ANIM, ped, dh, ch, 3) == true
		if on then
			seen = true
			n = f
			if not done then
				local ph = nat(N.ANIM_TIME, ped, dh, ch)
				if type(ph) == "number" and ph >= (at or 0.5) then
					done = true
					log_(string.format("anim: %s phase %.2f at frame %d", clip, ph, f))
					pcall(fn :: any)
					if cut then return true, f end
				end
			end
		elseif seen or f > 20 then break end
	end
	if not done and fn then pcall(fn) end
	return seen, n
end
N.PED_BONE = { "0x41A551CEC0BD72F7", "h,i32->i32" }
N.BONE_BY_NAME = { "0x3893EDB145357016", "h,u32->i32" }
N.ATTACH = { "0x54F86920946442C7", "h,h,i32,v3,v3,b,b,b,b,i32->" }
local HAND = { ent = nil :: any, bone = -1, grab = false :: any,
	fits = {
		carry = { x = -0.10, y = 0.0, z = 0.35, rx = -75, ry = -15, rz = 30 },
		look = { x = 0.12, y = 0.02, z = -0.05, rx = -90, ry = -60, rz = 30 },
	} :: any, fit = nil :: any }
HAND.fit = HAND.fits.carry
local function hand_bone(ped): number
	local tries = {
		{ "GET_PED_BONE_INDEX 28422 (PH_R_Hand)", function() return nat(N.PED_BONE, ped, 28422) end },
		{ "GET_PED_BONE_INDEX 57005 (SKEL_R_Hand)", function() return nat(N.PED_BONE, ped, 57005) end },
		{ "BY_NAME PH_R_Hand", function() return nat(N.BONE_BY_NAME, ped, vise.joaat("PH_R_Hand")) end },
		{ "BY_NAME SKEL_R_Hand", function() return nat(N.BONE_BY_NAME, ped, vise.joaat("SKEL_R_Hand")) end },
	}
	local pick = -1
	for _, t in ipairs(tries) do
		local ok, b = pcall(t[2])
		log_(string.format("hand drill: %s -> %s", t[1], tostring(ok and b or "error")))
		if pick < 1 and ok and type(b) == "number" and b > 0 then pick = b end
	end
	return pick
end
local function hand_attach(ped): ()
	if not HAND.ent or HAND.bone < 1 then return end
	local f = HAND.fit
	nat(N.ATTACH, HAND.ent, ped, HAND.bone, f.x, f.y, f.z, f.rx, f.ry, f.rz, false, false, false, true, 2)
end
local function hand_use(mode: string, ped): ()
	HAND.fit = HAND.fits[mode]
	hand_attach(ped)
end
local function hand_remove(): ()
	local h = HAND.ent
	HAND.ent = nil
	if h and vise.native.handle_valid(h) and nat(N.ENTITY_EXISTS, h) == true then
		nat(N.DELETE_OBJECT, buffer.fromstring(h))
	end
end
local COUNTER = { ent = nil :: any, kit = false, retry = 0.0, base = nil :: any,
	fit = { fwd = 0.57, side = -0.04, up = -0.13, yaw = 75, pitch = -270, roll = 0 } }
local PICK_SPOT: any = { x = -1220.5557, y = 84.1378, z = 1.0563, h = 3.3055 }
local function pickup_snap(ped): ()
	if not PICK_SPOT then return end
	nat(N.SET_COORDS, ped, PICK_SPOT.x, PICK_SPOT.y, PICK_SPOT.z, false, false, false, 0.0)
	nat(N.SET_ENTITY_HEADING, ped, PICK_SPOT.h)
end
local function counter_remove(): ()
	local h = COUNTER.ent
	COUNTER.ent = nil
	COUNTER.kit = false
	if h and vise.native.handle_valid(h) and nat(N.ENTITY_EXISTS, h) == true then
		nat(N.DELETE_OBJECT, buffer.fromstring(h))
	end
end
local function counter_pose(ped): ()
	local h = COUNTER.ent
	if not h then return end
	local x, y, z = nat(N.GET_ENTITY_COORDS, ped, true)
	local hd = nat(N.GET_ENTITY_HEADING, ped) or 0.0
	if type(x) ~= "number" then return end
	if COUNTER.base == nil then COUNTER.base = PICK_SPOT or { x = x, y = y, z = z, h = hd } end
	local b = COUNTER.base
	local f = COUNTER.fit
	local fx, fy = -math.sin(b.h), math.cos(b.h)
	local rx, ry = math.cos(b.h), math.sin(b.h)
	nat(N.SET_COORDS, h, b.x + fx * f.fwd + rx * f.side, b.y + fy * f.fwd + ry * f.side, b.z + f.up, false, false, false, 0.0)
	nat(N.SET_ROT, h, math.rad(f.pitch), math.rad(f.roll), b.h + math.rad(f.yaw), 2, false)
end
local function drills_sweep(x: number, y: number, z: number, r: number): number
	local n = 0
	for _ = 1, 10 do
		local h = nat(N.CLOSEST_OBJ, x, y, z, r, DRILL_PROP_KEY, "0x0000000000000000", false)
			or nat(N.CLOSEST_OBJ, x, y, z, r, DRILL_PROP_KEY, "0x0000000000000000", true)
		if not (h and vise.native.handle_valid(h) and nat(N.ENTITY_EXISTS, h) == true) then break end
		nat(N.DELETE_OBJECT, buffer.fromstring(h))
		n += 1
		vise.wait(0)
	end
	if n > 0 then log_(string.format("pickup: removed %d leftover drill(s)", n)) end
	return n
end
local T_ENTER = "ambient@scenarios@carry@pickup@hammer@counter@male_a@average@stand_enter"
local T_BASE = "ambient@scenarios@carry@pickup@hammer@counter@male_a@average@base"
local T_EXIT = "ambient@scenarios@carry@pickup@hammer@counter@male_a@average@stand_exit_withprop"
local TOOL = { side = "enter_back_rf", grab_at = 0.40, lift_fit = "look" }
COUNTER.spawn = function(ped): boolean
	local p = PICK_SPOT
	if not p then return false end
	drills_sweep(p.x, p.y, p.z + 0.5, 4.0)
	nat(N.REQ_MODEL, DRILL_PROP_KEY, false)
	for _ = 1, 120 do
		if nat(N.MODEL_LOADED, DRILL_PROP_KEY) == true then break end
		vise.wait(0)
	end
	local r = nat(N.CREATE_OBJECT, DRILL_PROP_KEY, p.x, p.y, p.z + 1.0, false)
	if r ~= 1 then
		COUNTER.fails = (COUNTER.fails or 0) + 1
		if COUNTER.fails == 1 or COUNTER.fails % 20 == 0 then
			log_(string.format("pickup: VISE refused the counter drill spawn (%s), try %d", tostring(r), COUNTER.fails))
		end
		return false
	end
	for _ = 1, 180 do
		vise.wait(0)
		local h = nat(N.CLOSEST_OBJ, p.x, p.y, p.z + 1.0, 1.5, DRILL_PROP_KEY, "0x0000000000000000", true)
			or nat(N.CLOSEST_OBJ, p.x, p.y, p.z + 1.0, 1.5, DRILL_PROP_KEY, "0x0000000000000000", false)
		if h and vise.native.handle_valid(h) then
			COUNTER.ent = h
			COUNTER.kit = true
			COUNTER.base = p
			nat(N.SET_COLLISION, h, false, false, false)
			nat(N.FREEZE, h, true)
			counter_pose(ped)
			log_("pickup: the drill is on Yasmani's counter")
			return true
		end
	end
	log_("pickup: counter drill not found after the spawn")
	return false
end
COUNTER.pickup = function(ped): boolean
	if not COUNTER.ent then return false end
	pickup_snap(ped)
	HAND.bone = hand_bone(ped)
	local function grab()
		local h = COUNTER.ent
		COUNTER.ent = nil
		COUNTER.kit = false
		if h then
			nat(N.FREEZE, h, false)
			HAND.ent = h
			hand_use(TOOL.lift_fit, ped)
		end
	end
	do
		local dicts = { T_ENTER, T_BASE, T_EXIT, D_HD2 }
		for _, d in ipairs(dicts) do nat(N.REQ_ANIM_DICT, j32(d)) end
		for _ = 1, 240 do
			local all = true
			for _, d in ipairs(dicts) do
				if nat(N.ANIM_DICT_LOADED, j32(d)) ~= true then all = false end
			end
			if all then break end
			vise.wait(0)
		end
	end
	yas_say("La voila. Attention, elle est plus lourde quelle en a lair.")
	local steps = { { T_ENTER, TOOL.side }, { T_BASE, "base" }, { T_EXIT, "exit_front", TOOL.grab_at, grab } }
	for _, st in ipairs(steps) do
		local ok, frames = anim_once(ped, st[1], st[2], st[3], st[4], st[5])
		log_(string.format("pickup: %s played=%s, ~%d frames", st[2], tostring(ok), frames))
	end
	if not HAND.ent then grab() end
	hand_use("look", ped)
	local function rev()
		local px, py, pz = nat(N.GET_ENTITY_COORDS, ped, true)
		if type(px) == "number" and type(vise.audio) == "table" then
			pcall(vise.audio.play_at, "bhm_sounds/drill_start.wav", px, py, pz + 1.0, { near = 2, far = 20, volume = 0.8 })
		end
	end
	for _, st in ipairs({ { D_HD2, "base" }, { D_HD2, "flip_to_back", 0.3, rev }, { D_HD2, "flipped_base" }, { D_HD2, "flip_to_front" } }) do
		local ok, frames = anim_once(ped, st[1], st[2], st[3], st[4])
		log_(string.format("pickup: look %s played=%s, ~%d frames", st[2], tostring(ok), frames))
		if not ok then break end
	end
	hand_use("look", ped)
	anim_once(ped, D_HD2, "putaway", 0.5, function() hand_remove() end)
	hand_remove()
	return true
end


local SCAN_ACC = 0.0
local GUARD = { on = false, t = 0.0, n = 0, hold = false, max = 5 }
N.SET_MAX_WANTED = { "0x11DC91E6D75B42D3", "i32->" }
N.GET_MAX_WANTED = { "0x1D4867B52FB3052E", "->i32" }

SLOW.cd = {} -- coffre -> fin du delai (secondes)

function SLOW.now(): number
	local ok, t = pcall(function() return (vise :: any).time.now() end)
	if ok and type(t) == "number" then return t end
	return SLOW.clock or 0 -- sans horloge : temps de jeu depuis le chargement
end

-- coffre bloque par le delai (pas pendant le braquage en cours, ni quand il vient d etre ouvert)
function SLOW.blocked(vi: number): boolean
	return SLOW.live ~= vi and not S.robbed[vi] and SLOW.cd_left(vi) > 0
end

function SLOW.cd_left(vi: number): number
	local e = SLOW.cd[vi]
	if not e or CFG.cooldown_minutes <= 0 then return 0 end
	local left = math.min(e - SLOW.now(), CFG.cooldown_minutes * 60)
	if left <= 0 then
		SLOW.cd[vi] = nil
		return 0
	end
	return left
end

function SLOW.cd_start(vi: number, why: string): ()
	if CFG.cooldown_minutes <= 0 then return end
	SLOW.cd[vi] = SLOW.now() + CFG.cooldown_minutes * 60
	save_state()
	log_(string.format("cooldown: bank %d, %d min (%s)", vi, CFG.cooldown_minutes, why))
end

save_state = function(): ()
	local a, f, c, k = {}, {}, {}, {}
	for i, e in pairs(SLOW.cd) do c[#c + 1] = { i = i, t = e } end
	for i, id in pairs(SLOW.close) do k[#k + 1] = { i = i, id = id } end
	for i, on in pairs(S.alarm_off) do if on then a[#a + 1] = i end end
	for i, on in pairs(S.footage_off) do if on then f[#f + 1] = i end end
	pcall(vise.storage.set, "state", { alarm_off = a, footage_off = f, cooldown = c, close = k })
end
local function load_state(): ()
	local ok, st = pcall(vise.storage.get, "state")
	if ok and type(st) == "table" then
		for _, k in ipairs({ "alarm_off", "footage_off", "cooldown", "close" }) do -- sauvegarde abimee : on repart de zero
			if type(st[k]) ~= "table" then st[k] = {} end
		end
		for _, i in ipairs(st.alarm_off or {}) do S.alarm_off[i] = true end
		for _, i in ipairs(st.footage_off or {}) do S.footage_off[i] = true end
		local real = SLOW.now() > 1000000000 -- sans vraie heure, un delai garde ne veut plus rien dire
		for _, c in ipairs(st.cooldown or {}) do
			if real and type(c) == "table" and type(c.i) == "number" and type(c.t) == "number" then SLOW.cd[c.i] = c.t end
		end
		for _, k in ipairs(st.close or {}) do
			if type(k) == "table" and type(k.i) == "number" and type(k.id) == "number" and VAULTS[k.i] then SLOW.close[k.i] = k.id end
		end
	end
end
local STORY = { done = false, t = 10.0, after = nil :: any, before = nil :: any, clear = 0, said = false }
function STORY.past(dt: number): boolean
	if STORY.done then return true end
	STORY.t += dt
	if STORY.t < 10.0 then return false end
	STORY.t = 0.0
	local st = (vise :: any).story
	local function give_up(why: string): boolean
		if not STORY.said then
			STORY.said = true
			log_("story check off (" .. why .. "): Yasmani gets in touch on the timer")
		end
		STORY.done = true
		return true
	end
	if type(st) ~= "table" or type(st.list_missions) ~= "function" or type(st.flow_active_count) ~= "function" then
		return give_up("this VISE has no story reading")
	end
	if not STORY.after then
		local ok, list = pcall(st.list_missions)
		if not ok or type(list) ~= "table" then return give_up("no mission list") end
		local after, before, n = {}, {}, 0
		for _, e in ipairs(list) do
			if type(e) == "table" and type(e.node) == "number" and type(e.chapter) == "number" then
				if e.chapter >= 5 or e.title == "Sunset" or e.title == "Starting From Zero" then
					after[e.node] = true
					n += 1
				else
					before[e.node] = true
				end
			end
		end
		if n == 0 then return give_up("VCIA Takedown's later missions not found") end
		STORY.after, STORY.before = after, before
	end
	local okc, count = pcall(st.flow_active_count)
	if not okc or type(count) ~= "number" then return false end
	local open_before = false
	for i = 0, count - 1 do
		local okn, h = pcall(st.flow_active_node, i)
		if okn and STORY.after[h] then
			STORY.done = true
			log_(string.format("story: past VCIA Takedown (active node 0x%08X) - Yasmani gets in touch in %d s", h,
				math.floor(CFG.yasmani_text_after)))
			SLOW.save_settings()
			return true
		end
		if okn and STORY.before[h] then open_before = true end
	end
	local okm, in_mission = pcall(st.is_mission_active)
	if open_before or (okm and in_mission == true) then
		STORY.clear = 0
		return false
	end
	STORY.clear = (STORY.clear or 0) + 1
	if STORY.clear >= 3 then
		STORY.done = true
		log_(string.format("story: no mission up to VCIA Takedown open (%d active nodes) - Yasmani gets in touch in %d s",
			count, math.floor(CFG.yasmani_text_after)))
		SLOW.save_settings()
		return true
	end
	return false
end

local FREED_ON_LOAD = false

local FAR = { on = false, t = 1.0, r = 75.0 }
local EMPTY_LINES = {}
local function quiet_here(x: number, y: number, z: number): boolean
	if S.mode ~= "idle" or S.pending_open or MG.on then return false end
	for _, r in ipairs(OPENED) do
		if r.vault then return false end -- une porte est tenue ouverte (une porte refermee n a plus de coffre)
	end
	if GUARD.on or GUARD.hold or ACQ.t > 0 or ACQ.m.t > 0 or S.toast_t > 0 or (S.obj_t or 0) > 0 then return false end
	if next(S.robbed) ~= nil or next(S.alarm_off) ~= nil or next(S.footage_off) ~= nil then return false end
	-- rester eveille tant qu il reste un reperage ou des jauges a effacer (sinon ils restent bloques)
	if S.seen or (S.heat or 0) > 0 or (S.noise or 0) > 0 or (S.grace or 0) > 0 then return false end
	if YAS.list ~= nil or YAS.pick or COUNTER.ent ~= nil or HAND.ent ~= nil then return false end
	if nearest_vault(x, y, z, FAR.r) then return false end
	if SHOP and dist(x, y, z, SHOP.x, SHOP.y, SHOP.z) <= FAR.r then return false end
	if PICK_SPOT and dist(x, y, z, PICK_SPOT.x, PICK_SPOT.y, PICK_SPOT.z) <= FAR.r then return false end
	return true
end

if UI then
	vise.on_tick(function(dt: number)
		UI_KEEP = math.max(0, UI_KEEP - (dt or 0))
		if (FAR.on or SLOW.paused) and UI_KEEP <= 0 then return end
		pcall(YAS.follow)
		pcall(UI.tick, dt)
		pcall(YAS.show)
	end)
end

local function kit_text_tick(dt: number): ()
	if not CFG.kit_required then return end
	if not KIT.texted and not KIT.drill and (not CFG.kit_after_story or STORY.past(dt)) then
		KIT_T = KIT_T + dt
		if KIT_T >= CFG.yasmani_text_after then
			KIT.texted = true
			save_kit()
			notice("Yasmani", CFG.yasmani_words)
		end
	end
end

SLOW.vols = { 1.0, 0.75, 0.5, 0.25, 0.1, 0.0 }
SLOW.menu_t = 0.0
SLOW.SLOTS = {
	{ id = "drill", name = "Commencer le percage" },
	{ id = "stop", name = "Arreter le percage" },
	{ id = "interact", name = "Interagir (Yasmani, alarme, maintenir le percage)" },
}
SLOW.DEF = {} :: { [string]: string }
for _, sl in SLOW.SLOTS do
	SLOW.DEF["key_" .. sl.id], SLOW.DEF["pad_" .. sl.id] = CFG["key_" .. sl.id], CFG["pad_" .. sl.id]
end
SLOW.KEYS = { "SPACE", "SHIFT", "CTRL", "LALT", "TAB", "CAPSLOCK", "MOUSE3", "MOUSE4", "MOUSE5",
	"NUMPAD0", "NUMPAD1", "NUMPAD2", "NUMPAD3", "NUMPAD4", "NUMPAD5", "NUMPAD6", "NUMPAD7", "NUMPAD8", "NUMPAD9",
	"F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12" } :: { string }
for c = string.byte("A"), string.byte("Z") do
	local ch = string.char(c)
	if not string.find("WASD", ch, 1, true) then table.insert(SLOW.KEYS, 1, ch) end
end
for d = 0, 9 do table.insert(SLOW.KEYS, tostring(d)) end
SLOW.PADS = { "A", "B", "X", "Y", "LB", "RB", "LT", "RT", "LS", "RS", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT" }
function SLOW.bind_extra(): ()
	if SLOW.ex_k == CFG.key_interact and SLOW.ex_p == CFG.pad_interact then return end
	SLOW.ex_k, SLOW.ex_p = CFG.key_interact, CFG.pad_interact
	pcall(UI.input.bind, "extra", { CFG.key_interact }, { CFG.pad_interact }, CFG.key_interact, CFG.pad_interact)
end
function SLOW.load_keys(keys: any): ()
	local OLD = { key_stop = "X", key_drill = "F", pad_stop = "B", pad_drill = "Y" }
	for k, e in keys do
		if type(k) == "string" and SLOW.DEF[k] ~= nil then
			if type(e) == "table" and type(e.v) == "string" and e.v ~= "" and e.file == SLOW.DEF[k] then
				CFG[k] = e.v
			elseif type(e) == "string" and e ~= "" and e ~= OLD[k] and SLOW.DEF[k] == OLD[k] then
				CFG[k] = e
			end
		end
	end
end
function SLOW.save_settings(): ()
	local keys = {}
	for k, def in SLOW.DEF do
		if CFG[k] ~= def then keys[k] = { v = CFG[k], file = def } end
	end
	pcall(vise.storage.set, "settings", { story_done = STORY.done, drill_volume = CFG.drill_sound_volume, keys = keys, language = TX.choice })
end
function SLOW.vol_label(): string
	local v = CFG.drill_sound_volume
	return v <= 0 and TX.L("Son de la perceuse : desactive") or TX.F("Son de la perceuse : %d %%", math.floor(v * 100 + 0.5))
end
function SLOW.key_label(sl: any): string
	if SLOW.cap and SLOW.cap.slot == sl then return TX.F("%s: maintiens la nouvelle touche ou le nouveau bouton...", TX.L(sl.name)) end
	return string.format("%s: %s  /  %s", TX.L(sl.name), tostring(CFG["key_" .. sl.id]), SLOW.pad_label(tostring(CFG["pad_" .. sl.id])))
end
function SLOW.relabel(): ()
	local page = SLOW.page
	if not page then return end
	for _, sl in SLOW.SLOTS do page:set_label("key_" .. sl.id, SLOW.key_label(sl)) end
end
SLOW.DESC = "Selectionne cette option, ferme le menu, puis maintiens la nouvelle touche ou le nouveau bouton de la manette pendant 1 seconde (tu as 10 secondes)."
function SLOW.lang_label(): string
	local names = TX.tab and TX.tab.names or {}
	local name = names[TX.lang] or TX.lang
	return TX.F("Langue : %s", TX.choice == "auto" and "Auto (" .. name .. ")" or name)
end
-- tout le menu dans la langue choisie
function SLOW.retranslate(): ()
	SLOW.ptext_n = -999
	for _, k in ipairs({ "take", "buy" }) do
		if YAS[k] then pcall(function() YAS[k]:hide() end) YAS[k] = nil end
	end
	pcall(yas_shop_close)
	YAS.packs = nil
	local page = SLOW.page
	if not page then return end
	pcall(function()
		if CFG.language == "auto" then page:set_label("language", SLOW.lang_label()) end
		page:set_label("story_done", TX.L("Ignorer la verification de mission (VCIA Takedown terminee)"))
		page:set_label("give_kit", TX.L("Me donner le kit de percage maintenant"))
		page:set_label("drill_volume", SLOW.vol_label())
		page:set_label("key_reset", TX.L("Reinitialiser les touches et boutons"))
		SLOW.relabel()
		page.description = TX.F("Perfect Heist %s - parametres", MOD_VERSION)
		local items = page._items_by_id
		local function desc(id: string, text: string) if items and items[id] then items[id].description = text end end
		desc("language", TX.L("Selectionner pour changer : automatique, francais, anglais, allemand, russe."))
		desc("story_done", TX.L("Active : Yasmani te contacte sans attendre la mission VCIA Takedown. A utiliser avec une sauvegarde ayant deja depasse cette mission ou une histoire terminee."))
		desc("give_kit", TX.F("Sans passer par Yasmani : tu obtiens immediatement la perceuse et %d charges.", CFG.kit_gift_charges))
		desc("drill_volume", TX.L("Selectionner pour modifier : 100, 75, 50, 25, 10 %, desactive."))
		desc("key_reset", TX.L("Restaurer les touches definies dans le fichier de configuration."))
		for _, sl in SLOW.SLOTS do desc("key_" .. sl.id, TX.L(SLOW.DESC)) end
		SLOW.bridge:sync(true)
	end)
end
function SLOW.next_lang(): ()
	local order = TX.tab and TX.tab.order or {}
	local i = TX.choice == "auto" and 0 or table.find(order, TX.choice) or 0
	TX.choice = order[i + 1] or "auto"
	TX.use(TX.choice ~= "auto" and TX.choice or TX.game or "en")
	TX.tries, TX.wait = 0, 0.0
	SLOW.save_settings()
	SLOW.retranslate()
	log_("language: " .. TX.choice .. " (" .. TX.lang .. ")")
end
do
	local okd, saved = pcall(vise.storage.get, "settings")
	if okd and type(saved) == "table" then
		if saved.story_done == true then STORY.done = true end
		if type(saved.drill_volume) == "number" then CFG.drill_sound_volume = math.clamp(saved.drill_volume, 0, 1) end
		if type(saved.keys) == "table" then SLOW.load_keys(saved.keys) end
		if CFG.language == "auto" and type(saved.language) == "string" and (saved.language == "auto" or TX.tab and table.find(TX.tab.order, saved.language)) then
			TX.choice = saved.language
			if TX.choice ~= "auto" then TX.use(TX.choice) end
		end
		SLOW.bind_extra()
	end
	local okm, MB = pcall(require, "menu_bridge")
	if okm and type(MB) == "table" and type((vise :: any).menu) == "table" then
		local okb, err = pcall(function()
			local bridge = MB.new()
			local page = bridge:add_menu("bank_heist_mod", "Perfect Heist", TX.F("Perfect Heist %s - parametres", MOD_VERSION))
			SLOW.bridge, SLOW.page = bridge, page
			if TX.tab and CFG.language == "auto" then page:add_action("language", SLOW.lang_label(), TX.L("Selectionner pour changer : automatique, francais, anglais, allemand, russe."), SLOW.next_lang) end
			page:add_toggle("story_done", TX.L("Ignorer la verification de mission (VCIA Takedown terminee)"),
				TX.L("Active : Yasmani te contacte sans attendre la mission VCIA Takedown. A utiliser avec une sauvegarde ayant deja depasse cette mission ou une histoire terminee."),
				STORY.done, function(on: boolean)
					STORY.done, STORY.t, STORY.clear = on, 10.0, 0
					SLOW.save_settings()
					log_("settings: mission check skipped = " .. tostring(on))
				end)
			page:add_action("give_kit", TX.L("Me donner le kit de percage maintenant"),
				TX.F("Sans passer par Yasmani : tu obtiens immediatement la perceuse et %d charges.", CFG.kit_gift_charges), function()
					if KIT.drill then
						notice("Perfect Heist", TX.F("Tu possedes deja le kit de percage (%d charges).", KIT.charges))
						return
					end
					YAS.at_counter = false
					yas_give()
					log_("settings: vault kit given from the menu")
				end)
			page:add_action("drill_volume", SLOW.vol_label(), TX.L("Selectionner pour modifier : 100, 75, 50, 25, 10 %, desactive."), function()
				local nxt = SLOW.vols[1]
				for i, v in ipairs(SLOW.vols) do
					if CFG.drill_sound_volume > v + 0.001 then
						nxt = v
						break
					end
					if i == #SLOW.vols then nxt = SLOW.vols[1] end
				end
				CFG.drill_sound_volume = nxt
				page:set_label("drill_volume", SLOW.vol_label())
				SLOW.save_settings()
			end)
			for _, sl in SLOW.SLOTS do
				page:add_action("key_" .. sl.id, SLOW.key_label(sl),
					TX.L(SLOW.DESC),
					function()
						SLOW.cap = { slot = sl, t = 12.0, hold = 0.0, cand = nil :: string?, pad = false }
						SLOW.relabel()
						notice("Perfect Heist", TX.F("Ferme le menu, puis maintiens la nouvelle touche 1 seconde : %s", TX.L(sl.name)))
					end)
			end
			page:add_action("key_reset", TX.L("Reinitialiser les touches et boutons"), TX.L("Restaurer les touches definies dans le fichier de configuration."), function()
				for k, v in SLOW.DEF do CFG[k] = v end
				SLOW.cap = nil
				SLOW.relabel()
				SLOW.save_settings()
			end)
			bridge:sync(true)
		end)
		if not okb then
			SLOW.bridge, SLOW.page = nil, nil
			log_("settings menu not available: " .. tostring(err))
		end
	end
end
function SLOW.capture_tick(dt: number): ()
	local c = SLOW.cap
	if not c then return end
	c.t -= dt
	if c.t <= 0 then
		SLOW.cap = nil
		SLOW.relabel()
		notice("Perfect Heist", TX.F("Aucune nouvelle touche detectee pour %s : la configuration reste %s / %s.", TX.L(c.slot.name),
			tostring(CFG["key_" .. c.slot.id]), tostring(CFG["pad_" .. c.slot.id])))
		return
	end
	local found, pad = nil :: string?, false
	for _, k in SLOW.KEYS do
		if key_name(k) then
			found = k
			break
		end
	end
	if not found and pad_on() then
		for _, b in SLOW.PADS do
			if SLOW.pad_val(b) > 0.5 then
				found, pad = b, true
				break
			end
		end
	end
	if found and found == c.cand and pad == c.pad then
		c.hold += dt
	else
		c.cand, c.pad, c.hold = found, pad, 0.0
	end
	if found and c.hold >= 1.0 then
		CFG[(pad and "pad_" or "key_") .. c.slot.id] = found
		SLOW.cap = nil
		SLOW.relabel()
		SLOW.save_settings()
		log_("settings: " .. c.slot.name .. " = " .. found)
		notice("Perfect Heist", TX.F("%s est maintenant regle sur %s.", TX.L(c.slot.name), found))
	end
end
function SLOW.menu_tick(dt: number): ()
	local b = SLOW.bridge
	if not b then return end
	SLOW.capture_tick(dt)
	SLOW.bind_extra()
	SLOW.menu_t += dt
	if SLOW.menu_t < 1.0 then return end
	SLOW.menu_t = 0.0
	pcall(function()
		b:poll()
		if SLOW.page then SLOW.page:set_toggle("story_done", STORY.done) end
		b:sync()
	end)
end
function SLOW.pad_log(): ()
	local inp = vise.input :: any
	local okc, c = pcall(inp.pad_connected)
	local function q(f: any): string
		if type(f) ~= "function" then return "?" end
		local ok, v = pcall(f)
		return ok and tostring(v) or "?"
	end
	SLOW.pad_seen = okc and c == true
	log_(string.format("controller: connected=%s backend=%s type=%s name=%s", tostring(okc and c), q(inp.pad_backend),
		q(inp.pad_type), q(inp.pad_name)))
end
pcall(SLOW.pad_log)

-- braquage rate : on met le site de la banque dans l etat que le jeu lui donne apres une reussite
SLOW.close = {} -- coffre -> site du jeu a fermer
SLOW.BANK_SITE, SLOW.SITE_CLOSED = 0x3A15DB98, 3 -- releves en jeu : banque braquee = 3, banque ouverte = 4

function SLOW.site_info(id: number)
	local b = buffer.create(1024)
	if nat(N.SITE_INFO, id, b) ~= true then return nil, nil end
	return buffer.readu32(b, 32), buffer.readu32(b, 36), buffer.readf32(b, 8), buffer.readf32(b, 12) -- sorte, etat, x, y
end

-- les banques 2 et 3 sont a 80 m l une de l autre : ne jamais fermer le site de la voisine
function SLOW.neighbour(vi: number, sx: number, sy: number): boolean
	local d = VAULTS[vi].door
	local mine = (d.x - sx) ^ 2 + (d.y - sy) ^ 2
	for i = 1, #VAULTS do
		local o = VAULTS[i].door
		local gap = (o.x - sx) ^ 2 + (o.y - sy) ^ 2
		if i ~= vi and gap < mine and gap < 10000 then return true end
	end
	return false
end

function SLOW.close_later(vi: number): ()
	if SLOW.close[vi] then return end
	local d = VAULTS[vi].door
	local id = nat(N.NEAREST_SITE, d.x, d.y, d.z, 100.0, false, false)
	if type(id) == "number" and id > 0 and id < 4294967295 then
		SLOW.close[vi] = id
		save_state() -- gardee si le script redemarre avant la fermeture
	end
end

-- jamais tant que tu es dans la banque : on attend que tu sois a plus de 60 m
function SLOW.close_tick(x: number, y: number, z: number, dt: number): ()
	SLOW.close_t = (SLOW.close_t or 0) - dt
	if SLOW.close_t > 0 then return end
	SLOW.close_t = 1.0
	for vi, id in pairs(SLOW.close) do
		local d = VAULTS[vi].door
		if dist(x, y, z, d.x, d.y, d.z) > 60.0 then
			local kind, before, sx, sy = SLOW.site_info(id)
			if kind then -- nil : le site n est pas charge, on reessaiera
				SLOW.close[vi] = nil
				save_state()
				if SLOW.neighbour(vi, sx, sy) then
					log_("close bank " .. vi .. ": site " .. tostring(id) .. " belongs to the bank next door, left open")
				elseif kind == SLOW.BANK_SITE then
					nat(N.SITE_STATE, id, SLOW.SITE_CLOSED)
					local _, after = SLOW.site_info(id)
					log_("close bank " .. vi .. ": site " .. tostring(id) .. " state " .. tostring(before) .. " -> " .. tostring(after))
				else
					log_("close bank " .. vi .. ": site " .. tostring(id) .. " is not a bank (" .. tostring(kind) .. ")")
				end
			end
		end
	end
end

-- les etoiles montent au niveau demande, elles ne descendent jamais
function SLOW.raise(ped, stars: number): ()
	local cur = nat(N.GET_WANTED, ped)
	if type(cur) ~= "number" or cur < stars then nat(N.SET_WANTED, ped, stars) end
end

-- braquage parfait : quelques points vers Professionnel dans le profil criminel du jeu
function SLOW.reward(): ()
	if CFG.pro_points <= 0 then return end
	local who = nat(N.PRO_WHO)
	if who ~= vise.joaat("jason") and who ~= vise.joaat("lucia") then return end
	local old = nat(N.PRO_GET, who)
	if type(old) ~= "number" or old ~= old or old >= 10 then return end -- deja au maximum
	if (tonumber(nat(N.PRO_BROKEN, who)) or 0) >= 3 then return end -- irrecuperable : le jeu ne note plus
	nat(N.PRO_SET, who, math.min(10, old + CFG.pro_points + (SLOW.pro_clean and CFG.pro_clean or 0)))
	local new = nat(N.PRO_GET, who)
	log_(string.format("criminal profile: %.1f -> %s", old, tostring(new)))
	if type(new) == "number" and new > old then
		local n = math.max(1, math.floor(new - old + 0.5))
		ACQ.tell("Travail de pro", TX.F("Profil criminel +%d", n), false, string.format("Travail de pro : profil criminel +%d.", n))
	end
end

-- passage de Discrete a Reperee : les etoiles tombent tout de suite et plus rien n est bloque
-- vi : la banque concernee pendant une fuite (les banques 2 et 3 sont a 80 m) ; sans elle, la plus proche
function SLOW.spot(ped, reason: string, stars: number, vi: number?): ()
	-- le delai vaut pour chaque banque, meme si tu es deja reperee ; il ne repart pas a chaque tir
	local i = vi
	if not i then
		local px, py, pz = nat(N.GET_ENTITY_COORDS, ped, true)
		if type(px) == "number" then
			local near, n = nearest_vault(px, py, pz, CFG.bank_radius)
			if near then i = n end
		end
	end
	if i then
		if SLOW.cd_left(i) <= 0 then
			SLOW.cd_start(i, reason)
			SLOW.live = i -- tu peux finir ce braquage : le delai ne bloque le coffre qu apres ton depart
		end
		if CFG.close_failed_bank then SLOW.close_later(i) end
	end
	if S.seen then SLOW.raise(ped, stars) return end -- deja reperee : une nouvelle alerte fait remonter les etoiles
	S.seen = true
	S.grace = 0
	if GUARD.hold then
		GUARD.hold = false
		nat(N.SET_MAX_WANTED, GUARD.max)
	end
	SLOW.raise(ped, stars)
	MG.radio_t = 2.5
	ACQ.tell("Tu es reperee", reason, true, "Tu es reperee : " .. reason)
end

-- pendant une mission du jeu, le mod se tait : pas d invites, pas d etoiles touchees, pas de banque fermee
function SLOW.mission_pause(ped, dt: number): boolean
	SLOW.mission_t = (SLOW.mission_t or 0) - dt
	if SLOW.mission_t <= 0 then
		SLOW.mission_t = 0.5
		local st = (vise :: any).story
		local ok, on = false, false
		if CFG.pause_in_missions and type(st) == "table" and type(st.is_mission_active) == "function" then
			ok, on = pcall(st.is_mission_active)
		end
		if ok and on == true then SLOW.mission_seen = SLOW.clock end
	end
	-- 3 s de repit : le signal peut sauter un instant entre deux etapes d une mission
	local busy = SLOW.mission_seen ~= nil and SLOW.clock - SLOW.mission_seen < 3.0
	if SLOW.paused then
		if busy then return true end
		SLOW.paused = false
		log_("mission over: mod resumed")
		return false
	end
	-- un braquage deja commence va jusqu au bout
	if not busy or S.mode ~= "idle" or S.pending_open or next(S.robbed) ~= nil then return false end
	SLOW.paused = true
	log_("mission active: mod paused")
	if MG.on then MG.stop() end

	-- tout rendre au jeu
	if GUARD.hold then
		GUARD.hold = false
		nat(N.SET_MAX_WANTED, GUARD.max)
	end
	if GUARD.on then
		GUARD.on = false
		pcall(vise.storage.set, "alarm_guard", 0)
	end
	S.seen, S.came_wanted, S.grace = false, nil, 0
	S.heat, S.noise, S.jam = 0.0, 0.0, 0.0
	-- et vider l ecran
	for slot, P in WP do if P.id then wp_drop(slot) end end
	pcall(yas_shop_close)
	pcall(yas_tick, false, false, false)
	STATUS.lines, STATUS.badges = EMPTY_LINES, nil
	ACQ.t, ACQ.m.t, S.toast_t, S.obj_t = 0, 0, 0, 0
	UI_KEEP = math.max(UI_KEEP, 1.0)
	notice("Perfect Heist", "En pause pendant la mission.")
	return true
end

vise.on_tick(function(dt: number)
	LOGN = 0
	SLOW.clock = (SLOW.clock or 0) + (dt or 0)
	WP.kit.want, WP.buy.want = false, false
	if S.toast_t > 0 then S.toast_t = S.toast_t - (dt or 0) end
	if (S.obj_t or 0) > 0 then S.obj_t -= (dt or 0) end
	SLOW.menu_tick(dt or 0)
	if TX.load then TX.load(dt or 0) end
	if not SLOW.pad_seen and SLOW.menu_t == 0.0 and pad_on() then pcall(SLOW.pad_log) end
	if not vise.native.available() then return end
	local ped = player()
	if not ped then return end
	if TX.tab and TX.auto() then SLOW.retranslate() end
	local x, y, z = nat(N.GET_ENTITY_COORDS, ped, true)
	if type(x) ~= "number" then return end

	if not FREED_ON_LOAD then
		FREED_ON_LOAD = true
		local dh = j32(DRILL_DICT)
		for _, c in ipairs({ DRILL_ENTER, DRILL_EXIT, DRILL_CLIPS[1], DRILL_CLIPS[2], DRILL_CLIPS[3] }) do
			if nat(N.IS_PLAYING_ANIM, ped, dh, j32(c), 3) == true then
				nat(N.CLEAR_TASKS, ped, false, false)
				log_("freed Lucia from a drill clip left over from before the reload")
				break
			end
		end
		log_(string.format("checks: dead=%s foes=%s bullet=%s boom=%s", tostring(nat(N.DEAD, ped)),
			tostring(nat(N.FOES, ped, x, y, z, 30.0, 0)), tostring(nat(N.BULLET, x, y, z, 8.0, false)),
			tostring(nat(N.EXPLOSION, -1, x, y, z, 30.0))))
	end
	if not NAMES_RESOLVED then pcall(resolve_names) end
	if SLOW.mission_pause(ped, dt or 0) then return end
	-- braquage en cours termine des que tu es a plus de 60 m (comme la fermeture de la banque)
	if SLOW.live then
		local d = VAULTS[SLOW.live].door
		if dist(x, y, z, d.x, d.y, d.z) > 60.0 then SLOW.live = nil end
	end
	if SLOW.paid then
		local d = VAULTS[SLOW.paid].door
		if dist(x, y, z, d.x, d.y, d.z) > 60.0 then SLOW.paid = nil end
	end
	if next(SLOW.close) then SLOW.close_tick(x, y, z, dt or 0) end
	FAR.t = FAR.t + (dt or 0)
	if FAR.t >= 0.5 then
		FAR.t = 0.0
		local was = FAR.on
		FAR.on = quiet_here(x, y, z)
		if FAR.on and not was then
			for slot, P in WP do if P.id then wp_drop(slot) end end
			pcall(yas_tick, false, false, false)
			STATUS.lines, STATUS.badges = EMPTY_LINES, nil
			UI_KEEP = math.max(UI_KEEP, 1.0)
		end
	end
	if FAR.on then
		kit_text_tick(dt or 0)
		return
	end

	local dead = nat(N.DEAD, ped)
	if dead == false then SLOW.alive_ok = true end -- securite : jamais crue avant de t avoir vue en vie
	dead = dead == true and SLOW.alive_ok == true
	if dead and not SLOW.was_dead then
		SLOW.paid, SLOW.live = nil, nil
		table.clear(MG.rec)
		if next(S.robbed) ~= nil then -- pas de "Fuite reussie" apres etre tombee
			for i in pairs(S.robbed) do
				SLOW.shut(i)
				S.robbed[i] = nil
			end
			S.pending_open = nil
			ACQ.tell("Braquage rate", "Tu n as pas pu fuir", true, "Braquage rate : tu nas pas pu fuir.")
		end
		S.grace = 0
	end
	SLOW.was_dead = dead

	if CFG.kit_required then
		kit_text_tick(dt or 0)
		local near_shop = SHOP ~= nil and S.mode == "idle"
			and dist(x, y, z, SHOP.x, SHOP.y, SHOP.z) <= (SHOP.sign and 12.0 or CFG.shop_radius)
		if UI then
			local want_drill = KIT.texted and not KIT.drill and PICK_SPOT ~= nil
				and dist(x, y, z, PICK_SPOT.x, PICK_SPOT.y, PICK_SPOT.z) <= 40.0
			COUNTER.retry = math.max(0, COUNTER.retry - (dt or 0))
			if COUNTER.ent and not (vise.native.handle_valid(COUNTER.ent) and nat(N.ENTITY_EXISTS, COUNTER.ent) == true) then
				COUNTER.ent, COUNTER.kit = nil, false
			end
			if want_drill and not COUNTER.ent and not HAND.ent and COUNTER.retry <= 0 and (COUNTER.fails or 0) < 30 then
				if not COUNTER.spawn(ped) then COUNTER.retry = 1.0 end
			elseif not want_drill and COUNTER.kit and not YAS.pick then
				counter_remove()
			end
			YAS.at_counter = COUNTER.kit and COUNTER.ent ~= nil
			if YAS.at_counter and near_shop and KIT.texted and not KIT.drill and not YAS.pick then
				if world_prompt("kit", 1, PICK_SPOT, COUNTER.fit.fwd, COUNTER.fit.up + 0.15, "RECUPERER LE KIT DE PERCAGE", dt or 0) then
					yas_give()
				end
			end
			if near_shop and KIT.drill and YAS.list == nil and not YAS.pick and ACQ.t <= 0 and PICK_SPOT then
				if world_prompt("buy", 1, PICK_SPOT, COUNTER.fit.fwd, COUNTER.fit.up + 0.15, "ACHETER DES CHARGES DE PERCAGE", dt or 0) then
					yas_open_list()
				end
			end
			local placing = want_drill and not YAS.at_counter and (COUNTER.fails or 0) < 30
			local at_spot = (not YAS.at_counter and not placing)
				or (YAS.at_counter and not WP.kit.id and dist(x, y, z, PICK_SPOT.x, PICK_SPOT.y, PICK_SPOT.z) <= 1.5)
			-- sinon la liste restait a l ecran apres ton depart et vendait encore
			if type(YAS.list) == "table" and (dead or not SHOP or dist(x, y, z, SHOP.x, SHOP.y, SHOP.z) > 6.0) then yas_shop_close() end
			yas_tick(near_shop, at_spot, not WP.buy.id)
			if YAS.pick then
				YAS.pick = false
				wp_drop("kit")
				if YAS.take then YAS.take:hide() end
				if YAS.buy then YAS.buy:hide() end
				local ok, done = pcall(COUNTER.pickup, ped)
				if not (ok and done) then
					log_("pickup: did not play through (" .. tostring(done) .. ")")
					pcall(hand_remove)
					pcall(counter_remove)
				end
				yas_say("Garde la perceuse. Quand tu nauras plus de charges, reviens me voir.")
				ACQ.title, ACQ.sub = TX.L("KIT DE PERCAGE OBTENU"), TX.F("PERCEUSE + %d CHARGES", CFG.kit_gift_charges)
				ACQ.t = ACQ.len
			end
			end
		end

	DOOR_KEEP_T = DOOR_KEEP_T + 1
	for i = 1, #OPENED do
		local r = OPENED[i]
		if r.door_id and r.sign and DOOR_KEEP_T % 20 == 0 then
			nat(N.DOOR_SET_RATIO, r.door_id, r.sign * 1.0, false, 2)
		end
		if r.hold and r.target then
			local step = (CFG.rot_radians and math.rad(CFG.door_swing_deg) or CFG.door_swing_deg) / CFG.door_swing_seconds * (dt or 0)
			local d = r.target - r.hold[3]
			if math.abs(d) <= step then r.hold[3] = r.target else r.hold[3] = r.hold[3] + (d > 0 and step or -step) end
		end
		if r.hold then
			pcall(vise.native.call, N.SET_ROT[1], N.SET_ROT[2], r.ent, r.hold[1], r.hold[2], r.hold[3], 2, true)
		end
	end
	if S.pending_open and S.mode == "idle" then
		local pv = VAULTS[S.pending_open]
		if not pv then
			S.pending_open = nil
		else
			local hd = pv.door.h
			local fx, fy = -math.sin(hd), math.cos(hd)
			local rx, ry = math.cos(hd), math.sin(hd)
			local dx, dy = x - pv.door.x, y - pv.door.y
			local ahead, side = dx * fx + dy * fy, dx * rx + dy * ry
			if ahead <= -CFG.open_step_back or math.abs(side) >= 1.3 or dist(x, y, z, pv.door.x, pv.door.y, pv.door.z) > 4 then
				S.pending_open = nil
				open_door(ped, pv.door, pv)
			end
		end
	end

	local lines = SLOW.lines
	table.clear(lines)
	STATUS.badges = nil
	WP.drill.want, WP.pc.want, WP.box.want = false, false, false
	local v, vi, vd = nearest_vault(x, y, z, CFG.alarm_link_radius)

	MG.tick(ped, x, y, z, dt or 0, dead)
	local at_pc = not dead and v and v.pc and not S.alarm_off[vi] and S.mode == "idle" and not MG.on and not SLOW.blocked(vi)
		and dist(x, y, z, v.pc.x, v.pc.y, v.pc.z) <= (v.pc.r or CFG.pc_radius)
	if at_pc then
		local go = world_prompt("pc", vi, v.pc, 0.5, 0.3, "DESACTIVER LALARME DU COFFRE-FORT", dt or 0)
		if not go and not WP.pc.id then -- l invite du jeu n a pas pu s afficher : la touche seule
			go = key_name(CFG.key_interact) or pad_down(CFG.pad_interact)
			lines[#lines + 1] = TX.F("Appuie sur %s : desactiver lalarme", btn(CFG.key_interact, CFG.pad_interact))
		end
		if go and CFG.minigames and UI then MG.start("alarm", vi, ped)
		elseif go then MG.cut(vi) end
	end

	if S.mode == "idle" then
		if not MG.on and v and vd <= CFG.door_radius then
			if S.robbed[vi] then
				lines[#lines + 1] = "Le coffre-fort est ouvert."
			elseif SLOW.cd_left(vi) > 0 and SLOW.live ~= vi then
				lines[#lines + 1] = TX.F("Banque en cooldown : encore %d min", math.ceil(SLOW.cd_left(vi) / 60))
			elseif is_jason(ped) and not CFG.jason_can_drill then
				lines[#lines + 1] = "Seule Lucia peut utiliser la perceuse."
			elseif CFG.kit_required and not KIT.drill then
				lines[#lines + 1] = "Pas de perceuse : va voir Yasmani."
			elseif CFG.kit_required and KIT.charges < 1 and SLOW.paid ~= vi then
				lines[#lines + 1] = "Plus de charges : va voir Yasmani."
			else
				local paid = SLOW.paid == vi -- charge deja prise pour ce braquage : reprendre ne coute rien
				local pn = paid and -2 or CFG.kit_required and KIT.charges or -1
				if pn ~= SLOW.ptext_n then
					SLOW.ptext_n = pn
					SLOW.ptext = paid and "REPRENDRE LE PERCAGE" or CFG.kit_required
						and TX.F("PERCER LE COFFRE-FORT (%d CHARGE%s)", KIT.charges, KIT.charges == 1 and "" or "S") or "PERCER LE COFFRE-FORT"
				end
				local ptext = MG.armed(vi) and "DESACTIVER LES CAPTEURS LASER" or SLOW.ptext
				local ppressed = drill_prompt(vi, v.door, ptext, dt or 0)
				if not DRILL_P.id then
					lines[#lines + 1] = TX.F(MG.armed(vi) and "Appuie sur %s : desactiver les capteurs laser" or paid and "Appuie sur %s : reprendre le percage"
						or "Appuie sur %s : percer le coffre-fort", btn(CFG.key_drill, CFG.pad_drill))
						.. (CFG.kit_required and not paid and not MG.armed(vi) and string.format("  [%d]", KIT.charges) or "")
				end
				if (ppressed or key_name(CFG.key_drill) or SLOW.pad_val(CFG.pad_drill) > 0.5) and MG.gate(vi, ped) then
					if v.door.z then
						nat(N.SET_COORDS, ped, v.door.x, v.door.y, v.door.z, false, false, false, 0.0)
					end
					nat(N.SET_ENTITY_HEADING, ped, v.door.h)
					local placed_start = false
					do
						local sx, sy, sz = nat(N.GET_ENTITY_COORDS, ped, true)
						if type(sx) == "number" then
							LAST_HIT = nil
							DOOR_RAY_FLAGS = -1
							find_door(ped, { x = sx, y = sy, z = sz, h = v.door.h })
							DOOR_RAY_FLAGS = nil
							local hp = LAST_HIT
							if hp and (hp[1] ~= 0 or hp[2] ~= 0) then
								local dx, dy = hp[1] - sx, hp[2] - sy
								local d = math.sqrt(dx * dx + dy * dy)
								log_(string.format("start: door surface %.2f m ahead", d))
								if d > 0.05 and d < 3.0 then
									local want = (CFG.kneel_dist or 0.5) + CFG.walk_in
									local k = want / d
									nat(N.SET_COORDS, ped, hp[1] - dx * k, hp[2] - dy * k, sz, false, false, false, 0.0)
									nat(N.SET_ENTITY_HEADING, ped, v.door.h)
									placed_start = true
								end
							end
						end
					end
					do
						local before = nat(N.GET_SELECTED_WEAPON, ped)
						local unarmed = nat(N.UNARMED_HASH, ped)
						if type(unarmed) ~= "number" or unarmed == 0 then unarmed = 0xA2719263 end
						if type(before) == "number" and before ~= unarmed then
							nat(N.SET_CURRENT_WEAPON, ped, unarmed, true, 0, false, false, 0)
							log_(string.format("holster: weapon 0x%08X -> 0x%08X", before,
								tonumber(nat(N.GET_SELECTED_WEAPON, ped)) or 0))
						end
					end
					if S.progress_vi ~= vi then S.progress, S.progress_vi = 0.0, vi end -- la progression reste dans sa banque
					if CFG.kit_required and SLOW.paid ~= vi then -- la charge part au percage, reussi ou rate
						SLOW.paid = vi
						KIT.charges = math.max(0, KIT.charges - 1)
						save_kit()
						log_(string.format("drill charge used at vault %d, %d left", vi, KIT.charges))
						ACQ.tell("1 charge utilisee", TX.F("Il t en reste %d", KIT.charges), false,
							string.format("Une charge de percage utilisee. Il ten reste %d.", KIT.charges))
					end
					S.mode = "drilling"
					S.vault = vi
					use_drill_fit(v)
					if CFG.drill_anim and CFG.anim_back ~= 0 and not placed_start then
						local bx, by, bz = nat(N.OFFSET_IN_WORLD, ped, 0.0, -CFG.anim_back, 0.0)
						if type(bx) == "number" then
							nat(N.SET_COORDS, ped, bx, by, bz, false, false, false, 0.0)
							nat(N.SET_ENTITY_HEADING, ped, v.door.h)
						end
					end
					do
						local ax, ay, az = nat(N.GET_ENTITY_COORDS, ped, true)
						ANCHOR = type(ax) == "number" and { x = ax, y = ay, z = az, h = v.door.h } or nil
					end
					if play_drill_anim(ped) then
						spawn_drill_prop(ped)
					else
						nat(N.SCENARIO, ped, CFG.weld_scenario, -1, true, 0, v.door.h, false)
					end
					log_(string.format("drilling started at vault %d (anim=%s)", vi, tostring(ANIM_STATE.playing)))
				end
			end
		end
	elseif S.mode == "drilling" then
		local cur = VAULTS[S.vault]
		local lh = ANCHOR and ANCHOR.h or ANIM_STATE.heading
		if CFG.lock_heading and lh and ANIM_STATE.playing then
			local now = nat(N.GET_ENTITY_HEADING, ped)
			if type(now) == "number" then
				local d = math.abs((now - lh + math.pi) % (2 * math.pi) - math.pi)
				if d > 0.05 then
					nat(N.SET_ENTITY_HEADING, ped, lh)
					ANIM_STATE.drift_n = (ANIM_STATE.drift_n or 0) + 1
					if ANIM_STATE.drift_n % 60 == 1 then
						local back = nat(N.GET_ENTITY_HEADING, ped)
						log_(string.format("lucia heading: drifted %d deg, after reset %s", math.floor(math.deg(d) + 0.5),
							type(back) == "number" and string.format("%d deg off", math.floor(math.deg(math.abs((back - lh + math.pi) % (2 * math.pi) - math.pi)) + 0.5)) or "?"))
					end
				end
			end
		end
		-- mise au sol (coup, tir, explosion) : plus question de percer allongee
		SLOW.down_t = nat(N.RAGDOLL, ped) == true and (SLOW.down_t or 0) + (dt or 0) or 0
		if dead then
			stop_drilling(ped, "Percage interrompu.")
		elseif SLOW.down_t > 0.2 then
			SLOW.down_t = 0
			stop_drilling(nil, "Percage interrompu - tu es au sol.") -- sans vider ses taches : elle se releve
		elseif not cur or dist(x, y, z, cur.door.x, cur.door.y, cur.door.z) > CFG.cancel_radius then
			stop_drilling(ped, "Percage interrompu : tu tes eloigne.")
		elseif key_name("BACK") or key_name(CFG.key_stop) or pad_just(CFG.pad_stop) then
			stop_drilling(ped, "Percage interrompu.")
		else
			local step = dt or 0
			local holding = key_name(CFG.key_interact) or pad_down(CFG.pad_interact)
			local working = holding and S.jam <= 0
			SLOW.hold_paused, SLOW.hold_t = not holding, 0.3
			if S.jam > 0 then S.jam = math.max(0, S.jam - step) end
			if working then
				S.progress = math.min(1.0, S.progress + step / CFG.drill_seconds)
				if CFG.heat_enabled then S.heat = math.min(1.0, S.heat + step / CFG.heat_seconds) end
				if CFG.noise_enabled then S.noise = math.min(1.0, S.noise + step / CFG.noise_seconds) end
				snd_listener()
				snd_loop(S.heat > 0.7 and "drill_strain" or "drill_run")
				shake_drill(true)
				if S.heat >= 1.0 then
					S.jam = CFG.heat_jam_seconds
					S.progress = math.max(0, S.progress - 0.05)
					snd_stop()
					snd_once("drill_jam")
					shake_drill(false)
					ACQ.tell("Perceuse bloquee", "Laisse-la refroidir", true, "La perceuse a surchauffe.")
				end
				if S.noise >= 1.0 and SLOW.clock >= (S.noise_next or 0) then
					S.noise_next = SLOW.clock + 3.0 -- une alerte toutes les 3 s tant que le bruit reste plein
					SLOW.spot(ped, "Quelqu un a entendu la perceuse", CFG.wanted_on_alarm)
				end
				if S.progress >= 1.0 then open_vault(ped, S.vault) end
			else
				snd_stop()
				shake_drill(false)
			end
		end
	end

	-- la perceuse refroidit et le bruit retombe des qu on ne perce plus
	do
		local step = dt or 0
		local holding = S.mode == "drilling" and S.jam <= 0 and (key_name(CFG.key_interact) or pad_down(CFG.pad_interact))
		if not holding then
			S.heat = math.max(0, S.heat - step / CFG.heat_cool_seconds)
			S.noise = math.max(0, S.noise - step / CFG.noise_calm_seconds)
		end
		if S.mode ~= "drilling" then S.jam = math.max(0, S.jam - step) end
	end

	local bv, bvi, bd = nearest_vault(x, y, z, CFG.leave_radius)
	local hold_now = false
	local inside = false -- dans la banque la plus proche
	do
		local want = bv ~= nil and bd <= CFG.bank_radius and S.alarm_off[bvi] == true and not S.seen
		GUARD.t = GUARD.t + (dt or 0)
		if want and (not GUARD.on or GUARD.t >= 2.0) then
			GUARD.on, GUARD.t, GUARD.n = true, 0.0, GUARD.n + 1
			pcall(vise.storage.set, "alarm_guard", GUARD.n)
		elseif not want and GUARD.on then
			GUARD.on = false
			pcall(vise.storage.set, "alarm_guard", 0)
		end
	end
	if bv and bd <= CFG.bank_radius and not dead then
		inside = in_bank_interior(bv, x, y, z)
		local w = nat(N.GET_WANTED, ped)
		-- des etoiles eues dehors, ou presentes a ton arrivee (poursuite) : la banque n y est pour rien, et elle ne les efface pas
		if w == 0 then
			S.came_wanted = false
		elseif type(w) == "number" and (not inside or SLOW.in_vi ~= bvi or SLOW.clock - (SLOW.in_t or -99) > 3.0) then
			S.came_wanted = true
		end
		if inside then SLOW.in_vi, SLOW.in_t = bvi, SLOW.clock end
		-- un braquage est en cours ici
		local involved = S.mode == "drilling" or S.alarm_off[bvi] == true or S.robbed[bvi] == true
		if bv.server and not S.footage_off[bvi] and SCAN_ACC + (dt or 0) >= 0.5 then
			local ent = S.server_ent[bvi]
			-- pas encore charge a l arrivee : quelques essais, espaces, et de nouveau si tu reviens plus tard
			if SLOW.clock - (S.server_next[bvi] or 0) > 30.0 then S.server_tries[bvi] = 0 end
			if not (ent and vise.native.handle_valid(ent)) and SLOW.clock >= (S.server_next[bvi] or 0) and (S.server_tries[bvi] or 0) < 4 then
				S.server_next[bvi], S.server_tries[bvi] = SLOW.clock + 4.0, (S.server_tries[bvi] or 0) + 1
				ent = find_server(ped, bv)
				S.server_ent[bvi] = ent
			end
			if ent and nat(N.DAMAGED_BY_PED, ent) == true then
				S.footage_off[bvi] = true
				S.rack_t = 1.5
				save_state()
				ACQ.tell("Enregistrements detruits", "Videosurveillance effacee", false, "Enregistrements detruits.")
				log_("recordings: server entity damaged")
			end
		end
		S.rack_t = math.max(0, (S.rack_t or 0) - (dt or 0))
		if nat(N.SHOOTING, ped) == true then
			SLOW.my_shot = SLOW.clock -- ses balles a elle ne comptent pas comme une attaque
			local m, hp = aim_ray(ped)
			local ms = type(m) == "string" and ("0x" .. string.upper(string.sub(m, 3))) or nil
			local is_rack = false
			for _, k in ipairs(RACK_KEYS) do if ms == k then is_rack = true end end
			local sv = bv.server
			if not is_rack and hp and sv and sv.hit
				and dist(hp.x, hp.y, hp.z, sv.hit.x, sv.hit.y, sv.hit.z) <= 1.0 then is_rack = true end
			if (S.shot_log_t or 0) <= 0 then
				S.shot_log_t = 1.0
				log_(string.format("shot in bank: hit model %s at (%s), silencieux=%s", tostring(ms),
					hp and string.format("%.1f, %.1f, %.1f", hp.x, hp.y, hp.z) or "-", tostring(nat(N.SILENCED, ped))))
			end
			local on_server = is_rack
			local se = S.server_ent[bvi]
			if not on_server and ms and se and vise.native.handle_valid(se) then
				local sm = nat(N.GET_ENTITY_MODEL, se)
				on_server = type(sm) == "string" and "0x" .. string.upper(string.sub(sm, 3)) == ms
			end
			if on_server then S.rack_t = 1.5 end
			if ms == SLOW.FILL.wall and hp and S.robbed[bvi] and CFG.locker_fill > 0 then SLOW.fill_shot(hp) end
			if CFG.shot_spots and not on_server and S.rack_t <= 0 and nat(N.SILENCED, ped) == false and inside then
				SLOW.spot(ped, "Coup de feu dans la banque", CFG.wanted_on_alarm)
			end
			if is_rack and not S.footage_off[bvi] then
				S.footage_off[bvi] = true
				save_state()
				ACQ.tell("Enregistrements detruits", "Videosurveillance effacee", false, "Enregistrements detruits.")
				log_("recordings: shot the server rack (" .. tostring(ms) .. ")")
			end
		end
		-- une explosion (C4, grenade...) : meme alarme coupee, tout le monde l entend. Devant une banque ou tu
		-- n es pas entree et ou tu ne fais rien, elle ne te concerne pas.
		S.boom_t = (S.boom_t or 0) - (dt or 0)
		if not SLOW.boom_off and S.boom_t <= 0 and (involved or (SLOW.in_vi == bvi and SLOW.clock - SLOW.in_t < 30.0)) then
			local r = nat(N.EXPLOSION, -1, bv.door.x, bv.door.y, bv.door.z, 30.0) -- -1 : n importe quelle explosion
			if r == nil then
				SLOW.boom_off = true -- commande refusee : ne pas remplir le journal
			elseif r == true then
				S.boom_t = 3.0
				log_("explosion in bank")
				SLOW.spot(ped, "Explosion dans la banque", CFG.wanted_on_alarm)
			end
		end
		-- un PNJ qui t attaque dans la banque : deux indices, une balle qui n est pas la tienne, ou quelqu un qui se bat contre toi
		SLOW.foe_t = (SLOW.foe_t or 0) - (dt or 0)
		SLOW.foe_wait = (SLOW.foe_wait or 0) - (dt or 0)
		if CFG.npc_attack_spots and SLOW.foe_wait <= 0 and inside and (involved or not S.came_wanted) then
			local why = nil
			if not SLOW.bullet_off and SLOW.clock - (SLOW.my_shot or -9) > 1.5 then
				local hit = nat(N.BULLET, x, y, z, 8.0, false) -- a chaque image : une balle ne vit qu un instant
				if hit == nil then SLOW.bullet_off = true end -- commande refusee : ne pas remplir le journal
				if hit == false then SLOW.bullet_ok = true end -- securite, comme pour la mort
				if hit == true and SLOW.bullet_ok then why = "bullet" end
			end
			if not why and not SLOW.foe_off and SLOW.foe_t <= 0 then
				SLOW.foe_t = 0.25
				local n = nat(N.FOES, ped, x, y, z, 30.0, 0)
				if n == nil then SLOW.foe_off = true end
				-- un garde vise au silencieux passe "en combat" le temps de tomber : il faut que ca dure
				if type(n) == "number" and n > 0 and n < 64 then
					SLOW.foe_since = SLOW.foe_since or SLOW.clock
					local held = SLOW.clock - SLOW.foe_since
					if held >= CFG.npc_combat_seconds then why = "combat " .. n
					elseif held >= 1.5 and not SLOW.foe_warned and not S.seen and CFG.npc_combat_seconds - held >= 1 then
						SLOW.foe_warned = true -- une fois par alerte
						ACQ.tell("Un garde te cherche !", "Neutralise-le ou cache-toi", true, "Un garde te cherche ! Neutralise-le ou cache-toi.")
					end
				else
					SLOW.foe_since, SLOW.foe_warned = nil, nil
				end
			end
			if why then
				SLOW.foe_wait = 3.0
				if not S.seen then log_("npc attack in bank: " .. why) end
				SLOW.spot(ped, why == "bullet" and "On te tire dessus" or "Un garde t a reperee", CFG.wanted_on_alarm)
			end
		else
			SLOW.foe_since, SLOW.foe_warned = nil, nil
		end
		-- reperee et a l interieur : les etoiles que tu as dans la banque ne redescendent pas toutes seules
		SLOW.cop_t = (SLOW.cop_t or 0) - (dt or 0)
		if S.seen and CFG.stay_wanted_inside and SLOW.cop_t <= 0 and inside then
			SLOW.cop_t = 0.5
			if SLOW.clock - (S.floor_t or -9) > 2.0 then S.floor = 0 end -- tu viens d entrer
			S.floor_t = SLOW.clock
			nat(N.COPS_SEE, ped, 0)
			local cur = nat(N.GET_WANTED, ped)
			if type(cur) == "number" then
				if cur >= (S.floor or 0) then S.floor = cur else nat(N.SET_WANTED, ped, S.floor) end
			end
		end
		S.shot_log_t = (S.shot_log_t or 0) - (dt or 0)
		local wit = nat(N.WITNESSES, ped) == true
		if wit and CFG.witness_breaks and not S.seen and (S.mode == "drilling" or S.alarm_off[bvi] or S.robbed[bvi]) then
			SLOW.spot(ped, "Un temoin t a vue", CFG.wanted_on_alarm)
		end
		if type(w) == "number" and (w ~= S.last_wanted or wit ~= S.last_wit) then
			log_(string.format("bank: wanted %s -> %d, witnesses active=%s, score=%s, alarm %s",
				tostring(S.last_wanted), w, tostring(wit), tostring(nat(N.WANTED_SCORE, ped)),
				S.alarm_off[bvi] and "cut" or "armed"))
			S.last_wanted, S.last_wit = w, wit
		end
		if S.alarm_off[bvi] and CFG.hold_wanted and inside and not S.came_wanted and not wit and not S.seen then
			if not GUARD.hold then
				local m = nat(N.GET_MAX_WANTED)
				GUARD.max = (type(m) == "number" and m > 0) and m or 5
				GUARD.hold = true
				log_(string.format("bank: wanted cap held at 0 (was %d)", GUARD.max))
			end
			nat(N.SET_MAX_WANTED, 0)
			hold_now = true
			if type(w) == "number" and w > 0 then
				nat(N.CLEAR_WANTED, ped)
				if not S.cleared_once then
					S.cleared_once = true
					log_("the alarm is cut - nobody could raise it (cleared)")
				end
			end
		elseif wit then
			S.cleared_once = false
		end
		if S.robbed[bvi] then SLOW.fill_tick(ped, x, y, z, dt or 0) end
		if inside and SLOW.cd_told ~= bvi and S.mode == "idle" and SLOW.blocked(bvi) then
			SLOW.cd_told = bvi -- une fois par visite
			local mins = math.ceil(SLOW.cd_left(bvi) / 60)
			ACQ.tell("Banque en cooldown", TX.F("Reviens dans %d min", mins), true,
				string.format("Banque en cooldown : reviens dans %d min.", mins))
		end
		if inside then
			if CFG.status_badges and UI then
				SLOW.badges.alarm = not S.alarm_off[bvi]
				SLOW.badges.blocked = SLOW.blocked(bvi)
				SLOW.badges.cctv = (not S.footage_off[bvi]) and bv.server ~= nil
				SLOW.badges.drill = CFG.kit_required and (KIT.drill and KIT.charges or -1) or nil
				STATUS.badges = SLOW.badges
			else
				lines[#lines + 1] = { "Alarme", S.alarm_off[bvi] and "Desactivee" or "Activee", not S.alarm_off[bvi] }
				lines[#lines + 1] = { "Videosurveillance", S.footage_off[bvi] and "Effacee" or (bv.server and "Enregistrement en cours" or "Non configuree"),
					not S.footage_off[bvi] }
				if CFG.kit_required then
					lines[#lines + 1] = KIT.drill and { "Charges de percage", tostring(KIT.charges), KIT.charges < 1 }
						or { "Perceuse", "Aucune", true }
				end
			end
		end
	end
	if not (bv and bd <= CFG.bank_radius) then SLOW.cd_told = nil end
	SLOW.t += (dt or 0)
	local slow = SLOW.t >= 0.25
	if slow then SLOW.t = 0.0 end
	for pass = 1, slow and 2 or 0 do
		local tbl = pass == 1 and S.alarm_off or S.footage_off
		for i, on in pairs(tbl) do
			local fv = VAULTS[i]
			if on and fv and dist(x, y, z, fv.door.x, fv.door.y, fv.door.z) > CFG.leave_radius * 2 then
				tbl[i] = nil
				save_state()
			end
		end
	end
	for i, done in pairs(slow and S.robbed or EMPTY_LINES) do
		local rv = VAULTS[i]
		if done and rv and dist(x, y, z, rv.door.x, rv.door.y, rv.door.z) > CFG.leave_radius then
			S.robbed[i] = nil
			SLOW.shut(i)
			if S.seen then
				ACQ.tell("Fuite", "Mais tu as ete reperee", true, "Tu as quitte la banque, mais tu as ete reperee.")
			elseif S.footage_off[i] then
				nat(N.ABSOLVE, ped, 0, false)
				nat(N.CLEAR_WANTED, ped)
				S.grace, SLOW.escaped, SLOW.pro = CFG.escape_grace, i, true
				local r = MG.rec[i]
				SLOW.pro_clean = r ~= nil and r.alarm_ok and r.vault_ok and r.total == 0
				ACQ.tell("Fuite reussie", "Les cameras nont aucune preuve contre toi", false, "Fuite reussie : les cameras nont aucune preuve contre toi.")
			else
				ACQ.tell("Fuite", "Mais les cameras tont filme", true, "Fuite reussie, mais les cameras tont filme.")
			end
		end
	end

	for i in pairs(slow and MG.rec or EMPTY_LINES) do -- partie sans rien ouvrir : tout est a refaire
		local d = VAULTS[i].door
		if not S.robbed[i] and dist(x, y, z, d.x, d.y, d.z) > CFG.leave_radius then MG.rec[i] = nil end
	end
	if SLOW.pro then -- les points tombent a la fin de la fuite, si rien ne l a gachee
		if S.seen or dead then SLOW.pro = nil
		elseif (S.grace or 0) <= 0 then SLOW.pro = nil SLOW.reward() end
	end

	SCAN_ACC = SCAN_ACC + (dt or 0)
	if SCAN_ACC >= 0.5 then
		SCAN_ACC = 0.0
	end

	-- fuite parfaite : garder les etoiles bloquees entre la banque et la fin de la fuite, puis pendant le delai de grace
	local protect = (S.grace or 0) > 0
	local from = protect and SLOW.escaped or nil -- la banque que tu fuis
	if protect then S.grace -= (dt or 0) end
	for i, done in pairs(S.robbed) do
		if done and S.alarm_off[i] and S.footage_off[i] then protect, from = true, i end
	end
	-- dehors, un tir sans silencieux ou une explosion met fin a la protection (dedans, les regles de la banque suffisent)
	if protect and not S.seen and not inside and not dead then
		if CFG.shot_spots and nat(N.SHOOTING, ped) == true and nat(N.SILENCED, ped) == false then
			SLOW.spot(ped, "Coup de feu pendant la fuite", CFG.wanted_on_alarm, from)
		elseif nat(N.EXPLOSION, -1, x, y, z, 30.0) == true then
			SLOW.spot(ped, "Explosion pendant la fuite", CFG.wanted_on_alarm, from)
		end
	end
	if CFG.hold_wanted and protect and not S.seen and nat(N.WITNESSES, ped) ~= true then
		if not GUARD.hold then
			local m = nat(N.GET_MAX_WANTED)
			GUARD.max = (type(m) == "number" and m > 0) and m or 5
			GUARD.hold = true
		end
		nat(N.SET_MAX_WANTED, 0)
		nat(N.CLEAR_WANTED, ped)
		hold_now = true
	end

	-- redevenir discrete : loin de toutes les banques ET sans etoiles
	if S.seen and not bv and next(S.robbed) == nil and nat(N.GET_WANTED, ped) == 0 then S.seen = false end

	if GUARD.hold and not hold_now then
		GUARD.hold = false
		nat(N.SET_MAX_WANTED, GUARD.max)
		log_(string.format("bank: wanted cap back to %d", GUARD.max))
	end
	-- cameras intactes : les etoiles tombent en quittant la banque
	for i, done in pairs(S.robbed) do
		local rv = VAULTS[i]
		if done and rv and not S.seen and not S.footage_off[i]
			and dist(x, y, z, rv.door.x, rv.door.y, rv.door.z) > CFG.bank_radius then
			SLOW.spot(ped, "Les cameras t ont filmee", CFG.wanted_filmed, i)
		end
	end
	if (bv and bd <= CFG.bank_radius) or next(S.robbed) ~= nil then
		lines[#lines + 1] = { "Etat", S.seen and "Reperee" or "Discrete", S.seen == true }
	end
	if bv and bd <= CFG.bank_radius and SLOW.cd_left(bvi) > 0 then
		lines[#lines + 1] = { "Cooldown", SLOW.live == bvi and "Apres ton depart" or TX.F("%d min", math.ceil(SLOW.cd_left(bvi) / 60)), true }
	end

	STATUS.lines = MG.on and EMPTY_LINES or lines
	if MG.on then STATUS.badges = nil end -- le terminal prend l ecran
	for slot, P in WP do
		if not P.want and P.id then wp_drop(slot) end
	end
end)

load_vaults()
for _, i in ipairs({ 3, 5, 6 }) do if VAULTS[i] then VAULTS[i].big = true end end -- grosses banques (plus de 500 m2) : mini-jeux plus durs
load_state()
log_(SLOW.now() > 1000000000 and "cooldown clock: real time" or "cooldown clock: game time only")
pcall(vise.storage.set, "alarm_guard", 0)
load_kit()
load_drill_fit()
vise.on_unload(function(reason)
	pcall(SLOW.fill_clear)
	pcall(MG.release)
	pcall(vise.storage.set, "alarm_guard", 0)
	if GUARD.hold and vise.native.available() then
		pcall(vise.native.call, N.SET_MAX_WANTED[1], N.SET_MAX_WANTED[2], GUARD.max)
	end
	if vise.native.available() then
		for i = 1, #OPENED do
			local r = OPENED[i]
			if r.hidden or r.hold then
				pcall(vise.native.call, N.SET_COLLISION[1], N.SET_COLLISION[2], r.ent, true, true, true)
				pcall(vise.native.call, N.SET_VISIBLE[1], N.SET_VISIBLE[2], r.ent, true)
			end
			if r.vault and r.door_id then
				pcall(vise.native.call, N.DOOR_SET_RATIO[1], N.DOOR_SET_RATIO[2], r.door_id, 0.0, false, 2)
			elseif r.hold then
				pcall(vise.native.call, N.SET_ROT[1], N.SET_ROT[2], r.ent, r.rot[1], r.rot[2], r.rot[3], 2, true)
			end
		end
	end
	if PROP.ent and vise.native.available() then
		pcall(vise.native.call, N.DELETE_OBJECT[1], N.DELETE_OBJECT[2], buffer.fromstring(PROP.ent))
	end
	if vise.native.available() then
		local busy = HAND.ent ~= nil
		for _, h in ipairs({ COUNTER.ent, HAND.ent }) do
			if h then pcall(vise.native.call, N.DELETE_OBJECT[1], N.DELETE_OBJECT[2], buffer.fromstring(h)) end
		end
		local ped = busy and player() or nil
		if ped then pcall(vise.native.call, N.CLEAR_TASKS[1], N.CLEAR_TASKS[2], ped, false, false) end
	end
	if S.mode == "drilling" and vise.native.available() then
		local ped = player()
		if ped then pcall(vise.native.call, N.CLEAR_TASKS[1], N.CLEAR_TASKS[2], ped, false, false) end
	end
end)
vise.log(string.format("[bhm] Perfect Heist v%s loaded (%s build). %d vault(s).", MOD_VERSION,
	RELEASE and "public" or "dev", #VAULTS))

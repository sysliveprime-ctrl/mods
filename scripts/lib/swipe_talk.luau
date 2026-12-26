--!nonstrict
-- Spoken lines of a date (subtitles). Goes in scripts/lib beside swipe_saves.luau.
-- {a|b}: a for a woman, b for a man (the person you are with). You may be Jason
-- or Lucia, so nothing here gives the player a gender.
return function(v, Bk, Who, Lx)
local T = { now = 0, busy = 0, queue = {}, last = {}, turn = 0 }

-- What you say and how it lands, by the same five kinds as the app's chat.
local TOPICS = {
  flerte = { label = Lx[883], base = 40,
    say = { Lx[884], Lx[885], Lx[886], Lx[887], Lx[888] },
    yes = { Lx[889], Lx[890], Lx[891], Lx[892], Lx[893] },
    no = { Lx[894], Lx[895], Lx[896], Lx[897], Lx[898] } },
  piada = { label = Lx[899], base = 55,
    say = { Lx[900], Lx[901], Lx[902], Lx[903], Lx[904] },
    yes = { Lx[905], Lx[906], Lx[907], Lx[908], Lx[909] },
    no = { Lx[910], Lx[911], Lx[912], Lx[913], Lx[914] } },
  calma = { label = Lx[915], base = 75,
    say = { Lx[916], Lx[917], Lx[918], Lx[919], Lx[920] },
    yes = { Lx[921], Lx[922], Lx[923], Lx[924], Lx[925] },
    no = { Lx[926], Lx[927], Lx[928], Lx[929], Lx[930] } },
  carro = { label = Lx[931], base = 60,
    say = { Lx[932], Lx[933], Lx[934], Lx[935], Lx[936] },
    yes = { Lx[937], Lx[938], Lx[939], Lx[940], Lx[941] },
    no = { Lx[942], Lx[943], Lx[944], Lx[945], Lx[946] } },
  festa = { label = Lx[947], base = 60,
    say = { Lx[948], Lx[949], Lx[950], Lx[951], Lx[952] },
    yes = { Lx[953], Lx[954], Lx[955], Lx[956], Lx[957] },
    no = { Lx[958], Lx[959], Lx[345], Lx[960], Lx[961] } },
}
local THIRD = { "calma", "carro", "festa" }

-- Own lines of each one: used when the talk goes well and when they speak up.
local OWN = {
  [1] = { Lx[962], Lx[963], Lx[964] },
  [2] = { Lx[965], Lx[966], Lx[967] },
  [3] = { Lx[968], Lx[969], Lx[970] },
  [4] = { Lx[971], Lx[972], Lx[973] },
  [5] = { Lx[974], Lx[975], Lx[976] },
  [6] = { Lx[977], Lx[978], Lx[979] },
  [7] = { Lx[980], Lx[981], Lx[982] },
  [8] = { Lx[983], Lx[984], Lx[985] },
  [9] = { Lx[986], Lx[987], Lx[988] },
  [10] = { Lx[989], Lx[990], Lx[991] },
  [11] = { Lx[992], Lx[993], Lx[994] },
  [12] = { Lx[995], Lx[996], Lx[997] },
  [13] = { Lx[1530], Lx[1531], Lx[1532] },
  [14] = { Lx[1001], Lx[1002], Lx[1003] },
  [15] = { Lx[1004], Lx[1005], Lx[1006] },
  [16] = { Lx[1007], Lx[1008], Lx[1009] },
  [17] = { Lx[1010], Lx[1011], Lx[1012] },
  [18] = { Lx[1013], Lx[1014], Lx[1015] },
  [19] = { Lx[1016], Lx[1017], Lx[1018] },
  [20] = { Lx[1019], Lx[1020], Lx[1021] },
  [21] = { Lx[1022], Lx[1023], Lx[1024] },
  [22] = { Lx[1025], Lx[1026], Lx[1027] },
  [23] = { Lx[1028], Lx[1029], Lx[1030] },
  [24] = { Lx[1031], Lx[1032], Lx[1033] },
  [25] = { Lx[1034], Lx[1035], Lx[1036] },
  [26] = { Lx[1037], Lx[1038], Lx[1039] },
}

local SAY = {
  -- by how well you know each other
  greet1 = { Lx[1040], Lx[1041], Lx[1042], Lx[1043] },
  greet2 = { Lx[1044], Lx[1045], Lx[1046], Lx[1047] },
  greet3 = { Lx[1048], Lx[1049], Lx[1050], Lx[1051] },
  morning = { Lx[1052], Lx[1053], Lx[1054] },
  day = { Lx[1055], Lx[1056], Lx[1057] },
  evening = { Lx[1058], Lx[1059], Lx[1060] },
  night = { Lx[1061], Lx[1062], Lx[1063] },
  -- speaking up on their own
  walk = { Lx[1064], Lx[1065], Lx[1066], Lx[1067], Lx[1068], Lx[1069] },
  walknight = { Lx[1070], Lx[1071], Lx[1072], Lx[1073], Lx[1074] },
  quiet = { Lx[1075], Lx[1076], Lx[1077], Lx[1078] },
  car = { Lx[1079], Lx[1080], Lx[1081], Lx[1082], Lx[1083], Lx[1084] },
  fastyes = { Lx[1085], Lx[1086], Lx[1087] },
  fastno = { Lx[1088], Lx[1089], Lx[1090], Lx[1091] },
  danger = { Lx[1092], Lx[1093], Lx[1094], Lx[1095] },
  -- answers to what you do together
  kiss = { Lx[1096], Lx[1097], Lx[1098], Lx[1099] },
  hug = { Lx[1100], Lx[1101], Lx[1102], Lx[1103] },
  love = { Lx[1104], Lx[1105], Lx[738], Lx[1106] },
  dance = { Lx[1107], Lx[1108], Lx[1109], Lx[1110] },
  drink = { Lx[1111], Lx[1112], Lx[1113] },
  hands = { Lx[1114], Lx[1115], Lx[1116] },
  door = { Lx[1117], Lx[1118], Lx[1119] },
  place = { Lx[1120], Lx[1121], Lx[1122] },
  bye = { Lx[1123], Lx[1124], Lx[1125], Lx[1126] },
  -- remembering: #N days or dates, #P the place
  m_away = { Lx[1127], Lx[1128], Lx[1129] },
  m_place = { Lx[1130], Lx[1131], Lx[1132] },
  m_kiss = { Lx[1133], Lx[1134], Lx[1135] },
  m_drink = { Lx[1136], Lx[1137] },
  m_dance = { Lx[1138], Lx[1139] },
  m_sour = { Lx[1140], Lx[1141] },
  m_broke = { Lx[1142], Lx[1143] },
  m_count = { Lx[1144], Lx[1145] },
  m_second = { Lx[1146], Lx[1147] },
  -- what happens around you
  rain = { Lx[1148], Lx[1149], Lx[1150] },
  police = { Lx[1151], Lx[1152], Lx[1153] },
  clear = { Lx[1154], Lx[1155], Lx[1156] },
  crash = { Lx[1157], Lx[1158], Lx[1159], Lx[1160] },
  weapon = { Lx[1161], Lx[1162], Lx[1163] },
  swim = { Lx[1164], Lx[1165], Lx[1166] },
  mycar = { Lx[1167], Lx[1168], Lx[1169] },
  plaincar = { Lx[1170], Lx[1171] },
  -- asking for something, and how it ends
  w_drink = { Lx[1172], Lx[1173] },
  w_hands = { Lx[1174], Lx[1175] },
  w_dance = { Lx[1176], Lx[1177] },
  w_kiss = { Lx[1178], Lx[1179] },
  w_place = { Lx[1180], Lx[1181] },
  w_speed = { Lx[1182], Lx[1183] },
  w_remind = { Lx[1184], Lx[1185] },
  w_done = { Lx[1186], Lx[1187], Lx[1188] },
  w_fail = { Lx[1189], Lx[1190], Lx[1191] },
  -- your eyes on someone else: one, two, three times on the same date
  j1 = { Lx[1192], Lx[1193], Lx[1194], Lx[1195] },
  j2 = { Lx[1196], Lx[1197], Lx[1198], Lx[1199] },
  j3 = { Lx[1200], Lx[1201], Lx[1202] },
  japp = { Lx[1203], Lx[1204], Lx[1205] },
  jstory = { Lx[1206], Lx[1207], Lx[1208] },
  jcall = { Lx[1209], Lx[1210], Lx[1211] },
  sulk = { Lx[1212], Lx[1213], Lx[1214] },
  sulk_end = { Lx[1215], Lx[1216], Lx[1217] },
  sorry = { Lx[1218], Lx[1219], Lx[1220] },
  sorry_yes = { Lx[1221], Lx[1222], Lx[1223] },
  sorry_no = { Lx[1224], Lx[1225], Lx[1226] },
  m_eyes = { Lx[1227], Lx[1228] },
  -- you changed clothes
  outfit = { Lx[1229], Lx[1230], Lx[1231], Lx[1232] },
  -- calls from the phone's contacts
  c_hi = { Lx[1233], Lx[1234], Lx[1235] },
  c_ask = { Lx[1236], Lx[1237], Lx[1238] },
  c_yes = { Lx[1239], Lx[1240], Lx[1241] },
  c_here = { Lx[1242], Lx[1243], Lx[1244] },
  c_way = { Lx[1245], Lx[1246] },
  c_other = { Lx[1247], Lx[1248] },
  -- you end the date
  bye = { Lx[1249], Lx[1250], Lx[1251] },
  bye_good = { Lx[1252], Lx[1253], Lx[1254] },
  bye_ok = { Lx[1255], Lx[1256], Lx[1257] },
  bye_bad = { Lx[1258], Lx[1259], Lx[1260] },
  -- "Ir pra casa"
  h_ask = { Lx[776], Lx[1261], Lx[1262] },
  h_yes = { Lx[1263], Lx[1264], Lx[1265] },
  h_no = { Lx[1266], Lx[1267], Lx[1268] },
  h_way = { Lx[1269], Lx[1270], Lx[1271] },
  ride = { Lx[1272], Lx[1273], Lx[1274] },
}
-- Mandy never quite let you go: she has her own answers.
local MANDY = {
  greet = { Lx[1275], Lx[1276], Lx[1277] },
  flerteyes = { Lx[1278], Lx[1279], Lx[1280] },
  walk = { Lx[1281], Lx[1282], Lx[1283] },
  kiss = { Lx[1284], Lx[1285], Lx[1286] },
  bye = { Lx[1287], Lx[1288], Lx[1289] },
  j1 = { Lx[1290], Lx[1291], Lx[1292] },
  j2 = { Lx[1293], Lx[1294], Lx[1295] },
  jcall = { Lx[1296], Lx[1297] },
  outfit = { Lx[1298], Lx[1299], Lx[1300] },
  c_hi = { Lx[1301], Lx[1302], Lx[1303] },
  c_yes = { Lx[1304], Lx[1305] },
  c_here = { Lx[1306], Lx[1307] },
  c_other = { Lx[1308] },
  j3 = { Lx[1309], Lx[1310] },
  japp = { Lx[1311], Lx[1312] },
  sorry_yes = { Lx[1313], Lx[1314] },
  m_away = { Lx[1315], Lx[1316] },
  m_count = { Lx[1317], Lx[1318] },
  h_yes = { Lx[1319], Lx[1320] },
  danger = { Lx[1321], Lx[1322] },
}

-- Messages the app used to send while the person stood beside you -> a spoken pool
local HEARD = {
  [Lx[741]] = "kiss", [Lx[742]] = "hug", [Lx[738]] = "love",
  [Lx[739]] = "dance", [Lx[758]] = "greet", [Lx[743]] = "ride",
  [Lx[1323]] = "bye", [Lx[1324]] = "bye",
  [Lx[740]] = "",
}

local function call(...)
  local ok, r = pcall(v.native.call, ...)
  if ok then return r end
  return nil
end
-- The mood of a list of lines picks the gesture that goes with it.
local MOOD = {
  [TOPICS.flerte.say] = "POS", [TOPICS.piada.say] = "POS", [TOPICS.calma.say] = "TALK",
  [TOPICS.carro.say] = "TALK", [TOPICS.festa.say] = "TALK", [SAY.h_ask] = "TALK",
  [TOPICS.piada.yes] = "LAUGH", [MANDY.flerteyes] = "LAUGH", [MANDY.greet] = "GREET", [MANDY.h_yes] = "LAUGH",
  [MANDY.m_away] = "GREET", [MANDY.m_count] = "GREET",
  [SAY.m_away] = "GREET", [SAY.m_place] = "GREET", [SAY.m_second] = "GREET", [SAY.m_count] = "GREET", [SAY.m_kiss] = "LAUGH",
  [SAY.m_broke] = "NEG", [SAY.m_sour] = "NEG", [SAY.w_fail] = "NEG", [SAY.w_remind] = "NEG", [SAY.h_no] = "NEG", [SAY.weapon] = "NEG",
  [SAY.h_yes] = "LAUGH", [SAY.w_done] = "LAUGH", [SAY.drink] = "LAUGH", [SAY.clear] = "LAUGH",
  [SAY.bye] = "TALK", [SAY.bye_good] = "GREET", [SAY.bye_ok] = "GREET", [SAY.bye_bad] = "NEG",
  [SAY.j1] = "NEG", [SAY.j2] = "NEG", [SAY.j3] = "NEG", [SAY.japp] = "SURP", [SAY.jstory] = "NEG", [SAY.jcall] = "NEG", [MANDY.jcall] = "NEG",
  [SAY.outfit] = "LAUGH", [MANDY.outfit] = "LAUGH", [SAY.sorry] = "TALK",
  [SAY.sorry_yes] = "LAUGH", [SAY.sorry_no] = "NEG", [SAY.sulk] = "NEG", [SAY.m_eyes] = "GREET",
  [MANDY.j1] = "LAUGH", [MANDY.j2] = "NEG", [MANDY.j3] = "NEG", [MANDY.japp] = "NEG", [MANDY.sorry_yes] = "LAUGH",
  [SAY.danger] = "SURP", [SAY.police] = "SURP", [SAY.swim] = "SURP", [SAY.rain] = "SURP",
}
for k, t in pairs(TOPICS) do
  MOOD[t.yes] = MOOD[t.yes] or "LAUGH"
  MOOD[t.no] = "NEG"
end
for _, k in ipairs({ "greet1", "greet2", "greet3", "morning", "day", "evening", "night" }) do MOOD[SAY[k]] = "GREET" end

-- never the same line twice in a row from one list
local function fresh(list)
  local i = math.random(#list)
  if #list > 1 and list[i] == T.last[list] then i = i % #list + 1 end
  T.last[list] = list[i]
  T.mood = MOOD[list]
  return list[i]
end
local function hour()
  local h = call("CLOCK::GET_CLOCK_HOURS", "->i32")
  return if type(h) == "number" then h else 12
end
local function part(h)
  return if h < 5 then "night" elseif h < 12 then "morning" elseif h < 18 then "day" elseif h < 23 then "evening" else "night"
end
-- the story's own dialogue always comes first (read from the exe: the flag
-- true asks about this script only, false about any script)
local function story_talking()
  return call("AUDIO::_IS_ANY_SCRIPTED_CONVERSATION_ONGOING", "b->b", false) == true
end

-- The game's own talking gestures, over whatever the body is doing. Read from
-- the exe (PLAY_ENTITY_SCRIPTED_ANIM 0x044F2930, params 0x04A4E870): +0x08
-- dict, +0x0C clip, +0x20/+0x24 blend, +0x28 length, +0x38 flags, +0x40 bit 0 =
-- secondary (on top of the running task). The upper-body-only flag is not
-- proven, so someone standing still ends it by moving. While walking, the two
-- likely flags (8, 16 in +0x38) are tried on her alone, with the feet watched:
-- legs that stop stepping end it at once and that flag is never used again.
local AMB = "gameplay@gestures@amb@"
local CLIPS = {
  Jason = { dict = AMB .. "jason@standing",
    TALK = { "j_neutr_punct_frontmid_r_001", "j_neutr_punct_frontmid_r_003", "j_neutr_punct_sidemid_r_001", "j_neutr_appease_sidelow_lr_001" },
    POS = { "j_pos_openarms_sidemid_lr_001", "j_pos_punct_frontmid_r_001", "j_pos_nod_001", "j_pos_appease_frontmid_r_001", "j_pos_nod_002" },
    GREET = { "j_pos_greet_fronthigh_r_001", "j_pos_wave_frontmid_r_001" } },
  Lucia = { dict = AMB .. "lucia@standing",
    TALK = { "lu_neutr_punct_frontmid_r_002", "lu_neutr_punct_frontmid_r_004", "lu_neutr_punct_sidemid_r_001", "lu_neutr_appease_sidelow_lr_001" },
    POS = { "lu_hap_laugh_frontlow_lr_001", "lu_pos_punct_frontlow_r_001", "lu_pos_pointself_frontmid_r_001" } },
  f = { dict = AMB .. "female@common@standing",
    GREET = { "f_pos_greet_frontmid_r_001", "f_pos_greet_frontmid_r_002", "f_pos_greet_frontmid_r_004", "f_pos_greet_frontmid_r_007" },
    LAUGH = { "f_pos_laugh_004", "f_pos_laugh_frontmid_lr_002", "f_pos_laugh_frontmid_r_002", "f_chuckle_frontmid_r_002" },
    NEG = { "f_headshake_001", "f_headshake_002", "f_neg_shrug_frontmid_lr_001", "f_neg_shrug_sidehigh_r_001" },
    SURP = { "f_surp_handsup_frontmid_lr_001", "f_surp_punct_frontmid_lr_001", "f_surp_punct_sidemid_lr_002" } },
  m = { dict = AMB .. "male@common@standing",
    GREET = { "m_pos_point_frontmid_r_001", "m_pos_cheer_frontmid_lr_001" },
    LAUGH = { "m_pos_laugh_frontmid_lr_001", "m_pos_laugh_frontmid_r_004", "m_pos_chuckle_fronthigh_r_001", "m_pos_chuckle_frontlow_r_001" },
    NEG = { "m_neg_headshake_001", "m_neg_pointself_frontmid_r_001" },
    SURP = { "m_pos_touchchest_frontmid_lr_002", "m_pos_cheer_frontmid_lr_001" } },
}
T.playing, T.dicts, T.shown, T.missed = {}, {}, 0, 0
-- asks for a set of clips and says when it is there
local function ready(set)
  local d = T.dicts[set.dict]
  if d == nil then
    d = { hash = Bk.j32(set.dict) }
    T.dicts[set.dict] = d
    d.there = call("STREAMING::DOES_ANIM_DICT_EXIST", "u32->b", d.hash) == true
    if d.there then call("STREAMING::REQUEST_ANIM_DICT", "u32->", d.hash)
    else v.log("swipe: gestures: the game has no " .. set.dict) end
  end
  if d.there and not d.loaded then d.loaded = call("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", d.hash) == true end
  return if d.loaded then d.hash else nil
end
local function still(ped)
  if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false) ~= false then return false end
  local s = call("ENTITY::GET_ENTITY_SPEED", "h->f32", ped)
  return type(s) == "number" and s < 0.4
end
local WALK = { 8, 16 }
T.walk_i = Bk.S.get("swipe_gwalk")
if type(T.walk_i) ~= "number" then T.walk_i = 1 end
local function strolling(ped, most)
  if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false) ~= false then return false end
  local s = call("ENTITY::GET_ENTITY_SPEED", "h->f32", ped)
  return type(s) == "number" and s < most, s
end
local function feet(ped)
  local ax, ay, az = Bk.bone_pos(ped, "SKEL_L_Foot")
  local bx, by, bz = Bk.bone_pos(ped, "SKEL_R_Foot")
  return ax and bx and math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2 + (az - bz) ^ 2)
end
local function walk_fails(why)
  v.log("swipe: gesture walking: flag " .. tostring(WALK[T.walk_i]) .. " " .. why)
  T.walk_i += 1
  T.walk_miss = 0
  Bk.S.set("swipe_gwalk", T.walk_i)
end
local function gesture(ped, set, mood)
  if T.no_gestures or not set or not set[mood] or (T.date and T.date.holding) or Bk.busy or Bk.her_item or Bk.embracing or Bk.h2 or Bk.giving then return end
  local dict = ready(set)
  if not dict then return end
  local walk = not still(ped)
  if walk and (not WALK[T.walk_i] or not strolling(ped, 2.6) or not (T.walk_ok or (set ~= CLIPS.Jason and set ~= CLIPS.Lucia)) or not feet(ped)) then return end
  for _, g in ipairs(T.playing) do if g.ped == ped then return end end
  local name = fresh(set[mood])
  local clip = Bk.j32(name)
  local b = buffer.create(0x200)
  buffer.writeu32(b, 0x08, dict)
  buffer.writeu32(b, 0x0C, clip)
  buffer.writef32(b, 0x14, 1.0)
  buffer.writef32(b, 0x18, 1.0)
  buffer.writef32(b, 0x20, 0.25)
  buffer.writef32(b, 0x24, 0.35)
  buffer.writei32(b, 0x28, -1)
  if walk then buffer.writeu32(b, 0x38, WALK[T.walk_i]) end
  buffer.writeu32(b, 0x40, 1)
  buffer.writef32(b, 0x50, 0.25)
  local ok, e = Bk.guarded("gesture", function() v.native.call("TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", ped, b) end)
  if not ok then
    T.no_gestures = true
    v.log("swipe: gestures off: " .. tostring(e))
    return
  end
  table.insert(T.playing, { ped = ped, dict = dict, clip = clip, name = name, at = T.now, walk = walk })
end
local function playing(g)
  return call("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", g.ped, g.dict, g.clip, 1) == true
end
-- the feet of someone walking come together and apart; true when they do not
local function frozen(g, speed)
  if T.walk_ok or speed < 0.6 then return false end
  local d = feet(g.ped)
  if not d then return true end
  g.n, g.lo, g.hi = (g.n or 0) + 1, math.min(g.lo or d, d), math.max(g.hi or d, d)
  if g.n < 4 then return false end
  if g.hi - g.lo < 0.1 then return true end
  T.walk_ok = true
  v.log("swipe: gesture walking: flag " .. WALK[T.walk_i] .. " keeps the legs walking")
  return false
end
-- ends them when they are over, take too long, or the person moves
local function gesture_tick(stop)
  for i = #T.playing, 1, -1 do
    local g = T.playing[i]
    local age = T.now - g.at
    local calm, speed
    if g.walk then calm, speed = strolling(g.ped, 3) end
    if not v.native.handle_valid(g.ped) or call("ENTITY::DOES_ENTITY_EXIST", "h->b", g.ped) ~= true then
      table.remove(T.playing, i)
    elseif stop or age > 4.5 or (g.walk and not calm) or (not g.walk and not still(g.ped)) then
      if playing(g) then call("TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", g.ped, g.dict, g.clip, 0.35) end
      table.remove(T.playing, i)
    elseif age >= 0.5 then
      local on = playing(g)
      if g.walk then
        if on and frozen(g, speed) then
          call("TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", g.ped, g.dict, g.clip, 0.2)
          on = false
          walk_fails("stops the legs")
        elseif not on and not g.seen then
          T.walk_miss = (T.walk_miss or 0) + 1
          if T.walk_miss >= 2 and not T.walk_ok then walk_fails("does not play") end
        end
        g.seen = true
      elseif not g.seen then
        g.seen = true
        if on then T.shown += 1 else T.missed += 1 end
        if T.shown + T.missed <= 12 then v.log("swipe: gesture " .. g.name .. ": " .. (if on then "playing" else "not playing")) end
        if T.shown == 0 and T.missed >= 6 then
          T.no_gestures = true
          v.log("swipe: gestures off: none of them played")
        end
      end
      if not on then table.remove(T.playing, i) end
    end
  end
end
local function partner_set(p) return if p.g == "m" then CLIPS.m else CLIPS.f end

-- true when the subtitle went up
local function show(who, words)
  if T.off then return false end
  local ms = math.clamp(1700 + 55 * #(string.gsub(words, "[\128-\191]", "")), 2600, 6000)
  local ok, r = pcall(v.subtitle.show, who .. ": " .. words, ms)
  if not ok or r == false then
    T.off = true
    v.log("swipe: talk: subtitles refused: " .. tostring(r))
    return false
  end
  T.busy = T.now + ms / 1000
  T.spoke = T.now
  return true
end
local function says(p, words)
  local mood = T.mood
  T.mood = nil
  local up = show(p.name, Who.g(p, words))
  if up and mood then
    local _, her = Bk.talk_near(p)
    if her then gesture(her, partner_set(p), mood) end
  end
  return up
end
local function you_say(me, p, list)
  local words = Who.g(p, fresh(list))
  local mood = T.mood
  T.mood = nil
  local set = CLIPS[Who.cur or "Jason"]
  if list == SAY.bye and set and set.GREET then mood = "GREET" end -- a wave goodbye
  if show(Who.cur or "Jason", words) and mood then gesture(me, set, mood) end
end
local function pool(p, name, aff)
  local own = Bk.H.of(Who.cur, p.id)
  local mine = own and own[if name == "bye_good" or name == "bye_ok" then "bye" else name]
  if mine and math.random(100) <= 65 then
    MOOD[mine] = if name == "j1" then "NEG" elseif name == "kiss" then "LAUGH" else "GREET"
    return mine
  end
  if p.id == 9 and not own and MANDY[name] then return MANDY[name] end
  if name == "greet" then
    if math.random(100) <= 35 then return SAY[part(hour())] end
    return SAY[if aff >= 12 then "greet3" elseif aff >= 5 then "greet2" else "greet1"]
  end
  return SAY[name]
end
local function push(delay, fn) table.insert(T.queue, { at = T.now + delay, fn = fn }) end

-- after whatever is being said now
local function soon(delay, fn)
  push(delay, function()
    if T.now < T.busy + 0.6 or T.talking then soon(0.5, fn) else fn() end
  end)
end
local function line(p, name, aff, n, place)
  local s = fresh(pool(p, name, aff or 0))
  s = string.gsub(s, "#N", tostring(n or 0))
  return (string.gsub(s, "#P", place or Lx[1325]))
end

-- What each one remembers: n dates, d day of the last one, p place, k the last
-- nice thing, r something asked for and not done. One short text per person,
-- in the story save with the rest of the app's data.
local WHERE = { Lx[1326], Lx[1327], Lx[1328], Lx[1329], Lx[1330] }
local FIELDS = { "n", "d", "p", "k", "r" }
local function today()
  local y = call("CLOCK::GET_CLOCK_YEAR", "->i32")
  local m = call("CLOCK::GET_CLOCK_MONTH", "->i32")
  local d = call("CLOCK::GET_CLOCK_DAY_OF_MONTH", "->i32")
  if type(y) ~= "number" or type(m) ~= "number" or type(d) ~= "number" then return 0 end
  local days = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334 }
  return y * 365 + (days[m % 12 + 1] or 0) + d
end
local function key(p) return Who.key("swipe_memo_" .. p.id) end
function T.recall(p)
  local m = {}
  local raw = Bk.S.get(key(p))
  if type(raw) == "string" then
    for k, x in string.gmatch(raw, "(%l)=([%w]+)") do m[k] = tonumber(x) or x end
  end
  if type(m.n) ~= "number" then m.n = 0 end
  return m
end
function T.keep(p, m)
  local out = {}
  for _, k in ipairs(FIELDS) do if m[k] ~= nil then table.insert(out, k .. "=" .. tostring(m[k])) end end
  Bk.S.set(key(p), table.concat(out, ";"))
end
local function note(p, k, x)
  if not T.greeted then return end
  local m = T.recall(p)
  m[k] = x
  T.keep(p, m)
end
local function memory_line(p, m)
  local list = {}
  if type(m.p) == "number" and WHERE[m.p] then table.insert(list, "m_place") end
  if type(m.k) == "string" and SAY["m_" .. m.k] then table.insert(list, "m_" .. m.k) end
  if m.r then table.insert(list, "m_broke") end
  if m.n == 1 then table.insert(list, "m_second") elseif m.n % 5 == 4 then table.insert(list, "m_count") end
  if #list == 0 then return nil end
  local name = list[math.random(#list)]
  return line(p, name, 0, m.n + 1, WHERE[m.p])
end
-- The first words of a date; from here on this date is the one to remember.
local function greeting(p, aff)
  T.greeted = true
  local old = T.recall(p)
  local day = today()
  local words
  if old.n > 0 then
    local gone = if day > 0 and type(old.d) == "number" then day - old.d else 0
    if gone >= 5 then words = line(p, "m_away", aff, gone)
    elseif math.random(100) <= 60 then words = memory_line(p, old)
    else T.later = memory_line(p, old) end
  end
  T.keep(p, { n = old.n + 1, d = day })
  return words or fresh(pool(p, "greet", aff))
end

-- Something asked for during the date: 15 points if you do it in time.
local WISH = {
  drink = { card = Lx[1331], time = 300 }, hands = { card = Lx[1332], time = 180 },
  dance = { card = Lx[1333], time = 180 }, kiss = { card = Lx[1334], time = 150 },
  speed = { card = Lx[1335], time = 150 }, place = { card = Lx[1336], time = 900 },
}
local function near_place(x, y, r)
  for i, a in ipairs(Bk.PLACES or {}) do if (x - a.x) ^ 2 + (y - a.y) ^ 2 < r * r then return i end end
  return nil
end
local function ask(date, p, aff, driving, me)
  local can = {}
  if driving then
    if p.love == "carro" or p.likes == Lx[10] or p.likes == Lx[46] then table.insert(can, "speed") end
  else
    if not date.earned.drink then table.insert(can, "drink") end
    if not date.earned.hands then table.insert(can, "hands") end
    if aff >= 3 then table.insert(can, "dance") end
    if aff >= 6 then table.insert(can, "kiss") end
  end
  local x, y = Bk.coords(me)
  local where, best = nil, 3500
  if x and not date.home then
    for i, a in ipairs(Bk.PLACES or {}) do
      local far = math.sqrt((x - a.x) ^ 2 + (y - a.y) ^ 2)
      if far > 150 and far < best then where, best = i, far end
    end
  end
  if where then table.insert(can, "place") end
  for i = #can, 1, -1 do if can[i] == T.asked then table.remove(can, i) end end
  if #can == 0 then return false end
  local kind = can[math.random(#can)]
  T.asked = kind
  T.wishes += 1
  T.wish = { kind = kind, where = where, at = T.now, till = T.now + WISH[kind].time }
  says(p, line(p, "w_" .. kind, aff, 0, where and WHERE[where]))
  Bk.card(p.name, Lx[1337] .. (if kind == "place" and where then Lx[1338] .. WHERE[where] else WISH[kind].card) .. " (+15)", p.avatar)
  -- show the way only when you have no mark of your own on the map
  if kind == "place" and where and call("MAP::IS_WAYPOINT_ACTIVE", "->b") == false then
    call("HUD::_SET_NEW_WAYPOINT_AT_COORD", "f32,f32,f32,i32->", Bk.PLACES[where].x, Bk.PLACES[where].y, 0.0, 0)
  end
  return true
end
-- true when this was the wish
local function did(p, kind)
  local w = T.wish
  if not w or w.kind ~= kind then return false end
  T.wish = nil
  T.next_wish = T.now + 240
  v.log("swipe: talk: wish done: " .. kind)
  Bk.reward(p, "wish" .. T.wishes, 15, Lx[1339])
  soon(0.6, function() if Bk.talk_near(p) then says(p, fresh(SAY.w_done)) end end)
  return true
end

-- Once a second: what changed around you. The newest thing waits up to 8 s
-- for a pause in the talk.
local function happen(name, gap)
  if T.now < (T.gaps[name] or 0) then return end
  T.gaps[name] = T.now + gap
  T.event = { name = name, till = T.now + 8 }
end
local function watch(date, p, me, driving)
  local old, cur = T.seen, {}
  T.seen = cur
  local r = call("MISC::GET_RAIN_LEVEL", "->f32")
  cur.rain = type(r) == "number" and r > 0.25
  local stars = call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me)
  cur.stars = if type(stars) == "number" then stars else 0
  if driving then
    local veh = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
    if veh and v.native.handle_valid(veh) then
      cur.veh = veh
      local hp = call("VEHICLE::GET_VEHICLE_BODY_HEALTH", "h->f32", veh)
      cur.hp = if type(hp) == "number" then hp else nil
    end
  else
    cur.swim = call("PED::IS_PED_SWIMMING", "h->b", me) == true
    local lb, held = pcall(v.input.pad_is_down, "LB")
    cur.armed = not (lb and held == true) and not Bk.player_unarmed(me)
  end
  -- what you wear (0x03E855A0, h->u32, read only); twice the same before she talks
  local o, wore = call("PED::_GET_EQUIPPED_OUTFIT_FOR_PED", "h->u32", me), T.wore
  if type(o) == "number" and o ~= 0 then
    if not wore or wore.ped ~= me then T.wore = { ped = me, o = o }
    elseif o == wore.o then wore.new = nil
    elseif o == wore.new then
      T.wore = { ped = me, o = o }
      happen("outfit", 90)
    else wore.new = o end
  end
  if not old then return end
  if cur.rain and not old.rain then happen("rain", 300) end
  if cur.swim and not old.swim then happen("swim", 180) end
  if cur.armed and old.armed and not T.armed and cur.stars == 0 then happen("weapon", 150) end
  T.armed = cur.armed and old.armed
  if cur.veh and cur.veh == old.veh then
    if cur.hp and old.hp and old.hp > 0 and cur.hp < old.hp * 0.96 then happen("crash", 45) end
    T.ridden = (T.ridden or 0) + 1
    if T.ridden == 5 and not T.rated then
      T.rated = true
      local label = Bk.car_label()
      if p.likes == label then happen("mycar", 0) elseif label == Lx[698] and p.hard == 3 then happen("plaincar", 0) end
    end
  else T.ridden = 0 end
  if cur.stars > 0 and old.stars == 0 then happen("police", 60)
  elseif cur.stars == 0 and old.stars > 0 then happen("clear", 30) end
  local x, y = Bk.coords(me)
  local at = x and near_place(x, y, 25)
  if at and at ~= T.at then note(p, "p", at) end
  T.at = at
  local w = T.wish
  if w and w.kind == "place" and at == w.where then did(p, "place") end
end

-- Jealousy: your eyes (aim, unarmed) a moment on someone of the kind you date,
-- on the story's partner, or the app's profiles open beside her. Third time:
-- she sulks for a minute unless you say sorry.
local function jealous(date, p, name)
  T.jealous += 1
  T.jealous_at = T.now + 20
  local n = math.min(3, T.jealous + (if p.id == 9 then 1 else 0))
  if n == 2 then date.fun = math.max(0, date.fun - 5) end
  if n == 3 then
    date.fun = math.max(0, date.fun - 10)
    T.sulk = T.now + 60
    T.sorry = 0
    T.menu = nil
    T.jealous_at = T.now + 75
    note(p, "k", "eyes")
    Bk.card(p.name, Lx[1340] .. (if p.g == "m" then Lx[1341] else Lx[1342]) .. Lx[1343], p.avatar)
  end
  v.log("swipe: talk: jealous " .. T.jealous .. " (" .. name .. ")")
  local say = name
  if n == 3 then say = "j3" elseif name == "eyes" then say = "j" .. n end
  T.event = { name = say, till = T.now + 6 }
end
local function rival(p, ped)
  if call("PED::IS_PED_HUMAN", "h->b", ped) ~= true or call("ENTITY::IS_ENTITY_DEAD", "h->b", ped) ~= false then return false end
  return call("PED::IS_PED_MALE", "h->b", ped) == (p.g == "m")
end
-- who your aim is on: the one the game shows choices for, else the one it
-- locks on (0x045014D0 -> 0x020F4BB0: number, out handle; your number is 0)
local function aimed(me, her)
  local to = Bk.prompt_target()
  if to and to ~= me and to ~= her then return to, "prompt" end
  local b = buffer.create(16)
  if call("PLAYER::GET_PLAYER_TARGET_ENTITY", "i32,buf->b", 0, b) == true then
    local h = buffer.readstring(b, 0, 16)
    if h ~= Bk.ZERO_H and h ~= me and v.native.handle_valid(h) then return h, "aim" end
  end
  return to, "prompt"
end
local function eyes(date, p, me, her, driving)
  if driving or T.now < T.jealous_at or T.sulk or (T.seen and T.seen.stars > 0) or not Bk.aim_held() or not Bk.player_unarmed(me) then
    T.eye = nil
    return
  end
  local to, how = aimed(me, her)
  if to == nil then
    T.blank = (T.blank or 0) + 1
    if T.blank == 6 then v.log("swipe: talk: you aim, the game says at nobody") end
  end
  if to == nil or to == her or to == me or T.eyed[to] then T.eye = nil return end
  if T.eye ~= to then T.eye, T.eye_at = to, T.now return end
  if T.now - T.eye_at < 0.75 then return end
  if call("ENTITY::IS_ENTITY_A_PED", "h->b", to) ~= true then T.eye = nil return end
  T.eyed[to] = true
  v.log(string.format("swipe: talk: your eyes on someone (%s, human %s, male %s)", how, tostring(call("PED::IS_PED_HUMAN", "h->b", to)), tostring(call("PED::IS_PED_MALE", "h->b", to))))
  T.eye = nil
  if story_talking() then return end
  if to == Bk.story_for({ ped = her }) then return jealous(date, p, "jstory") end
  if rival(p, to) then jealous(date, p, "eyes") end
end
-- the profiles open for 3 s beside her; she says so once the phone is away
local function app_eyes(date, p)
  if Bk.app_screen() == "discover" then
    if Bk.talk_near(p) then T.browsing = (T.browsing or 0) + 1 end
  elseif not Bk.app_visible() and T.browsing then
    local long = T.browsing >= 12
    T.browsing = nil
    if long and not T.sulk and T.now >= T.jealous_at then jealous(date, p, "japp") end
  end
end
local function sorry_chance(p, aff)
  return math.clamp(50 + math.clamp(aff, 0, 25) - 10 * ((p.hard or 1) - 1) + 25 * (T.sorry or 0), 10, 95)
end

function T.chance(p, kind, aff)
  local n = TOPICS[kind].base + math.clamp(aff, 0, 25) - 8 * ((p.hard or 1) - 1)
  if p.love == kind then n += 25 end
  if p.hate == kind then n -= 30 end
  return math.clamp(n, 5, 95)
end

function T.home_chance(p, aff)
  return math.clamp(math.floor(35 + (T.date and T.date.fun or 0) * 0.5) + math.clamp(aff, 0, 25) - 10 * ((p.hard or 1) - 1), 10, 95)
end
-- The same invitation as in the phone's app (points, home marked, home free);
-- a no closes it there too for two minutes.
local function go_home(p, aff)
  local d = T.date
  T.menu = nil
  if not d or d.home or T.talking or not Bk.talk_near(p) then return end
  local safe, why = Bk.privacy(d)
  if not safe then Bk.card("Swipe", why or Lx[1344]) return end
  local me, her = Bk.talk_near(p)
  T.queue = {}
  T.talking = true
  Bk.look_at(her, me, 7000)
  Bk.look_at(me, her, 5000)
  local yes = math.random(100) <= T.home_chance(p, aff)
  you_say(me, p, SAY.h_ask)
  push(2.6, function()
    if yes and not Bk.invite(p, true) then return end
    if not yes then d.no_home = T.now + 120 end
    v.log("swipe: talk: home: " .. (if yes then "yes" else "no"))
    says(p, fresh(pool(p, if yes then "h_yes" else "h_no", aff)))
  end)
  push(5.5, function() T.talking = nil end)
end

-- The choices beside her. "Bater papo" opens three subjects; the third one
-- changes each time. Labels are plain letters (the overlay has no accents).
local END_ROW = { key = "X", pad = "B", act = "say:fim", label = Lx[812] }
function T.rows(rows, p, aff)
  if T.menu and T.menu.sure and T.menu.id == p.id and T.now < T.menu.till then
    return { { key = "CTRL", show = "Ctrl", pad = "A", act = "say:tchau", label = Lx[1345] },
      { key = "X", pad = "B", act = "say:ficar", label = Lx[1346] } }
  end
  if T.sulk and T.now < T.sulk then
    if T.talking then return {} end
    return { { key = "CTRL", show = "Ctrl", pad = "A", act = "say:desculpa", label = Lx[1347] .. sorry_chance(p, aff) .. "%" }, END_ROW }
  end
  if T.menu and T.menu.id == p.id and T.now < T.menu.till then
    local out = {}
    local pads = { { "R", nil, "X", "flerte" }, { "G", nil, "Y", "piada" }, { "CTRL", "Ctrl", "A", T.menu.third } }
    local d = T.date
    -- "Ir pra casa" takes the third topic's button while she may say yes
    local home = d and d.met and not d.home and d.fun >= Bk.INVITE and T.now >= (d.no_home or 0)
    if home then pads[3] = nil end
    for _, b in ipairs(pads) do
      table.insert(out, { key = b[1], show = b[2], pad = b[3], act = "say:" .. b[4],
        label = TOPICS[b[4]].label .. " " .. T.chance(p, b[4], aff) .. "%" })
    end
    if home then
      table.insert(out, { key = "CTRL", show = "Ctrl", pad = "A", act = "say:casa", label = Lx[1348] .. T.home_chance(p, aff) .. "%" })
    end
    table.insert(out, END_ROW)
    return out
  end
  if T.talking then
    for i, r in ipairs(rows) do if r.act == "talk" then table.remove(rows, i) break end end
  end
  return rows
end

function T.act(p, act, aff)
  if act == "talk" then
    if T.talking then return end
    T.turn = T.turn % 3 + 1
    T.menu = { id = p.id, third = THIRD[T.turn], till = T.now + 9 }
    return
  end
  local kind = string.sub(act, 5)
  if kind == "casa" then return go_home(p, aff) end
  if kind == "fim" then T.menu = { id = p.id, sure = true, till = T.now + 9 } return end
  if kind == "ficar" then T.menu = nil return end
  if kind == "tchau" then
    T.menu = nil
    local me, her = Bk.talk_near(p)
    -- not met yet, or too far to talk: a message does it
    if not me then return Bk.end_date(p) end
    if T.talking == "bye" then return end
    local list = if T.sulk then "bye_bad" elseif T.date and T.date.fun >= 40 then "bye_good" else "bye_ok"
    T.queue, T.event, T.sulk, T.wish = {}, nil, nil, nil
    T.talking = "bye"
    Bk.look_at(her, me, 5000)
    Bk.look_at(me, her, 5000)
    you_say(me, p, SAY.bye)
    push(2.6, function() says(p, fresh(pool(p, list, aff))) end)
    push(5, function() Bk.end_date(p) end)
    return
  end
  if kind == "desculpa" then
    if T.talking or not T.sulk then return end
    local me, her = Bk.talk_near(p)
    if not me then return end
    local ok = math.random(100) <= sorry_chance(p, aff)
    T.queue, T.event = {}, nil
    T.talking = true
    T.sulk = math.max(T.sulk, T.now + 6)
    Bk.look_at(me, her, 5000)
    you_say(me, p, SAY.sorry)
    push(2.6, function()
      if ok then
        T.sulk = nil
        T.jealous = 1
        if T.date then T.date.fun = math.min(100, T.date.fun + 5) end
        Bk.look_at(her, me, 5000)
      else T.sorry = (T.sorry or 0) + 1 end
      says(p, fresh(pool(p, if ok then "sorry_yes" else "sorry_no", aff)))
    end)
    push(5.5, function() T.talking = nil end)
    return
  end
  local t = TOPICS[kind]
  T.menu = nil
  if not t or T.talking then return end
  local me, her = Bk.talk_near(p)
  if not me then return end
  T.queue = {}
  T.talking = true
  Bk.look_at(her, me, 7000)
  Bk.look_at(me, her, 5000)
  local good = math.random(100) <= T.chance(p, kind, aff)
  you_say(me, p, t.say)
  push(2.6, function()
    local list = if good then t.yes else t.no
    if good and p.id == 9 and kind == "flerte" then list = MANDY.flerteyes end
    if good and OWN[p.id] and (kind == "calma" or kind == p.love) and math.random(2) == 1 then list = OWN[p.id] end
    says(p, fresh(list))
    if not good and T.recall(p).k == nil then note(p, "k", "sour") end
    Bk.talk_done(p, good, kind == "flerte" or kind == p.hate)
  end)
  push(5.5, function() T.talking = nil end)
end

-- A message for someone beside you is said, not sent. false: send it.
function T.hear(p, body, aff)
  local name = HEARD[body]
  if not name or T.off or not Bk.talk_near(p) or story_talking() then return false end
  T.queue, T.talking, T.menu = {}, nil, nil
  if name == "greet" then
    local words = greeting(p, aff)
    T.greet_t = T.now
    return says(p, words)
  end
  if name == "dance" then note(p, "k", "dance") elseif name == "kiss" or name == "love" then note(p, "k", "kiss") end
  local up = says(p, if name == "" then body else fresh(pool(p, name, aff)))
  did(p, if name == "love" then "kiss" else name)
  return up
end

-- Something good happened on the date (drink, hands, place).
function T.react(p, event)
  if event ~= "drink" and event ~= "hands" and event ~= "place" and event ~= "door" then return end
  if event == "drink" then note(p, "k", "drink") end
  if did(p, event) then return end
  soon(1.0, function()
    if Bk.talk_near(p) and not story_talking() then says(p, fresh(SAY[event])) end
  end)
end

function T.clear()
  T.queue, T.talking, T.menu, T.date, T.greeted, T.next = {}, nil, nil, nil, nil, nil
  T.gaps, T.seen, T.event, T.wish, T.wishes, T.asked, T.next_wish = {}, nil, nil, nil, 0, nil, nil
  T.later, T.rated, T.ridden, T.at, T.armed, T.watch_t = nil, nil, 0, nil, nil, 0
  T.jealous, T.jealous_at, T.sulk, T.sorry, T.eye, T.eyed, T.browsing = 0, 0, nil, 0, nil, {}, nil
  T.wore = nil
end

-- Four times a second on a date; hold = something else has the scene.
local function tick(date, aff, driving, hold)
  if T.date ~= date then
    local later = T.later
    T.clear()
    T.later = later
    T.date = date
    T.greeted = T.now - (T.greet_t or -9) < 2
    if not T.greeted then T.later = nil end
    T.next = T.now + 40
  end
  local due = {}
  for i = #T.queue, 1, -1 do
    if T.now >= T.queue[i].at then table.insert(due, 1, table.remove(T.queue, i)) end
  end
  for _, q in ipairs(due) do
    local ok, e = pcall(q.fn)
    if not ok then T.talking = nil v.log("swipe: talk: " .. tostring(e)) end
  end
  if T.date ~= date then return end -- it ended just now
  gesture_tick(hold or date.holding)
  if T.off or not date.met then return end
  local p = date.profile
  if T.greeted then app_eyes(date, p) end
  if hold then T.eye = nil return end
  local near, beside = Bk.talk_near(p)
  -- she sees you from farther than she talks (15 m)
  local seer, seen = Bk.talk_near(p, 225)
  if seer and T.greeted and T.now >= (Bk.threat_until or 0) then eyes(date, p, seer, seen, driving) end
  if near and T.greeted and T.now >= T.watch_t then
    T.watch_t = T.now + 1
    if not driving and not T.no_gestures then
      ready(partner_set(p))
      ready(CLIPS[Who.cur or "Jason"])
    end
    watch(date, p, near, driving)
  end
  local w = T.wish
  if w and w.kind ~= "place" and driving and w.kind ~= "speed" then w.till += 0.25 end
  local scared = T.now < (Bk.threat_until or 0)
  if scared and T.now >= (T.warned or 0) then
    local me = Bk.talk_near(p)
    if me and not story_talking() then
      T.warned = T.now + 45
      T.queue, T.talking, T.menu = {}, nil, nil
      says(p, fresh(pool(p, "danger", aff)))
    end
    return
  end
  if scared or T.talking or T.now < T.busy + 1 then return end
  if not T.greeted then
    if not Bk.talk_near(p) then return end
    local words = greeting(p, aff)
    if not story_talking() then says(p, words) end
    return
  end
  if not near then return end
  if not T.next_wish then T.next_wish = T.now + 100 end
  if w and T.now >= w.till then
    T.wish = nil
    T.next_wish = T.now + 240
    date.fun = math.max(0, date.fun - 5)
    note(p, "r", w.kind)
    v.log("swipe: talk: wish missed: " .. w.kind)
    if not story_talking() then says(p, fresh(SAY.w_fail)) end
    return
  end
  local e = T.event
  if e then
    T.event = nil
    if T.now < e.till and not story_talking() then says(p, fresh(pool(p, e.name, aff))) return end
  end
  if driving and T.now >= (T.fast or 0) then
    local me = near
    local sp = me and call("ENTITY::GET_ENTITY_SPEED", "h->f32", me)
    if type(sp) == "number" and sp > 33 and not story_talking() then
      T.fast = T.now + 60
      if did(p, "speed") then return end
      says(p, fresh(SAY[if p.love == "carro" or p.likes == Lx[10] or p.likes == Lx[46] then "fastyes" else "fastno"]))
      return
    end
  end
  if T.sulk then
    if T.now >= T.sulk then
      T.sulk = nil
      T.jealous = 1
      if not story_talking() then says(p, fresh(SAY.sulk_end)) end
    elseif not T.sulked and T.now > T.sulk - 35 then
      T.sulked = true
      if not story_talking() then says(p, fresh(SAY.sulk)) end
    end
    return
  end
  T.sulked = nil
  if w and not w.told and T.now > (w.at + w.till) / 2 and w.kind ~= "place" and not story_talking() then
    w.told = true
    says(p, fresh(SAY.w_remind))
    return
  end
  if not w and T.wishes < 2 and T.now >= T.next_wish and not date.atHome and (T.seen == nil or T.seen.stars == 0) and not story_talking() then
    T.next_wish = T.now + 60
    if ask(date, p, aff, driving, near) then return end
  end
  if T.now < T.next then return end
  T.next = T.now + math.random(55, 100)
  if not Bk.talk_near(p) or story_talking() then return end
  local h = hour()
  if T.later and math.random(2) == 1 then
    local words = T.later
    T.later, T.mood = nil, nil
    says(p, words)
    return
  end
  local list
  if date.home then
    if date.atHome then return end
    list = SAY.h_way
  elseif math.random(100) <= 45 and OWN[p.id] then list = OWN[p.id]
  elseif driving then list = SAY.car
  elseif T.now - (Bk.walk_at or -99) > 25 then list = SAY.quiet
  elseif p.id == 9 then list = MANDY.walk
  else list = if h >= 19 or h < 5 then SAY.walknight else SAY.walk end
  says(p, fresh(list))
end

-- 2.23.4: VISE not drawing over the game (safe mode, frame generation): the
-- choices beside her go out on the game's own card. Once per set of choices,
-- and the same set again only after 40 s.
local PS = { A = "X", B = "O", X = "[ ]", Y = "/\\" }
function T.cards(pr, hint)
  if not Bk.no_hud() then T.carded = nil return end
  if not pr and not hint then return end
  local dev, out, sig = Bk.device(), {}, ""
  for _, r in ipairs(if pr then pr.rows else { { key = Lx[1356], pad = "RT", label = Lx[753] } }) do
    local label = if r.heart2 then Lx[782] else r.label
    sig ..= r.act or label
    out[#out + 1] = (if dev == "kb" then r.show or r.key elseif dev == "ps" then PS[r.pad] or "R2" else r.pad) .. ": " .. label
  end
  if #out == 0 then return end
  T.carded = T.carded or {}
  if T.now - (T.carded[sig] or -99) < 40 then return end
  T.carded[sig] = T.now
  Bk.card(if pr then pr.name else "Swipe", table.concat(out, "  |  "))
end
function T.tick(...)
  local ok, e = pcall(tick, ...)
  if not ok and e ~= T.err then T.err = e v.log("swipe: talk tick failed: " .. tostring(e)) end
  if Bk.prompt or Bk.rt_hint then pcall(T.cards, Bk.prompt, Bk.rt_hint) end
end

-- After you end it: she walks away from you, and is gone once she is far or
-- out of sight. She cannot be called for two minutes (and not while she is
-- still around). Read from the exe: TASK_GO_TO_COORD_ANY_MEANS 0x044C5EF0
-- (ped, point, speed, vehicle, bool, style, f32), IS_ENTITY_ON_SCREEN h->b,
-- TASK_LEAVE_ANY_VEHICLE h,i32,i32->.
T.gone, T.leaving, T.away_t = {}, {}, 0
local function walk_off(g, me)
  local x, y, z = Bk.coords(me)
  local u, w, h = Bk.coords(g.ped)
  if not x or not u then return end
  local d = math.max(0.1, math.sqrt((u - x) ^ 2 + (w - y) ^ 2))
  -- straight away from you; another way each time she gets stuck
  local a = math.atan2(w - y, u - x) + (if g.tries == 0 then 0 else (math.random() - 0.5) * 2.4)
  if d < 0.2 then a = math.random() * 6.28 end
  g.tries += 1
  local tx, ty, tz = u + math.cos(a) * 40, w + math.sin(a) * 40, h
  local ok = Bk.guarded("leave", function()
    local nx, ny, nz = v.native.call("PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", tx, ty, tz, 12.0, 0)
    if type(nx) == "number" and nx and ny and nz and (nx - tx) ^ 2 + (ny - ty) ^ 2 < 200 and math.abs(nz - tz) < 8 then tx, ty, tz = nx, ny, nz end
    v.native.call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", g.ped, tx, ty, tz, 1.0, Bk.ZERO_H, false, 0, 0.0)
  end)
  if not ok then call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", g.ped, 10.0, 0) end
end
local function step(g, me)
  if not v.native.handle_valid(g.ped) or call("ENTITY::DOES_ENTITY_EXIST", "h->b", g.ped) ~= true then return true end
  if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", g.ped, false) == true then
    local s = call("ENTITY::GET_ENTITY_SPEED", "h->f32", g.ped)
    if T.now >= g.next and type(s) == "number" and s < 1.5 then
      g.next = T.now + 5
      Bk.guarded("leave", function() v.native.call("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", g.ped, 0, 0) end)
    end
    return false
  end
  if not g.foot then g.foot, g.next = T.now, T.now end
  local age = T.now - g.foot
  local x, y = Bk.coords(me)
  local u, w = Bk.coords(g.ped)
  local d2 = x and u and (x - u) ^ 2 + (y - w) ^ 2
  if T.now >= g.next then
    g.next = T.now + 4
    if g.tries == 0 or still(g.ped) or (d2 and g.d2 and d2 < g.d2 - 1) then walk_off(g, me) end
    g.d2 = d2
  end
  if not d2 then return false end
  local seen = d2 < 80 * 80 and call("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", g.ped) ~= false
  return (not seen and (d2 > 20 * 20 or age > 60)) or age > 110
end
function T.leave(p, ped)
  gesture_tick(true)
  T.playing = {}
  T.clear()
  T.gone[p.id] = T.now + 120
  if not ped then return end
  -- REMOVE_PED_FROM_GROUP can fault (audita.py); she may leave it, and a new
  -- way out is given whenever she comes back towards you
  call("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, 222, false) -- PCF_NeverLeavesGroup
  table.insert(T.leaving, { ped = ped, id = p.id, name = p.name, next = T.now, tries = 0 })
  T.away_t = 0
end
function T.away()
  if #T.leaving == 0 or T.now < T.away_t then return end
  T.away_t = T.now + 0.5
  local me = call("PLAYER::PLAYER_PED_ID", "->h")
  if type(me) ~= "string" then return end
  for i = #T.leaving, 1, -1 do
    local g = T.leaving[i]
    local ok, done = pcall(step, g, me)
    if not ok then v.log("swipe: leaving: " .. tostring(done)) end
    if done or not ok then
      table.remove(T.leaving, i)
      pcall(Bk.delete_ped, g.ped)
      v.log("swipe: " .. g.name .. " left")
    end
  end
end
-- seconds until she can be called again, or nil
-- People you already get on with sit in the game's own Contacts (four at most:
-- the phone has little memory). Calling one asks them over, as the app does.
local K = { ids = {}, next = 0, refused = 0 }
T.calls_state = K
local function ring(p) if not K.call then K.want = p end end
local function contacts(e)
  for id, c in pairs(K.ids) do
    if not e.has(id) then
      pcall(e.phone.remove, "contact", c)
      K.ids[id] = nil
    end
  end
  if K.off or T.now < K.next then return end
  K.next = T.now + 5
  local n, best = 0, nil
  for _ in pairs(K.ids) do n += 1 end
  if n >= 4 then return end
  for _, p in ipairs(e.list()) do
    if not K.ids[p.id] and e.done(p) and e.aff(p.id) >= Who.hard(p).over and (not best or e.aff(p.id) > e.aff(best.id)) then best = p end
  end
  if not best then return end
  local p, pic = best, nil
  if p.avatar and not K.plain then
    local ok, k = pcall(v.gameui.picture_load, p.avatar)
    if ok and (type(k) == "string" or type(k) == "number") then pic = k end
  end
  local ok, id, err = pcall(e.phone.contact, { name = Who.plain(p.name), subtitle = "Swipe", picture = pic, on_call = function() ring(p) end })
  if ok and type(id) == "number" then
    K.ids[p.id] = id
    K.refused = 0
    return
  end
  K.refused += 1
  if pic then K.plain = true end -- next time without a photo
  v.log("swipe: contact refused: " .. tostring(if ok then err else id))
  if K.refused >= 2 then K.off = true end
end
local function hang_up(e, status)
  local c = K.call
  K.call = nil
  if not c or not c.id then return end
  if status then
    pcall(e.phone.call_update, c.id, { status = Who.plain(status) })
    K.closing = { id = c.id, at = T.now + 1.8 }
  else pcall(e.phone.call_end, c.id) end
end
local function say_call(p, name, you)
  local words = Who.g(p, fresh(pool(p, name, 0)))
  T.mood = nil
  local up = show(if you then Who.cur or "Jason" else p.name, words)
  K.call.at = if up then T.busy + 0.3 else T.now + 1
end
local function call_step(e)
  if K.closing and T.now >= K.closing.at then
    pcall(e.phone.call_end, K.closing.id)
    K.closing = nil
  end
  local p = K.want
  if p then
    K.want = nil
    if K.closing then pcall(e.phone.call_end, K.closing.id) K.closing = nil end
    if not e.has(p.id) then return end
    local o = { caller = Who.plain(p.name), status = Lx[1349], state = "connected", icon_path = p.avatar }
    local ok, id, err = pcall(e.phone.call_show, o)
    if p.avatar and (not ok or type(id) ~= "number") then
      o.icon_path = nil
      ok, id, err = pcall(e.phone.call_show, o)
    end
    if not ok or type(id) ~= "number" then
      v.log("swipe: call screen refused: " .. tostring(if ok then err else id))
      id = nil
    end
    v.log("swipe: calling " .. p.name)
    K.call = { p = p, id = id, at = T.now + 2.5, step = "ring", look = T.now }
    return
  end
  local c = K.call
  if not c then return end
  p = c.p
  if not e.has(p.id) then return hang_up(e) end
  if c.id and T.now >= c.look then
    c.look = T.now + 0.25
    local ok, st = pcall(e.phone.call_state)
    if ok and type(st) == "table" then
      local on = st.active_id == c.id and (st.state == "connected" or st.state == "ringing")
      if on then c.seen = true elseif c.seen then
        v.log("swipe: you hung up")
        return hang_up(e)
      end
    end
  end
  if T.now < c.at then return end
  local d = e.date()
  if c.step == "ring" then
    if story_talking() then return hang_up(e, Lx[1350]) end
    if d and d.profile.id == p.id then
      c.step = "bye"
      return say_call(p, if Bk.talk_near(p) then "c_here" else "c_way")
    end
    if d and not Who.busy(p) then
      c.step, c.other = "bye", d
      return say_call(p, "c_other")
    end
    if d or e.aff(p.id) < Who.hard(p).over or Who.busy(p) or Who.says_no(p) then return hang_up(e, Lx[1351]) end
    if c.id then pcall(e.phone.call_update, c.id, { status = Lx[1352] }) end
    c.step = "ask"
    say_call(p, "c_hi")
  elseif c.step == "ask" then
    c.step = "yes"
    say_call(p, "c_ask", true)
  elseif c.step == "yes" then
    c.step = "come"
    say_call(p, "c_yes")
  else
    hang_up(e, Lx[1353])
    if c.step == "come" then
      if not d then Bk.come_over(p) end
    elseif c.other and c.other == d and T.date == d and T.greeted and Bk.talk_near(d.profile) and not T.sulk and T.now >= T.jealous_at then
      jealous(d, d.profile, "jcall")
    end
  end
end
function T.calls(e)
  if Who.away then return end
  local ok, err = pcall(function() contacts(e) call_step(e) end)
  if not ok and err ~= K.err then K.err = err K.call = nil v.log("swipe: calls: " .. tostring(err)) end
end
function T.hang(e)
  hang_up(e)
  if K.closing then pcall(e.phone.call_end, K.closing.id) K.closing = nil end
  for id, c in pairs(K.ids) do pcall(e.phone.remove, "contact", c) K.ids[id] = nil end
end

function T.wait(p)
  local s = math.ceil((T.gone[p.id] or 0) - T.now)
  for _, g in ipairs(T.leaving) do if g.id == p.id then s = math.max(s, 1) end end
  return if s > 0 then s else nil
end
function T.wait_text(p)
  local s = T.wait(p)
  return s and string.format(Lx[1354], s // 60, s % 60)
end

-- The choices beside her, as the game draws them for its own partner. Places
-- and sizes measured on a 1080p screenshot: the LT ring at 54 px from the
-- right and 43 from the bottom, 52 px a row. Letters and buttons are images
-- (make_hud.py), white over a black outline.
local HUDW = { [33] = 5.5, [37] = 15.5, [39] = 4, [40] = 6.5, [41] = 6.5, [43] = 10, [44] = 4.5, [45] = 10, [46] = 4.5, [47] = 7.5, [48] = 11.5, [49] = 7, [50] = 11, [51] = 11, [52] = 12, [53] = 11, [54] = 10.5, [55] = 10.5, [56] = 11.5, [57] = 10.5, [58] = 4.5, [63] = 9, [65] = 13, [66] = 12.5, [67] = 12, [68] = 12.5, [69] = 11, [70] = 11, [71] = 12.5, [72] = 13, [73] = 5.5, [74] = 10, [75] = 12.5, [76] = 11, [77] = 15.5, [78] = 13, [79] = 13, [80] = 12.5, [81] = 13, [82] = 13, [83] = 12, [84] = 10, [85] = 12, [86] = 11.5, [87] = 16.5, [88] = 11, [89] = 10, [90] = 10.5, [192] = 13, [193] = 13, [194] = 13, [195] = 13, [196] = 13, [199] = 12, [200] = 11, [201] = 11, [202] = 11, [204] = 5.5, [205] = 5.5, [206] = 5.5, [207] = 5.5, [209] = 13, [210] = 13, [211] = 13, [212] = 13, [213] = 13, [214] = 13, [217] = 12, [218] = 12, [219] = 12, [220] = 12, [260] = 13, [262] = 12, [280] = 11, [321] = 11.5, [323] = 13, [338] = 18, [346] = 12, [377] = 10.5, [379] = 10.5, [1025] = 11, [1040] = 13, [1041] = 12.5, [1042] = 12.5, [1043] = 9, [1044] = 14, [1045] = 11, [1046] = 19, [1047] = 12, [1048] = 13, [1049] = 13, [1050] = 12.5, [1051] = 13.5, [1052] = 15.5, [1053] = 13, [1054] = 13, [1055] = 13, [1056] = 12.5, [1057] = 12, [1058] = 10, [1059] = 11.5, [1060] = 16, [1061] = 11, [1062] = 14, [1063] = 12, [1064] = 16.5, [1065] = 17.5, [1066] = 13.5, [1067] = 16, [1068] = 12.5, [1069] = 12, [1070] = 18, [1071] = 12 }
local UP = {["ß"]="SS",["à"]="À",["á"]="Á",["â"]="Â",["ã"]="Ã",["ä"]="Ä",["ç"]="Ç",["è"]="È",["é"]="É",["ê"]="Ê",["ì"]="Ì",["í"]="Í",["î"]="Î",["ï"]="Ï",["ñ"]="Ñ",["ò"]="Ò",["ó"]="Ó",["ô"]="Ô",["õ"]="Õ",["ö"]="Ö",["ù"]="Ù",["ú"]="Ú",["û"]="Û",["ü"]="Ü",["ą"]="Ą",["ć"]="Ć",["ę"]="Ę",["ł"]="Ł",["ń"]="Ń",["œ"]="Œ",["ś"]="Ś",["ź"]="Ź",["ż"]="Ż",["а"]="А",["б"]="Б",["в"]="В",["г"]="Г",["д"]="Д",["е"]="Е",["ж"]="Ж",["з"]="З",["и"]="И",["й"]="Й",["к"]="К",["л"]="Л",["м"]="М",["н"]="Н",["о"]="О",["п"]="П",["р"]="Р",["с"]="С",["т"]="Т",["у"]="У",["ф"]="Ф",["х"]="Х",["ц"]="Ц",["ч"]="Ч",["ш"]="Ш",["щ"]="Щ",["ъ"]="Ъ",["ы"]="Ы",["ь"]="Ь",["э"]="Э",["ю"]="Ю",["я"]="Я",["ё"]="Ё"}
local function pic(name, x, y, w, h, c)
  c = c or 1
  local ok, drawn = pcall(v.ui.draw_image, "swipe_ui/hud_" .. name .. ".png", x, y, w, h, c, c, c, 1)
  return ok and drawn ~= false
end
-- code points (VISE has no utf8 library)
local function codes(str)
  local out, i = {}, 1
  while i <= #str do
    local c = string.byte(str, i)
    if c >= 0xC0 and c < 0xE0 and i < #str then
      c = (c - 0xC0) * 64 + string.byte(str, i + 1) - 0x80
      i += 1
    end
    out[#out + 1] = c
    i += 1
  end
  return out
end
local function width(str, k)
  local w = 0
  for _, c in ipairs(codes(str)) do w += HUDW[c] or 7 end
  return w * k
end
-- text ending at x, centred on y; k = size, dark = black letters, no outline
local function words(str, x, y, k, dark)
  local x0 = x - width(str, k)
  for layer = if dark then 2 else 1, 2 do
    local at = x0
    for _, c in ipairs(codes(str)) do
      local w = HUDW[c]
      if w then pic((if layer == 1 then "o" else "f") .. c, at - 4 * k, y - 16 * k, (w + 8) * k, 32 * k, if layer == 1 or dark then 0.03 else 0.98) end
      at += (w or 7) * k
    end
  end
  return x0
end
local function upper(str)
  str = string.upper(str)
  str = string.gsub(str, "[\194-\223][\128-\191]", UP)
  return str
end
-- one button centred on cx, cy; gives back where its text ends
local function button(cx, cy, k, pad, key)
  local dev = Bk.device()
  if dev == "kb" then
    local w = math.max(28 * k, width(upper(key), k * 0.75) + 14 * k)
    local x = cx + 14 * k - w
    pcall(v.ui.draw_rect, x - k, cy - 15 * k, w + 2 * k, 30 * k, 0.03, 0.03, 0.03, 1, 6 * k)
    pcall(v.ui.draw_rect, x, cy - 14 * k, w, 28 * k, 0.98, 0.98, 0.98, 1, 5 * k)
    words(upper(key), x + w - (w - width(upper(key), k * 0.75)) / 2, cy, k * 0.75, true)
    return x - 13 * k
  end
  if pad == "LT" then
    pic(if dev == "ps" then "l2" else "lt", cx - 22 * k, cy - 22 * k, 44 * k, 44 * k)
    return cx - 27 * k
  elseif pad == "RT" then
    pic(if dev == "ps" then "r2" else "rt", cx - 16 * k, cy - 16 * k, 32 * k, 32 * k)
  elseif dev == "ps" then
    pic("face", cx - 16 * k, cy - 16 * k, 32 * k, 32 * k)
    Bk.glyph(cx - 13 * k, cy - 13 * k, 26 * k, pad, key)
  else
    pic(string.lower(pad), cx - 16 * k, cy - 16 * k, 32 * k, 32 * k)
  end
  return cx - 27 * k
end
-- pr = the choices; nil = only "dar as mãos"
function T.hud(pr, vw, vh)
  local k = vh / 1080
  local cx, cy = vw - 54 * k, vh - 43 * k
  if not pr then
    words(Lx[1355], button(cx, cy - 68 * k, k, "RT", Lx[1356]), cy - 68 * k, k)
    return
  end
  local end_x = if pr.h2 or pr.solo then cx + 14 * k else button(cx, cy, k, "LT", "RMB")
  local x = words(upper(pr.name), end_x, cy, k)
  pic("dot", x - 38 * k, cy - 12 * k, 24 * k, 24 * k)
  pic("line", cx - 178 * k, cy - 36 * k, 200 * k, 2 * k)
  for i = #pr.rows, 1, -1 do
    local r = pr.rows[i]
    local y = cy - (68 + 52 * (#pr.rows - i)) * k
    local tx = button(cx, y, k, r.pad, r.show or r.key)
    if r.heart then pic("heart1", tx - 35 * k, y - 12 * k, 36 * k, 24 * k)
    elseif r.heart2 then pic("heart2", tx - 55 * k, y - 12 * k, 56 * k, 24 * k)
    else words(upper(r.label), tx, y, k) end
  end
end

T.clear()
-- 2.22: you open the car's door for her, as Jason does for Lucia. By the
-- passenger's side of your last car: Y (2.23.1). You open it (TASK_OPEN_VEHICLE_DOOR
-- 0x04BFA0F0 -> 0x04BFB980: ped, car, ms, seat, speed), she gets in and shuts
-- it, and waits there while you go round. Seat 0 / door 1 = front, right.
function T.my_car(me)
  local car = call("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
  if type(car) ~= "string" or car == Bk.ZERO_H or not v.native.handle_valid(car) then return end
  if call("ENTITY::DOES_ENTITY_EXIST", "h->b", car) ~= true then return end
  return car
end
-- says in the log (when it changes) why the door is not offered by your car
local function door_no(why)
  if T.door_why ~= why then
    T.door_why = why
    v.log("swipe: car door: " .. why)
  end
end
function T.door_row(me, her, d2, block)
  if T.door or d2 > 100 then return end
  if T.now < (T.door_look or 0) then return not block and T.door_seen or nil end
  T.door_look, T.door_seen = T.now + 0.3, nil
  local car = T.my_car(me)
  if not car then return door_no("the game knows no last car of yours") end
  local x, y, z = Bk.coords(me)
  local u, w, h = Bk.coords(car)
  local fx, fy = Bk.forward(car)
  if not x or not u or not fx then return door_no("no position") end
  local dx, dy = x - u, y - w
  if dx * dx + dy * dy > 25 or math.abs(z - h) > 2.2 then T.door_why = nil return end
  local ahead, right = dx * fx + dy * fy, dx * fy - dy * fx
  if right < 0.5 or right > 3 or ahead < -1.6 or ahead > 2.6 then return door_no(if right < 0 then "driver's side" else "not by her door") end
  if block then return door_no("waits: " .. block) end
  if call("ENTITY::IS_ENTITY_DEAD", "h->b", car) == true then return door_no("wrecked") end
  if call("VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS", "h->i32", car) == 0 then return door_no("no doors") end
  local s = call("ENTITY::GET_ENTITY_SPEED", "h->f32", car)
  if type(s) == "number" and s > 0.5 then return door_no("the car moves") end
  if call("VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", car, 0) == false then return door_no("seat taken") end
  if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", her, false) == true then return door_no("she is in a car") end
  if T.door_why ~= "offered" then
    local ids = {}
    for i = 0, 30 do
      if call("VEHICLE::_DOES_VEHICLE_HAVE_DOOR", "h,i32->b", car, i) == true then ids[#ids + 1] = tostring(i) end
    end
    v.log(string.format("swipe: car door: at %.1f ahead, %.1f right; doors %s", ahead, right, table.concat(ids, ",")))
  end
  door_no("offered")
  T.door_seen = car
  return car
end
function T.door_ask(me, n)
  if not Bk.pt_ver then return false end
  local ok, r = Bk.guarded("doorask", function()
    return v.native.call("PED::_SET_PARTNER_PED_TARGET", "h,h,i32->b", me, me, n)
  end)
  return ok and r == true
end
function T.door_go(date, me, her)
  local car = T.door_seen
  if T.door or not car then return end
  -- 2.23: with the plugin (2.16) it is the game's own "hold the door for her",
  -- the one Jason uses with Lucia. Without it, the plain opening.
  local hold = T.door_ask(me, 0x54000015)
  local ok = Bk.guarded("cardoor", function()
    if hold then
      v.native.call("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", me, car, 20000, -2, 1.5, -2147483648)
    else
      v.native.call("TASK::TASK_OPEN_VEHICLE_DOOR", "h,h,i32,i32,f32->", me, car, 6000, 0, 1.0)
    end
  end)
  if not ok then return end
  T.door_seen = nil
  T.door = { date = date, me = me, her = her, car = car, step = "open", t = T.now, t0 = T.now, hold = hold }
  T.door.base = {}
  T.door_base(T.door)
  v.log("swipe: car door: you open it for her" .. (if hold then " (the game's way)" else ""))
end
local function door_step(d, why)
  v.log(string.format("swipe: car door: %s after %.1f s", why, T.now - d.t))
  d.t = T.now
end
-- the side door that is most open now, and which one it is
local function door_angle(d, first)
  local best, n = 0, nil
  for i = 0, 30 do
    local a = call("VEHICLE::GET_VEHICLE_DOOR_ANGLE_RATIO", "h,i32->f32", d.car, i)
    -- (one already open, like a dented bonnet, does not count)
    if first then d.base[i] = a
    elseif type(a) == "number" and a > best and (d.base[i] or 0) < 0.3 then best, n = a, i end
  end
  return best, n
end
function T.door_base(d) door_angle(d, true) end
-- you still hold it: let go
local function door_free(d, why)
  if d.held or d.hold then T.door_ask(d.me, 0x54000017) end
  if not d.hold then return end
  d.hold = false
  if call("TASK::GET_IS_TASK_ACTIVE", "h,i32->b", d.me, 157) ~= true then return end
  v.log("swipe: car door: you are let go: " .. why)
  call("TASK::CLEAR_PED_TASKS", "h,b->", d.me, false)
end
local function door_enter(d, held)
  held = held and T.door_ask(d.me, 0x54000016)
  Bk.guarded("carenter", function()
    v.native.call("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", d.her, d.car, 12000, 0, if held then 1.25 else 1.0, 1)
  end)
end
-- every frame while it lasts
function T.door_tick(date)
  local d = T.door
  if not d then return end
  if date ~= d.date or call("PLAYER::PLAYER_PED_ID", "->h") ~= d.me or T.now < (Bk.threat_until or 0)
    or call("ENTITY::DOES_ENTITY_EXIST", "h->b", d.her) ~= true or call("ENTITY::DOES_ENTITY_EXIST", "h->b", d.car) ~= true then
    T.door = nil
    v.log("swipe: car door: given up at " .. d.step)
    door_free(d, "given up")
    return
  end
  -- Y opened it: the same press must not put you in the car
  if T.now - d.t0 < 1.2 then call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, 0xCEFD9220, false) end
  if d.step ~= "wait" then
    -- you two never block each other's way at the door
    call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", d.her, d.me, true)
    call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", d.me, d.her, true)
  end
  if T.now < (d.look or 0) then return end
  d.look = T.now + 0.1
  if d.hold and T.now - d.t0 > 1 and call("TASK::GET_IS_TASK_ACTIVE", "h,i32->b", d.me, 157) ~= true then
    d.hold = false
    v.log(string.format("swipe: car door: you let go of it at %s, %.1f s", d.step, T.now - d.t0))
  end
  if call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", d.car, 0) == d.me then
    T.door = nil
    v.log("swipe: car door: you sat in her seat")
    T.door_ask(d.me, 0x54000017)
    Bk.bring_along(d.her)
    return
  end
  if d.step == "open" then
    local a, n = door_angle(d)
    if a < (if d.hold then 0.3 else 0.6) and T.now - d.t < 6 then return end
    door_step(d, string.format("door %s open %.2f, she gets in", tostring(n), a))
    d.step = "in"
    d.opened = a >= 0.3
    if not d.opened then door_free(d, "it never opened") end
    d.held = d.hold
    door_enter(d, d.held)
  elseif d.step == "in" then
    if call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", d.car, 0) == d.her then
      door_step(d, "she is in")
      if d.held then T.door_ask(d.me, 0x54000017) end -- as the game: seated, no more waiting
      d.step = "wait"
      d.stay = T.now -- at once: the group calls her out within a second
      if d.opened then Bk.reward(date.profile, "door", 15, Lx[1357]) end
    elseif d.held and T.now - d.t > 12 then
      d.held = false
      door_step(d, "she did not get in by the held door, plain way")
      door_free(d, "she takes long")
      door_enter(d)
    elseif T.now - d.t > 13 then
      door_step(d, "she never got in")
      T.door = nil
      Bk.bring_along(d.her)
    end
  else
    if T.now >= d.t + (if d.held then 6 else 3) and not d.shut then
      d.shut = true
      door_free(d, "she sits")
      local a, n = door_angle(d)
      if n and a > 0.05 then call("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", d.car, n, false) end
    end
    local mine = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", d.car, -1) == d.me
    local hers = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", d.car, 0) == d.her
    local x, y = Bk.coords(d.me)
    local u, w = Bk.coords(d.car)
    local far = not x or not u or (x - u) ^ 2 + (y - w) ^ 2 > 144
    if mine or not hers or far or T.now - d.t > 60 then
      T.door = nil
      door_step(d, if mine then "you are in too" elseif not hers then "she got out" else "you left her there")
      if not mine then Bk.bring_along(d.her) end
      return
    end
    -- the group would call her out while you are on foot: she sits still
    if T.now >= d.stay then
      d.stay = T.now + 2
      Bk.guarded("carstay", function() v.native.call("TASK::TASK_PAUSE", "h,i32->", d.her, 3000) end)
    end
  end
end

-- 2.21.2: more of the game's WhatUp messages (each goes out once per save;
-- the first ones ran out). Same thread, same senders, small talk.
T.SMS = {
  Lucia = {
    { 0xA402DB1A, Lx[1358] },
    { 0x747938BD, Lx[1359] },
    { 0x627A36F5, Lx[1360] },
    { 0xF5CA7803, Lx[1361] },
    { 0x57A33BBD, Lx[1362] },
    { 0x398EC341, Lx[1363] },
    { 0x126FC966, Lx[1364] },
    { 0x06B527AC, Lx[1365] },
    { 0x963C57E5, Lx[1366] },
    { 0x79EFB77D, Lx[1367] },
    { 0x32220897, Lx[1368] },
    { 0x3BE21241, Lx[1369] },
    { 0x18541798, Lx[1370] },
    { 0x19EC1E5F, Lx[1371] },
    { 0x9D2A1EB1, Lx[1372] },
    { 0xBA462611, Lx[1373] },
    { 0xF4FA103B, Lx[1374] },
  },
  Jason = {
    { 0xD97C3855, Lx[1375] },
    { 0x57B05B63, Lx[1376] },
    { 0x45246A45, Lx[1377] },
    { 0xAC563F48, Lx[1378] },
    { 0x6158CFBF, Lx[1379] },
    { 0xD0211F4E, Lx[1380] },
    { 0xE9E72605, Lx[1381] },
    { 0xA1D9483C, Lx[1382] },
    { 0xAD8F26ED, Lx[1383] },
    { 0xD012665C, Lx[1384] },
    { 0x63681CAD, Lx[1385] },
  },
}
T.data = { CLIPS = CLIPS, MOOD = MOOD, TOPICS = TOPICS, OWN = OWN, SAY = SAY, MANDY = MANDY, HEARD = HEARD }
return T
end

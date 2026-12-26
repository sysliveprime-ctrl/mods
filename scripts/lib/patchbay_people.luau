-- Who the people of the city are, for Patchbay. This file belongs in scripts/lib. All of it is invented, except the names of
-- the models that are police and guards: those are from the list in VISE's menu (from Kerosene, MIT). Many first and last names are
-- ones that are common in Florida; who gets which is chance, and nobody real is meant.

local People = {}

local FIRST = { "Ade", "Bryn", "Cass", "Dov", "Emi", "Farrow", "Gil", "Hollis", "Ines", "Juno", "Kit", "Lior", "Marlo", "Nico", "Oakley",
	"Perrin", "Quill", "Remy", "Sol", "Tamsin", "Robert", "William", "Kevin", "Brandon", "Travis", "Dwayne", "Earl", "Bobby",
	"Tyrone", "Darnell", "Jose", "Luis", "Carlos", "Jorge", "Julio", "Miguel", "Alejandro", "Javier", "Raul", "Ernesto",
	"Lazaro", "Orlando", "Mateo", "Santiago", "Andres", "Jean", "Jacques", "Wilner", "Mary", "Linda", "Patricia", "Barbara",
	"Jessica", "Brittany", "Tiffany", "Savannah", "Daisy", "Destiny", "Shanice", "Maria", "Ana", "Rosa", "Carmen", "Yolanda",
	"Yesenia", "Marisol", "Isabella", "Sofia", "Valentina", "Camila", "Dayana", "Marie" }
local LAST = { "Abara", "Birch", "Calloway", "Dunmore", "Estrada", "Fenn", "Garrow", "Hale", "Ibarra", "Jessup", "Kwan", "Lindqvist",
	"Moreau", "Nakata", "Osei", "Pruitt", "Rook", "Sandoval", "Tran", "Voss", "Rodriguez", "Garcia", "Gonzalez", "Hernandez",
	"Martinez", "Perez", "Diaz", "Sanchez", "Alvarez", "Gutierrez", "Ramirez", "Torres", "Morales", "Ortiz", "Cruz",
	"Castillo", "Vega", "Valdes", "Acosta", "Cardenas", "Delgado", "Fuentes", "Figueroa", "Quintero", "Leon", "Mendoza",
	"Rojas", "Navarro", "Smith", "Johnson", "Williams", "Jones", "Davis", "Miller", "Wilson", "Thomas", "Harris", "Moore",
	"Taylor", "Anderson", "Robinson", "Walker", "Green", "Crawford", "Hendry", "Joseph", "Pierre", "Charles", "Louis",
	"Baptiste", "Francois", "Toussaint" }
local WORK = { "Чистильщик бассейнов", "Ночной пекарь", "Страховщик лодок", "Ведущий караоке", "Плиточник", "Парикмахер из аэропорта", "Обозреватель матрасов",
	"Оптовик по крабам", "Учитель на подмене", "Свадебный ди-джей", "Инспектор лифтов", "Грумер для собак", "Гид на амфибийном катере", "Ловец аллигаторов",
	"Пекарь лаймовых пирогов", "Талисман парка развлечений", "Цитрусовод", "Танцор на круизном лайнере", "Повар сэндвичей", "Монтировщик штормовых ставней",
	"Механик гидроциклов", "Продавец гольф-каров", "Матрос креветочного катера", "Ди-джей в доме престарелых", "Прокатщик шезлонгов",
	"Риелтор", "Клерк по залогам", "Спасатель на пляже", "Мастер маникюра", "Председатель совета жильцов", "Владелец фудтрака",
	"Сигарный мастер", "Счётчик ламинаров", "Инструктор дайвинга", "Кровельщик", "Водитель болотных туров", "Дегустатор смузи", "Мойщик яхт" }
local QUIRK = { "Одолжил другу каяк", "Одинадцать одинаковых рубашек", "Притворяется хромой на работе", "Выдворён из зала бинго",
	"Пишет гневные письма погодным приложениям", "Ни одной книги не дочитал", "Сдаёт парковку, которой у него нет",
	"Коллекционирует ручки из отелей", "Втайне ненавидит пляж", "Ведёт фан-паблик одного моста", "Три неоплаченных штрафа за парковку",
	"Репетирует речи в машине", "Кормит аллигатора за домом", "Играет в домино на деньги в парке",
	"Рыбачит с пирса и ничего не ловит", "По выходным чинит амфибийные катера", "Танцует сальсу на кухне",
	"Жарит на гриле даже в ураган", "Разводит орхидеи и называет каждую", "Коллекционирует садовых фламинго",
	"Гуляет с игуаной на поводке", "Пишет закаты, и только закаты", "Ночами гоняет на гольф-карах",
	"Рыщет металлоискателем по пляжу", "Знает все завтраки по скидке", "Поёт караоке на трёх языках",
	"Собирает модели круизных лайнеров", "Ставит лаймовым пирогам оценки в сети", "Не пропускает ни одного запуска ракеты", "Клянётся, что бассейн проклят",
	"Играет в пиклбол пять раз в неделю", "Учит попугая ругаться", "Гараж, набитый штормовой лапшой",
	"Катается на водных лыжах в джинсах", "В выходные охотится на питонов", "Считает, что ламинары подслушивают", "Обгорел на солнце ещё в 2009-м",
	"Сёрфит, в основном под водой" }

-- Made up from the bytes of a handle, so that somebody always is the same person.
People.invent = function(ent)
	local h = 7
	for i = 1, #ent do h = (h * 31 + string.byte(ent, i)) % 1000003 end
	-- Stirred once more for each, so that people who come one after the other have nothing in common.
	local function pick(list, k) return list[math.floor((h * k + 77) % 1000003 / 11) % #list + 1] end
	return {
		name = pick(FIRST, 7919) .. " " .. pick(LAST, 104729),
		work = pick(WORK, 1299709),
		quirk = pick(QUIRK, 15487),
		bank = 60 + math.floor((math.floor(h / 3) % 100) * (math.floor(h / 3) % 100) / 5), -- most have a little, a few a lot: up to about $2,000
	}
end

-- What the models of police and guards do. The police ones are put together from district and job, and the few that do not
-- exist do no harm.
People.duties = function()
	local duty = {}
	local function add(name, what) duty[vise.mm3_64(name)] = what end
	for _, place in ipairs({ "ab", "bv", "ca", "ha", "kc", "kl", "lc", "lx", "mc", "pg", "vb", "vc", "vd", "wb", "ws" }) do
		for _, job in ipairs({ "dispatch", "ambient", "boat", "bike", "helicopter", "beach", "airport", "lighttactical", "airporttacticallight" }) do
			add("s_m_x_" .. place .. "_police" .. job .. "_00", "Police officer")
			add("s_f_x_" .. place .. "_police" .. job .. "_00", "Police officer")
		end
		add("s_m_x_" .. place .. "_tacticalheavy_00", "Police officer")
		add("s_m_x_" .. place .. "_tacticallight_00", "Police officer")
	end
	for _, name in ipairs({ "armoredswat", "lightarmoredswat", "coastguard", "coastguardboat", "coastguardtacticalheavy",
		"coastguardtacticallight", "elitecoastguard", "elitecoastguardheavy", "elitecoastguardlight", "parkranger", "wildernessranger" }) do
		add("s_m_x_aa_" .. name .. "_00", "Officer on duty")
		add("s_f_x_aa_" .. name .. "_00", "Officer on duty")
	end
	for _, name in ipairs({ "securityguard", "securityguardbank", "securityguardprison", "securityguardwarehouse", "securityguardzoo",
		"securityguardgolfmarshal", "sprunksecurity", "lplsecurity", "officeworkersecurityreception", "privatesecurityhigh",
		"privatesecurityhighend", "bouncerlow" }) do
		add("s_m_x_aa_" .. name .. "_00", "Security guard")
		add("s_f_x_aa_" .. name .. "_00", "Security guard")
	end
	for _, name in ipairs({ "s_m_m_aa_bouncerhigh_00", "s_m_m_guard_prison_00", "s_f_m_prison_guard_00", "s_m_x_di_privatesecurity_00",
		"s_f_x_di_privatesecurity_00", "s_m_x_privatesecuritybodyguard_00", "s_m_x_cellerica_security", "s_m_x_cellerica_security_01",
		"s_m_x_yh_yhotelstaffsecurityexterior_00", "s_m_x_yh_yhotelstaffsecurityinterior_00", "g_m_m_penthouse_security_00",
		"g_m_m_penthouse_security_01" }) do add(name, "Security guard") end
	return duty
end

return People
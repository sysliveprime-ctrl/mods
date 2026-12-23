-- Réglages du mod « Faim et soif » (VISE).
-- Ce fichier reste à côté de faim_soif.luau, dans le même dossier scripts (pas de dossier à part).
-- Ouvre-le avec le Bloc-notes, change une valeur, enregistre : le mod la prend en 2 secondes,
-- même si le jeu est ouvert. Garde les virgules en fin de ligne et les guillemets autour des mots.
-- Un réglage effacé reprend sa valeur de départ. Ce qui a été lu est écrit dans vise.log.

local REGLAGES = {
	enabled = true,              -- false : le mod ne fait plus rien

	langue = "ru",               -- "fr" : français ; "en" : English ; "ru" : Русский

	-- Les touches (noms VISE : "PAGEUP", "PAGEDOWN", "F5", "NUMPAD8", "H"...)
	-- "" : aucune touche. Pour jouer sans tricher, vide touche_manger et touche_boire, et manette = false.
	touche_manger = "PAGEUP",
	touche_boire = "PAGEDOWN",
	manette = true,              -- LB + RB + croix haut = manger, croix bas = boire

	-- La vitesse de la faim et de la soif
	vitesse = 1.0,               -- 2.0 : deux fois plus vite ; 0.5 : deux fois moins vite
	faim_minutes = 75,           -- de 100 % à 0 % en 75 minutes de jeu, au calme
	soif_minutes = 45,           -- de 100 % à 0 % en 45 minutes

	-- Manger et boire avec les touches (Page Haut, Page Bas)
	repas = 35,                  -- un repas rend 35 points de faim
	gorgee = 40,                 -- boire rend 40 points de soif
	attente = 15,                -- secondes à attendre entre deux repas (ou deux boissons)

	-- Ce qu'on mange et boit dans le jeu (snack, smoothie, boisson...)
	repas_jeu = true,            -- false : seules les touches remplissent les jauges
	jeu_faim = 35,               -- un aliment du jeu fini rend 35 points de faim (chaque bouchée, sa part)
	jeu_soif = 35,               -- une boisson du jeu finie rend 35 points de soif (chaque gorgée, sa part)
	inconnus = "moitie",         -- ce que le mod ne connaît pas encore : "moitie" (moitié faim, moitié soif) ou "rien"
	-- Chaque chose consommée est écrite dans vise.log avec son code (« le jeu : objet 0x1234ABCD ... »).
	-- Pour choisir ce qu'elle rend, mets son code dans l'une de ces listes (séparés par un espace) :
	aliments = "",               -- exemple : "0x1234ABCD 0x0BADF00D"
	boissons = "",
	jamais = "",                 -- ne compte jamais

	-- À 0 % de faim ou de soif
	degats = 0.02,               -- 2 % de vie en moins toutes les 5 s (4 % si les deux jauges sont à 0)
	mortel = true,               -- false : la vie ne descend pas sous 60 %
	missions = true,             -- pause pendant les missions de l'histoire

	-- Le souffle (stamina) sous un tiers de faim OU de soif
	effet_stamina = true,        -- false : pas d'effet sur le souffle (les couleurs restent)
	seuil = 33,                  -- en % : sous ce chiffre, l'effet commence et la jauge passe à l'orange
	surcout_stamina = 0.5,       -- 0.5 : l'effort coûte 50 % de souffle en plus
	ralenti_recup = 0.5,         -- 0.5 : le souffle revient deux fois moins vite au repos

	-- Les jauges à l'écran (cachées dans le menu pause et pendant les écrans noirs)
	jauges = "avec_carte",       -- "avec_carte" : affichées avec la carte du jeu (croix bas), puis rangées ;
	                             -- "toujours", "bas" (quand une jauge est sous 50 %) ou "jamais"
	duree_carte = 3,             -- secondes d'affichage après la croix bas, avant de se ranger seules
	position = "carte",          -- "carte" (à droite de la mini-carte), "bas_droite", "bas_gauche",
	                             -- "haut_droite" ou "haut_gauche"
	touches_carte = "DOWN Z",    -- touches du clavier qui affichent la carte (séparées par un espace)
	touche_jauges = "END",       -- Fin : garder les jauges à l'écran, ou les ranger à nouveau avec la carte
}

vise.exports.provide("faim_soif.config", function()
	return REGLAGES
end)

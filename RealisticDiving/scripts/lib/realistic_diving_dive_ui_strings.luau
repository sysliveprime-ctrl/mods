-- Realistic Diving 1.0.0 | ThatDamn | 2026
-- Interface strings only. Never pass player-authored names or notes to text().
local T = {}
local languages = {fr=1,en=2,de=3,it=4,es=5,["pt-BR"]=6}
local rows = [=[
DIVE COMPUTER|DIVE COMPUTER|TAUCHCOMPUTER|COMPUTER SUBACQUEO|ORDENADOR DE BUCEO|COMPUTADOR DE MERGULHO
PROFONDEUR|DEPTH|TIEFE|PROFONDITÀ|PROFUNDIDAD|PROFUNDIDADE
TEMPS D’IMMERSION|DIVE TIME|TAUCHZEIT|TEMPO IMMERSIONE|TIEMPO DE INMERSIÓN|TEMPO DE MERGULHO
ÉGALISATION EN COURS|EQUALIZING|DRUCKAUSGLEICH LÄUFT|COMPENSAZIONE IN CORSO|COMPENSACIÓN EN CURSO|EQUALIZANDO
ÉGALISATION REQUISE|EQUALIZATION REQUIRED|DRUCKAUSGLEICH NÖTIG|COMPENSAZIONE RICHIESTA|COMPENSACIÓN NECESARIA|EQUALIZAÇÃO NECESSÁRIA
ÉGALISATION OK|EQUALIZATION OK|DRUCKAUSGLEICH OK|COMPENSAZIONE OK|COMPENSACIÓN OK|EQUALIZAÇÃO OK
DÉCOMPRESSION|DECOMPRESSION|DEKOMPRESSION|DECOMPRESSIONE|DESCOMPRESIÓN|DESCOMPRESSÃO
PROCHAIN PALIER|NEXT STOP|NÄCHSTER STOPP|PROSSIMA SOSTA|PRÓXIMA PARADA|PRÓXIMA PARADA
AUCUNE|NONE|KEINE|NESSUNA|NINGUNA|NENHUMA
AUCUN|NONE|KEINER|NESSUNO|NINGUNO|NENHUM
EN ATTENTE|PENDING|AUSSTEHEND|IN ATTESA|PENDIENTE|PENDENTE
REMONTÉE|ASCENT|AUFSTIEG|RISALITA|ASCENSO|SUBIDA
VITESSE|SPEED|GESCHWINDIGKEIT|VELOCITÀ|VELOCIDAD|VELOCIDADE
NORMALE|NORMAL|NORMAL|NORMALE|NORMAL|NORMAL
DOUCE|SLOW|LANGSAM|LENTA|LENTO|LENTA
RAPIDE|FAST|SCHNELL|RAPIDA|RÁPIDO|RÁPIDA
DANGER|DANGER|GEFAHR|PERICOLO|PELIGRO|PERIGO
STATISTIQUES DE LA PLONGÉE|DIVE STATISTICS|TAUCHGANGSDATEN|STATISTICHE IMMERSIONE|ESTADÍSTICAS DE INMERSIÓN|ESTATÍSTICAS DO MERGULHO
PROFONDEUR MAX.|MAX. DEPTH|MAX. TIEFE|PROF. MAX.|PROF. MÁX.|PROF. MÁX.
TEMPS TOTAL|TOTAL TIME|GESAMTZEIT|TEMPO TOTALE|TIEMPO TOTAL|TEMPO TOTAL
DISTANCE SOUS L’EAU|UNDERWATER DISTANCE|UNTERWASSERSTRECKE|DISTANZA SOTT’ACQUA|DISTANCIA BAJO EL AGUA|DISTÂNCIA SUBAQUÁTICA
VITESSE MOYENNE|AVERAGE SPEED|Ø GESCHWINDIGKEIT|VELOCITÀ MEDIA|VELOCIDAD MEDIA|VELOCIDADE MÉDIA
INDISPONIBLE|UNAVAILABLE|NICHT VERFÜGBAR|NON DISPONIBILE|NO DISPONIBLE|INDISPONÍVEL
CARNET|LOG|TAGEBUCH|DIARIO|DIARIO|DIÁRIO
FAVORIS|FAVORITES|FAVORITEN|PREFERITI|FAVORITOS|FAVORITOS
RECORDS|RECORDS|REKORDE|RECORD|RÉCORDS|RECORDES
Records|Records|Rekorde|Record|Récords|Recordes
ACTIONS|ACTIONS|AKTIONEN|AZIONI|ACCIONES|AÇÕES
RÉGLAGES|SETTINGS|EINSTELLUNGEN|IMPOSTAZIONI|AJUSTES|CONFIGURAÇÕES
PLONGÉES|DIVES|TAUCHGÄNGE|IMMERSIONI|INMERSIONES|MERGULHOS
TEMPS CUMULÉ|TOTAL TIME|GESAMTZEIT|TEMPO CUMULATIVO|TIEMPO ACUMULADO|TEMPO ACUMULADO
DISTANCE CUMULÉE|TOTAL DISTANCE|GESAMTSTRECKE|DISTANZA TOTALE|DISTANCIA ACUMULADA|DISTÂNCIA ACUMULADA
Carnet de plongée|Dive log|Tauchtagebuch|Diario immersioni|Diario de buceo|Diário de mergulho
Aucune fiche disponible|No entries available|Keine Einträge verfügbar|Nessuna scheda disponibile|No hay fichas disponibles|Nenhuma ficha disponível
Vos prochaines plongées de 3 minutes ou plus apparaîtront ici.|Your next dives of 3 minutes or more will appear here.|Ihre nächsten Tauchgänge ab 3 Minuten erscheinen hier.|Le prossime immersioni di almeno 3 minuti appariranno qui.|Aquí aparecerán tus próximas inmersiones de 3 minutos o más.|Seus próximos mergulhos de 3 minutos ou mais aparecerão aqui.
Favoris|Favorites|Favoriten|Preferiti|Favoritos|Favoritos
Aucun favori|No favorites|Keine Favoriten|Nessun preferito|Sin favoritos|Nenhum favorito
1 plongée favorite|1 favorite dive|1 favorisierter Tauchgang|1 immersione preferita|1 inmersión favorita|1 mergulho favorito
%d plongées favorites|%d favorite dives|%d favorisierte Tauchgänge|%d immersioni preferite|%d inmersiones favoritas|%d mergulhos favoritos
Aucun site favori|No favorite sites|Keine favorisierten Orte|Nessun sito preferito|Sin sitios favoritos|Nenhum local favorito
Les sites favoris apparaîtront ici|Favorite sites will appear here|Favorisierte Orte erscheinen hier|I siti preferiti appariranno qui|Los sitios favoritos aparecerán aquí|Os locais favoritos aparecerão aqui
Date indisponible|Date unavailable|Datum nicht verfügbar|Data non disponibile|Fecha no disponible|Data indisponível
Date|Date|Datum|Data|Fecha|Data
Profondeur maximale|Maximum depth|Maximale Tiefe|Profondità massima|Profundidad máxima|Profundidade máxima
Plus longue immersion|Longest dive|Längster Tauchgang|Immersione più lunga|Inmersión más larga|Mergulho mais longo
Distance maximale en plongée|Longest dive distance|Längste Tauchstrecke|Distanza massima in immersione|Mayor distancia en inmersión|Maior distância em mergulho
TOTAL|TOTAL|GESAMT|TOTALE|TOTAL|TOTAL
Plongées|Dives|Tauchgänge|Immersioni|Inmersiones|Mergulhos
Temps sous l'eau|Time underwater|Zeit unter Wasser|Tempo sott’acqua|Tiempo bajo el agua|Tempo debaixo d’água
Distance sous l'eau|Distance underwater|Unterwasserstrecke|Distanza sott’acqua|Distancia bajo el agua|Distância subaquática
Supprimer cette plongée ?|Delete this dive?|Tauchgang löschen?|Eliminare questa immersione?|¿Eliminar esta inmersión?|Excluir este mergulho?
Cette action est irréversible.|This action is irreversible.|Diese Aktion ist unumkehrbar.|Questa azione è irreversibile.|Esta acción es irreversible.|Esta ação é irreversível.
ANNULER|CANCEL|ABBRECHEN|ANNULLA|CANCELAR|CANCELAR
SUPPRIMER|DELETE|LÖSCHEN|ELIMINA|ELIMINAR|EXCLUIR
NOM DE LA PLONGÉE|DIVE NAME|NAME DES TAUCHGANGS|NOME IMMERSIONE|NOMBRE DE INMERSIÓN|NOME DO MERGULHO
NOTE PERSONNELLE|PERSONAL NOTE|PERSÖNLICHE NOTIZ|NOTA PERSONALE|NOTA PERSONAL|NOTA PESSOAL
Lettres majuscules|Uppercase letters|Großbuchstaben|Lettere maiuscole|Mayúsculas|Letras maiúsculas
Lettres minuscules|Lowercase letters|Kleinbuchstaben|Lettere minuscole|Minúsculas|Letras minúsculas
Chiffres et symboles|Numbers and symbols|Zahlen und Symbole|Numeri e simboli|Números y símbolos|Números e símbolos
Caractères accentués|Accented characters|Akzentzeichen|Caratteri accentati|Caracteres acentuados|Caracteres acentuados
Symboles|Symbols|Symbole|Simboli|Símbolos|Símbolos
Effacer|Erase|Löschen|Cancella|Borrar|Apagar
Espace|Space|Leertaste|Spazio|Espacio|Espaço
Majuscules|Case|Groß/Klein|Maiuscole|Mayúsculas|Maiúsculas
Changer de clavier|Change keyboard|Tastatur wechseln|Cambia tastiera|Cambiar teclado|Trocar teclado
Sélectionner|Select|Auswählen|Seleziona|Seleccionar|Selecionar
Annuler|Cancel|Abbrechen|Annulla|Cancelar|Cancelar
Clavier PC disponible|PC keyboard available|PC-Tastatur verfügbar|Tastiera PC disponibile|Teclado de PC disponible|Teclado do PC disponível
CONTINUER|CONTINUE|WEITER|CONTINUA|CONTINUAR|CONTINUAR
ABANDONNER|DISCARD|VERWERFEN|SCARTA|DESCARTAR|DESCARTAR
Abandonner les modifications ?|Discard changes?|Änderungen verwerfen?|Scartare le modifiche?|¿Descartar cambios?|Descartar alterações?
PERSONNALISATION|CUSTOMIZATION|ANPASSUNG|PERSONALIZZAZIONE|PERSONALIZACIÓN|PERSONALIZAÇÃO
ENREGISTRER|SAVE|SPEICHERN|SALVA|GUARDAR|SALVAR
Modifier|Edit|Bearbeiten|Modifica|Editar|Editar
Retour|Back|Zurück|Indietro|Volver|Voltar
Nom générique|Default name|Standardname|Nome predefinito|Nombre predeterminado|Nome padrão
Aucune note|No note|Keine Notiz|Nessuna nota|Sin nota|Sem nota
DÉFINIR LE GPS|SET GPS|GPS-ZIEL SETZEN|IMPOSTA GPS|FIJAR GPS|DEFINIR GPS
RETIRER DES FAVORIS|REMOVE FROM FAVORITES|AUS FAVORITEN ENTFERNEN|RIMUOVI DAI PREFERITI|QUITAR DE FAVORITOS|REMOVER DOS FAVORITOS
AJOUTER AUX FAVORIS|ADD TO FAVORITES|ZU FAVORITEN HINZUFÜGEN|AGGIUNGI AI PREFERITI|AÑADIR A FAVORITOS|ADICIONAR AOS FAVORITOS
PERSONNALISER|CUSTOMIZE|ANPASSEN|PERSONALIZZA|PERSONALIZAR|PERSONALIZAR
SUPPRIMER LA PLONGÉE|DELETE DIVE|TAUCHGANG LÖSCHEN|ELIMINA IMMERSIONE|ELIMINAR INMERSIÓN|EXCLUIR MERGULHO
Destination GPS définie|GPS destination set|GPS-Ziel gesetzt|Destinazione GPS impostata|Destino GPS fijado|Destino GPS definido
GPS indisponible|GPS unavailable|GPS nicht verfügbar|GPS non disponibile|GPS no disponible|GPS indisponível
Plongée ajoutée aux favoris|Dive added to favorites|Tauchgang zu Favoriten hinzugefügt|Immersione aggiunta ai preferiti|Inmersión añadida a favoritos|Mergulho adicionado aos favoritos
Plongée retirée des favoris|Dive removed from favorites|Tauchgang aus Favoriten entfernt|Immersione rimossa dai preferiti|Inmersión quitada de favoritos|Mergulho removido dos favoritos
Sauvegarde du favori impossible|Could not save favorite|Favorit konnte nicht gespeichert werden|Impossibile salvare il preferito|No se pudo guardar el favorito|Não foi possível salvar o favorito
Modifications enregistrées|Changes saved|Änderungen gespeichert|Modifiche salvate|Cambios guardados|Alterações salvas
Sauvegarde impossible|Save failed|Speichern fehlgeschlagen|Salvataggio non riuscito|Error al guardar|Falha ao salvar
Enregistrement impossible|Could not save|Speichern nicht möglich|Impossibile salvare|No se pudo guardar|Não foi possível salvar
FICHE DE PLONGÉE|DIVE DETAILS|TAUCHGANGSDETAILS|SCHEDA IMMERSIONE|FICHA DE INMERSIÓN|FICHA DE MERGULHO
DURÉE|DURATION|DAUER|DURATA|DURACIÓN|DURAÇÃO
DISTANCE PARCOURUE|DISTANCE TRAVELLED|ZURÜCKGELEGTE STRECKE|DISTANZA PERCORSA|DISTANCIA RECORRIDA|DISTÂNCIA PERCORRIDA
Aucun palier requis|No stops required|Keine Stopps erforderlich|Nessuna sosta richiesta|No se requieren paradas|Nenhuma parada necessária
Temps demandé|Required time|Erforderliche Zeit|Tempo richiesto|Tiempo requerido|Tempo necessário
Temps effectué|Completed time|Absolvierte Zeit|Tempo effettuato|Tiempo realizado|Tempo realizado
Paliers validés|Stops completed|Bestätigte Stopps|Soste completate|Paradas validadas|Paradas concluídas
Données indisponibles|Data unavailable|Daten nicht verfügbar|Dati non disponibili|Datos no disponibles|Dados indisponíveis
Plongée N° %03d|Dive No. %03d|Tauchgang Nr. %03d|Immersione n. %03d|Inmersión n.º %03d|Mergulho nº %03d
PLONGÉE N° %03d|DIVE NO. %03d|TAUCHGANG NR. %03d|IMMERSIONE N. %03d|INMERSIÓN N.º %03d|MERGULHO Nº %03d
]=]
local entries = {}
for line in string.gmatch(rows,"[^\n]+") do
    local columns = {}
    for col in string.gmatch(line,"[^|]+") do table.insert(columns,col) end
    if #columns == 6 then entries[columns[1]] = columns end
end
function T.text(s, language)
    local row = entries[s]
    return if row then row[languages[language] or 1] else s
end
return T

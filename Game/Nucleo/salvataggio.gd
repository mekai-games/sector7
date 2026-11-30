extends RefCounted
## Salvataggio su disco: l'ultimo checkpoint (scena + fotografia del livello) in user://.
## Lo scrive livello_base a ogni checkpoint; il titolo lo legge per "Continue" e lo passa al
## livello con `da_caricare`, che il livello consuma appena costruito.
## Nelle prove e catture (argomenti utente sulla riga di comando) non si scrive nulla.

const PERCORSO := "user://salvataggio.save"
const VERSIONE := 1

## Checkpoint da caricare alla prossima scena di gioco: {scena, checkpoint}; vuoto = nuova partita.
static var da_caricare := {}


static func attivo() -> bool:
	var argomenti := OS.get_cmdline_user_args()
	# Il lancio diretto di una fase (`--fase=metro`, dal titolo) è una partita vera: si salva.
	return argomenti.is_empty() or "--salva" in argomenti or Array(argomenti).any(func(a: String) -> bool: return a.begins_with("--fase="))


static func scrivi(scena: String, checkpoint: Dictionary) -> void:
	if not attivo() or scena == "":
		return
	var f := FileAccess.open(PERCORSO, FileAccess.WRITE)
	if f == null:
		push_warning("Salvataggio: impossibile scrivere %s" % PERCORSO)
		return
	f.store_var({"versione": VERSIONE, "scena": scena, "checkpoint": checkpoint,
			"quando": Time.get_datetime_string_from_system()})


static func esiste() -> bool:
	return not leggi().is_empty()


static func leggi() -> Dictionary:
	if not FileAccess.file_exists(PERCORSO):
		return {}
	var f := FileAccess.open(PERCORSO, FileAccess.READ)
	if f == null:
		return {}
	var dati: Variant = f.get_var()
	if not dati is Dictionary or dati.get("versione", 0) != VERSIONE or not ResourceLoader.exists(dati.get("scena", "")):
		return {}
	return dati


static func cancella() -> void:
	if FileAccess.file_exists(PERCORSO):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PERCORSO))

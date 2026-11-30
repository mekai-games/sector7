extends RefCounted
## Navigazione dei nemici cotta al caricamento dalle collisioni statiche (layer 1) di un ramo della
## scena. Le ante delle porte (layer 1024) restano fuori: i mostri ci arrivano davanti e decidono
## loro (porta.gd → blocca_mostri()).
##
##   NAVIGAZIONE.cuoci(radice, limiti, fatto)   crea una NavigationRegion3D sotto `radice`
## La cottura gira in un thread; `fatto` (facoltativo) viene chiamato a regione pronta.

const CELLA := .1
const ALTEZZA_CELLA := .1


static func cuoci(radice: Node3D, limiti: AABB, fatto := Callable(), maschera := 1) -> NavigationRegion3D:
	var mappa := radice.get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(mappa, CELLA)
	NavigationServer3D.map_set_cell_height(mappa, ALTEZZA_CELLA)
	var nav := NavigationMesh.new()
	nav.cell_size = CELLA
	nav.cell_height = ALTEZZA_CELLA
	nav.agent_radius = .3
	nav.agent_height = 1.5
	nav.agent_max_climb = .4
	nav.agent_max_slope = 42.0
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	# Livelli a due epoche: anche lo strato dell'epoca in cui vivono le creature (1 | 4 nel deposito).
	nav.geometry_collision_mask = maschera
	nav.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav.filter_baking_aabb = limiti
	var regione := NavigationRegion3D.new()
	regione.name = "Navigazione"
	radice.add_child(regione)
	var dati := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, dati, radice)
	# Si può lasciare il livello prima che la cottura finisca (fine fase, ritorno al titolo).
	var riferimento: WeakRef = weakref(regione)
	NavigationServer3D.bake_from_source_geometry_data_async(nav, dati, func() -> void:
		var viva: NavigationRegion3D = riferimento.get_ref()
		if viva == null:
			return
		viva.set_deferred("navigation_mesh", nav)
		if fatto.is_valid():
			fatto.call_deferred())
	return regione

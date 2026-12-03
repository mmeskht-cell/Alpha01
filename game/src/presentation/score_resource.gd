extends RefCounted
## Approved user-supplied EXIT NOT INCLUDED main theme.
## Shared player starts at application startup (including title screen), then
## stays alive through menu/game transitions. In-game score routing can be
## extended independently for the formal demo without changing this lobby asset.
const PATH: String = "res://assets/audio/Exit_Not_Included_Main_Theme.ogg"
const DURATION: float = 124.4

static func build() -> AudioStreamOggVorbis:
	if not ResourceLoader.exists(PATH, "AudioStreamOggVorbis"):
		push_error("Missing selected main theme: "+PATH)
		return null
	var source := ResourceLoader.load(PATH, "AudioStreamOggVorbis", ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamOggVorbis
	if source == null or absf(source.get_length() - DURATION) > 0.15:
		push_error("Selected main theme is unavailable or has wrong duration")
		return null
	source.loop = true
	source.loop_offset = 0.0
	return source

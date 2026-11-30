extends RefCounted
## Profile selection belongs to the caller. This connection owns the shared
## session/slot handshake and the execute-once, save-once command path.
const Session = preload("res://src/domain/game_session.gd")
const Repository = preload("res://src/persistence/save_repository.gd")
const SeedAuthority = preload("res://src/content/alpha_b3_seed_authority.gd")

static func select_seed(location: String, slot: String, intent: String) -> Dictionary:
	var selection: Dictionary = SeedAuthority.select_seed(location,slot)
	if not selection.get("ok",false):
		return {"ok":false,"message":"랜덤 방문 저장 시드를 검증하지 못했습니다: "+str(selection.get("error","invalid"))}
	if (intent=="new" and not selection.new) or (intent=="load" and selection.new):
		return {"ok":false,"message":"요청한 저장 슬롯의 상태가 바뀌었습니다."}
	return selection

static func mount(source: Dictionary, location: String, slot: String, intent: String, seeded: bool) -> Dictionary:
	var connection := {"session":null,"repository":null,"intro":true,"message":""}
	if source.is_empty():
		connection.message = "B1 콘텐츠를 읽지 못했습니다."
		return connection
	var session := Session.new()
	connection.session = session
	if not session.initialize(source.defs,source.state,false,false,{},source.alpha_profile):
		connection.message = "세션 초기화 오류: "+session.initialization_error()
		return connection
	var repository := Repository.new(location)
	connection.repository = repository
	var loaded: Dictionary = repository.load_session(session,slot)
	if loaded.get("ok",false):
		if intent=="new":
			connection.message = "새 게임 슬롯에 다른 저장이 생겼습니다."
		else:
			connection.intro = seeded and int(session.snapshot().revision)==0
	elif intent=="load" or FileAccess.file_exists(location.path_join(slot+".a.json")) or FileAccess.file_exists(location.path_join(slot+".b.json")):
		connection.message = "기존 저장의 무결성이 확인되지 않아 새 게임으로 덮어쓰지 않습니다."
	elif seeded:
		var initial: Dictionary = repository.save_session(session,slot)
		if not initial.get("ok",false):
			connection.message = "초기 랜덤 시드 저장에 실패했습니다: "+str(initial.get("error","unknown"))
	return connection

static func submit(session: RefCounted, repository: RefCounted, slot: String, kind: String, payload: Dictionary) -> Dictionary:
	var revision: int = session.snapshot().revision
	var command := {"action_id":"alpha_b1_"+str(revision+1),"expected_revision":revision,"type":kind,"payload":payload}
	var result: Dictionary = session.execute(command)
	if not result.ok:
		return {"blocked":false,"message":"입력 거절: "+str(result.error)}
	var stored: Dictionary = repository.save_session(session,slot)
	if not stored.get("ok",false):
		return {"blocked":true,"message":"저장에 실패했습니다: "+str(stored.get("error","unknown"))}
	return {"blocked":false,"message":""}

static func retry_save(session: RefCounted, repository: RefCounted, slot: String) -> bool:
	return repository.save_session(session,slot).get("ok",false)

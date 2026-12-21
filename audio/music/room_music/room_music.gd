extends Node
class_name RoomMusic

@export var world: World
@export var default_song: Song
@export var domains: Array[DomainMusic]
@export var fade_out_time: float = 1.0
## before song starts
@export var silence_time: float = 0.2
@export var unlock_stinger: AudioStream
@export var stinger_fade_time: float = 0.3

var _pending_song: Song
var _stinger := AudioStreamPlayer.new()


func _ready() -> void:
	_stinger.stream = unlock_stinger
	_stinger.bus = &"BGM"
	_stinger.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_stinger)
	world.room_changed.connect(_enter_room)
	Progression.unlocked_item.connect(_on_unlock.unbind(1))
	if world.current_room_iid != "":
		_enter_room()


func _enter_room() -> void:
	if _stinger.playing:
		return
	var song := _song_for_room(_current_room_name())
	if not song or song == _pending_song:
		return
	if not _pending_song and song == MainMusicPlayer.get_current_song() and MainMusicPlayer.is_playing():
		return
	_pending_song = song
	if MainMusicPlayer.is_playing():
		MainMusicPlayer.fade_out(fade_out_time)
		await MainMusicPlayer.fade_out_finished
	await get_tree().create_timer(silence_time).timeout
	if _pending_song != song:
		return
	_pending_song = null
	MainMusicPlayer.play_song(song, 0.0, 0.0)


func _on_unlock() -> void:
	_pending_song = null
	if MainMusicPlayer.is_playing():
		MainMusicPlayer.fade_out(stinger_fade_time)
	_stinger.play()
	await _stinger.finished
	_enter_room()


func _current_room_name() -> String:
	var room: RoomData = world.world_cache.room_data.get(world.current_room_iid)
	return room.room_path.get_file().get_basename() if room else ""


func _song_for_room(room_name: String) -> Song:
	for domain in domains:
		if room_name.begins_with(domain.room_prefix):
			return domain.get_song()
	return default_song

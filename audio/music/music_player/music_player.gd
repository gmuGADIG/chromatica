extends Node
class_name MusicPlayer

signal song_changed(new_song: Song)
signal transition_finished
signal fade_out_finished
signal song_finished
signal section_entered(section_name: String)
signal section_exited(section_name: String)
signal section_looped(section_name: String)

@export var bus_name: String = "Music"
@export var song_transition_curve: Curve

const DEFAULT_TRANSITION_TIME: float = 1.0
const DEFAULT_FADE_OUT_DURATION: float = 2.0
const PERCEIVED_CURVE_EXPONENT: float = 2.0
const LOOP_EPSILON: float = 0.005
## OGG playbacks decode this many frames ahead of what is heard, so their
## reported position runs ahead by this much (AudioStreamPlaybackResampled's buffer).
const RESAMPLER_LOOKAHEAD_FRAMES: float = 128.0
## How long a player is kept silent before it is stopped. Volume changes are ramped over
## one mix, so stopping only after that avoids cutting off audible sound.
const RETIRE_DELAY: float = 0.05

@onready var players: Array[AudioStreamPlayer] = [$AudioStreamPlayerA, $AudioStreamPlayerB]

var active_idx: int = 0
var current_song: Song
var _in_loop_crossfade: bool = false
var _loop_crossfade_section: Section = null
## Loop length and fade period the current loop crossfade was aligned with.
var _crossfade_loop_len: float = 0.0
var _crossfade_fade_period: float = 0.0
## Bumped each time a player starts, so a pending retire doesn't stop a newer playback.
var _play_ids: Array[int] = [0, 0]
## A new playback starts at whatever volume it has on its first mix, with no ramp, so
## players are held silent until they have been mixed once. See _start_player.
var _awaiting_first_mix: Array[bool] = [false, false]
var _start_positions: Array[float] = [0.0, 0.0]
## Fade level (0..1) of each player, before song gain and loudness are applied.
var _levels: Array[float] = [0.0, 0.0]
## Linear gain from each player's song amplify_db.
var _gains: Array[float] = [1.0, 1.0]
var _loudness: float = 1.0
var _target_loudness: float = 1.0
## Fade-out multiplier, applied to both players so loops keep working underneath it.
var _fade: float = 1.0
var _transition_tween: Tween
var _fade_tween: Tween
var _loudness_tween: Tween
var _is_paused: bool = false

# Section tracking
var _last_seek_position: float = 0.0
var _previous_sections: Array[Section] = []
var _prev_pos: float = 0.0

func _ready() -> void:
	for i in players.size():
		players[i].bus = bus_name
		players[i].finished.connect(_on_player_finished.bind(i))
		_set_level(i, 0.0)

func _process(_delta: float) -> void:
	_release_started_players()
	if _is_paused or _is_transitioning() or not current_song:
		return
	if not _in_loop_crossfade:
		_update_section_signals()
	if current_song.sections.size() > 0 and (_any_playing() or _song_ended()):
		_handle_section_loops()

# =============================================================================
# PUBLIC API
# =============================================================================

## Play a song, optionally starting at a specific position or section.
## If section_name is provided, starts at that section's start time.
func play_song(song: Song, at_point: float = 0.0, transition_time: float = DEFAULT_TRANSITION_TIME, section_name: String = "") -> void:
	_cancel_crossfades()

	current_song = song
	_previous_sections.clear()

	var start_point := at_point
	if section_name != "" and song:
		var section := song.get_section(section_name)
		if section:
			start_point = section.section_start

	_last_seek_position = start_point

	if transition_time > 0.0 and _any_playing():
		_start_transition(song, start_point, transition_time)
	else:
		_reset_players()
		active_idx = 0
		_assign(active_idx, song)
		_start_player(active_idx, start_point, 1.0)
		song_changed.emit(song)

## Play a song starting at a specific section
func play_song_at_section(song: Song, section_name: String, transition_time: float = DEFAULT_TRANSITION_TIME) -> void:
	play_song(song, 0.0, transition_time, section_name)

func stop() -> void:
	_reset_players()

func fade_out(duration: float = DEFAULT_FADE_OUT_DURATION) -> void:
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_method(_set_fade, _fade, 0.0, duration)
	_fade_tween.finished.connect(func() -> void:
		stop()
		fade_out_finished.emit()
	)

func seek(position: float) -> void:
	if not current_song:
		return

	_last_seek_position = position
	_prev_pos = position

	if _in_loop_crossfade:
		_cancel_crossfades()
	if _is_transitioning():
		_transition_tween.kill()
		_finish_transition()

	var active := _active()
	if _is_paused:
		active.stream_paused = false
		active.seek(position)
		active.stream_paused = true
	elif active.playing:
		active.seek(position)
	else:
		active.play(position)

## Transition to a named section with optional crossfade.
## The new section fades in BEFORE section_start, reaching full volume exactly at section_start.
func goto_section(section_name: String, transition_time: float = DEFAULT_TRANSITION_TIME) -> void:
	if not current_song:
		return

	var section := current_song.get_section(section_name)
	if not section:
		push_warning("MusicPlayer: Section '%s' not found" % section_name)
		return

	var target_position := section.section_start
	_last_seek_position = target_position

	if _in_loop_crossfade:
		_cancel_crossfades()

	if transition_time > 0.0 and _any_playing():
		_start_transition(current_song, maxf(0.0, target_position - transition_time), transition_time)
	else:
		seek(target_position)

func pause() -> void:
	if _is_paused:
		return
	_is_paused = true
	for player in players:
		player.stream_paused = true
	for tween in [_transition_tween, _fade_tween]:
		if tween and tween.is_valid():
			tween.pause()

func resume() -> void:
	if not _is_paused:
		return
	_is_paused = false
	for player in players:
		player.stream_paused = false
	for tween in [_transition_tween, _fade_tween]:
		if tween and tween.is_valid():
			tween.play()

func is_playing() -> bool:
	return not _is_paused and (_active().playing or _active().stream_paused)

func is_paused() -> bool:
	return _is_paused

func get_position() -> float:
	return _active().get_playback_position()

func get_length() -> float:
	var stream := _active().stream
	return stream.get_length() if stream else 0.0

func get_current_song() -> Song:
	return current_song

## Returns the current section(s) at the playback position (most specific first)
func get_current_sections() -> Array[Section]:
	return _get_sections_at_position(get_position())

## Returns the most specific (smallest) section at the current position, or null
func get_current_section() -> Section:
	var sections := get_current_sections()
	return sections[0] if sections.size() > 0 else null

## Music volume on a perceived 0..1 scale. Separate from the BGM bus volume,
## which belongs to the settings menu.
func set_loudness(perceived_level: float, duration: float = 0.0) -> void:
	_target_loudness = clampf(perceived_level, 0.0, 1.0)
	var target := pow(_target_loudness, PERCEIVED_CURVE_EXPONENT)
	if _loudness_tween:
		_loudness_tween.kill()
	if duration > 0.0:
		_loudness_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_loudness_tween.tween_method(_set_loudness_linear, _loudness, target, duration)
	else:
		_set_loudness_linear(target)

func get_loudness() -> float:
	return _target_loudness

## Re-reads the current song's amplify_db, e.g. after editing it.
func refresh_gain() -> void:
	_assign_gain(active_idx, current_song)
	_apply_volume(active_idx)

# =============================================================================
# INTERNAL
# =============================================================================

func _assign(idx: int, song: Song) -> void:
	players[idx].stream = song.song_file if song else null
	_assign_gain(idx, song)

func _assign_gain(idx: int, song: Song) -> void:
	_gains[idx] = db_to_linear(song.amplify_db) if song else 1.0

func _set_level(idx: int, level: float) -> void:
	_levels[idx] = level
	_apply_volume(idx)

func _apply_volume(idx: int) -> void:
	var level := 0.0 if _awaiting_first_mix[idx] else _levels[idx]
	players[idx].volume_linear = level * _gains[idx] * _loudness * _fade

func _set_loudness_linear(value: float) -> void:
	_loudness = value
	for i in players.size():
		_apply_volume(i)

func _set_fade(value: float) -> void:
	_fade = value
	for i in players.size():
		_apply_volume(i)

func _start_transition(song: Song, at_point: float, duration: float) -> void:
	var inactive_idx := 1 - active_idx
	_assign(inactive_idx, song)
	_start_player(inactive_idx, at_point, 0.0)
	_transition_tween = create_tween()
	_transition_tween.tween_method(_set_transition_progress, 0.0, 1.0, duration)
	_transition_tween.finished.connect(_finish_transition)

func _set_transition_progress(t: float) -> void:
	var fade_in := song_transition_curve.sample(t) if song_transition_curve else t
	var fade_out := song_transition_curve.sample(1.0 - t) if song_transition_curve else (1.0 - t)
	_set_level(1 - active_idx, fade_in)
	_set_level(active_idx, fade_out)

func _finish_transition() -> void:
	_active().stop()
	_active().stream = null
	active_idx = 1 - active_idx
	_set_level(active_idx, 1.0)
	transition_finished.emit()
	song_changed.emit(current_song)

func _is_transitioning() -> bool:
	return _transition_tween != null and _transition_tween.is_valid()

## Stops any song transition, fade-out or loop crossfade, leaving the active player at full volume.
func _cancel_crossfades() -> void:
	_kill_fades()
	_inactive().stop()
	_inactive().stream = null
	_awaiting_first_mix[1 - active_idx] = false
	_set_level(1 - active_idx, 0.0)
	_in_loop_crossfade = false
	_loop_crossfade_section = null
	_set_level(active_idx, 1.0)

func _on_player_finished(idx: int) -> void:
	if idx != active_idx or _is_transitioning() or _in_loop_crossfade or not current_song:
		return
	song_finished.emit()
	current_song = null

## Get all sections containing the given position, sorted by size (smallest first)
func _get_sections_at_position(pos: float) -> Array[Section]:
	var result: Array[Section] = []
	if not current_song:
		return result

	for section in current_song.sections:
		if section.section_start <= pos and pos < section.section_end:
			result.append(section)

	result.sort_custom(func(a: Section, b: Section) -> bool:
		return a.get_duration() < b.get_duration()
	)
	return result

## Check if we're eligible to loop in a section based on _last_seek_position
func _can_loop_in_section(section: Section) -> bool:
	return section.loop and _last_seek_position <= section.section_end

## Update section enter/exit signals
func _update_section_signals() -> void:
	if current_song.sections.size() == 0:
		return

	var current_sections := _get_sections_at_position(get_position())
	for prev_section in _previous_sections:
		if prev_section not in current_sections:
			section_exited.emit(prev_section.section_name)
	for curr_section in current_sections:
		if curr_section not in _previous_sections:
			section_entered.emit(curr_section.section_name)
	_previous_sections = current_sections

## Handle looping for sections.
##
## The loop jump is aligned on the audio clock, not the frame clock: the incoming
## player is started at (active position - loop length) while the audio thread is
## locked, so both players are mixed from matching positions on the next mix.
## Frame timing then only decides when the fade begins, never where the loop lands.
##
## Each looping section uses one of four modes, depending on what audio is available:
## - Pre-roll: audio exists before section_start, so the next pass fades in early
##   and reaches full volume exactly at section_start.
## - Tail: no room before section_start (e.g. a loop starting at 0), but audio exists
##   after section_end, so the next pass starts at full volume and the old pass fades
##   out over its tail.
## - Hard: no fade possible, loop ends before the end of the file. Aligned instant switch.
## - Native: no fade possible and the loop ends at the end of the file. Uses the
##   stream's own sample-accurate loop.
func _handle_section_loops() -> void:
	var active := _active()
	var song_length := active.stream.get_length() if active.stream else 0.0
	var pos := _get_heard_position(song_length)

	if _in_loop_crossfade and not _crossfade_still_valid(song_length):
		_abort_loop_crossfade()

	for section in current_song.sections:
		if not section.loop:
			continue

		var can_loop := _can_loop_in_section(section)
		var loop_end := _get_loop_end(section, song_length)
		var loop_len := loop_end - section.section_start
		var preroll := _get_preroll(section, loop_len)
		var tail := _get_tail(section, loop_end, song_length)
		var ends_at_file_end := song_length > 0.0 and loop_end >= song_length - LOOP_EPSILON
		var is_native := preroll < LOOP_EPSILON and tail < LOOP_EPSILON and ends_at_file_end

		if is_native:
			_set_native_loop(active.stream, section, can_loop)
		if not can_loop:
			continue

		if is_native:
			if pos + LOOP_EPSILON < _prev_pos and _prev_pos >= section.section_start:
				section_looped.emit(section.section_name)
			_prev_pos = pos
			return

		var uses_preroll := preroll >= LOOP_EPSILON
		var fade_len := preroll if uses_preroll else tail
		var fade_start := loop_end - preroll if uses_preroll else loop_end

		# Start the next pass once we reach the fade window
		if _loop_crossfade_section == null and pos >= fade_start and pos >= section.section_start:
			_start_aligned_loop(loop_len, song_length, 0.0 if uses_preroll else 1.0)
			_in_loop_crossfade = true
			_loop_crossfade_section = section
			_crossfade_loop_len = loop_len
			_crossfade_fade_period = section.fade_period

		if _in_loop_crossfade and _loop_crossfade_section == section:
			if fade_len < LOOP_EPSILON:
				# Hard switch: once the next pass is audible, swap both players in the same mix.
				if not _awaiting_first_mix[1 - active_idx]:
					_finish_loop(section)
				_prev_pos = pos
				return
			var t := clampf((pos - fade_start) / fade_len, 0.0, 1.0)
			if t >= 1.0 or not active.playing:
				_finish_loop(section)
				return
			_set_level(active_idx, sqrt(maxf(0.0, section.fade_out_curve.sample(t))) if section.fade_out_curve else (1.0 - t))
			if uses_preroll:
				_set_level(1 - active_idx, sqrt(maxf(0.0, section.fade_in_curve.sample(t))) if section.fade_in_curve else t)
			_prev_pos = pos
			return

	_prev_pos = pos

## Active playback position. A player that ran off the end of its file reports 0,
## so treat that as sitting at the end of the file.
func _get_active_position(song_length: float) -> float:
	var active := _active()
	if active.playing:
		return active.get_playback_position()
	return song_length if _song_ended() else _prev_pos

## Position one loop length behind what the active player is currently outputting.
func _get_aligned_target(loop_len: float, song_length: float) -> float:
	return maxf(_get_heard_position(song_length) - loop_len, 0.0)

## What the active player is actually outputting, rather than how far it has decoded.
func _get_heard_position(song_length: float) -> float:
	return maxf(_get_active_position(song_length) - _get_position_lookahead(_active().stream), 0.0)

func _get_position_lookahead(stream: AudioStreamOggVorbis) -> float:
	if stream and stream.packet_sequence:
		return RESAMPLER_LOOKAHEAD_FRAMES / stream.packet_sequence.sampling_rate
	return 0.0

## Section end, clamped to the end of the file.
func _get_loop_end(section: Section, song_length: float) -> float:
	return minf(section.section_end, song_length) if song_length > 0.0 else section.section_end

## Seconds of audio before section_start available to fade the next pass in.
func _get_preroll(section: Section, loop_len: float) -> float:
	return minf(section.fade_period, minf(section.section_start, loop_len * 0.5))

## Seconds of audio after the loop end available to fade the old pass out.
func _get_tail(section: Section, loop_end: float, song_length: float) -> float:
	return minf(section.fade_period, maxf(0.0, song_length - loop_end))

## Starts the inactive player one loop length behind the active one.
func _start_aligned_loop(loop_len: float, song_length: float, start_level: float) -> void:
	var inactive_idx := 1 - active_idx
	_assign(inactive_idx, current_song)
	AudioServer.lock()
	_start_player(inactive_idx, _get_aligned_target(loop_len, song_length), start_level)
	AudioServer.unlock()

func _finish_loop(section: Section) -> void:
	_retire(active_idx)
	active_idx = 1 - active_idx
	_in_loop_crossfade = false
	_loop_crossfade_section = null
	_set_level(active_idx, 1.0)
	_prev_pos = _active().get_playback_position()
	section_looped.emit(section.section_name)

## Whether the running loop crossfade still matches its section. Editing the loop
## mid-crossfade (unticking it, moving its ends, changing the fade) invalidates it.
func _crossfade_still_valid(song_length: float) -> bool:
	var section := _loop_crossfade_section
	if section not in current_song.sections or not _can_loop_in_section(section):
		return false
	var loop_len := _get_loop_end(section, song_length) - section.section_start
	return absf(loop_len - _crossfade_loop_len) < LOOP_EPSILON and is_equal_approx(section.fade_period, _crossfade_fade_period)

## Drops the incoming pass and returns the current one to full volume.
func _abort_loop_crossfade() -> void:
	_retire(1 - active_idx)
	_set_level(active_idx, 1.0)
	_in_loop_crossfade = false
	_loop_crossfade_section = null

## Starts a player. When starting partway into the file it is held at silence until it
## has been mixed once (_release_started_players), so the mixer ramps it in rather than
## starting mid-waveform. Files start at silence, so playing from 0 needs no hold.
func _start_player(idx: int, position: float, level: float) -> void:
	_awaiting_first_mix[idx] = position > 0.0
	_set_level(idx, level)
	_play_ids[idx] += 1
	players[idx].play(position)
	_start_positions[idx] = players[idx].get_playback_position()

func _release_started_players() -> void:
	for i in players.size():
		if _awaiting_first_mix[i] and (not players[i].playing or players[i].get_playback_position() > _start_positions[i] + 0.001):
			_awaiting_first_mix[i] = false
			_apply_volume(i)

## Fades a player to silence over one mix, then stops it.
func _retire(idx: int) -> void:
	_awaiting_first_mix[idx] = false
	_set_level(idx, 0.0)
	var play_id := _play_ids[idx]
	get_tree().create_timer(RETIRE_DELAY).timeout.connect(func() -> void:
		if _play_ids[idx] == play_id and idx != active_idx:
			players[idx].stop()
			players[idx].stream = null
	)

## Turns the stream's own loop on or off for native-mode sections.
func _set_native_loop(stream: AudioStreamOggVorbis, section: Section, enabled: bool) -> void:
	if stream.loop != enabled or stream.loop_offset != section.section_start:
		stream.loop = enabled
		stream.loop_offset = section.section_start

func _reset_players() -> void:
	_kill_fades()
	for i in players.size():
		players[i].stop()
		players[i].stream = null
		players[i].stream_paused = false
		_awaiting_first_mix[i] = false
		_set_level(i, 0.0)
	_in_loop_crossfade = false
	_loop_crossfade_section = null
	_is_paused = false
	_previous_sections.clear()
	_prev_pos = 0.0

func _kill_fades() -> void:
	for tween in [_transition_tween, _fade_tween]:
		if tween:
			tween.kill()
	_transition_tween = null
	_fade_tween = null
	_fade = 1.0

func _active() -> AudioStreamPlayer:
	return players[active_idx]

func _inactive() -> AudioStreamPlayer:
	return players[1 - active_idx]

func _any_playing() -> bool:
	return players[0].playing or players[1].playing

func _song_ended() -> bool:
	var active := _active()
	return active.stream != null and not active.playing

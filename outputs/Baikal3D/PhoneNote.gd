extends Node
## A played back message already present in the prologue, not a new phone call.
var game
var active=false
var letter_open=false
var page=""
var state=""
var elapsed=0.
var tone_done=false
var playback_done=false

func setup(owner):
 game=owner

func set_letter(text):
 letter_open=true
 page=text

func open_note():
 if not letter_open or active:return false
 active=true
 state="ring"
 elapsed=0.
 game.voice.stop_voice()
 game.voice.play_effect("phone_ring")
 _draw()
 return true

func input_event(e):
 if not active:return false
 if not e is InputEventKey or not e.pressed or e.echo:return true
 if e.physical_keycode==KEY_ESCAPE:
  close_note()
 elif e.physical_keycode in [KEY_E,KEY_ENTER,KEY_KP_ENTER] and state in ["ring","heard"]:
  state="connect"
  elapsed=0.
  tone_done=false
  playback_done=false
  game.voice.play_effect("phone_keypad")
  _draw()
 return true

func close_note():
 if not active:return
 active=false
 state=""
 game.voice.stop_voice()
 game.voice.play_effect("phone_end")
 game.voice.stream_paused=true
 game.modal.text=page

func _draw():
 if state=="ring":
  game.modal.text="ТЕЛЕФОН    /    КРИСТИНА\n\nСохранённое голосовое сообщение.\n\nE   послушать      •      Esc   к письму"
 elif state=="connect":
  game.modal.text="ТЕЛЕФОН    /    ОТКРЫВАЕМ ЗАПИСЬ\n\nEsc   к письму"
 elif state in ["play","heard"]:
  game.modal.text="ТЕЛЕФОН    /    КРИСТИНА\n\n«Дим? Это я. Я на станции.\nТы только доберись, ладно?»\n\n"+("E   ещё раз      •      Esc   к письму" if state=="heard" else "Esc   к письму")

func _process(dt):
 if not active:return
 elapsed+=dt
 if state=="connect":
  if not tone_done and elapsed>=.18:
   tone_done=true
   game.voice.play_effect("phone_connect")
  if not playback_done and elapsed>=.36:
   playback_done=true
   elapsed=0.
   state="play"
   game.voice.say_channel("n34","phone")
   _draw()
 elif state=="play" and elapsed>=maxf(.6,game.voice.length_effect)+.08:
  state="heard"
  _draw()

extends CanvasLayer
signal settings_applied
signal closed

const PAPER=Color("f1e7d5")
const DIM=Color("bac7c3")
const COPPER=Color("e8ae70")
const LINE=Color("566761")
const BLUE=Color("6baba7")
const TRANSPARENT=Color(0,0,0,0)
const PALETTE=[
 ["Изображение и доступность","Читаемость, движение, размер окна"],
 ["Управление","Чувствительность, прицеливание и клавиши"],
 ["Звук","Громкость по категориям"],
]
const KEY_LABELS={
 "move_forward":"Шаг вперёд","move_back":"Шаг назад","move_left":"Шаг влево","move_right":"Шаг вправо",
 "sprint":"Ускорение","crouch":"Присесть","interact":"Взаимодействие","seat":"Сесть / встать",
 "flashlight":"Фонарь","item_return":"Поставить кружку"
}
const RESOLUTIONS=[Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)]
var prefs
var legacy_reader:Callable
var legacy_apply:Callable
var draft:={}
var legacy:={}
var capture_action:=""
var controls_tab:=0
var frame:Control
var entries:VBoxContainer
var scroller:ScrollContainer
var status:Label
var sample:Label
var tabs:Array[Button]=[]
var dropdowns:Array[OptionButton]=[]
var key_buttons:Dictionary={}
var resize_wait:=0.
var previous_display:={}
var previous_window:={}
var confirm_shade:ColorRect
var preview_expected:={}
var display_preview:=false
var confirm:PanelContainer
var confirm_text:Label
var confirm_keep:Button
var confirm_revert:Button
var apply_button:Button
var close_button:Button

func bind(data) -> void:
 prefs=data

func _ready() -> void:
 layer=44
 process_mode=Node.PROCESS_MODE_ALWAYS
 _construct()
 hide()
 set_process(false)

func present() -> void:
 if not is_instance_valid(frame):return
 if visible:return
 draft=prefs.edit_snapshot()
 legacy=legacy_reader.call() if legacy_reader.is_valid() else {"sway":true,"soft_light":false}
 previous_display=prefs.edit_snapshot()
 capture_action=""
 status.text=""
 confirm_shade.hide()
 show()
 _open_tab(0)
 tabs[0].grab_focus()

func _skin(background: Color,stroke: Color,border: int=1) -> StyleBoxFlat:
 var s:=StyleBoxFlat.new()
 s.bg_color=background
 s.border_color=stroke
 s.set_border_width_all(border)
 s.set_corner_radius_all(3)
 s.content_margin_left=15
 s.content_margin_right=15
 s.content_margin_top=8
 s.content_margin_bottom=8
 return s

func _root_theme() -> Theme:
 var t:=Theme.new()
 t.default_font_size=23
 t.set_color("font_color","Label",PAPER)
 t.set_color("font_color","Button",PAPER)
 t.set_color("font_hover_color","Button",PAPER)
 t.set_color("font_pressed_color","Button",COPPER)
 t.set_color("font_focus_color","Button",COPPER)
 t.set_color("font_disabled_color","Button",Color("82928a"))
 t.set_stylebox("normal","Button",_skin(Color("263333"),LINE))
 t.set_stylebox("hover","Button",_skin(Color("394845"),BLUE))
 t.set_stylebox("pressed","Button",_skin(Color("262d25"),COPPER))
 t.set_stylebox("focus","Button",_skin(TRANSPARENT,COPPER,2))
 t.set_stylebox("disabled","Button",_skin(Color("202726"),Color("33413c")))
 for variant in ["OptionButton","CheckButton"]:
  t.set_color("font_color",variant,PAPER)
  t.set_color("font_hover_color",variant,PAPER)
  t.set_color("font_focus_color",variant,PAPER)
  t.set_stylebox("normal",variant,_skin(Color("263333"),LINE))
  t.set_stylebox("hover",variant,_skin(Color("394845"),BLUE))
  t.set_stylebox("focus",variant,_skin(TRANSPARENT,COPPER,2))
 t.set_stylebox("panel","PopupMenu",_skin(Color("1d2729"),BLUE))
 t.set_stylebox("hover","PopupMenu",_skin(Color("3d4c46"),COPPER,0))
 t.set_color("font_color","PopupMenu",PAPER)
 t.set_color("font_hover_color","PopupMenu",PAPER)
 t.set_stylebox("slider","HSlider",_skin(Color("2c3b39"),LINE))
 t.set_stylebox("grabber_area","HSlider",_skin(Color("678882"),TRANSPARENT,0))
 t.set_stylebox("grabber_area_highlight","HSlider",_skin(Color("82a196"),TRANSPARENT,0))
 t.set_stylebox("focus","HSlider",_skin(TRANSPARENT,COPPER,2))
 return t

func _label(words: String, size: int=23, color: Color=PAPER) -> Label:
 var l:=Label.new()
 l.text=words
 l.add_theme_color_override("font_color",color)
 l.add_theme_font_size_override("font_size",size)
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return l

func _button(words:String) -> Button:
 var b:=Button.new()
 b.text=words
 b.custom_minimum_size.y=45
 return b

func _line() -> HSeparator:
 var h:=HSeparator.new()
 var s:=StyleBoxLine.new()
 s.color=LINE
 s.thickness=1
 h.add_theme_stylebox_override("separator",s)
 return h

func _construct() -> void:
 frame=Control.new()
 frame.name="PlayerSettingsRoot"
 frame.theme=_root_theme()
 add_child(frame)
 frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var shade:=ColorRect.new()
 shade.color=Color(0.027,.049,.051,.88)
 frame.add_child(shade)
 shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var panel:=PanelContainer.new()
 panel.name="Preferences"
 panel.add_theme_stylebox_override("panel",_skin(Color("1b2829"),LINE,2))
 frame.add_child(panel)
 panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel.offset_left=100
 panel.offset_right=-100
 panel.offset_top=51
 panel.offset_bottom=-47
 var pad:=MarginContainer.new()
 for edge in ["left","right"]:pad.add_theme_constant_override("margin_"+edge,30)
 for edge in ["top","bottom"]:pad.add_theme_constant_override("margin_"+edge,20)
 panel.add_child(pad)
 var body:=VBoxContainer.new()
 body.add_theme_constant_override("separation",10)
 pad.add_child(body)
 var seal:=_label("DEATH TRAIN   /   АС-001     •     БОРТОВАЯ ПАНЕЛЬ",17,COPPER)
 body.add_child(seal)
 var head:=HBoxContainer.new()
 body.add_child(head)
 var title:=_label("Параметры игры",43)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 head.add_child(title)
 var code:=_label("НАВИГАЦИЯ   TAB / СТРЕЛКИ\nНАЗАД   ESC",17,DIM)
 code.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 head.add_child(code)
 body.add_child(_line())
 var bar:=HBoxContainer.new()
 bar.add_theme_constant_override("separation",12)
 body.add_child(bar)
 for i in PALETTE.size():
  var b:=_button(PALETTE[i][0])
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  b.toggle_mode=true
  b.tooltip_text=PALETTE[i][1]
  b.pressed.connect(_open_tab.bind(i))
  tabs.append(b)
  bar.add_child(b)
 scroller=ScrollContainer.new()
 scroller.name="PreferenceScroll"
 scroller.follow_focus=true
 scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroller.size_flags_vertical=Control.SIZE_EXPAND_FILL
 body.add_child(scroller)
 entries=VBoxContainer.new()
 entries.add_theme_constant_override("separation",4)
 entries.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroller.add_child(entries)
 body.add_child(_line())
 status=_label("",18,COPPER)
 status.name="PreferenceStatus"
 status.custom_minimum_size.y=27
 body.add_child(status)
 var foot:=HBoxContainer.new()
 foot.add_theme_constant_override("separation",12)
 body.add_child(foot)
 var defaults:=_button("По умолчанию")
 defaults.name="ResetPreferences"
 defaults.pressed.connect(_reset)
 foot.add_child(defaults)
 var space:=Control.new()
 space.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 foot.add_child(space)
 close_button=_button("Назад")
 close_button.name="ClosePreferences"
 close_button.pressed.connect(_request_close)
 foot.add_child(close_button)
 apply_button=_button("Применить")
 apply_button.name="ApplyPreferences"
 apply_button.add_theme_stylebox_override("normal",_skin(Color("4a3c2b"),COPPER))
 apply_button.pressed.connect(_commit_pressed)
 foot.add_child(apply_button)

 confirm_shade=ColorRect.new()
 confirm_shade.name="DisplayConfirmationShield"
 confirm_shade.color=Color(0,0,0,.62)
 frame.add_child(confirm_shade)
 confirm_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var cover:=PanelContainer.new()
 cover.name="DisplayConfirmation"
 cover.add_theme_stylebox_override("panel",_skin(Color("233130"),COPPER,2))
 confirm_shade.add_child(cover)
 cover.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 cover.offset_left=-290
 cover.offset_right=290
 cover.offset_top=-112
 cover.offset_bottom=112
 confirm=cover
 var card:=VBoxContainer.new()
 card.add_theme_constant_override("separation",15)
 cover.add_child(card)
 card.add_child(_label("Сохранить новый режим экрана?",29))
 confirm_text=_label("",20,DIM)
 card.add_child(confirm_text)
 var choice:=HBoxContainer.new()
 card.add_child(choice)
 confirm_revert=_button("Вернуть")
 confirm_revert.pressed.connect(_reject_display)
 choice.add_child(confirm_revert)
 confirm_keep=_button("Сохранить")
 confirm_keep.pressed.connect(_accept_display)
 choice.add_child(confirm_keep)
 confirm_revert.focus_next=confirm_keep.get_path()
 confirm_revert.focus_previous=confirm_keep.get_path()
 confirm_keep.focus_next=confirm_revert.get_path()
 confirm_keep.focus_previous=confirm_revert.get_path()
 confirm_shade.hide()

func _row(title:String, tag:String="") -> HBoxContainer:
 var row:=HBoxContainer.new()
 row.custom_minimum_size.y=41
 row.add_theme_constant_override("separation",14)
 entries.add_child(row)
 var label:=_label(title)
 label.custom_minimum_size.x=455
 label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 if tag!="":label.tooltip_text=tag
 row.add_child(label)
 return row

func _help(words:String) -> void:
 var l:=_label(words,18,DIM)
 l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 l.custom_minimum_size.y=43
 entries.add_child(l)

func _range(key:String,title:String,lo:float,hi:float,delta:float,unit:String="%") -> void:
 var row:=_row(title)
 var val:=_label("",20,COPPER)
 val.custom_minimum_size.x=102
 val.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 var slider:=HSlider.new()
 slider.name=key
 slider.min_value=lo
 slider.max_value=hi
 slider.step=delta
 slider.custom_minimum_size=Vector2(330,40)
 slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 slider.value=float(draft[key])
 row.add_child(slider)
 row.add_child(val)
 _range_text(slider.value,val,unit)
 slider.value_changed.connect(func(v:float):
  draft[key]=v
  _range_text(v,val,unit)
  if key=="subtitle_scale" and is_instance_valid(sample):_update_sample()
 )

func _range_text(amount:float,label:Label,unit:String) -> void:
 label.text="%d %%"%roundi(100.*amount) if unit=="%" else "%0.2f ×"%amount

func _toggle(key:String,title:String,old:bool=false) -> void:
 var row:=_row(title)
 var ctrl:=CheckButton.new()
 ctrl.name=key
 ctrl.custom_minimum_size.x=132
 var dst:=legacy if old else draft
 ctrl.button_pressed=bool(dst[key])
 ctrl.text="Да" if ctrl.button_pressed else "Нет"
 ctrl.toggled.connect(func(value:bool):
  dst[key]=value
  ctrl.text="Да" if value else "Нет"
  if key=="subtitle_backdrop" and is_instance_valid(sample):_update_sample()
 )
 row.add_child(ctrl)

func _choice(title:String,key:String,choices:Array,values:Array) -> void:
 var row:=_row(title)
 var button:=OptionButton.new()
 button.name=key
 button.custom_minimum_size.x=300
 var i=0
 for item in choices:
  button.add_item(str(item),i)
  i+=1
 var selected:=values.find(draft[key])
 if selected>=0:button.select(selected)
 button.item_selected.connect(func(n:int):draft[key]=values[n])
 dropdowns.append(button)
 row.add_child(button)

func _open_tab(index:int) -> void:
 if display_preview:return
 if capture_action!="":capture_action=""
 controls_tab=index
 dropdowns.clear()
 key_buttons.clear()
 sample=null
 for old in entries.get_children():
  entries.remove_child(old)
  old.queue_free()
 scroller.scroll_vertical=0
 for i in tabs.size():tabs[i].set_pressed_no_signal(i==index)
 if index==0:_display_tab()
 elif index==1:_controls_tab()
 else:_audio_tab()

func _display_tab() -> void:
 _choice("Режим экрана","screen_mode",["Оконный","Полноэкранный"],[0,1])
 var row:=_row("Размер окна")
 var box:=OptionButton.new()
 box.name="window_resolution"
 box.custom_minimum_size.x=300
 var current:=Vector2i(int(draft.window_width),int(draft.window_height))
 var choices:=RESOLUTIONS.duplicate()
 if current not in choices:choices.append(current)
 for r in choices:box.add_item("%d × %d"%[r.x,r.y])
 box.select(choices.find(current))
 box.item_selected.connect(func(n:int):
  draft.window_width=choices[n].x
  draft.window_height=choices[n].y
 )
 dropdowns.append(box)
 row.add_child(box)
 _choice("Ограничение частоты кадров","fps_cap",["Без ограничения","30 FPS","45 FPS","60 FPS","90 FPS","120 FPS"],[0,30,45,60,90,120])
 _choice("Разрешение 3D-сцены","render_percent",["75 %","85 %","100 %"],[75,85,100])
 _choice("Сглаживание 3D","msaa_3d",["Отключено","MSAA ×2","MSAA ×4"],[0,1,2])
 _range("subtitle_scale","Размер субтитров",.8,1.6,.05)
 _toggle("subtitle_backdrop","Тёмный фон под субтитрами")
 _toggle("sway","Покачивание камеры",true)
 _toggle("soft_light","Смягчить вспышки",true)
 sample=_label("ПРИМЕР   •   Посадка с первого пути.",26,DIM)
 sample.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 sample.custom_minimum_size.y=60
 entries.add_child(sample)
 _update_sample()

func _update_sample() -> void:
 sample.add_theme_font_size_override("font_size",roundi(26.*float(draft.subtitle_scale)))
 if draft.subtitle_backdrop:sample.add_theme_stylebox_override("normal",prefs.subtitle_style())
 else:sample.remove_theme_stylebox_override("normal")

func _controls_tab() -> void:
 _range("mouse_sensitivity","Чувствительность мыши",.25,3.,.05,"×")
 _range("mouse_acceleration","Ускорение мыши",0.,1.,.05)
 _range("look_deadzone","Мёртвая зона правого стика",.08,.44,.01)
 _toggle("invert_vertical","Инверсия вертикального взгляда")
 _help("Нажми на назначенную клавишу и введи новую. Esc отменяет назначение. Клавиши системных и сюжетных команд защищены.")
 for key in KEY_LABELS:
  var row:=_row(KEY_LABELS[key])
  var b:=_button(OS.get_keycode_string(int(draft.keys[key])))
  b.name=key
  b.custom_minimum_size.x=185
  b.pressed.connect(_begin_binding.bind(key))
  key_buttons[key]=b
  row.add_child(b)

func _audio_tab() -> void:
 _range("master_volume","Общая громкость",0.,1.,.05)
 _range("voice_volume","Голоса и объявления",0.,1.,.05)
 _range("music_volume","Музыка",0.,1.,.05)
 _range("effects_volume","Окружение и эффекты",0.,1.,.05)
 _help("Звук заставки уже сведён в один трек и подчиняется общей громкости. Старый переключатель V отключает весь звук отдельно.")

func _begin_binding(action: String) -> void:
 if display_preview:return
 _finish_binding()
 capture_action=action
 key_buttons[action].text="Нажми клавишу"
 status.text="Новое назначение: "+KEY_LABELS[action]+"   •   Esc отменить"

func _finish_binding() -> void:
 if capture_action!="" and key_buttons.has(capture_action):
  key_buttons[capture_action].text=OS.get_keycode_string(int(draft.keys[capture_action]))
 capture_action=""

func consume_key(event:InputEvent) -> bool:
 if not visible:return false
 var key:int=0
 if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]:
  key=KEY_ESCAPE
 elif event is InputEventKey and event.pressed and not event.echo:
  key=event.physical_keycode if event.physical_keycode!=0 else event.keycode
 else:return false
 if key==KEY_ESCAPE:
  if display_preview:
   _reject_display()
   return true
  for b in dropdowns:
   if is_instance_valid(b) and b.get_popup().visible:return false
  if capture_action!="":
   _finish_binding()
   status.text="Назначение отменено."
  else:_request_close()
  return true
 if display_preview:return false
 if capture_action=="":return false
 if not prefs.assign_binding(draft.keys,capture_action,key):
  status.text="Клавиша занята или используется в другом режиме."
  return true
 _finish_binding()
 status.text="Новое назначение готово. Нажми «Применить»."
 return true

func _reset() -> void:
 if display_preview:return
 draft=prefs.default_snapshot()
 legacy={"sway":true,"soft_light":false}
 _open_tab(controls_tab)
 status.text="Значения по умолчанию готовы. Нажми «Применить»."

func _screen_changed() -> bool:
 return draft.screen_mode!=previous_display.screen_mode or draft.window_width!=previous_display.window_width or draft.window_height!=previous_display.window_height

func _commit_pressed() -> void:
 if display_preview:return
 if _screen_changed() and DisplayServer.get_name()!="headless":
  previous_display=prefs.edit_snapshot()
  previous_window=prefs.window_snapshot()
  preview_expected=draft.duplicate(true)
  preview_expected.display_override=true
  prefs.replace_values(preview_expected)
  prefs.apply_window(true)
  display_preview=true
  apply_button.disabled=true
  close_button.disabled=true
  resize_wait=12.
  confirm_shade.show()
  confirm_revert.grab_focus()
  _refresh_preview_label()
  set_process(true)
  return
 _apply()

func _refresh_preview_label() -> void:
 confirm_text.text="Вернётся через %d сек., если не сохранить."%ceili(resize_wait)

func _process(dt:float) -> void:
 if not display_preview:return
 resize_wait=maxf(0.,resize_wait-dt)
 if resize_wait<=0.:
  _reject_display()
 else:_refresh_preview_label()

func _close_preview() -> void:
 display_preview=false
 set_process(false)
 apply_button.disabled=false
 close_button.disabled=false
 confirm_shade.hide()

func _reject_display() -> void:
 if not display_preview:return
 prefs.replace_values(previous_display)
 prefs.restore_window(previous_window)
 for key in ["screen_mode","window_width","window_height","fps_cap","display_override"]:draft[key]=previous_display[key]
 _close_preview()
 _open_tab(0)
 tabs[0].grab_focus()
 status.text="Предыдущий режим экрана восстановлен."

func _accept_display() -> void:
 if not display_preview:return
 prefs.replace_values(previous_display)
 draft=preview_expected.duplicate(true)
 _close_preview()
 _apply(true)

func _apply(display_was_previewed:bool=false) -> void:
 var before: Dictionary=prefs.edit_snapshot()
 var changed:=_screen_changed()
 var cap_changed:bool=draft.fps_cap!=before.fps_cap
 if changed:draft.display_override=true
 prefs.replace_values(draft)
 var result: int=prefs.save_to_disk()
 if result!=OK:
  prefs.replace_values(before)
  if display_was_previewed:prefs.restore_window(previous_window)
  status.text="Не удалось сохранить (%d). Старые настройки сохранены."%result
  return
 prefs.apply_mix()
 prefs.apply_render(get_viewport())
 if changed and not display_was_previewed:prefs.apply_window(true)
 if cap_changed:prefs.apply_frame_cap(true)
 if legacy_apply.is_valid():legacy_apply.call(legacy.duplicate())
 draft=prefs.edit_snapshot()
 previous_display=prefs.edit_snapshot()
 status.text="Настройки сохранены."
 settings_applied.emit()

func _request_close() -> void:
 if display_preview:
  _reject_display()
  return
 _finish_binding()
 hide()
 closed.emit()

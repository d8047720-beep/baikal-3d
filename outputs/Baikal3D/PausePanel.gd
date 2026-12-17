extends CanvasLayer
## In-game pause only. Authored title, gameplay state and persistence are owned by the host.
signal action_requested(id: StringName)

const PAPER := Color("fff5df")
const CHALK := Color("e1e1d6")
const MUTED := Color("bec3bd")
const DIM := Color("9badaa")
const ACCENT := Color("f24a26")
const OUTLINE := Color("7e8d8a74")
const DARK := Color("071015eb")
const ACTIVE := Color("1a262bf2")

var frame: Control
var ink: MarginContainer
var body: VBoxContainer
var heading: Label
var title_label: Label
var context_frame: Control
var context_card: VBoxContainer
var context_label: Label
var detail_label: Label
var state_label: Label
var footer_hint: Label
var footer_status: Label
var panel_stack: VBoxContainer
var ui_font := SystemFont.new()
var mono := SystemFont.new()
var view: StringName = &"root"
var payload: Dictionary = {}
var rows: Array[Button] = []
var buttons: Dictionary = {}
var guide_scroll: ScrollContainer
var selection: StringName = &"resume"
var pending: StringName = &""
var confirm_origin: StringName = &"root"
var load_slot: StringName = &"rail"
var last_axis := 0
var status := ""
var row_height := 51.
var row_width := 460.
var gap := 5

func _ready() -> void:
 layer=30
 process_mode=Node.PROCESS_MODE_ALWAYS
 ui_font.font_names=PackedStringArray(["Bahnschrift","Arial"])
 ui_font.font_weight=650
 mono.font_names=PackedStringArray(["Consolas","Courier New"])
 mono.font_weight=600
 _build()
 hide()

func _layout() -> void:
 var screen:=frame.get_viewport_rect().size
 var w:=screen.x
 var h:=screen.y
 var inset:=clampf(w*.073,24.,106.)
 var compact:=h<590. or w<900.
 var top:=clampf(h*(.072 if compact else .100),17.,87.)
 var left:=0.
 if w>=1060.:left=clampf(w*.40,470.,565.)
 else:left=clampf(w-inset*2.,250.,492.)
 row_width=left
 row_height=41. if compact else 53.
 if h<500.:row_height=36.
 gap=4 if compact else 6
 ink.offset_left=inset
 ink.offset_top=top
 ink.offset_right=inset+left
 ink.offset_bottom=h-(24. if compact else 51.)
 body.add_theme_constant_override("separation",7 if compact else 12)
 title_label.add_theme_font_size_override("font_size",31 if compact else 43)
 heading.add_theme_font_size_override("font_size",16 if compact else 19)
 context_frame.visible=w>=1020. and h>=530.
 context_frame.position=Vector2(maxf(w*.665,inset+left+70),top+7)
 context_frame.size=Vector2(minf(w-maxf(w*.665,inset+left+70)-26.,374.),108.)
 panel_stack.add_theme_constant_override("separation",gap)
 for button in rows:
  button.custom_minimum_size=Vector2(0,row_height)
  button.add_theme_font_size_override("font_size",19 if compact else 23)
 if is_instance_valid(guide_scroll):
  guide_scroll.custom_minimum_size.y=clampf(h-top-282.,115.,380.)
 footer_hint.add_theme_font_size_override("font_size",15 if compact else 17)
 footer_status.add_theme_font_size_override("font_size",15 if compact else 17)

func _label(words: String, sz: int, color: Color, font: Font=null) -> Label:
 var out:=Label.new()
 out.text=words
 out.add_theme_font_override("font",ui_font if font==null else font)
 out.add_theme_font_size_override("font_size",sz)
 out.add_theme_color_override("font_color",color)
 out.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return out

func _shade(color: Color) -> StyleBoxFlat:
 var s:=StyleBoxFlat.new()
 s.bg_color=color
 s.border_color=OUTLINE
 s.set_border_width_all(1)
 s.content_margin_left=18
 s.content_margin_right=16
 s.content_margin_top=3
 s.content_margin_bottom=3
 return s

func _build() -> void:
 frame=Control.new()
 frame.name="PauseSurface"
 add_child(frame)
 frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 frame.mouse_filter=Control.MOUSE_FILTER_STOP
 var dim:=ColorRect.new()
 dim.color=Color("050a0eb5")
 frame.add_child(dim)
 dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var scrim:=TextureRect.new()
 var gradient:=Gradient.new()
 gradient.colors=PackedColorArray([Color("03070bf2"),Color("08111800")])
 var texture:=GradientTexture2D.new()
 texture.gradient=gradient
 texture.width=160
 texture.height=2
 texture.fill_from=Vector2(0,.5)
 texture.fill_to=Vector2(.74,.5)
 scrim.texture=texture
 scrim.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 scrim.mouse_filter=Control.MOUSE_FILTER_IGNORE
 frame.add_child(scrim)
 scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var edge:=ColorRect.new()
 edge.color=Color("d79d5e36")
 frame.add_child(edge)
 edge.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
 edge.offset_bottom=1
 edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ink=MarginContainer.new()
 ink.name="Ink"
 ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
 frame.add_child(ink)
 body=VBoxContainer.new()
 body.name="Body"
 body.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ink.add_child(body)
 title_label=_label("Пауза",43,PAPER)
 title_label.name="PauseTitle"
 body.add_child(title_label)
 heading=_label("Игра приостановлена",19,MUTED)
 body.add_child(heading)
 panel_stack=VBoxContainer.new()
 panel_stack.name="Commands"
 panel_stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
 body.add_child(panel_stack)
 footer_hint=_label("",17,MUTED)
 footer_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 body.add_child(footer_hint)
 footer_status=_label("",17,Color("f2dfb6"))
 footer_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 footer_status.hide()
 body.add_child(footer_status)
 context_frame=Control.new()
 context_frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
 frame.add_child(context_frame)
 var plate:=Panel.new()
 plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var tag:=_shade(Color("071015f8"))
 tag.border_color=Color("a2b3a244")
 plate.add_theme_stylebox_override("panel",tag)
 context_frame.add_child(plate)
 plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 context_card=VBoxContainer.new()
 context_card.mouse_filter=Control.MOUSE_FILTER_IGNORE
 context_card.add_theme_constant_override("separation",5)
 context_frame.add_child(context_card)
 context_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 context_card.offset_left=14
 context_card.offset_right=-14
 context_card.offset_top=10
 context_card.offset_bottom=-11
 var keyline:=ColorRect.new()
 keyline.color=Color("c9a67766")
 keyline.mouse_filter=Control.MOUSE_FILTER_IGNORE
 keyline.custom_minimum_size.y=1
 context_card.add_child(keyline)
 state_label=_label("Т Е К У Щ А Я   С Ц Е Н А",14,DIM,mono)
 context_card.add_child(state_label)
 context_label=_label("",23,PAPER)
 context_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 context_card.add_child(context_label)
 detail_label=_label("",17,MUTED)
 detail_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 context_card.add_child(detail_label)
 frame.resized.connect(_layout)
 _layout()

func present(info: Dictionary, keep_focus:=false) -> void:
 payload=info.duplicate(true)
 if not keep_focus:
  selection=&"resume"
  status=""
 last_axis=0
 show()
 frame.show()
 _render(&"root",selection)

func suspend() -> void:
 var f:=frame.get_viewport().gui_get_focus_owner()
 if is_instance_valid(f) and frame.is_ancestor_of(f):f.release_focus()
 hide()

func set_status(text: String) -> void:
 status=text
 footer_status.text=status
 footer_status.visible=view==&"root" and not status.is_empty()
 footer_hint.visible=not footer_status.visible

func active_action() -> StringName:
 var owner:=frame.get_viewport().gui_get_focus_owner()
 if owner is Button and owner.has_meta(&"id"):
  return owner.get_meta(&"id")
 return &""

func _row(id: StringName, copy: String, enabled:=true, reason:="") -> Button:
 var button:=Button.new()
 button.name=str(id)
 button.text=copy
 button.disabled=not enabled
 button.tooltip_text=reason
 button.set_meta(&"id",id)
 button.alignment=HORIZONTAL_ALIGNMENT_LEFT
 button.add_theme_font_override("font",ui_font)
 button.add_theme_font_size_override("font_size",23)
 button.add_theme_color_override("font_color",CHALK)
 button.add_theme_color_override("font_hover_color",PAPER)
 button.add_theme_color_override("font_focus_color",PAPER)
 button.add_theme_color_override("font_pressed_color",PAPER)
 button.add_theme_color_override("font_disabled_color",Color("82928f"))
 var idle:=_shade(Color("0b151bce"))
 var focus:=_shade(ACTIVE)
 focus.border_color=Color("e1d7bc81")
 focus.border_width_left=4
 focus.content_margin_left=15
 focus.draw_center=false
 var fill:=_shade(ACTIVE)
 fill.border_color=Color("e1d7bc81")
 fill.border_width_left=4
 fill.content_margin_left=15
 var hot:=_shade(Color("243138f8"))
 hot.border_color=Color("d5bd8c99")
 hot.border_width_left=4
 hot.content_margin_left=15
 var dead:=_shade(Color("091116ae"))
 dead.border_color=Color("44545988")
 button.add_theme_stylebox_override("normal",idle)
 button.add_theme_stylebox_override("pressed",hot)
 button.add_theme_stylebox_override("hover",hot)
 button.add_theme_stylebox_override("hover_pressed",hot)
 button.add_theme_stylebox_override("disabled",dead)
 button.add_theme_stylebox_override("focus",focus)
 button.custom_minimum_size=Vector2(0,row_height)
 button.size_flags_horizontal=Control.SIZE_FILL
 button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
 panel_stack.add_child(button)
 buttons[id]=button
 rows.append(button)
 var marker:=ColorRect.new()
 marker.name="FocusRail"
 marker.color=Color("f28c62")
 marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
 button.add_child(marker)
 marker.set_anchors_preset(Control.PRESET_LEFT_WIDE)
 marker.offset_right=3
 marker.offset_top=3
 marker.offset_bottom=-3
 marker.hide()
 button.focus_entered.connect(func():
  button.add_theme_stylebox_override("normal",fill)
  marker.show())
 button.focus_exited.connect(func():
  button.add_theme_stylebox_override("normal",idle)
  marker.hide())
 button.pressed.connect(func():_choose(id))
 button.mouse_entered.connect(func():if not button.disabled:button.grab_focus())
 return button

func _render(which: StringName, choose: StringName) -> void:
 view=which
 rows.clear()
 buttons.clear()
 for child in panel_stack.get_children():
  panel_stack.remove_child(child)
  child.queue_free()
 guide_scroll=null
 context_label.text=str(payload.get("context","В ПОЕЗДЕ"))
 detail_label.text=str(payload.get("detail",""))
 if view==&"root":
  pending=&""
  heading.text="Игра приостановлена"
  _row(&"resume","Продолжить")
  _row(&"settings","Настройки")
  _row(&"controls","Управление")
  _row(&"save","Сохранить игру")
  _row(&"load","Загрузить сохранение")
  _row(&"title","В главное меню")
  footer_hint.text="Esc / Tab  продолжить     •     ↑ ↓  выбор     •     Enter  открыть"
 elif view==&"guide":
  heading.text="Управление"
  _build_guide()
  _row(&"back","Назад")
  footer_hint.text="Esc / Tab  назад     •     ↑ ↓ / колесо  прокрутка"
 elif view==&"save_unavailable":
  heading.text="Сохранение в этом эпизоде"
  _message(str(payload.get("save_hint","Сохранись в безопасном вагоне.")))
  _row(&"back","Назад")
  footer_hint.text="Esc / Tab  назад     •     Enter  выбрать"
 elif view==&"empty":
  heading.text="Нет доступного сохранения"
  _message(str(payload.get("load_hint","Здесь появится твоя контрольная точка.")))
  _row(&"back","Назад")
  if bool(payload.get("save",false)):_row(&"save","Сохранить игру сейчас")
  footer_hint.text="Esc / Tab  назад     •     ↑ ↓  выбор     •     Enter  открыть"
 elif view==&"loads":
  heading.text="Загрузить сохранение"
  _message("Выбери контрольную точку. Загрузка не перезаписывает сохранения.")
  _row(&"back","Назад")
  for item in payload.get("load_slots",[]):
   _row(StringName(item.get("id","rail")),str(item.get("name","Рейс")))
  footer_hint.text="Esc / Tab  назад     •     ↑ ↓  выбор     •     Enter  открыть"
 elif view==&"confirm":
  var question:="Загрузить сохранение?"
  var detail:="Несохранённый прогресс будет потерян."
  var accept:="Загрузить"
  if pending==&"title":
   question="Вернуться в главное меню?"
   accept="В главное меню"
  elif pending==&"save":
   question="Заменить сохранение?"
   detail=str(payload.get("replace_hint","Текущая контрольная точка заменит предыдущую."))
   accept="Заменить"
  elif pending==&"load":
   for item in payload.get("load_slots",[]):
    if StringName(item.get("id","rail"))==load_slot:
     detail=str(item.get("name","Рейс"))+"\n"+detail
     break
  heading.text=question
  _message(detail)
  _row(&"cancel","Отмена")
  _row(&"accept",accept)
  footer_hint.text="Esc / Tab  отменить     •     ↑ ↓  выбор     •     Enter  подтвердить"
 set_status(status)
 _layout()
 var choice: Button=buttons.get(choose)
 if not is_instance_valid(choice) or choice.disabled:
  for b in rows:
   if not b.disabled:
    choice=b
    break
 if is_instance_valid(choice):choice.grab_focus()

func _message(words: String) -> void:
 var box:=PanelContainer.new()
 box.add_theme_stylebox_override("panel",_shade(DARK))
 panel_stack.add_child(box)
 var msg:=_label(words,20,CHALK)
 msg.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 msg.custom_minimum_size.y=46
 msg.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 box.add_child(msg)

func _build_guide() -> void:
 guide_scroll=ScrollContainer.new()
 guide_scroll.name="ControlScroll"
 guide_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 guide_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
 var plate:=_shade(DARK)
 guide_scroll.add_theme_stylebox_override("panel",plate)
 panel_stack.add_child(guide_scroll)
 var entries:=VBoxContainer.new()
 entries.add_theme_constant_override("separation",7)
 entries.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 guide_scroll.add_child(entries)
 var args: Array=payload.get("controls",[])
 if args.is_empty():
  args=[
   {"key":"W A S D","label":"Движение","section":"ДВИЖЕНИЕ"},
   {"key":"Shift","label":"Бег"},
   {"key":"Ctrl","label":"Присесть"},
   {"key":"E","label":"Взаимодействие","section":"ИГРА"},
   {"key":"F","label":"Фонарь"},
   {"key":"M","label":"Маршрут"},
   {"key":"F10","label":"Параметры игры","section":"МЕНЮ"},
   {"key":"Esc / Tab","label":"Пауза"},
  ]
 var last:=""
 for item in args:
  if not item is Dictionary:continue
  var section:=str(item.get("section",""))
  if not section.is_empty() and section!=last:
   var label:=_label(section,15,Color("f2dfb6"),mono)
   label.custom_minimum_size.y=24.
   entries.add_child(label)
   last=section
  var line:=HBoxContainer.new()
  line.add_theme_constant_override("separation",10)
  line.mouse_filter=Control.MOUSE_FILTER_IGNORE
  entries.add_child(line)
  var key:=_label(str(item.get("key","")),17,PAPER,mono)
  key.custom_minimum_size.x=125.
  key.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  line.add_child(key)
  var label:=_label(str(item.get("label","")),19,CHALK)
  label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  line.add_child(label)
 guide_scroll.scroll_vertical=0

func review_save(info: Dictionary) -> void:
 payload=info.duplicate(true)
 var origin:=&"empty" if view==&"empty" else &"root"
 if not bool(payload.get("save",false)):_render(&"save_unavailable",&"back")
 elif bool(payload.get("replace",false)):_confirm(&"save",origin)
 else:action_requested.emit(&"save")

func _confirm(action: StringName, origin: StringName) -> void:
 pending=action
 confirm_origin=origin
 _render(&"confirm",&"cancel")

func _cancel_confirm() -> void:
 var focus:=selection
 if confirm_origin==&"empty":focus=&"save"
 elif confirm_origin==&"loads":focus=load_slot
 _render(confirm_origin,focus)

func _choose(id: StringName) -> void:
 if not visible:return
 if view==&"root":
  selection=id
  match id:
   &"controls":_render(&"guide",&"back")
   &"save":review_save(payload)
   &"load":
    var slots: Array=payload.get("load_slots",[])
    if not bool(payload.get("load",false)):_render(&"empty",&"back")
    elif slots.size()>1:_render(&"loads",&"back")
    else:
     load_slot=StringName(slots[0].get("id","rail")) if slots.size()==1 else &"rail"
     _confirm(&"load",&"root")
   &"title":_confirm(&"title",&"root")
   _:action_requested.emit(id)
 elif view==&"guide":
  if id==&"back":_render(&"root",&"controls")
 elif view==&"empty":
  if id==&"back":_render(&"root",&"load")
  elif id==&"save":review_save(payload)
 elif view==&"save_unavailable":
  if id==&"back":_render(&"root",selection)
 elif view==&"loads":
  if id==&"back":_render(&"root",&"load")
  else:
   load_slot=id
   _confirm(&"load",&"loads")
 elif view==&"confirm":
  if id==&"accept":
   match pending:
    &"title": action_requested.emit(&"title")
    &"save": action_requested.emit(&"save_replace")
    &"load": action_requested.emit(&"load_chita" if load_slot==&"chita" else &"load")
  elif id==&"cancel":_cancel_confirm()

func _step(step: int) -> void:
 if view==&"guide" and is_instance_valid(guide_scroll):
  guide_scroll.scroll_vertical+=step*64
  return
 var candidates: Array[Button]=[]
 for item in rows:
  if not item.disabled:candidates.append(item)
 if candidates.is_empty():return
 var i:=candidates.find(frame.get_viewport().gui_get_focus_owner())
 candidates[wrapi(i+step,0,candidates.size())].grab_focus()

func _back() -> void:
 if view==&"root":
  action_requested.emit(&"resume")
 elif view==&"guide":_render(&"root",&"controls")
 elif view==&"confirm":_cancel_confirm()
 else:_render(&"root",selection)

func _activate() -> void:
 var btn=frame.get_viewport().gui_get_focus_owner()
 if btn is Button and not btn.disabled and btn.has_meta(&"id"):
  _choose(btn.get_meta(&"id"))

func consume_event(e: InputEvent) -> bool:
 if not visible:return false
 if e is InputEventKey and e.pressed and not e.echo:
  var key:int=e.physical_keycode if e.physical_keycode!=0 else e.keycode
  match key:
   KEY_ESCAPE,KEY_TAB:_back()
   KEY_UP,KEY_W,KEY_LEFT:_step(-1)
   KEY_DOWN,KEY_S,KEY_RIGHT:_step(1)
   KEY_PAGEUP,KEY_PAGEDOWN:
    if is_instance_valid(guide_scroll):
     guide_scroll.scroll_vertical+=(-1 if key==KEY_PAGEUP else 1)*240
   KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:_activate()
   KEY_F10:
    if view==&"root" and buttons.has(&"settings") and not buttons[&"settings"].disabled:_choose(&"settings")
  return true
 if e is InputEventJoypadButton and e.pressed:
  match e.button_index:
   JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_LEFT:_step(-1)
   JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_RIGHT:_step(1)
   JOY_BUTTON_A:_activate()
   JOY_BUTTON_B,JOY_BUTTON_START:_back()
  return true
 if e is InputEventJoypadMotion and e.axis==JOY_AXIS_LEFT_Y:
  var at:=0 if absf(e.axis_value)<.53 else (1 if e.axis_value>0 else -1)
  if at!=0 and at!=last_axis:_step(at)
  last_axis=at
  return true
 return false

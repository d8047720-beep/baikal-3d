extends RefCounted

# Optional errands use the same world interactions as the rest of the train.
var w
var g
var radio=0
var clinic=false
var ledger=-1
var repair=-1
var isolation=false
var quiet=0.
var gossip={}

func setup(watch):
 w=watch
 g=w.game

func prompt(id):
 if id=="receiver":return "Послушать эфир"
 if id=="platform":return "Проверить наружный выход"
 return "Открыть журнал рейса"

func say(text):
 quiet=14.
 g.announce(text,9.)

func journal():
 var rows=["АС–001    /    ПРОСЬБЫ ЭКИПАЖА","Никаких сроков. Сначала спаси поезд.",""]
 if w.tail>=15:
  rows.append("Санька    /    "+["Поговорить у стола в №15","Послушать приёмник в №14","Вернуться к Саньке в №15","Запись опознана. Санька поделился припасами."][radio])
 if w.tail>=27:
  rows.append("Анна    /    "+("Изолятор готов. Q при досмотре." if clinic else "Передать плед в лазарет №27" if g.blanket==-1 else "Забрать синий плед в №17 для лазарета №27"))
 rows.append("Орлов    /    "+("Заглянуть в командный вагон №01" if ledger<0 else "Сводка сдана" if ledger==3 else "Сканировать на остановках   %d / 2"%ledger if ledger<2 else "Доложить в №01"))
 rows.append("Михалыч    /    "+("Зайти в кабину №00" if repair<0 else "Резерв подключён" if repair==2 else "Доложить в кабине №00" if repair==1 else "Устранить любую неисправность"))
 rows.append("\nJ    закрыть     •     F1    управление в рейсе")
 g.pause_page("\n".join(rows))

func use(id):
 match id:
  "sanka":
   if radio==0:
    radio=1
    say("Санька   /   В столовой №14 есть приёмник. Послушай, кто зовёт нас по имени.")
   elif radio==1:say("Санька   /   Приёмник на столе в №14. Я бы сходил сам, да нога…")
   elif radio==2:
    radio=3
    w.stock[1]+=6
    say("Санька   /   Голос Кристины? Эту запись крутят с той ночи, как сгорел вокзал. Держи шесть патронов.")
   else:say("Санька   /   В Чите я видел, как они ждали зелёного сигнала. Помнят дорогу домой.")
  "receiver":
   if radio<2:radio=2
   w.sound("hiss")
   say("Эфир   /   «Дима… вторая платформа…» Щелчок. Снова те же слова. Надо рассказать Саньке.")
  "doctor":
   if g.blanket==-1:
    clinic=true
    isolation=true
    g.blanket=27
    g.update_room(27)
    g.voice.say("warm")
    say("Анна   /   Спасибо. На каждой остановке могу изолировать одного. При досмотре нажми Q.")
   elif clinic:say("Анна   /   В первую ночь все просили воды. На вторую перестали узнавать родных.")
   else:
    g.voice.say("berth")
    say("Анна   /   Принеси синий плед из №17. Закроем койку под изолятор, как в Чите.")
  "orlov":
   if ledger==2:
    ledger=3
    w.stock[2]+=3
    say("Орлов   /   Две пробы. Та же картина, что в Чите. Вот три патрона из резерва.")
   elif ledger==3:say("Орлов   /   На карте ещё есть станции, откуда уже месяц никто не отвечает.")
   else:
    ledger=maxi(ledger,0)
    say("Орлов   /   В Чите пропустили целую семью. Сними две разные пробы на остановках и вернись ко мне.")
  "driver":
   if repair==1:
    repair=2
    say("Михалыч   /   Резерв подключил. Теперь при аварии у тебя будет ещё двадцать секунд.")
   elif repair==2:say("Михалыч   /   Первая бригада осталась в тоннеле. Их позывной до сих пор слышно по ночам.")
   else:
    repair=0
    say("Михалыч   /   После следующей починки зайди ко мне. Попробуем вернуть резервное питание.")
  "kolya","semen":
   if gossip.has(id):return false
   gossip[id]=true
   say("Коля   /   В Чите у них кровь была холодная, а прибор молчал. Спроси у Анны про изолятор." if id=="kolya" else "Семён   /   Когда стучат в три окна разом, не отвечай. Михалыч знает почему.")
  "intake":journal()
  "platform":w.try_exit()
  _:return false
 return true

using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Collections.Generic;
using System.Media;
using System.Windows.Forms;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Text;
using System.Reflection;
using System.Diagnostics;

class Mic {
 const string dll="winmm.dll";
 [DllImport(dll)] static extern int waveInOpen(out IntPtr h,int device,ref Format f,IntPtr cb,IntPtr inst,int flags);
 [DllImport(dll)] static extern int waveInPrepareHeader(IntPtr h,IntPtr hdr,int size);
 [DllImport(dll)] static extern int waveInAddBuffer(IntPtr h,IntPtr hdr,int size);
 [DllImport(dll)] static extern int waveInUnprepareHeader(IntPtr h,IntPtr hdr,int size);
 [DllImport(dll)] static extern int waveInStart(IntPtr h);
 [DllImport(dll)] static extern int waveInReset(IntPtr h);
 [DllImport(dll)] static extern int waveInClose(IntPtr h);
 [DllImport(dll)] public static extern int waveInGetNumDevs();
 [DllImport(dll,CharSet=CharSet.Unicode,ExactSpelling=true)] static extern int waveInGetDevCapsW(IntPtr id,IntPtr info,int size);
 [StructLayout(LayoutKind.Sequential,Pack=2)] struct Format{public short tag,channels;public int rate,bytes;public short align,bits,extra;}
 [StructLayout(LayoutKind.Sequential)] struct Header{public IntPtr data;public int length,count;public IntPtr user;public int flags,loops;public IntPtr next,reserved;}
 public static string Device(int i){
 var p=Marshal.AllocHGlobal(80);try{return waveInGetDevCapsW((IntPtr)i,p,80)==0?Marshal.PtrToStringUni(IntPtr.Add(p,8)):"Микрофон "+i;}finally{Marshal.FreeHGlobal(p);}}
 IntPtr h;
 List<IntPtr> buffers=new List<IntPtr>();
 int size=Marshal.SizeOf(typeof(Header)),pos;
 public int peak,max;
 public double seconds;
 BinaryWriter writer;
 void Check(int err){if(err!=0)throw new Exception("Ошибка микрофона "+err+". Проверьте доступ в Windows или выберите другое устройство.");}
 public Mic(string file,int device){
 try{
 var fmt=new Format{tag=1,channels=1,rate=48000,bytes=96000,align=2,bits=16};
 Check(waveInOpen(out h,device,ref fmt,IntPtr.Zero,IntPtr.Zero,0));
 writer=new BinaryWriter(new FileStream(file,FileMode.CreateNew,FileAccess.Write));
 WavHeader(writer,0);
 for(int i=0;i<32;i++){
 var p=Marshal.AllocHGlobal(size);
 var hdr=new Header{data=Marshal.AllocHGlobal(4800),length=4800};
 Marshal.StructureToPtr(hdr,p,false);buffers.Add(p);
 Check(waveInPrepareHeader(h,p,size));Check(waveInAddBuffer(h,p,size));}
 Check(waveInStart(h));
 }catch{End();throw;}}
 public static void WavHeader(BinaryWriter w,int bytes){
 w.Seek(0,SeekOrigin.Begin);w.Write(Encoding.ASCII.GetBytes("RIFF"));w.Write(36+bytes);
 w.Write(Encoding.ASCII.GetBytes("WAVEfmt "));w.Write(16);w.Write((short)1);w.Write((short)1);w.Write(48000);w.Write(96000);w.Write((short)2);w.Write((short)16);w.Write(Encoding.ASCII.GetBytes("data"));w.Write(bytes);}
 public void Drain(bool stop){
 peak=0;
 for(int i=0;i<buffers.Count;i++){
 var p=buffers[pos];var a=(Header)Marshal.PtrToStructure(p,typeof(Header));
 if((a.flags&1)==0)break;
 var data=new byte[a.count];Marshal.Copy(a.data,data,0,data.Length);
 writer.Write(data);seconds+=data.Length/96000.0;
 for(int j=0;j+1<data.Length;j+=2)peak=Math.Max(peak,Math.Abs((int)BitConverter.ToInt16(data,j)));
 max=Math.Max(max,peak);pos=(pos+1)%buffers.Count;
 if(!stop)Check(waveInAddBuffer(h,p,size));
 }}
 public void End(){
 try{if(h!=IntPtr.Zero){waveInReset(h);if(writer!=null)Drain(true);}}
 finally{
 foreach(var p in buffers){waveInUnprepareHeader(h,p,size);Marshal.FreeHGlobal(Marshal.ReadIntPtr(p));Marshal.FreeHGlobal(p);}
 buffers.Clear();if(h!=IntPtr.Zero)waveInClose(h);h=IntPtr.Zero;
 if(writer!=null){using(writer){WavHeader(writer,(int)writer.BaseStream.Length-44);}writer=null;}
 }}
}
class Studio:Form {
 Color ink=Color.FromArgb(25,32,38),panel=Color.FromArgb(36,47,57),gold=Color.FromArgb(39,164,255),dim=Color.FromArgb(167,185,196);
 List<string[]> all=new List<string[]>(),shown;
 ComboBox roles,devices,takes,groups;
 TextBox search;
 ListBox list;
 Label title,who,how,line,status,total;
 Button rec,play,save;
 CheckBox pending;
 Timer timer=new Timer();
 Mic mic;string current="",folder,active;
 SoundPlayer player=new SoundPlayer();

 bool locked;
 T Put<T>(T c,int x,int y,int w,int h,float z) where T:Control{
 c.SetBounds(x,y,w,h);c.Font=new Font("Segoe UI",z);c.ForeColor=Color.WhiteSmoke;c.BackColor=panel;Controls.Add(c);return c;}
 Label L(string s,int x,int y,int w,int h,float z,Color color){
 var a=Put(new Label{Text=s},x,y,w,h,z);a.ForeColor=color;a.BackColor=ink;return a;}
 ComboBox Box(int x,int y,int w){var box=Put(new ComboBox{DropDownStyle=ComboBoxStyle.DropDownList,FlatStyle=FlatStyle.Flat},x,y,w,32,11);box.BackColor=Color.FromArgb(224,233,238);box.ForeColor=ink;box.DrawMode=DrawMode.OwnerDrawFixed;box.ItemHeight=22;
 box.DrawItem+=(o,e)=>{e.DrawBackground();int i=e.Index<0?box.SelectedIndex:e.Index;if(i>=0&&i<box.Items.Count)TextRenderer.DrawText(e.Graphics,box.Items[i].ToString(),box.Font,e.Bounds,e.ForeColor,TextFormatFlags.VerticalCenter|TextFormatFlags.EndEllipsis);};
 var face=Put(new Label{TextAlign=ContentAlignment.MiddleLeft,Cursor=Cursors.Hand,AutoEllipsis=true},x,y,w-26,box.Height,10);
 var arrow=Put(new Label{Text="▼",TextAlign=ContentAlignment.MiddleCenter,Cursor=Cursors.Hand},x+w-26,y,26,box.Height,9);
 face.BringToFront();arrow.BringToFront();arrow.ForeColor=gold;
 EventHandler open=(o,e)=>{if(box.Enabled){box.Focus();box.DroppedDown=true;}};
 face.Click+=open;arrow.Click+=open;
 Action sync=()=>face.Text="  "+(box.SelectedIndex<0?"Нет записей":box.SelectedItem.ToString());
 box.SelectedIndexChanged+=(o,e)=>sync();box.TextChanged+=(o,e)=>sync();box.EnabledChanged+=(o,e)=>sync();sync();return box;}
 Button B(string s,int x,int y,int w,Action action){
 var b=Put(new Button{FlatStyle=FlatStyle.Flat,Text=s,Cursor=Cursors.Hand},x,y,w,40,10);
 b.FlatAppearance.BorderSize=0;b.Click+=(o,e)=>Safe(action);return b;}
 void Safe(Action a){try{a();}catch(Exception e){MessageBox.Show(e.Message,"Death Train");}}
 string Code {get{return list.SelectedIndex<0?"":shown[list.SelectedIndex][1];}}
 string PathOf(string n){return Path.Combine(folder,n);}
 string Pick(string id){string file=PathOf(id+".best");if(!File.Exists(file))return "";var n=File.ReadAllText(file);return n.StartsWith(id+"_T")&&n.EndsWith(".wav")&&Path.GetFileName(n)==n&&File.Exists(PathOf(n))?n:"";}
 public Studio(string dir,bool test){
 folder=dir;Directory.CreateDirectory(folder);
 using(var r=new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("cues"))){
 while(!r.EndOfStream)all.Add(r.ReadLine().Split('\t'));}
 Text="Death Train    /    Студия озвучки";BackColor=ink;ClientSize=new Size(1110,738);AutoScroll=true;StartPosition=FormStartPosition.CenterScreen;
 AutoScaleMode=AutoScaleMode.None;KeyPreview=true;DoubleBuffered=true;
 film=new ZipArchive(Assembly.GetExecutingAssembly().GetManifestResourceStream("film"),ZipArchiveMode.Read);
 L("О З В У Ч К А",396,7,320,19,9,gold).TextAlign=ContentAlignment.MiddleCenter;
 title=L("",332,26,545,34,15,Color.WhiteSmoke);title.TextAlign=ContentAlignment.MiddleCenter;
 title.Font=new Font("Segoe UI",15,FontStyle.Bold);
 total=L("",21,19,306,30,10,dim);
 B("Мои WAV",883,11,92,()=>Process.Start(folder));B("Собрать ZIP",982,11,107,Export).ForeColor=gold;
 roles=Box(21,67,182);roles.Items.Add("Все роли");roles.Items.AddRange(all.Select(a=>a[0]).Distinct().OrderBy(a=>a).ToArray());roles.SelectedIndex=0;
 groups=Box(211,67,173);groups.Items.AddRange(new[]{"Все разделы","Сюжет","Личные разговоры","Пассажиры","События и станция","Вступление","Архив сборки"});groups.SelectedIndex=0;
 L("Поиск",21,108,57,25,10,dim);
 search=Put(new TextBox{BorderStyle=BorderStyle.FixedSingle},79,105,305,27,11);
 pending=Put(new CheckBox{Text="Скрыть готовые реплики"},21,136,363,26,10);pending.BackColor=ink;
 list=Put(new ListBox{IntegralHeight=false,BorderStyle=BorderStyle.None,ItemHeight=43,DrawMode=DrawMode.OwnerDrawFixed},21,168,363,284,10);
 var tiny=new Font("Segoe UI",9,FontStyle.Bold);
 list.DrawItem+=(o,e)=>{if(e.Index<0||e.Index>=shown.Count)return;
 bool sel=(e.State&DrawItemState.Selected)!=0;var row=shown[e.Index];int y=e.Bounds.Top;
 using(var br=new SolidBrush(sel?Color.FromArgb(32,75,108):panel))e.Graphics.FillRectangle(br,e.Bounds);
 if(sel)e.Graphics.FillRectangle(Brushes.DeepSkyBlue,0,y,3,43);
 TextRenderer.DrawText(e.Graphics,row[0]+"     "+row[1],tiny,new Point(11,y+3),sel?Color.White:gold);
 if(list.Items[e.Index].ToString().Contains("✓"))TextRenderer.DrawText(e.Graphics,"✓",tiny,new Point(309,y+3),Color.Aquamarine);
 TextRenderer.DrawText(e.Graphics,row[4],list.Font,new Rectangle(11,y+19,320,22),sel?Color.White:dim,TextFormatFlags.SingleLine|TextFormatFlags.EndEllipsis);};
 screen=Put(new PictureBox{SizeMode=PictureBoxSizeMode.StretchImage},399,64,690,388,10);
 screen.Click+=(o,e)=>{paused=!paused;screen.Invalidate();};screen.Cursor=Cursors.Hand;
 screen.Paint+=(o,e)=>{var g=e.Graphics;using(var br=new SolidBrush(Color.FromArgb(151,7,15,20)))g.FillRectangle(br,0,350,690,38);
 TextRenderer.DrawText(g,paused?"▶  Продолжить":"Ⅱ  Кадры игры",tiny,new Point(10,360),Color.White);
 TextRenderer.DrawText(g,"Ситуация и предыдущая реплика   ↗",tiny,new Point(435,360),Color.White);};
 screen.MouseClick+=(o,e)=>{if(e.Y>350&&e.X>410){paused=!paused;Context();}};
 who=L("",21,462,290,26,11,gold);who.Font=tiny;
 how=L("",308,459,597,30,11,dim);
 line=L("",19,488,890,69,18,Color.WhiteSmoke);
 next=B("Следующая   ▶",925,472,164,Next);next.BackColor=Color.FromArgb(29,91,142);
 wave=Put(new Canvas(),21,561,1068,73,10);wave.Paint+=Wave;
 rec=B("●   Начать запись    F8",21,645,211,Trigger);rec.BackColor=Color.FromArgb(190,55,66);
 takes=Box(245,650,222);takes.SelectedIndexChanged+=(o,e)=>LoadWave();
 play=B("▶  Слушать   F9",479,645,165,Listen);
 save=B("✓  Выбрать дубль",655,645,189,Choose);save.BackColor=Color.FromArgb(29,91,142);
 devices=Box(856,650,233);devices.Items.Add("Микрофон Windows");
 if(!test)for(int j=0;j<Mic.waveInGetNumDevs();j++)devices.Items.Add(Mic.Device(j));devices.SelectedIndex=0;
 status=L("Выберите роль слева. Нажмите «Начать запись» и дождитесь сигнала «Говорите».",21,697,1068,34,11,dim);
 roles.SelectedIndexChanged+=(o,e)=>Filter("");groups.SelectedIndexChanged+=(o,e)=>Filter("");search.TextChanged+=(o,e)=>Filter("");pending.CheckedChanged+=(o,e)=>Filter("");list.SelectedIndexChanged+=(o,e)=>ShowCue();
 clock.Interval=55;clock.Tick+=(o,e)=>{
 if(!paused&&WindowState!=FormWindowState.Minimized)Frame();
 if(waiting){double left=2-pre.Elapsed.TotalSeconds;
 if(left<=0){waiting=false;Enable(true);Safe(Toggle);}else{status.Text="Приготовьтесь…  "+Math.Ceiling(left)+"     Нажмите F8 для отмены";wave.Invalidate();}}
 if(playing.IsRunning){if(playing.Elapsed.TotalSeconds>=duration)StopPlay();wave.Invalidate();}
 };clock.Start();
 timer.Interval=40;timer.Tick+=(o,e)=>{try{mic.Drain(false);bars.Add(mic.peak);wave.Invalidate();status.Text="Говорите    "+mic.seconds.ToString("0.0")+" с      "+(mic.max>32500?"Перегруз! Отодвиньтесь от микрофона":"F8  —  остановить и сохранить");if(mic.seconds>=180)Toggle();}catch(Exception err){timer.Stop();if(mic!=null)Safe(Toggle);MessageBox.Show(err.Message);}};
 FormClosing+=(o,e)=>{clock.Stop();if(mic!=null)Safe(Toggle);player.Stop();film.Dispose();};
 Filter("");
 }
 class Canvas:Panel{public Canvas(){DoubleBuffered=true;}}
 Canvas wave;PictureBox screen;ZipArchive film;Timer clock=new Timer();Button next;
 Stopwatch video=Stopwatch.StartNew(),pre=new Stopwatch(),playing=new Stopwatch();
 bool paused,waiting;double duration;List<int> bars=new List<int>();string last="",scene="",previous="";
 void Context(){if(Code!="")MessageBox.Show(scene+"\n\n"+previous,"Ситуация   /   "+Code);}
 void Frame(){
 if(Code=="")return;
 var a=shown[list.SelectedIndex];int page=int.Parse(a[2]);
 string key=page==4?"platform":page==6||page==15?"radio":page==8?"cards":page==9?"captain":page==10?"engine":page==13?"dark":page==56?"station":page==16?"train":page==5||page==7||page==14?"tea":"walk";
 if(a[0]=="Санька")key="tea";if(a[0]=="Михалыч")key="engine";if(a[0]=="Орлов")key="captain";if(a[0]=="Коля"||a[0]=="Семён")key="cards";
 int count=key=="walk"||key=="station"?50:key=="radio"?30:40;
 string name=key+((int)(video.Elapsed.TotalSeconds*10)%count);
 if(Code.StartsWith("n")){
 double[] times={2.5,6.56,11.7,16.39,21.58,25.3,30.47,36.74,41.5,45.57,50.79,55.28,60.38,64.67,69.88,74.75,79.61,84.01,89.64,94.48,98.83,104.53,107.87,111.49,116.84,120.7,125.85,130.38,133.92,138.09,142.04,148.88,152.06,155.33,160.89,168};
 int k=int.Parse(Code.Substring(1));name="air"+(int)((times[k]+video.Elapsed.TotalSeconds%(times[k+1]-times[k]))*5);}
 if(name==last)return;last=name;
 var old=screen.Image;using(var st=film.GetEntry(name).Open())using(var bmp=Image.FromStream(st))screen.Image=new Bitmap(bmp);if(old!=null)old.Dispose();
 }
 void Wave(object o,PaintEventArgs e){
 var g=e.Graphics;int w=wave.Width,h=wave.Height;
 g.Clear(ink);using(var br=new SolidBrush(panel)){g.FillRectangle(br,0,0,162,h);g.FillRectangle(br,w-162,0,162,h);}
 TextRenderer.DrawText(g,waiting?"ПОДГОТОВКА  "+Math.Ceiling(2-pre.Elapsed.TotalSeconds):"ПОДГОТОВКА",wave.Font,new Point(12,14),waiting?gold:dim);
 TextRenderer.DrawText(g,"2 с вне записи",wave.Font,new Point(12,38),dim);
 TextRenderer.DrawText(g,"ДЛИТЕЛЬНОСТЬ",wave.Font,new Point(w-149,14),dim);
 TextRenderer.DrawText(g,(mic!=null?mic.seconds:duration).ToString("0.0")+" с",wave.Font,new Point(w-149,38),Color.White);
 int width=w-324;
 using(var pen=new Pen(gold,3)){
 int n=width/4;
 for(int i=0;i<n;i++){
 int a=0;
 if(bars.Count>0)for(int j=i*bars.Count/n;j<Math.Min(bars.Count,Math.Max(i*bars.Count/n+1,(i+1)*bars.Count/n));j++)a=Math.Max(a,bars[j]);
 int height=1+(int)(31*Math.Sqrt(a/32768.0));pen.Color=a>32500?Color.Salmon:gold;
 g.DrawLine(pen,164+i*4,36-height,164+i*4,36+height);}
 pen.Color=Color.Salmon;int x=162+(int)(width*(waiting?pre.Elapsed.TotalSeconds/2:playing.IsRunning&&duration>0?Math.Min(1,playing.Elapsed.TotalSeconds/duration):bars.Count>0?1:0));g.DrawLine(pen,x,0,x,h);}
 }
 void LoadWave(){
 StopPlay();bars.Clear();duration=0;
 if(takes.SelectedIndex>=0){
 using(var r=new BinaryReader(File.OpenRead(PathOf(Take())))){
 r.BaseStream.Position=44;duration=(r.BaseStream.Length-44)/96000.0;
 var bytes=r.ReadBytes(3840);while(bytes.Length>0){int peak=0;for(int j=0;j+1<bytes.Length;j+=2)peak=Math.Max(peak,Math.Abs((int)BitConverter.ToInt16(bytes,j)));bars.Add(peak);bytes=r.ReadBytes(3840);}}}
 play.Enabled=save.Enabled=takes.Enabled=takes.SelectedIndex>=0;wave.Invalidate();}
 void Enable(bool ok){foreach(Control c in Controls)if(c!=rec&&(c is Button||c is ListBox||c is TextBox||c is CheckBox||c is ComboBox||c==screen))c.Enabled=ok;}
 void Trigger(){
 if(mic!=null){Toggle();return;}
 if(waiting){waiting=false;Enable(true);ShowCue();status.Text="Запись отменена";return;}
 if(Code=="")return;StopPlay();duration=0;Enable(false);waiting=true;pre.Restart();bars.Clear();rec.Text="Отменить    F8";}
 void StopPlay(){player.Stop();playing.Reset();play.Text="▶  Слушать   F9";wave.Invalidate();}
 Font[] fonts={new Font("Segoe UI",12,FontStyle.Bold),new Font("Segoe UI",14,FontStyle.Bold),new Font("Segoe UI",17,FontStyle.Bold)};
 int Group(string k){return k[0]=='S'?1:k[0]=='R'?2:k[0]=='P'?3:k[0]=='n'?5:k[0]=='L'?6:4;}
 void Filter(string prefer){
 var done=new HashSet<string>(all.Where(a=>Pick(a[1])!="").Select(a=>a[1]));
 shown=all.Where(a=>(roles.SelectedIndex==0||a[0]==roles.Text)&&(groups.SelectedIndex==0||Group(a[1])==groups.SelectedIndex)&&(!pending.Checked||!done.Contains(a[1]))&&string.Join(" ",a).IndexOf(search.Text.Trim(),StringComparison.OrdinalIgnoreCase)>=0).ToList();
 locked=true;list.BeginUpdate();list.Items.Clear();
 foreach(var a in shown)list.Items.Add((done.Contains(a[1])?"  ✓  ":"      ")+a[1]+"   "+a[0]);
 list.EndUpdate();list.SelectedIndex=shown.Count>0?Math.Max(0,shown.FindIndex(a=>a[1]==prefer)):-1;
 locked=false;total.Text="Готово   "+done.Count+" / 545      •      В списке "+shown.Count;ShowCue();
 }
 void ShowCue(){
 if(locked)return;StopPlay();takes.SelectedIndex=-1;takes.Items.Clear();rec.Enabled=Code!="";next.Enabled=list.SelectedIndex+1<shown.Count;rec.Text="●   Начать запись    F8";LoadWave();
 title.Text=who.Text=how.Text=line.Text=scene=previous="";
 if(Code==""){line.Text="Нет реплик по фильтру";screen.Image=null;last="";return;}
 var a=shown[list.SelectedIndex];title.Text="Death Train    /    "+a[5];who.Text=a[1]+"    "+a[0].ToUpper();scene=a[6];video.Restart();Frame();
 int i=all.IndexOf(a);if(i>0&&all[i-1][2]==a[2]&&Group(Code)==1)previous="В сценарии выше    /    "+all[i-1][0]+"     "+all[i-1][4];
 line.Text=a[4];line.Font=fonts[a[4].Length>125?0:a[4].Length>96?1:2];
 how.Text="↳   "+a[3];var best=Pick(Code);
 foreach(string f in Directory.GetFiles(folder,Code+"_T*.wav").OrderByDescending(f=>File.GetLastWriteTimeUtc(f))){
 string name=Path.GetFileName(f);takes.Items.Add((name==best?"✓  ":"")+name);}
 if(takes.Items.Count>0){takes.SelectedIndex=0;rec.Text="●   Ещё дубль    F8";}
 }
 string Take(){if(takes.SelectedIndex<0)throw new Exception("Сначала запишите реплику.");return takes.Text.Replace("✓  ","");}
 void Listen(){if(mic!=null||waiting||takes.SelectedIndex<0)return;if(playing.IsRunning){StopPlay();return;}player.SoundLocation=PathOf(Take());player.Play();playing.Restart();play.Text="■  Остановить";status.Text="Прослушивание    "+Take();}
 void Choose(){if(mic!=null)return;string id=Code;var name=Take();File.WriteAllText(PathOf(id+".best"),name);status.Text="Выбран "+name;Filter(id);}
 void Next(){if(!waiting&&mic==null&&list.SelectedIndex+1<shown.Count)list.SelectedIndex++;}
 void Toggle(){
 if(mic==null){
 if(Code=="")return;player.Stop();int i=1;
 do{current=Code+"_T"+(i++).ToString("00")+".wav";}while(File.Exists(PathOf(current)));
 active=PathOf(current);try{mic=new Mic(active,devices.SelectedIndex-1);}catch{ShowCue();status.Text="Не удалось начать запись. Проверьте микрофон.";throw;}video.Restart();Enable(false);rec.Text="■   Стоп     F8";

 timer.Start();
 }else{
 timer.Stop();var m=mic;mic=null;
 try{m.End();status.Text=current+"    "+m.seconds.ToString("0.0")+" с    "+(m.max>32500?"Перегруз. Перезапишите тише.":m.max<450?"Очень тихо. Проверьте микрофон.":"Сохранено. Прослушайте и выберите дубль.");}
 finally{rec.Text="●   Запись     F8";foreach(Control c in Controls)c.Enabled=true;ShowCue();}
 }}
 void Pack(string path){
 using(var z=ZipFile.Open(path,ZipArchiveMode.Create)){
 var info=new StringBuilder("Код;Роль;Дубль\r\n");
 foreach(var a in all){var name=Pick(a[1]);if(name=="")continue;
 z.CreateEntryFromFile(PathOf(name),name);info.AppendLine(a[1]+";"+a[0]+";"+name);}
 using(var w=new StreamWriter(z.CreateEntry("takes.csv").Open(),Encoding.UTF8))w.Write(info.ToString());}}
 void Export(){
 if(!all.Any(a=>Pick(a[1])!=""))throw new Exception("Выберите хотя бы один дубль.");
 using(var dlg=new SaveFileDialog{Filter="ZIP|*.zip",FileName="Voice-"+DateTime.Now.ToString("yyyyMMdd-HHmmss")+".zip"}){
 if(dlg.ShowDialog()!=DialogResult.OK)return;
 if(File.Exists(dlg.FileName))throw new Exception("Укажите новое имя для архива.");
 Pack(dlg.FileName);status.Text="В ZIP сохранены лучшие дубли всех ролей на этом компьютере.";}}
 protected override bool ProcessCmdKey(ref Message msg,Keys key){
 if(key==Keys.F8){Safe(Trigger);return true;}if(key==Keys.F9){Safe(Listen);return true;}if(key==Keys.F10){Next();return true;}return base.ProcessCmdKey(ref msg,key);}
 [STAThread] static void Main(string[] args){
 Application.EnableVisualStyles();
 bool test=args.Length==1&&args[0]=="--test";
 string dir=test?Path.GetFullPath("work/testMic"+Guid.NewGuid().ToString("N")):Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"DeathTrainVoice","WAV");
 using(var f=new Studio(dir,test)){
 if(!test){Application.Run(f);return;}
 f.Show();f.search.Text="S02_03";Application.DoEvents();
 if(f.Code!="S02_03"||f.all.Count!=545)throw new Exception("filter");
 string wav=f.PathOf(f.Code+"_T01.wav");
 using(var w=new BinaryWriter(File.Create(wav))){Mic.WavHeader(w,96000);for(int i=0;i<48000;i++)w.Write((short)(Math.Sin(i*.13)*22000*Math.Pow(Math.Sin(i*.00007),4)*Math.Sin(i*.00025)));}
 f.ShowCue();f.Choose();f.search.Clear();f.roles.SelectedItem="Санька";f.search.Text="S02_03";f.search.Clear();
 f.Trigger();f.Trigger();if(f.waiting||f.mic!=null)throw new Exception("cancel");
 f.list.SelectedIndex=f.shown.FindIndex(a=>a[1]=="S02_03");if(f.Take()!="S02_03_T01.wav"||f.roles.Text!="Санька")throw new Exception("selection"); f.Pack(f.PathOf("test.zip"));
 using(var z=ZipFile.OpenRead(f.PathOf("test.zip")))if(z.Entries.Count!=2||z.Entries[0].Length!=96044)throw new Exception("zip");
 foreach(Control c in f.Controls)if(c is ComboBox)c.Hide();f.status.Text="Выбран S02_03_T01.wav";using(var img=new Bitmap(f.Width,f.Height)){f.DrawToBitmap(img,new Rectangle(0,0,f.Width,f.Height));img.Save("work/studio.png");}
 File.WriteAllText("work/studio-test.txt",f.Code+" "+f.all.Count+" OK");
 }}}

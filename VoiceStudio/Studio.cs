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
 Color ink=Color.FromArgb(17,22,28),panel=Color.FromArgb(30,38,47),gold=Color.FromArgb(248,179,93),dim=Color.FromArgb(167,185,196);
 List<string[]> all=new List<string[]>(),shown;
 ComboBox roles,devices,takes,groups;
 TextBox search;
 ListBox list;
 Label title,who,how,line,context,status,total,prior;
 Button rec,play,save;
 CheckBox pending;
 Timer timer=new Timer();
 Mic mic;string current="",folder,active;
 SoundPlayer player=new SoundPlayer();
 ProgressBar meter;
 bool locked;
 T Put<T>(T c,int x,int y,int w,int h,float z) where T:Control{
 c.SetBounds(x,y,w,h);c.Font=new Font("Segoe UI",z);c.ForeColor=Color.WhiteSmoke;c.BackColor=panel;Controls.Add(c);return c;}
 Label L(string s,int x,int y,int w,int h,float z,Color color){
 var a=Put(new Label{Text=s},x,y,w,h,z);a.ForeColor=color;a.BackColor=ink;return a;}
 ComboBox Box(int x,int y,int w){var box=Put(new ComboBox{DropDownStyle=ComboBoxStyle.DropDownList,FlatStyle=FlatStyle.Flat},x,y,w,32,11);box.BackColor=Color.FromArgb(224,233,238);box.ForeColor=ink;box.DrawMode=DrawMode.OwnerDrawFixed;box.ItemHeight=22;
 box.DrawItem+=(o,e)=>{e.DrawBackground();int i=e.Index<0?box.SelectedIndex:e.Index;if(i>=0&&i<box.Items.Count)TextRenderer.DrawText(e.Graphics,box.Items[i].ToString(),box.Font,e.Bounds,e.ForeColor,TextFormatFlags.VerticalCenter|TextFormatFlags.EndEllipsis);};return box;}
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
 Text="Death Train    /    Студия озвучки";BackColor=ink;ClientSize=new Size(1110,730);AutoScroll=true;StartPosition=FormStartPosition.CenterScreen;
 AutoScaleMode=AutoScaleMode.None;KeyPreview=true;
 L("DEATH TRAIN",24,15,262,44,21,gold).Font=new Font("Segoe UI",21,FontStyle.Bold);
 L("ЗАПИСЬ ГОЛОСА     /     ГЛАВА 01",351,25,390,30,11,dim);
 total=L("",790,24,290,32,12,gold);
 L("РОЛЬ",24,57,295,19,9,dim);L("МИКРОФОН",351,492,400,19,9,dim);
 roles=Box(24,78,300);roles.Items.Add("Все роли");roles.Items.AddRange(all.Select(a=>a[0]).Distinct().OrderBy(a=>a).ToArray());roles.SelectedIndex=0;
 groups=Box(24,118,300);groups.Items.AddRange(new[]{"Все разделы","Сюжет","Личные разговоры","Пассажиры","События и станция","Вступление","Архив сборки"});groups.SelectedIndex=0;
 L("ПОИСК ПО КОДУ ИЛИ ТЕКСТУ",24,163,300,22,9,dim);
 search=Put(new TextBox{BorderStyle=BorderStyle.FixedSingle},24,187,300,29,11);
 pending=Put(new CheckBox{Text="Только без выбранного дубля"},24,224,300,28,10);pending.BackColor=ink;
 list=Put(new ListBox{IntegralHeight=false,BorderStyle=BorderStyle.None,ItemHeight=24,DrawMode=DrawMode.OwnerDrawFixed},24,261,300,389,10);
 list.DrawItem+=(o,e)=>{if(e.Index<0)return;bool sel=(e.State&DrawItemState.Selected)!=0;using(var br=new SolidBrush(sel?gold:panel))e.Graphics.FillRectangle(br,e.Bounds);
 TextRenderer.DrawText(e.Graphics,list.Items[e.Index].ToString(),list.Font,e.Bounds,sel?ink:Color.WhiteSmoke,TextFormatFlags.VerticalCenter|TextFormatFlags.EndEllipsis);};
 B("Мои WAV",24,665,118,()=>Process.Start(folder));B("Собрать ZIP",150,665,174,Export).ForeColor=gold;
 title=L("",351,76,731,30,12,dim);
 who=L("",351,108,725,45,20,gold);
 context=L("",351,158,732,85,11,dim);
 prior=L("",351,248,730,50,10,Color.LightSteelBlue);
 line=L("",351,305,730,140,21,Color.WhiteSmoke);
 how=L("",351,451,730,48,13,gold);
 devices=Box(351,512,414);devices.Items.Add("Микрофон Windows по умолчанию");
 if(!test)for(int j=0;j<Mic.waveInGetNumDevs();j++)devices.Items.Add(Mic.Device(j));devices.SelectedIndex=0;
 meter=Put(new ProgressBar{Maximum=32768},779,516,300,18,10);
 rec=B("●   Запись     F8",351,559,201,Toggle);rec.BackColor=Color.FromArgb(179,55,47);
 play=B("Слушать    F9",560,559,160,Listen);
 B("Стоп",728,559,95,()=>player.Stop());B("Дальше    F10",831,559,248,Next);
 takes=Box(351,618,366);save=B("Выбрать дубль",728,612,351,Choose);save.ForeColor=gold;
 status=L("Запись начинается только по кнопке.  WAV   /   48 кГц   /   16 бит",351,672,740,52,10,dim);
 roles.SelectedIndexChanged+=(o,e)=>Filter("");groups.SelectedIndexChanged+=(o,e)=>Filter("");search.TextChanged+=(o,e)=>Filter("");pending.CheckedChanged+=(o,e)=>Filter("");list.SelectedIndexChanged+=(o,e)=>ShowCue();
 timer.Interval=40;timer.Tick+=(o,e)=>{try{mic.Drain(false);meter.Value=mic.peak;status.Text="Идёт запись   "+mic.seconds.ToString("0.0")+" с    "+(mic.max>32500?"Перегруз! Отодвиньтесь от микрофона":"F8  —  остановить и сохранить");if(mic.seconds>=180)Toggle();}catch(Exception err){timer.Stop();if(mic!=null)Safe(Toggle);MessageBox.Show(err.Message);}};
 FormClosing+=(o,e)=>{if(mic!=null)Safe(Toggle);player.Stop();};
 Filter("");
 }

 Font[] fonts={new Font("Segoe UI",16),new Font("Segoe UI",18),new Font("Segoe UI",21)};
 int Group(string k){return k[0]=='S'?1:k[0]=='R'?2:k[0]=='P'?3:k[0]=='n'?5:k[0]=='L'?6:4;}
 void Filter(string prefer){
 var done=new HashSet<string>(all.Where(a=>Pick(a[1])!="").Select(a=>a[1]));
 shown=all.Where(a=>(roles.SelectedIndex==0||a[0]==roles.Text)&&(groups.SelectedIndex==0||Group(a[1])==groups.SelectedIndex)&&(!pending.Checked||!done.Contains(a[1]))&&string.Join(" ",a).IndexOf(search.Text.Trim(),StringComparison.OrdinalIgnoreCase)>=0).ToList();
 locked=true;list.BeginUpdate();list.Items.Clear();
 foreach(var a in shown)list.Items.Add((done.Contains(a[1])?"  ✓  ":"      ")+a[1]+"   "+a[0]);
 list.EndUpdate();list.SelectedIndex=shown.Count>0?Math.Max(0,shown.FindIndex(a=>a[1]==prefer)):-1;
 locked=false;total.Text="Выбрано "+done.Count+" из 545     /     Видно "+shown.Count;ShowCue();
 }
 void ShowCue(){
 if(locked)return;player.Stop();takes.Items.Clear();rec.Enabled=Code!="";
 title.Text=who.Text=how.Text=line.Text=context.Text=prior.Text="";
 if(Code==""){line.Text="Нет реплик по фильтру";return;}
 var a=shown[list.SelectedIndex];title.Text=a[1]+"    /    "+a[5]+"    /    стр. "+a[2];who.Text=a[0];context.Text=a[6];
 int i=all.IndexOf(a);if(i>0&&all[i-1][2]==a[2]&&Group(Code)==1)prior.Text="В сценарии выше    /    "+all[i-1][0]+"     "+all[i-1][4];
 line.Text=a[4];line.Font=fonts[a[4].Length>125?0:a[4].Length>96?1:2];
 how.Text="↳   "+a[3];var best=Pick(Code);
 foreach(string f in Directory.GetFiles(folder,Code+"_T*.wav").OrderByDescending(f=>File.GetLastWriteTimeUtc(f))){
 string name=Path.GetFileName(f);takes.Items.Add((name==best?"✓  ":"")+name);}
 if(takes.Items.Count>0)takes.SelectedIndex=0;
 }
 string Take(){if(takes.SelectedIndex<0)throw new Exception("Сначала запишите реплику.");return takes.Text.Replace("✓  ","");}
 void Listen(){if(mic!=null)return;player.Stop();player.SoundLocation=PathOf(Take());player.Play();status.Text="Прослушивание    "+Take();}
 void Choose(){if(mic!=null)return;string id=Code;var name=Take();File.WriteAllText(PathOf(id+".best"),name);status.Text="Выбран "+name;Filter(id);}
 void Next(){if(mic==null&&list.SelectedIndex+1<shown.Count)list.SelectedIndex++;}
 void Toggle(){
 if(mic==null){
 if(Code=="")return;player.Stop();int i=1;
 do{current=Code+"_T"+(i++).ToString("00")+".wav";}while(File.Exists(PathOf(current)));
 active=PathOf(current);mic=new Mic(active,devices.SelectedIndex-1);rec.Text="■   Стоп     F8";
 foreach(Control c in Controls)if(c!=rec&&(c is Button||c is ListBox||c is TextBox||c is CheckBox||c is ComboBox))c.Enabled=false;
 timer.Start();
 }else{
 timer.Stop();var m=mic;mic=null;
 try{m.End();status.Text=current+"    "+m.seconds.ToString("0.0")+" с    "+(m.max>32500?"Перегруз. Перезапишите тише.":m.max<450?"Очень тихо. Проверьте микрофон.":"Сохранено. Прослушайте и выберите дубль.");}
 finally{rec.Text="●   Запись     F8";foreach(Control c in Controls)c.Enabled=true;meter.Value=0;ShowCue();}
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
 if(key==Keys.F8){Safe(Toggle);return true;}if(key==Keys.F9){Safe(Listen);return true;}if(key==Keys.F10){Next();return true;}return base.ProcessCmdKey(ref msg,key);}
 [STAThread] static void Main(string[] args){
 Application.EnableVisualStyles();
 bool test=args.Length==1&&args[0]=="--test";
 string dir=test?Path.GetFullPath("work/testMic"+Guid.NewGuid().ToString("N")):Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"DeathTrainVoice","WAV");
 using(var f=new Studio(dir,test)){
 if(!test){Application.Run(f);return;}
 f.Show();f.search.Text="S02_03";Application.DoEvents();
 if(f.Code!="S02_03"||f.all.Count!=545)throw new Exception("filter");
 string wav=f.PathOf(f.Code+"_T01.wav");
 using(var w=new BinaryWriter(File.Create(wav))){Mic.WavHeader(w,96000);w.Write(new byte[96000]);}
 f.ShowCue();f.Choose();f.search.Clear();f.roles.SelectedItem="Санька";f.search.Text="S02_03";f.search.Clear();
 f.list.SelectedIndex=f.shown.FindIndex(a=>a[1]=="S02_03");if(f.Take()!="S02_03_T01.wav"||f.roles.Text!="Санька")throw new Exception("selection"); f.Pack(f.PathOf("test.zip"));
 using(var z=ZipFile.OpenRead(f.PathOf("test.zip")))if(z.Entries.Count!=2||z.Entries[0].Length!=96044)throw new Exception("zip");
 using(var img=new Bitmap(f.Width,f.Height)){f.DrawToBitmap(img,new Rectangle(0,0,f.Width,f.Height));img.Save("work/studio.png");}
 File.WriteAllText("work/studio-test.txt",f.Code+" "+f.all.Count+" OK");
 }}}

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
 writer=new BinaryWriter(file==null?(Stream)new MemoryStream():new FileStream(file,FileMode.CreateNew,FileAccess.Write));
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
 Button rec,play,retake;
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
 var b=Put(new KeyButton{FlatStyle=FlatStyle.Flat,Text=s,Cursor=Cursors.Hand},x,y,w,40,10);
 b.Font=new Font("Segoe UI",10,FontStyle.Bold);b.FlatAppearance.BorderSize=0;b.Click+=(o,e)=>Safe(action);return b;}
 void Safe(Action a){try{a();}catch(Exception e){MessageBox.Show(e.Message,"Death Train");}}
 string Code {get{return list.SelectedIndex<0?"":shown[list.SelectedIndex][1];}}
 string PathOf(string n){return Path.Combine(folder,n);}
 string Pick(string id){string file=PathOf(id+".best");if(!File.Exists(file))return "";var n=File.ReadAllText(file);return n.StartsWith(id+"_T")&&n.EndsWith(".wav")&&Path.GetFileName(n)==n&&File.Exists(PathOf(n))?n:"";}
 public Studio(string dir,bool test){
 testing=test;folder=dir;Directory.CreateDirectory(folder);
 using(var r=new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("cues"))){
 while(!r.EndOfStream)all.Add(r.ReadLine().Split('\t'));}
 all=all.OrderBy(a=>a[1].StartsWith("n")?0:1).ToList();
 Text="Death Train    /    Студия озвучки";BackColor=ink;ClientSize=new Size(Math.Min(1356,Screen.PrimaryScreen.WorkingArea.Width-48),Math.Min(890,Screen.PrimaryScreen.WorkingArea.Height-66));AutoScroll=false;StartPosition=FormStartPosition.CenterScreen;
 AutoScaleMode=AutoScaleMode.None;KeyPreview=true;DoubleBuffered=true;
 film=new ZipArchive(Assembly.GetExecutingAssembly().GetManifestResourceStream("film"),ZipArchiveMode.Read);
 audio=new ZipArchive(Assembly.GetExecutingAssembly().GetManifestResourceStream("originals"),ZipArchiveMode.Read);
 drawer=Put(new Panel(),0,0,346,655,10);drawer.BackColor=panel;
 total=L("",16,10,315,27,10,dim);total.BackColor=panel;
 roles=Box(16,45,145);roles.Items.Add("Все роли");roles.Items.AddRange(all.Select(a=>a[0]).Distinct().OrderBy(a=>a).ToArray());roles.SelectedIndex=0;
 groups=Box(169,45,161);groups.Items.AddRange(new[]{"Все разделы","Сюжет","Личные разговоры","Пассажиры","События и станция","Вступление","Архив сборки"});groups.SelectedIndex=0;
 L("Поиск",16,87,59,25,10,dim).BackColor=panel;
 search=Put(new TextBox{BorderStyle=BorderStyle.None},81,89,249,27,11);search.BackColor=ink;
 pending=Put(new CheckBox{Text="Только незавершённые"},16,118,305,24,10);
 list=Put(new ListBox{IntegralHeight=false,BorderStyle=BorderStyle.None,ItemHeight=59,DrawMode=DrawMode.OwnerDrawFixed},0,153,346,406,10);
 var tiny=new Font("Segoe UI",9,FontStyle.Bold);
 list.DrawItem+=(o,e)=>{if(e.Index<0||e.Index>=shown.Count)return;
 bool sel=(e.State&DrawItemState.Selected)!=0;var row=shown[e.Index];int y=e.Bounds.Top;
 using(var br=new SolidBrush(sel?Color.FromArgb(34,72,104):panel))e.Graphics.FillRectangle(br,e.Bounds);
 if(sel)e.Graphics.FillRectangle(Brushes.DeepSkyBlue,0,y,3,59);
 TextRenderer.DrawText(e.Graphics,(e.Index+1).ToString("00")+"    "+row[0],tiny,new Point(13,y+7),sel?Color.White:gold);
 TextRenderer.DrawText(e.Graphics,list.Items[e.Index].ToString().Contains("✓")?"✓  Готово":row[1],tiny,new Rectangle(222,y+7,93,21),list.Items[e.Index].ToString().Contains("✓")?Color.Aquamarine:dim,TextFormatFlags.Right);
 TextRenderer.DrawText(e.Graphics,Clean(row[4]),list.Font,new Rectangle(13,y+28,302,24),sel?Color.White:dim,TextFormatFlags.SingleLine|TextFormatFlags.EndEllipsis|TextFormatFlags.NoPrefix);};
 foreach(Control child in Controls.Cast<Control>().Where(c=>c!=drawer).Reverse().ToArray())child.Parent=drawer;
 list.MouseClick+=(o,e)=>{if(list.IndexFromPoint(e.Location)>=0){expanded=false;Arrange();}};
 library=B("☰   Реплики",0,0,122,()=>{expanded=!expanded;Arrange();if(expanded)search.Focus();});
 title=new Label();
 more=B("Ещё   ▾",0,0,48,Options);
 screen=Put(new PictureBox{SizeMode=PictureBoxSizeMode.Zoom},0,0,690,388,10);
 screen.Click+=(o,e)=>Safe(Pause);screen.Cursor=Cursors.Hand;screen.BackColor=Color.Black;
 screen.Paint+=(o,e)=>{
 if(waiting||paused||mic!=null){
 string t=waiting?Math.Max(1,Math.Ceiling(delay-pre.Elapsed.TotalSeconds)).ToString():paused?"▶":checking?"Тест":"●  REC";
 var r=mic==null?new Rectangle(screen.Width/2-36,screen.Height/2-34,72,68):new Rectangle(12,12,88,31);
 using(var b=new SolidBrush(Color.FromArgb(182,0,0,0)))e.Graphics.FillRectangle(b,r);
 TextRenderer.DrawText(e.Graphics,t,mic==null?fonts[2]:cap,r,mic==null?Color.White:Color.Salmon,TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter);}};
 who=L("",0,0,230,26,11,gold);who.Font=new Font("Segoe UI",12,FontStyle.Bold);
 how=new Label();
 line=L("",0,0,692,79,18,Color.WhiteSmoke);line.TextAlign=ContentAlignment.TopLeft;line.UseMnemonic=false;
 rec=B("●   Записать",0,0,184,Trigger);rec.BackColor=Color.FromArgb(124,39,39);
 play=B("▶   Моя озвучка",0,0,134,Listen);
 retake=B("↻  Перезаписать",0,0,164,()=>{if(takes.SelectedIndex>=0&&!waiting&&mic==null)Trigger();});
 retake.BackColor=Color.FromArgb(29,91,142);
 next=B("▶|   Следующий",0,0,106,Next);next.BackColor=Color.FromArgb(29,91,142);
 takes=new ComboBox();takes.SelectedIndexChanged+=(o,e)=>LoadWave();
 devices=new ComboBox();devices.Items.Add("Микрофон Windows");
 if(!test)for(int j=0;j<Mic.waveInGetNumDevs();j++)devices.Items.Add(Mic.Device(j));devices.SelectedIndex=0;
 status=L("",0,0,690,28,10,dim);status.AutoEllipsis=true;status.TextAlign=ContentAlignment.MiddleLeft;
 wave=Put(new Canvas(),0,0,494,40,10);wave.Paint+=Wave;wave.Font=new Font("Segoe UI",9);wave.Cursor=Cursors.Hand;
 wave.MouseDown+=(o,e)=>{if(!waiting&&mic==null&&Code!=""&&e.X>=wave.Width/3&&e.X<wave.Width-wave.Width/3)Safe(()=>StartAudio(playing.IsRunning||paused?listeningSource:takes.SelectedIndex<0,(double)(e.X-wave.Width/3)/(wave.Width-2*(wave.Width/3))));};
 original=B("▶   Оригинал",0,0,145,PlayOriginal);delayButton=B("◷   Задержка записи",0,0,125,ChangeDelay);
 delayButton.BackColor=Color.FromArgb(21,51,74);
 line.BackColor=who.BackColor=Color.Transparent;
 wave.Font=new Font("Segoe UI",8);
 MinimumSize=new Size(810,650);expanded=false;
 Resize+=(o,e)=>Arrange();Arrange();
 roles.SelectedIndexChanged+=(o,e)=>Filter("");groups.SelectedIndexChanged+=(o,e)=>Filter("");search.TextChanged+=(o,e)=>Filter("");pending.CheckedChanged+=(o,e)=>Filter("");list.SelectedIndexChanged+=(o,e)=>ShowCue();
 clock.Interval=55;clock.Tick+=(o,e)=>{
 if(!paused&&!waiting&&WindowState!=FormWindowState.Minimized)Frame();
 if(waiting){double left=delay-pre.Elapsed.TotalSeconds;
 screen.Invalidate();if(left<=0){waiting=false;Enable(true);Safe(Toggle);}else{status.Text="Приготовьтесь…  "+Math.Ceiling(left);wave.Invalidate();}}
 if(playing.IsRunning){if(offset+playing.Elapsed.TotalSeconds>=(listeningSource?referenceTime:duration))Safe(FinishAudio);wave.Invalidate();}
 };clock.Start();
 timer.Interval=40;timer.Tick+=(o,e)=>{try{mic.Drain(false);bars.Add(mic.peak);wave.Invalidate();status.Text="Говорите    "+mic.seconds.ToString("0.0")+" с      "+(mic.max>32500?"Перегруз! Отодвиньтесь от микрофона":"F8  —  остановить и сохранить");if(checking)status.Text="Проверка микрофона   "+mic.seconds.ToString("0.0")+" с";if(mic.seconds>=(checking?5:180))Toggle();}catch(Exception err){timer.Stop();if(mic!=null)Safe(Toggle);MessageBox.Show(err.Message);}};
 FormClosing+=(o,e)=>{clock.Stop();if(mic!=null)Safe(Toggle);player.Stop();film.Dispose();audio.Dispose();};
 Filter("");
 }
 Panel drawer;

 bool expanded,sequence,checking,testing;

 double offset;
 int level=100;
 static string Clean(string text){return System.Text.RegularExpressions.Regex.Replace(text,@"\[\d+ мс\] ","").Replace("+","");}
 static string home=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"DeathTrainVoice");
 static string config=Path.Combine(home,"folder.txt");
 void ChangeFolder(){
 using(var d=new FolderBrowserDialog{Description="Папка локальных WAV. Сделанные ранее записи останутся на месте.",SelectedPath=folder}){
 if(d.ShowDialog()!=DialogResult.OK)return;
 string dest=d.SelectedPath;
 using(File.Create(Path.Combine(dest,Guid.NewGuid()+".tmp"),1,FileOptions.DeleteOnClose)){}
 Directory.CreateDirectory(home);File.WriteAllText(config,dest);
 string id=Code;StopPlay();folder=dest;Filter(id);status.Text=folder;
 }}
 ToolStripMenuItem Volume(){
 var menu=new ToolStripMenuItem("Громкость   "+level+"%");
 foreach(int n in new[]{0,25,50,75,90,100,110,125,150,175,200}){
 int value=n;var item=new ToolStripMenuItem(n+" %");item.Checked=n==level;
 item.Click+=(o,e)=>Safe(()=>{
 level=value;
 if(takes.SelectedIndex>=0)File.WriteAllText(PathOf(Take()+".gain"),value.ToString());
 if(playing.IsRunning)StartAudio(listeningSource,(offset+playing.Elapsed.TotalSeconds)/Math.Max(.001,listeningSource?referenceTime:duration));});
 menu.DropDownItems.Add(item);}
 return menu;}
 void Options(){
 expanded=false;Arrange();
 var menu=new ContextMenuStrip();
 if(Code!=""){
 menu.Items.Add(title.Text).Enabled=false;
 menu.Items.Add(sequence?"Остановить сцену":"Прослушать сцену",null,(o,e)=>Safe(PlayScene));
 if(list.SelectedIndex>0)menu.Items.Add("Предыдущая реплика",null,(o,e)=>list.SelectedIndex--);}
 menu.Items.Add(Volume());
 if(takes.SelectedIndex>=0)menu.Items.Add("Выбрать текущий дубль",null,(o,e)=>Safe(Choose));
 menu.Items.Add("Контекст сцены",null,(o,e)=>Context());
 var input=new ToolStripMenuItem("Микрофон");
 for(int i=0;i<devices.Items.Count;i++){int j=i;var item=new ToolStripMenuItem(devices.Items[i].ToString());item.Checked=j==devices.SelectedIndex;item.Click+=(o,e)=>devices.SelectedIndex=j;input.DropDownItems.Add(item);}
 menu.Items.Add(input);
 menu.Items.Add("Проверить микрофон · 5 с",null,(o,e)=>Safe(()=>{
 StopPlay();mic=new Mic(null,devices.SelectedIndex-1);checking=true;
 rec.Enabled=true;Enable(false);bars.Clear();rec.Text="■  Стоп";timer.Start();}));
 if(takes.Items.Count>0){
 var ts=new ToolStripMenuItem("Все дубли");
 for(int i=0;i<takes.Items.Count;i++){int j=i;var item=new ToolStripMenuItem(takes.Items[i].ToString());item.Checked=j==takes.SelectedIndex;item.Click+=(o,e)=>{takes.SelectedIndex=j;Safe(Listen);};ts.DropDownItems.Add(item);}
 menu.Items.Add(ts);}
 menu.Items.Add("Изменить папку записей…",null,(o,e)=>Safe(ChangeFolder));
 menu.Items.Add("Открыть папку WAV",null,(o,e)=>Safe(()=>Process.Start(folder)));
 menu.Items.Add("Собрать ZIP",null,(o,e)=>Safe(Export));
 menu.Closed+=(o,e)=>BeginInvoke(new Action(menu.Dispose));menu.Show(more,0,more.Height);}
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
 string name=key+((int)((offset+video.Elapsed.TotalSeconds)*10)%count);
 if(Code.StartsWith("n")){
 double[] times={2.5,6.56,11.7,16.39,21.58,25.3,30.47,36.74,41.5,45.57,50.79,55.28,60.38,64.67,69.88,74.75,79.61,84.01,89.64,94.48,98.83,104.53,107.87,111.49,116.84,120.7,125.85,130.38,133.92,138.09,142.04,148.88,152.06,155.33,160.89,168};
 int k=int.Parse(Code.Substring(1));name="air"+(int)((times[k]+(offset+video.Elapsed.TotalSeconds)%(times[k+1]-times[k]))*5);}
 if(name==last)return;last=name;
 var old=screen.Image;using(var st=film.GetEntry(name).Open())using(var bmp=Image.FromStream(st))screen.Image=new Bitmap(bmp);if(old!=null)old.Dispose();
 }
 Button library,more,delayButton,original;
 int delay=2; ZipArchive audio; MemoryStream source;bool listeningSource;
 List<int> preview=new List<int>(); double referenceTime;
 Font cap=new Font("Segoe UI",9,FontStyle.Bold);
 void Arrange(){
 if(WindowState==FormWindowState.Minimized)return;
 int W=ClientSize.Width,H=ClientSize.Height;
 int w=Math.Min(W-28,1304),x=(W-w)/2;
 int bh=H>780?47:40, span=H>780?119:85;
 int bottom=H-bh-10,st=bottom-bh-11,top=st-span-12;
 int vh=Math.Min(top-(H>780?138:108),(w-232)*9/16),vw=vh*16/9;
 int y=top-(H>780?116:99);
 screen.SetBounds((W-vw)/2,10,vw,vh);
 library.SetBounds(x,12,105,36);more.SetBounds(x+w-85,12,85,36);
 who.SetBounds(x,y,w-188,24);line.SetBounds(x-2,y+24,w-188,top-y-24);
 next.SetBounds(x+w-168,y,168,bh);
 wave.SetBounds(x,top,w,span);
 status.SetBounds(x,st,w,bh);status.BackColor=panel;status.Padding=new Padding(14,0,4,0);status.TextAlign=ContentAlignment.MiddleLeft;
 original.SetBounds(x,bottom,144,bh);play.SetBounds(x+154,bottom,165,bh);
 int shrink=Math.Max(0,903-w);
 int recordWidth=205-Math.Min(90,shrink);
 int delayWidth=195-Math.Max(0,shrink-90);
 rec.SetBounds(x+w-recordWidth,bottom,recordWidth,bh);
 delayButton.SetBounds(rec.Left-10-delayWidth,bottom,delayWidth,bh);
 delayButton.Text=delayWidth<188?"Задержка: "+delay+" с":"◷   Задержка записи";
 retake.SetBounds(play.Right+10,bottom,164,bh);
 drawer.SetBounds(x,54,346,H-64);list.Height=drawer.Height-list.Top-4;
 drawer.Visible=expanded;drawer.BringToFront();FitText();
 wave.Invalidate();Invalidate();
 }
 protected override void OnPaintBackground(PaintEventArgs e){
 base.OnPaintBackground(e);
 var r=new Random(582);
 for(int i=0;i<230;i++){
 int n=r.Next(1,4);
 using(var brush=new SolidBrush(Color.FromArgb(r.Next(40,195),Color.White)))e.Graphics.FillEllipse(brush,r.Next(Width),r.Next(Height),n,n);}
 }
 void FitText(){
 foreach(var font in fonts.Reverse()){
 line.Font=font;if(TextRenderer.MeasureText(line.Text,font,new Size(line.Width-6,1000),TextFormatFlags.WordBreak|TextFormatFlags.NoPrefix).Height<=line.Height)break;}}
 class KeyButton:Button{
 protected override void OnPaint(PaintEventArgs e){
 var g=e.Graphics;g.SmoothingMode=System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
 g.Clear(Parent.BackColor);int w=Width-1,h=Height-1;
 using(var p=new System.Drawing.Drawing2D.GraphicsPath()){
 p.AddArc(0,0,16,16,180,90);p.AddArc(w-16,0,16,16,270,90);p.AddArc(w-16,h-16,16,16,0,90);p.AddArc(0,h-16,16,16,90,90);p.CloseFigure();
 bool over=Enabled&&ClientRectangle.Contains(PointToClient(Cursor.Position));
 using(var b=new SolidBrush(!Enabled?Color.FromArgb(30,37,43):over?ControlPaint.Light(BackColor,.18f):BackColor))g.FillPath(b,p);
 using(var edge=new Pen(Color.FromArgb(Focused?135:42,Color.White)))g.DrawPath(edge,p);}
 TextRenderer.DrawText(g,Text,Font,ClientRectangle,Enabled?ForeColor:Color.FromArgb(135,144,153),TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter);}
 }
 void ChangeDelay(){
 var m=new ContextMenuStrip();
 foreach(int n in new[]{0,1,2,3,5}){int t=n;var item=new ToolStripMenuItem(n==0?"Без задержки":n+" с");item.Checked=n==delay;
 item.Click+=(o,e)=>{delay=t;delayButton.Text="◷   Задержка: "+t+" с";};m.Items.Add(item);}
 m.Closed+=(o,e)=>BeginInvoke(new Action(m.Dispose));m.Show(delayButton,new Point(0,0),ToolStripDropDownDirection.AboveRight);}
 void Wave(object o,PaintEventArgs e){
 var g=e.Graphics;int w=wave.Width,h=wave.Height,l=w/3,r=w-l;g.Clear(ink);
 using(var b=new SolidBrush(Color.FromArgb(37,43,49))){
 g.FillRectangle(b,0,0,l,h);g.FillRectangle(b,r,0,l,h);}
 for(int k=0;k<2;k++){
 int x=k==0?0:r;
 TextRenderer.DrawText(g,k==0?"П О Д Г О Т О В К А":"З А В Е Р Ш Е Н И Е",cap,new Rectangle(x,4,l,20),dim,TextFormatFlags.HorizontalCenter);
 TextRenderer.DrawText(g,"в озвучку не входит",wave.Font,new Rectangle(x,23,l,19),dim,TextFormatFlags.HorizontalCenter);}
 using(var dash=new Pen(Color.FromArgb(101,114,124),2)){dash.DashStyle=System.Drawing.Drawing2D.DashStyle.Dash;g.DrawLine(dash,l,0,l,h);}
 var data=listeningSource||bars.Count==0&&mic==null&&!waiting?preview:bars;
 int n=(r-l)/6;
 using(var pen=new Pen(gold,4)){
 for(int i=0;i<n;i++){
 int v=0;
 for(int j=i*data.Count/n;j<Math.Min(data.Count,Math.Max(i*data.Count/n+1,(i+1)*data.Count/n));j++)v=Math.Max(v,data[j]);
 int height=1+(int)((h/2-5)*Math.Pow(v/32768.0,.76));pen.Color=v>32500?Color.Salmon:gold;
 g.DrawLine(pen,l+3+i*6,h/2-height,l+3+i*6,h/2+height);}}
 double len=listeningSource?referenceTime:duration;
 int xbar=waiting?(int)(l*Math.Min(1,pre.Elapsed.TotalSeconds/Math.Max(1,delay))):(playing.IsRunning||paused)&&len>0?l+(int)((r-l)*Math.Min(1,(offset+playing.Elapsed.TotalSeconds)/len)):r;
 using(var pen=new Pen(Color.LightCoral,3))g.DrawLine(pen,xbar,0,xbar,h);
 }
 void LoadOriginal(){
 preview.Clear();referenceTime=0;
 var entry=audio.GetEntry(Code);
 original.Enabled=entry!=null;
 if(entry==null)return;
 using(var stream=entry.Open())using(var bytes=new MemoryStream()){
 stream.CopyTo(bytes);var pcm=bytes.ToArray();referenceTime=(pcm.Length-44)/48000.0;
 for(int i=44;i<pcm.Length;i+=960){
 int peak=0;for(int j=i;j<Math.Min(pcm.Length-1,i+960);j+=2)peak=Math.Max(peak,Math.Abs((int)BitConverter.ToInt16(pcm,j)));preview.Add(peak);}}
 }
 void PlayOriginal(){if(original.Enabled)Transport(true);}
 void Listen(){if(takes.SelectedIndex>=0)Transport(false);}
 void Transport(bool src){
 if(mic!=null||waiting)return;
 if((playing.IsRunning||paused)&&src==listeningSource){Pause();return;}
 sequence=false;StartAudio(src,0);}
 void Pause(){
 if(waiting||mic!=null||Code=="")return;
 if(playing.IsRunning){
 offset+=playing.Elapsed.TotalSeconds;playing.Reset();player.Stop();video.Stop();paused=true;
 (listeningSource?original:play).Text="▶  Продолжить";screen.Invalidate();return;}
 if(paused&&(listeningSource?referenceTime:duration)>0)StartAudio(listeningSource,offset/(listeningSource?referenceTime:duration));
 else if(takes.SelectedIndex>=0||referenceTime>0)StartAudio(takes.SelectedIndex<0,0);
 else{paused=!paused;if(paused)video.Stop();else video.Start();screen.Invalidate();}}
 void StartAudio(bool src,double fraction){
 if(mic!=null||waiting||(src?referenceTime:duration)<=0)return;
 bool keep=sequence;StopPlay();sequence=keep;
 byte[] bytes;
 if(src){using(var st=audio.GetEntry(Code).Open())using(var buf=new MemoryStream()){st.CopyTo(buf);bytes=buf.ToArray();}}
 else bytes=File.ReadAllBytes(PathOf(Take()));
 int skip=(int)((bytes.Length-44)*Math.Max(0,Math.Min(.999,fraction))/2)*2;
 int count=bytes.Length-44-skip;
 if(count<=0)return;
 Buffer.BlockCopy(bytes,44+skip,bytes,44,count);
 Buffer.BlockCopy(BitConverter.GetBytes(count+36),0,bytes,4,4);
 Buffer.BlockCopy(BitConverter.GetBytes(count),0,bytes,40,4);
 if(level!=100)for(int j=44;j<44+count-1;j+=2){
 int value=Math.Max(-32768,Math.Min(32767,BitConverter.ToInt16(bytes,j)*level/100));
 bytes[j]=(byte)value;bytes[j+1]=(byte)(value>>8);}
 source=new MemoryStream(bytes,0,count+44);player.Stream=source;player.Load();if(!testing)player.Play();
 listeningSource=src;offset=skip/(src?48000.0:96000.0);playing.Restart();video.Restart();
 (src?original:play).Text="Ⅱ   Пауза";
 status.Text=src?"Оригинал   /   "+Code:Take();Frame();}
 void PlayScene(){
 if(sequence){StopPlay();return;}
 if(Code=="")return;
 var first=shown[list.SelectedIndex];int idx=list.SelectedIndex;
 while(idx>0&&shown[idx-1][5]==first[5])idx--;
 RunScene(idx,first[5]);}
 void RunScene(int idx,string name){
 StopPlay();
 for(;idx<shown.Count&&shown[idx][5]==name;idx++){
 string id=shown[idx][1];if(Pick(id)==""&&audio.GetEntry(id)==null&&Directory.GetFiles(folder,id+"_T*.wav").Length==0)continue;
 list.SelectedIndex=idx;
 int chosen=takes.Items.IndexOf("✓  "+Pick(id));if(chosen>=0)takes.SelectedIndex=chosen;
 if(duration<=0&&referenceTime<=0)continue;
 sequence=true;StartAudio(duration<=0,0);return;}
 status.Text="Конец сцены. Пустые реплики пропущены.";}
 void FinishAudio(){if(sequence)RunScene(list.SelectedIndex+1,shown[list.SelectedIndex][5]);else StopPlay();}
 void Hint(){
 if(Code=="")return;
 status.Text=(how.Text.Length>0?how.Text+"    /    ":"")+(takes.SelectedIndex>=0?Take():"Нажмите «Записать». Реплику можно переписывать сколько угодно.");}
 void LoadWave(){
 StopPlay();bars.Clear();duration=0;
 if(takes.SelectedIndex>=0){
 using(var r=new BinaryReader(File.OpenRead(PathOf(Take())))){
 r.BaseStream.Position=44;duration=(r.BaseStream.Length-44)/96000.0;
 var bytes=r.ReadBytes(3840);while(bytes.Length>0){int peak=0;for(int j=0;j+1<bytes.Length;j+=2)peak=Math.Max(peak,Math.Abs((int)BitConverter.ToInt16(bytes,j)));bars.Add(peak);bytes=r.ReadBytes(3840);}}}
 play.Enabled=retake.Enabled=takes.SelectedIndex>=0;level=100;
 if(takes.SelectedIndex>=0){
 string file=PathOf(Take()+".gain");int value;
 if(File.Exists(file)&&int.TryParse(File.ReadAllText(file),out value)&&value>=0&&value<=200)level=value;}
 Hint();wave.Invalidate();}
 void Enable(bool ok){drawer.Enabled=ok;foreach(Control c in Controls)if(c!=rec&&(c is Button||c is ListBox||c is TextBox||c is CheckBox||c is ComboBox||c==screen))c.Enabled=ok;}
 void Trigger(){
 if(mic!=null){Toggle();return;}
 if(waiting){string prior=takes.Text;waiting=false;Enable(true);ShowCue();if(takes.Items.Contains(prior))takes.SelectedItem=prior;status.Text="Запись отменена";return;}
 if(Code=="")return;if(expanded){expanded=false;Arrange();}StopPlay();duration=0;Enable(false);waiting=true;pre.Restart();bars.Clear();rec.Text="Отменить";wave.Invalidate();}
 void StopPlay(){sequence=false;offset=0;paused=false;video.Restart();screen.Invalidate();player.Stop();player.Stream=null;if(source!=null){source.Dispose();source=null;}listeningSource=false;original.Text="▶   Оригинал";playing.Reset();play.Text="▶   Моя озвучка";Hint();wave.Invalidate();}
 Font[] fonts={new Font("Segoe UI",10,FontStyle.Bold),new Font("Segoe UI",12,FontStyle.Bold),new Font("Segoe UI",14,FontStyle.Bold),new Font("Segoe UI",17,FontStyle.Bold)};
 int Group(string k){return k[0]=='S'?1:k[0]=='R'?2:k[0]=='P'?3:k[0]=='n'?5:k[0]=='L'?6:4;}
 void Filter(string prefer){
 var done=new HashSet<string>(all.Where(a=>Pick(a[1])!="").Select(a=>a[1]));
 shown=all.Where(a=>(roles.SelectedIndex==0||a[0]==roles.Text)&&(groups.SelectedIndex==0||Group(a[1])==groups.SelectedIndex)&&(!pending.Checked||!done.Contains(a[1]))&&string.Join(" ",a).IndexOf(search.Text.Trim(),StringComparison.OrdinalIgnoreCase)>=0).ToList();
 locked=true;list.BeginUpdate();list.Items.Clear();
 foreach(var a in shown)list.Items.Add((done.Contains(a[1])?"  ✓  ":"      ")+a[1]+"   "+a[0]);
 list.EndUpdate();list.SelectedIndex=shown.Count>0?Math.Max(0,shown.FindIndex(a=>a[1]==prefer)):-1;
 locked=false;total.Text="Готово   "+done.Count+" / "+all.Count+"      •      В списке "+shown.Count;ShowCue();
 }
 void ShowCue(){
 if(locked)return;bars.Clear();duration=0;status.Text="";StopPlay();LoadOriginal();takes.SelectedIndex=-1;takes.Items.Clear();rec.Enabled=Code!="";next.Enabled=list.SelectedIndex+1<shown.Count;rec.Text="●   Записать";LoadWave();
 title.Text=who.Text=how.Text=line.Text=scene=previous="";
 if(Code==""){status.Text="";line.Text="Нет реплик по фильтру";if(screen.Image!=null)screen.Image.Dispose();screen.Image=null;last="";return;}
 var a=shown[list.SelectedIndex];title.Text="DEATH TRAIN     /     "+a[5]+"     /     "+Code;who.Text="#"+(all.IndexOf(a)+1)+"   "+a[0].ToUpper();scene=a[6];video.Restart();Frame();
 int i=all.IndexOf(a);if(i>0&&all[i-1][2]==a[2]&&Group(Code)==1)previous="В сценарии выше    /    "+all[i-1][0]+"     "+all[i-1][4];
 line.Text=Clean(a[4]);FitText();
 how.Text=a[3];if(a[4].Contains(" мс]"))scene+="\n\nПаузы: "+a[4];var best=Pick(Code);
 foreach(string f in Directory.GetFiles(folder,Code+"_T*.wav").OrderByDescending(f=>File.GetLastWriteTimeUtc(f))){
 string name=Path.GetFileName(f);takes.Items.Add((name==best?"✓  ":"")+name);}
 if(takes.Items.Count>0){takes.SelectedIndex=Math.Max(0,takes.Items.IndexOf("✓  "+best));rec.Text="●   Записать";}Hint();
 }
 string Take(){if(takes.SelectedIndex<0)throw new Exception("Сначала запишите реплику.");return takes.Text.Replace("✓  ","");}
 void Choose(){if(mic!=null)return;string id=Code;var name=Take();File.WriteAllText(PathOf(id+".best"),name);Filter(id);status.Text="Выбран "+name;}
 void Next(){if(!waiting&&mic==null&&list.SelectedIndex+1<shown.Count)list.SelectedIndex++;}
 void Toggle(){
 if(checking){
 timer.Stop();var probe=mic;mic=null;checking=false;
 try{probe.End();}finally{Enable(true);ShowCue();}
 status.Text=probe.max<450?"Слишком тихо":probe.max>32500?"Перегруз микрофона":"Микрофон работает. Тест не сохранён.";return;}
 if(mic==null){
 if(Code=="")return;player.Stop();int i=1;
 do{current=Code+"_T"+(i++).ToString("00")+".wav";}while(File.Exists(PathOf(current)));
 active=PathOf(current);try{mic=new Mic(active,devices.SelectedIndex-1);}catch{ShowCue();status.Text="Не удалось начать запись. Проверьте микрофон.";throw;}video.Restart();Enable(false);rec.Text="■   Стоп ";

 timer.Start();
 }else{
 timer.Stop();var m=mic;mic=null;
 string result="";try{m.End();result=current+"    "+m.seconds.ToString("0.0")+" с    "+(m.max>32500?"Перегруз. Перезапишите тише.":m.max<450?"Очень тихо. Проверьте микрофон.":"Сохранено. Прослушайте и выберите дубль.");}
 finally{rec.Text="●   Запись ";foreach(Control c in Controls)c.Enabled=true;ShowCue();if(takes.Items.Contains(current))takes.SelectedItem=current;status.Text=result;}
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
 if(key==Keys.Escape&&waiting){Trigger();return true;}
 if(key==Keys.Escape&&mic==null&&drawer.Visible){expanded=false;Arrange();return true;}
 if(key==Keys.Space&&!search.Focused&&!pending.Focused&&!takes.DroppedDown&&!roles.DroppedDown&&!groups.DroppedDown){Safe(Pause);return true;}
 if(key==Keys.F7){Safe(PlayOriginal);return true;}if(key==Keys.F8){Safe(Trigger);return true;}if(key==Keys.F9){Safe(Listen);return true;}if(key==Keys.F10){Next();return true;}return base.ProcessCmdKey(ref msg,key);}
 [STAThread] static void Main(string[] args){try{Run(args);}catch(Exception ex){if(args.Contains("--test")){File.WriteAllText("work/studio-test.txt",ex.ToString());Environment.ExitCode=1;}else MessageBox.Show(ex.Message);}}
 static void Run(string[] args){
 Application.EnableVisualStyles();
 bool test=args.Length==1&&args[0]=="--test";
 string dir=test?Path.GetFullPath("work/testMic"+Guid.NewGuid().ToString("N")):Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"DeathTrainVoice","WAV");
 if(!test&&File.Exists(config)){
 string selected=File.ReadAllText(config);
 if(Directory.Exists(selected))dir=selected;else MessageBox.Show("Выбранная папка недоступна. Записи будут сохранены в "+dir);}
 using(var f=new Studio(dir,test)){
 if(!test){f.WindowState=FormWindowState.Maximized;Application.Run(f);return;}
 f.Show();f.ClientSize=new Size(1333,746);Application.DoEvents();f.video.Restart();f.offset=1.5;f.Frame();f.offset=0;
 using(var img=new Bitmap(f.Width,f.Height)){f.DrawToBitmap(img,new Rectangle(0,0,f.Width,f.Height));img.Save("work/open.png");}
 f.library.PerformClick();if(!f.drawer.Visible||f.drawer.Left>50)throw new Exception("drawer");f.library.PerformClick();f.StartAudio(true,.5);if(!f.listeningSource||Math.Abs(f.offset-f.referenceTime/2)>.01)throw new Exception("seek");
 f.Pause();if(!f.paused)throw new Exception("pause");f.Pause();f.PlayScene();f.FinishAudio();if(f.Code!="n1")throw new Exception("scene");f.StopPlay();f.list.SelectedIndex=0;
 if(f.Code!="n0"||!f.original.Enabled)throw new Exception("Start");f.search.Text="S02_03";Application.DoEvents();
 if(f.drawer.Visible||f.wave.Bottom>f.status.Top)throw new Exception("overlap");if(f.Code!="S02_03"||f.all.Count!=545)throw new Exception("filter");
 string wav=f.PathOf(f.Code+"_T01.wav");
 using(var w=new BinaryWriter(File.Create(wav))){Mic.WavHeader(w,96000);for(int i=0;i<48000;i++)w.Write((short)(Math.Sin(i*.13)*22000*Math.Pow(Math.Sin(i*.00007),4)*Math.Sin(i*.00025)));}
 if(f.retake.Enabled)throw new Exception("Retake without audio");
 f.ShowCue();f.Choose();
 File.Copy(wav,f.PathOf("S02_03_T02.wav"));f.ShowCue();if(f.Take()!="S02_03_T01.wav")throw new Exception("best");
 f.takes.SelectedIndex=1;string prior=f.Take();f.retake.PerformClick();
 if(!f.waiting||f.retake.Enabled||f.Code!="S02_03")throw new Exception("Retake countdown");
 f.rec.PerformClick();
 if(f.waiting||f.Take()!=prior||f.takes.Items.Count!=2||!f.retake.Enabled||f.Pick(f.Code)!="S02_03_T01.wav")throw new Exception("Retake cancel");
 f.ShowCue();
 File.WriteAllText(wav+".gain","75");f.LoadWave();f.StartAudio(false,.4);if(Math.Abs(f.offset-.4)>.001||f.source.Length!=57644)throw new Exception("take seek");f.StopPlay();if(f.level!=75||f.duration!=1)throw new Exception("gain");
 f.search.Clear();f.roles.SelectedItem="Санька";f.search.Text="S02_03";f.search.Clear();
 f.Trigger();f.Trigger();if(f.waiting||f.mic!=null)throw new Exception("cancel");
 f.list.SelectedIndex=f.shown.FindIndex(a=>a[1]=="S02_03");if(f.Take()!="S02_03_T01.wav"||f.roles.Text!="Санька")throw new Exception("selection"); f.Pack(f.PathOf("test.zip"));
 using(var z=ZipFile.OpenRead(f.PathOf("test.zip")))if(z.Entries.Count!=2||z.Entries[0].Length!=96044)throw new Exception("zip");
 f.search.Clear();f.roles.SelectedIndex=0;f.search.Clear();f.list.SelectedIndex=f.shown.FindIndex(a=>a[1]=="Lsafe");if(f.preview.Count==0||f.audio.Entries.Count!=87)throw new Exception("Originals"); f.ClientSize=new Size(1356,866);f.video.Restart();f.Frame();using(var img=new Bitmap(f.Width,f.Height)){f.DrawToBitmap(img,new Rectangle(0,0,f.Width,f.Height));img.Save("work/studio.png");}
 f.ClientSize=new Size(800,620);f.expanded=false;f.Arrange();Application.DoEvents();
 if(f.rec.Width<110||f.wave.Bottom>f.status.Top||f.next.Left<f.line.Right||f.library.Right>f.screen.Left||f.screen.Right>f.more.Left||f.play.Right>f.retake.Left||f.retake.Right>f.delayButton.Left||f.line.Bottom>f.wave.Top)throw new Exception("Layout");
 foreach(var id in f.all.Where(a=>a[1].StartsWith("n")||a[1].StartsWith("L"))){f.list.SelectedIndex=f.shown.IndexOf(id);if(f.preview.Count==0||!f.original.Enabled)throw new Exception(id[1]);}
 File.WriteAllText("work/studio-test.txt",f.Code+" "+f.all.Count+" OK");
 }}}

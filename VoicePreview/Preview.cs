using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Media;
using System.Text;
using System.Text.RegularExpressions;
using System.Windows.Forms;

static class Program {
 [STAThread] static int Main(string[] args) {
  try {
   string folder=AppDomain.CurrentDomain.BaseDirectory;
   var bank=Bank.Open(folder);
   if(args.Length==1 && args[0]=="--verify"){
    var sec=bank.Rows.Sum(r=>Bank.Verify(r.Path));
    Console.WriteLine("VOICE_PREVIEW_OK files="+bank.Rows.Count+" seconds="+Math.Round(sec,2));
    return 0;
   }
   Application.EnableVisualStyles();
   Application.SetCompatibleTextRenderingDefault(false);
   Application.Run(new Preview(bank)); return 0;
  } catch(Exception e) {
   if(args.Contains("--verify")) Console.Error.WriteLine(e.Message);
   else MessageBox.Show(e.Message,"DEATH TRAIN • Озвучка");
   return 1;
  }
 }
}
sealed class Cue {
 public string Id, Role, Caption, Path;
 public override string ToString(){return Id+"   "+Role;}
}
sealed class Bank {
 public readonly List<Cue> Rows=new List<Cue>();
 static readonly Regex Id=new Regex(@"^[A-Za-z0-9_]{1,48}$",RegexOptions.CultureInvariant);
 public static Bank Open(string folder) {
  var rows=new Bank(); var seen=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
  foreach(var line in File.ReadLines(System.IO.Path.Combine(folder,"voices.tsv"),Encoding.UTF8).Skip(1)){
   var c=line.Split(new[]{'\t'},4);
   if(c.Length!=4||!Id.IsMatch(c[0])||!seen.Add(c[0]))throw new InvalidDataException("Некорректный каталог");
   string id=c[0], location=c[3];
   string runtime=System.IO.Path.Combine(folder,"..","outputs","Baikal3D","voice_pack");
   if(!Directory.Exists(runtime))runtime=System.IO.Path.Combine(folder,"..","voice_pack");
   string path;
   if(location=="local") path=System.IO.Path.Combine(folder,"audio",id+".wav");
   else if(location=="runtime") path=System.IO.Path.Combine(runtime,id+".wav");
   else if(location=="retake") path=System.IO.Path.Combine(runtime,"retakes",id+".wav");
   else throw new InvalidDataException("Неизвестный тип записи");
   rows.Rows.Add(new Cue{Id=id,Role=c[1],Caption=c[2],Path=path});
  }
  if(rows.Rows.Count!=545)throw new InvalidDataException("Ожидалось 545 реплик");
  return rows;
 }
 public static double Verify(string file) {
  using(var r=new BinaryReader(File.OpenRead(file),Encoding.ASCII)){
   if(new string(r.ReadChars(4))!="RIFF")throw new InvalidDataException(file);
   var size=r.ReadUInt32();
   if(size+8L!=r.BaseStream.Length || new string(r.ReadChars(4))!="WAVE")throw new InvalidDataException(file);
   bool format=false;
   while(r.BaseStream.Position+8<=r.BaseStream.Length){
    var id=new string(r.ReadChars(4));var length=r.ReadUInt32();
    var start=r.BaseStream.Position;var next=start+length+(length%2);
    if(next>r.BaseStream.Length)throw new InvalidDataException(file);
    if(id=="fmt " && length>=16){
      format=r.ReadUInt16()==1 && r.ReadUInt16()==1 && r.ReadUInt32()==48000 && r.ReadUInt32()==96000 && r.ReadUInt16()==2 && r.ReadUInt16()==16;
    }
    if(id=="data" && format && length>=4800 && length%2==0){
      short peak=0; for(long i=0;i<length/2;i++){int x=Math.Abs((int)r.ReadInt16()); if(x>peak)peak=(short)Math.Min(x,32767);}
      if(peak<=32||peak>=32767)throw new InvalidDataException("Тишина или перегруз: "+file);
      return length/96000.0;
    }
    r.BaseStream.Position=next;
   }
   throw new InvalidDataException(file);
  }
 }
}
sealed class Preview : Form {
 readonly Bank bank;
 readonly TextBox search=new TextBox(), caption=new TextBox();
 readonly ListBox results=new ListBox();
 readonly ComboBox roles=new ComboBox();
 readonly Label status=new Label();
 SoundPlayer player;
 public Preview(Bank b){
  bank=b;Text="DEATH TRAIN • Прослушивание 545 реплик"; MinimumSize=new Size(650,460);
  Size=new Size(880,620); StartPosition=FormStartPosition.CenterScreen; KeyPreview=true;
  var table=new TableLayoutPanel{Dock=DockStyle.Fill,RowCount=5,ColumnCount=1,Padding=new Padding(14)};
  table.RowStyles.Add(new RowStyle(SizeType.Absolute,35));table.RowStyles.Add(new RowStyle(SizeType.Absolute,33));
  table.RowStyles.Add(new RowStyle(SizeType.Percent,100));table.RowStyles.Add(new RowStyle(SizeType.Absolute,100));table.RowStyles.Add(new RowStyle(SizeType.Absolute,44));
  Controls.Add(table);
  table.Controls.Add(new Label{Text="DEATH TRAIN   /   СИНТЕТИЧЕСКИЕ ГОЛОСА  ·  545 РЕПЛИК",Dock=DockStyle.Fill,TextAlign=ContentAlignment.MiddleLeft,Font=new Font("Segoe UI",13,FontStyle.Bold)});
  var filter=new TableLayoutPanel{Dock=DockStyle.Fill,ColumnCount=2,RowCount=1};
  filter.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,57));filter.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,43));
  search.Dock=DockStyle.Fill; search.AccessibleName="Поиск по тексту, коду или роли"; filter.Controls.Add(search);
  roles.Dock=DockStyle.Fill; roles.DropDownStyle=ComboBoxStyle.DropDownList; roles.AccessibleName="Роль"; roles.Items.Add("Все роли"); foreach(var role in bank.Rows.Select(r=>r.Role).Distinct().OrderBy(r=>r))roles.Items.Add(role); roles.SelectedIndex=0;
  filter.Controls.Add(roles);table.Controls.Add(filter);
  results.Dock=DockStyle.Fill;results.IntegralHeight=false;results.AccessibleName="Реплики";table.Controls.Add(results);
  caption.ReadOnly=true;caption.Multiline=true;caption.Dock=DockStyle.Fill;caption.ScrollBars=ScrollBars.Vertical;caption.AccessibleName="Текст реплики";table.Controls.Add(caption);
  var buttons=new FlowLayoutPanel{Dock=DockStyle.Fill};
  var play=new Button{Text="Слушать (F11)",AutoSize=true};buttons.Controls.Add(play);
  var stop=new Button{Text="Стоп (Esc)",AutoSize=true};buttons.Controls.Add(stop);
  status.AutoSize=true;status.Padding=new Padding(9,7,0,0);buttons.Controls.Add(status);table.Controls.Add(buttons);
  search.TextChanged+=delegate{Filter();};roles.SelectedIndexChanged+=delegate{Filter();};
  results.SelectedIndexChanged+=delegate{var c=results.SelectedItem as Cue;caption.Text=c==null?"":c.Caption;};
  play.Click+=delegate{Play();};stop.Click+=delegate{Stop();};results.DoubleClick+=delegate{Play();};
  KeyDown+=delegate(object sender,KeyEventArgs e){if(e.KeyCode==Keys.F11){Play();e.SuppressKeyPress=true;}else if(e.KeyCode==Keys.Escape){Stop();e.SuppressKeyPress=true;}};
  FormClosing+=delegate{Stop();};Filter();
 }
 void Filter(){Stop();string q=search.Text.Trim();var role=roles.SelectedItem as string;
  var found=bank.Rows.Where(r=>(roles.SelectedIndex==0||r.Role==role) &&
   (q.Length==0||(r.Id+" "+r.Role+" "+r.Caption).IndexOf(q,StringComparison.OrdinalIgnoreCase)>=0)).ToArray();
  results.BeginUpdate();results.Items.Clear();results.Items.AddRange(found);results.EndUpdate();
  if(results.Items.Count>0)results.SelectedIndex=0; else caption.Clear();status.Text="Найдено: "+found.Length;
 }
 void Play(){
  var r=results.SelectedItem as Cue;if(r==null)return;Stop();
  try{var seconds=Bank.Verify(r.Path);player=new SoundPlayer(r.Path);player.Play();status.Text=r.Id+"   "+seconds.ToString("0.0")+" с";}
  catch(Exception e){status.Text="Не удалось открыть: "+e.Message;}
 }
 void Stop(){if(player!=null){player.Stop();player.Dispose();player=null;}status.Text="";}
}

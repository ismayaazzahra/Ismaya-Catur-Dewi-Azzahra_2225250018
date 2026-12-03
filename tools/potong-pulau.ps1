# Memotong ilustrasi pulau dari lembar gambar, menghapus latar terang,
# menambal elemen status bawaan, lalu menyimpan ke web/img/pulau-*.png
param([string]$Sumber = "$PSScriptRoot\..\aset\gambar\pulau-sumber.jpg")
$ErrorActionPreference = 'Stop'
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Collections.Generic;
public static class Pulau {
  static bool Latar(Color c){ int mx=Math.Max(c.R,Math.Max(c.G,c.B)), mn=Math.Min(c.R,Math.Min(c.G,c.B)); return mn>=222 && (mx-mn)<=34; }
  public static Bitmap Potong(Bitmap src, Rectangle r){
    var b = new Bitmap(r.Width, r.Height, PixelFormat.Format32bppArgb);
    using(var g = Graphics.FromImage(b)) g.DrawImage(src, new Rectangle(0,0,r.Width,r.Height), r, GraphicsUnit.Pixel);
    return b;
  }
  // tambal: elips berisi warna c dengan tepi memudar
  public static void Tambal(Bitmap b, int cx, int cy, int rx, int ry, Color c){
    for(int y=cy-ry; y<=cy+ry; y++) for(int x=cx-rx; x<=cx+rx; x++){
      if(x<0||y<0||x>=b.Width||y>=b.Height) continue;
      double d = Math.Pow((x-cx)/(double)rx,2)+Math.Pow((y-cy)/(double)ry,2); if(d>1) continue;
      double a = d<0.6 ? 1.0 : (1.0-(d-0.6)/0.4);
      var o = b.GetPixel(x,y); if(o.A==0) continue;
      int R=(int)(o.R*(1-a)+c.R*a), G=(int)(o.G*(1-a)+c.G*a), B=(int)(o.B*(1-a)+c.B*a);
      b.SetPixel(x,y,Color.FromArgb(o.A,R,G,B));
    }
  }
  public static void HapusLatar(Bitmap b){
    int w=b.Width,h=b.Height; var seen=new bool[w,h]; var q=new Queue<Point>();
    for(int i=0;i<w;i++){q.Enqueue(new Point(i,0));q.Enqueue(new Point(i,h-1));}
    for(int j=0;j<h;j++){q.Enqueue(new Point(0,j));q.Enqueue(new Point(w-1,j));}
    while(q.Count>0){var p=q.Dequeue(); if(p.X<0||p.Y<0||p.X>=w||p.Y>=h||seen[p.X,p.Y]) continue; seen[p.X,p.Y]=true;
      if(!Latar(b.GetPixel(p.X,p.Y))) continue; b.SetPixel(p.X,p.Y,Color.Transparent);
      q.Enqueue(new Point(p.X+1,p.Y));q.Enqueue(new Point(p.X-1,p.Y));q.Enqueue(new Point(p.X,p.Y+1));q.Enqueue(new Point(p.X,p.Y-1));}
    // buang serpihan pulau tetangga: komponen yang menyentuh tepi selain komponen terbesar
    var lab=new int[w,h]; var size=new List<int>{0}; var tepi=new List<bool>{false}; int n=0;
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){
      if(lab[x,y]!=0 || b.GetPixel(x,y).A==0) continue;
      n++; int cnt=0; bool t=false; var s=new Stack<Point>(); s.Push(new Point(x,y)); lab[x,y]=n;
      while(s.Count>0){ var p=s.Pop(); cnt++; if(p.X==0||p.Y==0||p.X==w-1||p.Y==h-1) t=true;
        foreach(var d in new[]{new Point(1,0),new Point(-1,0),new Point(0,1),new Point(0,-1)}){
          int nx=p.X+d.X, ny=p.Y+d.Y; if(nx<0||ny<0||nx>=w||ny>=h||lab[nx,ny]!=0) continue;
          if(b.GetPixel(nx,ny).A==0) continue; lab[nx,ny]=n; s.Push(new Point(nx,ny)); } }
      size.Add(cnt); tepi.Add(t);
    }
    int big=1; for(int i=1;i<=n;i++) if(size[i]>size[big]) big=i;
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ int l=lab[x,y]; if(l==0||l==big) continue;
      if(tepi[l] || size[l]<120) b.SetPixel(x,y,Color.Transparent); }
  }
  // kikis tepi putih bergerigi (sisa garis "stiker") yang bersebelahan dengan area transparan
  public static void KikisTepi(Bitmap b, int ulang){
    int w=b.Width,h=b.Height;
    for(int k=0;k<ulang;k++){
      var hapus=new List<Point>();
      for(int y=0;y<h;y++) for(int x=0;x<w;x++){
        var c=b.GetPixel(x,y); if(c.A==0) continue;
        bool tepi=false;
        for(int dy=-1;dy<=1&&!tepi;dy++) for(int dx=-1;dx<=1;dx++){ int nx=x+dx,ny=y+dy; if(nx<0||ny<0||nx>=w||ny>=h||b.GetPixel(nx,ny).A==0){ tepi=true; break; } }
        if(!tepi) continue;
        int mx=Math.Max(c.R,Math.Max(c.G,c.B)), mn=Math.Min(c.R,Math.Min(c.G,c.B));
        if(mn>=185 && (mx-mn)<=48) hapus.Add(new Point(x,y));
      }
      foreach(var p in hapus) b.SetPixel(p.X,p.Y,Color.Transparent);
    }
  }
  public static void Simpan(Bitmap b, string path, int maxW){
    double s = Math.Min(1.0, (double)maxW/b.Width); int w=(int)(b.Width*s), h=(int)(b.Height*s);
    using(var o=new Bitmap(w,h,PixelFormat.Format32bppArgb)){ using(var g=Graphics.FromImage(o)){ g.InterpolationMode=System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic; g.Clear(Color.Transparent); g.DrawImage(b,0,0,w,h);} o.Save(path,ImageFormat.Png); }
  }
}
'@
$out = Join-Path $PSScriptRoot '..\web\img'
New-Item -ItemType Directory -Force $out | Out-Null
$src = [System.Drawing.Bitmap]::FromFile((Resolve-Path $Sumber))
$daftar = @(
  @{ n='pasar';   r=@(5,85,296,352) },
  @{ n='harta';   r=@(375,8,352,262) },
  @{ n='dermaga'; r=@(385,285,362,232) },
  @{ n='hutan';   r=@(45,468,368,234) },
  @{ n='jajanan'; r=@(5,735,418,215) },
  @{ n='gudang';  r=@(440,622,307,392) }
)
foreach($d in $daftar){
  $r = New-Object System.Drawing.Rectangle $d.r[0],$d.r[1],$d.r[2],$d.r[3]
  $b = [Pulau]::Potong($src, $r)
  if($d.n -eq 'jajanan'){
    # tambal tanda centang & jalan setapak bawaan dengan warna pasir
    $pasir = $b.GetPixel(300,160)
    [Pulau]::Tambal($b, 125, 92, 32, 30, $pasir)
    $jalur = @(@(124,112),@(127,128),@(132,144),@(140,160),@(151,174),@(164,186),@(179,196),@(194,204),@(208,210),@(220,214))
    foreach($pt in $jalur){ [Pulau]::Tambal($b, $pt[0], $pt[1], 26, 20, $pasir) }
  }
  if($d.n -eq 'hutan'){
    # tambal Boxy + label "Ayo! 2" bawaan dengan warna rumput
    $rumput = $b.GetPixel(205,150)
    [Pulau]::Tambal($b, 242, 132, 44, 40, $rumput)
    [Pulau]::Tambal($b, 268, 106, 22, 17, $b.GetPixel(268,128))
  }
  [Pulau]::HapusLatar($b)
  [Pulau]::KikisTepi($b, 4)
  [Pulau]::Simpan($b, (Join-Path $out "pulau-$($d.n).png"), 440)
  $b.Dispose()
}
$src.Dispose()
Get-ChildItem $out -Filter 'pulau-*.png' | Select-Object Name, Length

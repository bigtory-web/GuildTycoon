# raw magenta-bg render -> 24x24 transparent pixel icon (dominant color per cell)
param([string]$In, [string]$Out, [int]$W = 24, [int]$H = 24, [int]$Pad = 1)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Collections.Generic;
public static class Fit {
  static bool Bg(Color c){ return c.A<128 || (c.R>170 && c.B>170 && c.G<110 && Math.Abs(c.R-c.B)<70); }
  public static void Run(string inp, string outp, int W, int H, int pad){
    using(var b=new Bitmap(inp)){
      int x0=b.Width,y0=b.Height,x1=0,y1=0;
      for(int y=0;y<b.Height;y++) for(int x=0;x<b.Width;x++) if(!Bg(b.GetPixel(x,y))){x0=Math.Min(x0,x);y0=Math.Min(y0,y);x1=Math.Max(x1,x);y1=Math.Max(y1,y);}
      double bw=x1-x0+1,bh=y1-y0+1, s=Math.Max(bw/(W-2*pad),bh/(H-2*pad));
      int ow=Math.Min(W,(int)Math.Round(bw/s)), oh=Math.Min(H,(int)Math.Round(bh/s));
      var o=new Bitmap(W,H);
      for(int j=0;j<oh;j++) for(int i=0;i<ow;i++){
        var cnt=new Dictionary<int,int>(); var sum=new Dictionary<int,long[]>(); int bg=0,n=0,best=-1,bn=0;
        for(int y=(int)(y0+(j+0.2)*bh/oh);y<y0+(j+0.8)*bh/oh;y++) for(int x=(int)(x0+(i+0.2)*bw/ow);x<x0+(i+0.8)*bw/ow;x++){
          var c=b.GetPixel(x,y); n++; if(Bg(c)){bg++;continue;}
          int k=(c.R>>5)<<6|(c.G>>5)<<3|(c.B>>5);
          if(!cnt.ContainsKey(k)){cnt[k]=0;sum[k]=new long[3];}
          cnt[k]++; sum[k][0]+=c.R;sum[k][1]+=c.G;sum[k][2]+=c.B;
          if(cnt[k]>bn){bn=cnt[k];best=k;}
        }
        if(best<0||bg*2>n) continue;
        var t=sum[best]; o.SetPixel((W-ow)/2+i,(H-oh)/2+j,Color.FromArgb((int)(t[0]/bn),(int)(t[1]/bn),(int)(t[2]/bn)));
      }
      o.Save(outp);
    }
  }
}
'@
[Fit]::Run($In, $Out, $W, $H, $Pad)

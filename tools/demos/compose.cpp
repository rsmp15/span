// Read original 4:2:0 frames in presentation order. Geometry and cue records
// come from render.py. No app frames are morphed, retimed or interpolated.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <vector>
using namespace std;
using byte_t = unsigned char;
extern "C" void ScalePlane(const byte_t*,int,int,int,byte_t*,int,int,int,int);
constexpr int W=960,H=1080; // Central column. The encoder pads both sides in the same YUV grey.
struct Picture{
 int w,h;vector<byte_t> data;
 Picture(int w,int h):w(w),h(h),data(w*h*3/2){}
 byte_t* plane(int c){return data.data()+(c==0?0:c==1?w*h:w*h*5/4);}
 void read(FILE* f){if(fread(data.data(),1,data.size(),f)!=data.size())exit(4);}
};
static int even(double n){return 2*int(round(n*.5));}
static int grey(int c,int v){return c?128:16+int(round(v*219./255));}
static void ring(Picture& pic,double cx,double cy,double r,double opacity){
 for(int c=0;c<3;++c){
  int k=c?2:1,sw=pic.w/k,sh=pic.h/k;
  auto p=pic.plane(c);
  for(int y=max(0,int((cy-r-7)/k));y<min(sh,int((cy+r+8)/k));y++)
   for(int x=max(0,int((cx-r-7)/k));x<min(sw,int((cx+r+8)/k));x++){
    double d=hypot((x+.5)*k-cx,(y+.5)*k-cy)-r;
    double fill=clamp(.5-d/k,0.,1.), edge=clamp(.5-(d-1.65)/k,0.,1.);
    double a=opacity*(.58*fill+.42*(edge-fill)+.10*(1-edge)*exp(-max(0.,d-1.65)*.55));
    auto& v=p[y*sw+x];
    v=round(v*(1-a)+grey(c,fill*255+(1-fill)*97)*a);
   }
 }
}
int main(int argc,char**argv){
 if(argc!=4)return 1;
 FILE* recipe=fopen(argv[1],"r"),*overlay=fopen(argv[2],"rb"),*mask=fopen(argv[3],"rb");
 int iw,ih,matte;
 if(!recipe||!overlay||!mask||fscanf(recipe,"%d%d%d",&iw,&ih,&matte)!=3)return 1;
 Picture bezel(1350,2760),alpha(1350,2760),source(iw,ih),base(W,H),out(W,H),layer(856,1760),coverage(856,1760),video(808,1664);
 bezel.read(overlay);alpha.read(mask);
 int previous=-1,frame,oldh=0,oldy=0,oldw=0;
 double z,shift,u,v,r,opacity;
 while(fscanf(recipe,"%d%lf%lf%lf%lf%lf%lf",&frame,&z,&shift,&u,&v,&r,&opacity)==7){
  bool refresh=(frame!=previous);
  while(previous<frame){source.read(stdin);++previous;}
  int h=even(996*z),w=even(1350.*h/2760), top=even((H-h)/2.+shift);
  int ax=even(w*1206./1350), ay=even(h*2622./2760);
  int vw=min(ax,even(double(ay)*iw/ih)), vh=min(ay,even(double(ax)*ih/iw));
  int left=even((W-w)*.5), dx=even((w-vw)*.5),dy=even((h-vh)*.5);
  if(h>1760||w>856||vw>808||vh>1664||left<0||top>=H||top+h<=0)return 3;
  bool geometry=oldh!=h||oldy!=top||oldw!=w;
  if(refresh||geometry){
   for(int c=0;c<3;c++){
    int k=c?2:1,sw=w/k,sh=h/k,bw=bezel.w/k,bh=bezel.h/k,dw=W/k,dh=H/k;
    auto dst=base.plane(c), rim=layer.plane(c), a=coverage.plane(c), decoded=video.plane(c);
    if(geometry){
     ScalePlane(bezel.plane(c),bw,bw,bh,rim,sw,sw,sh,3);
     ScalePlane(alpha.plane(c),bw,bw,bh,a,sw,sw,sh,3);
    }
    ScalePlane(source.plane(c),iw/k,iw/k,ih/k,decoded,vw/k,vw/k,vh/k,3);
    memset(dst,grey(c,244),dw*dh);
    for(int y=max(0,-top/k);y<min(sh,dh-top/k);++y){
      auto row=dst+(top/k+y)*dw+left/k;
      auto overlayRow=rim+y*sw, blend=a+y*sw;
      memset(row,grey(c,matte),sw);
      if(y>=dy/k&&y<(vh+dy)/k)memcpy(row+dx/k,decoded+(y-dy/k)*(vw/k),vw/k);
      for(int x=0;x<sw;x++){
       int m=blend[x];
       row[x]=(row[x]*(255-m)+overlayRow[x]*m+127)/255;
      }
    }
   }
   oldh=h;oldw=w;oldy=top;
  }
  Picture* display=&base;
  if(opacity>.001){
    out.data=base.data;
    ring(out,left+dx+u*vw,top+dy+v*vh,r*vw,opacity);
    display=&out;
  }
  if(fwrite(display->data.data(),1,display->data.size(),stdout)!=display->data.size())return 5;
 }
}

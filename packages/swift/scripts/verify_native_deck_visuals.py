#!/usr/bin/env python3
"""Gate real native default swipe deck screenshot for lower-card label bleed."""
import argparse,json,struct,subprocess
from pathlib import Path

def main():
    p=argparse.ArgumentParser()
    p.add_argument("screenshots",type=Path)
    p.add_argument("--report",type=Path,required=True)
    args=p.parse_args()
    rows=json.loads((args.screenshots/"manifest.json").read_text())
    attachments={a["suggestedHumanReadableName"].split("_0_")[0]:args.screenshots/a["exportedFileName"]
                 for g in rows for a in g["attachments"] if a["exportedFileName"].endswith(".png")}
    report={}
    for state in ("deck-liked","deck-passed","deck-restored"):
        path=attachments["Span-beui-"+state]
        w,h=struct.unpack(">II",path.read_bytes()[16:24])
        rgb=subprocess.check_output(["ffmpeg","-hide_banner","-loglevel","error","-i",str(path),
                                     "-frames:v","1","-pix_fmt","rgb24","-f","rawvideo","-"])
        assert len(rgb)==w*h*3
        points=[]
        for y in range(round(1370*h/2622),round(1660*h/2622)):
            for x in range(round(350*w/1206),round(850*w/1206)):
                start=3*(y*w+x)
                if max(rgb[start:start+3])<100:points.append((x*1206/w,y*2622/h))
        lo=min((y for x,y in points),default=0)
        hi=max((y for x,y in points),default=0)
        lower=sum(y>=1560 for x,y in points)
        # Actual single native front label has one line of 28pt glyphs.
        # Lower card text must not remain visible through the front surface.
        report[state]={"darkTextPixels":len(points),"inkHeightReferencePx":hi-lo,
                       "firstInkY":lo,"lastInkY":hi,"lowerInkPixels":lower,
                       "pass":len(points)>900 and hi-lo<=85 and lower<120}
    args.report.write_text(json.dumps(report,indent=2)+"\n")
    print(json.dumps(report,indent=2))
    if not all(v["pass"] for v in report.values()):
        raise RuntimeError("Actual default deck labels bleed through front native card")
if __name__=="__main__":main()

#!/usr/bin/env python3
"""Gate actual settled native variant screenshot pixels, never source renders."""
import argparse
import json
from pathlib import Path
import struct
import subprocess

def main():
    p=argparse.ArgumentParser()
    p.add_argument("screenshots",type=Path)
    p.add_argument("--report",type=Path,required=True)
    args=p.parse_args()
    manifest=json.loads((args.screenshots/"manifest.json").read_text())
    attachments={a["suggestedHumanReadableName"].split("_0_")[0]:args.screenshots/a["exportedFileName"]
                 for group in manifest for a in group["attachments"]
                 if a["exportedFileName"].endswith(".png")}
    def image(name):
        path=attachments[name]
        w,h=struct.unpack(">II",path.read_bytes()[16:24])
        data=subprocess.check_output(["ffmpeg","-hide_banner","-loglevel","error","-i",str(path),
                                      "-frames:v","1","-pix_fmt","rgb24","-f","rawvideo","-"])
        if len(data)!=w*h*3:raise RuntimeError("Invalid actual screenshot")
        return w,h,data
    def pixels(im,bounds,predicate):
        w,h,data=im
        x0,y0,x1,y1=[round(v*(w/1206 if i%2==0 else h/2622)) for i,v in enumerate(bounds)]
        result=[]
        for y in range(y0,y1):
            for x in range(x0,x1):
                start=3*(y*w+x)
                if predicate(*data[start:start+3]):
                    result.append((x*1206/w,y*2622/h))
        return result
    def ink(r,g,b):return max(r,g,b)-min(r,g,b)<45 and max(r,g,b)<188
    def blue(r,g,b):return b>r+40 and b>g+12 and r<170
    def color(target):return lambda r,g,b:sum(abs(x-y) for x,y in zip((r,g,b),target))<=6
    def glyph(im,bounds):
        pts=pixels(im,bounds,blue)
        if not pts:return {"count":0,"width":0,"height":0,"diagonal":0}
        x0,x1=min(x for x,y in pts),max(x for x,y in pts)
        y0,y1=min(y for x,y in pts),max(y for x,y in pts)
        cx,cy=(x0+x1)/2,(y0+y1)/2
        return {"count":len(pts),"width":x1-x0,"height":y1-y0,
                "diagonal":sum(abs(x-cx)>5 and abs(y-cy)>5 for x,y in pts)}
    answer=(170,885,980,1190)
    source=image("accordion-Surface variant")
    entry=image("accordion-Custom entering animation")
    reference_ink=len(pixels(source,answer,ink))
    rendered_ink=len(pixels(entry,answer,ink))
    custom=image("accordion-Custom indicator")
    depth=image("accordion-depth")
    minus=glyph(custom,(1010,770,1160,870))
    plus=glyph(custom,(1010,1210,1160,1380))
    cross=glyph(depth,(1010,1040,1160,1180))
    checked=image("checkbox-custom-checked")
    unchecked=image("checkbox-custom-unchecked")
    yellow=(480,730,720,1080)
    checked_blue=len(pixels(checked,yellow,blue));unchecked_blue=len(pixels(unchecked,yellow,blue))
    sun=(480,1380,720,1570)
    checked_light=len(pixels(checked,sun,color((226,232,240))))
    unchecked_dark=len(pixels(unchecked,sun,color((30,41,59))))
    checks={
      "customEntryTextVisible":reference_ink>10000 and rendered_ink>0.5*reference_ink,
      "expandedMinusVisible":minus["width"]>=20 and minus["height"]<=10 and minus["count"]>30,
      "collapsedPlusVisible":plus["width"]>=20 and plus["height"]>=20,
      "expandedDepthCrossVisible":cross["width"]>=20 and cross["height"]>=20 and cross["diagonal"]>20,
      "checkedYellowStrokeVisible":checked_blue>150,
      "uncheckedYellowStrokeAbsent":unchecked_blue<30,
      "checkedSunLightSurfaceVisible":checked_light>8000,
      "uncheckedMoonDarkSurfaceVisible":unchecked_dark>8000
    }
    report={"fixture":"actual iPhone light variant settled screenshots","referenceAnswerInk":reference_ink,
            "customEntryInk":rendered_ink,"minus":minus,"plus":plus,"cross":cross,
            "checkedYellowBluePixels":checked_blue,"uncheckedYellowBluePixels":unchecked_blue,
            "checkedSunLightPixels":checked_light,"uncheckedMoonDarkPixels":unchecked_dark,"checks":checks}
    args.report.write_text(json.dumps(report,indent=2)+"\n")
    print(json.dumps(report,indent=2))
    if not all(checks.values()):raise RuntimeError("Actual native variant visual endpoint defect")
if __name__=="__main__":main()

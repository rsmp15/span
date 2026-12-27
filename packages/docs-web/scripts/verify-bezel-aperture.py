"""Verify the exact owner PNG and clipping-only aperture mask; no source image modification."""
import hashlib
from pathlib import Path
from PIL import Image,ImageDraw,ImageChops
root=Path(__file__).resolve().parents[1]/"public"/"frames"
source=root/"user-iphone-bezel.png";mask=root/"user-iphone-screen-mask.png"
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
assert sha(source)=="58e2ab0318adbf6dc5bed2e234383ed2bb2fa257ce0c93cea20a86c595fb5f16"
assert sha(mask)=="19f2eed3f12574b80909e2d9eff22db453af58085aa5a09d9053eee832e4b4d7"
owner=Image.open(source);assert owner.size==(1350,2760) and owner.mode=="RGBA"
threshold=owner.getchannel("A").point([255 if n<255 else 0 for n in range(256)])
ImageDraw.floodfill(threshold,(675,1380),128)
interior=threshold.point([255 if n==128 else 0 for n in range(256)])
assert interior.getbbox()==(72,69,1278,2691) and interior.histogram()[255]==3103375
# One-pixel orthogonal opaque underdraw; original bezel's own alpha controls the antialiased edge.
dilated=interior.copy()
for dx,dy in [(1,0),(-1,0),(0,1),(0,-1)]:dilated=ImageChops.lighter(dilated,ImageChops.offset(interior,dx,dy))
expected=dilated.crop((72,69,1278,2691));actual=Image.open(mask)
assert actual.size==(1206,2622) and actual.mode=="RGBA" and ImageChops.difference(actual.getchannel("A"),expected).getbbox() is None
assert expected.histogram()[255]==3105144
print("PASS exact owner connected aperture geometry 72,69,1206,2622; original PNG unchanged, mask excludes exterior and original hardware island")

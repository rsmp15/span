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

# The hardware island is a disconnected non-transparent source component wholly inside the exact aperture.
positive=owner.getchannel("A").point([255 if n>0 else 0 for n in range(256)])
ImageDraw.floodfill(positive,(675,180),128)
island=positive.point([255 if n==128 else 0 for n in range(256)])
assert island.getbbox()==(533,111,817,221) and island.histogram()[255]==28403
filled=ImageChops.lighter(interior,island)
assert filled.getbbox()==interior.getbbox() and filled.histogram()[255]-interior.histogram()[255]==27674
def underdraw(image):
    out=image.copy()
    for dx,dy in [(1,0),(-1,0),(0,1),(0,-1)]:
        out=ImageChops.lighter(out,ImageChops.offset(image,dx,dy))
    return out
native_screen=root/"user-iphone-native-island-screen-mask.png"
rim=root/"user-iphone-hardware-rim-mask.png"
assert sha(native_screen)=="8b26cf00bb17bc44b55b72195942ce500d7a2489c0ada2873daa0254dcc22303"
assert sha(rim)=="8e3ada20715a3880b5b2235a06a259e11c782e7d740797c92291458d12b69a14"
native_expected=underdraw(filled).crop((72,69,1278,2691))
assert ImageChops.difference(Image.open(native_screen).getchannel("A"),native_expected).getbbox() is None
removed=underdraw(island)
# Every original nontransparent pixel outside precisely the disconnected island stays available.
original_nontransparent=owner.getchannel("A").point([255 if n>0 else 0 for n in range(256)])
other_hardware=ImageChops.subtract(original_nontransparent,island)
assert ImageChops.multiply(removed,other_hardware).getbbox() is None
rim_expected=ImageChops.invert(removed)
assert ImageChops.difference(Image.open(rim).getchannel("A"),rim_expected).getbbox() is None
print("PASS native-island reveal fills only original disconnected hardware island hole; rim mask never suppresses any other original nontransparent hardware pixel")

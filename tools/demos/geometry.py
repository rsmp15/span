"""Record the camera motion of each web export so only its exterior can change theme."""
import json, math, sys
from pathlib import Path
root = Path(__file__).resolve().parents[2]
dest = root/'packages/docs-web/src/film-geometry.json'
work = Path(sys.argv[1])
def even(x):
    return int(math.copysign(2*math.floor(abs(x)/2+.5),x))
def box(zoom,shift):
    h = even(996*zoom)
    return even(1350*h/2760), h, even((1080-h)/2+shift)
tracks = {}
checked = 0
for path in sorted((work/'recipes').glob('*/*.txt')):
    rows=path.read_text().splitlines()[1:]
    name=path.relative_to(work/'recipes').with_suffix('.mp4').as_posix()
    z,dy = map(float,rows[108].split()[1:3])
    tracks[name]=[len(rows),z,dy]
    for i,row in enumerate(rows):
        a = max(0,min(1,(i-60)/48,(len(rows)-1-i)/48))
        ease = 1-(1-a)**3
        assert box(1+(z-1)*ease,dy*ease)==box(*map(float,row.split()[1:3])),(name,i)
        checked+=1
if '--write' in sys.argv:
    assert set(tracks)==set(json.loads((root/'tools/demos/cues.json').read_text()))
    dest.write_text(json.dumps(tracks,indent=1)+'\n')
else:
    ref=json.loads(dest.read_text())
    assert tracks and all(ref[k]==v for k,v in tracks.items())
print('Verified the original camera position for',checked,'frames in',len(tracks),'videos')

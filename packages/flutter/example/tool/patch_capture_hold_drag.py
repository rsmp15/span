"""Capture-only native SDK helper extension: actual stationary long-press then real MotionEvent moves."""
import pathlib,sys
path=pathlib.Path(sys.argv[1]);s=path.read_text()
old='||"vertical-drag".equals(action)) {'
assert s.count(old)==1
s=s.replace(old,'||"vertical-drag".equals(action)||"hold-drag".equals(action)) {')
old='if("drag".equals(gesture)||"vertical-drag".equals(gesture)) {'
assert s.count(old)==1
s=s.replace(old,'if("drag".equals(gesture)||"vertical-drag".equals(gesture)||"hold-drag".equals(gesture)) {')
old='int count=Math.max(4,duration/16);'
assert s.count(old)==1
s=s.replace(old,'int hold="hold-drag".equals(gesture)?Integer.parseInt(args.getString("hold_ms","450")):0;\n      if(hold<0||hold>=duration-60)throw new IllegalArgumentException("Invalid stationary hold duration");\n      int count=Math.max(4,(duration-hold)/16);')
old='long target=down+Math.round((duration-8)*(i/(float)count));'
assert s.count(old)==1
s=s.replace(old,'long target=down+hold+Math.round((duration-hold-8)*(i/(float)count));')
path.write_text(s)

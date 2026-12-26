// Parse the WebP RIFF container including actual animation frame durations.
import assert from "node:assert/strict";
export function verifyThumbnail(buffer,animated){
  assert.equal(buffer.toString("ascii",0,4),"RIFF");
  assert.equal(buffer.toString("ascii",8,12),"WEBP");
  assert.equal(buffer.readUInt32LE(4)+8,buffer.length);
  let width=0,height=0,frames=0,durationMs=0,animFlag=false,hasAnim=false;
  for(let offset=12;offset+8<=buffer.length;){
    const tag=buffer.toString("ascii",offset,offset+4),size=buffer.readUInt32LE(offset+4),start=offset+8,end=start+size;
    assert.ok(end<=buffer.length,"Truncated WebP chunk");
    if(tag==="VP8X"){assert.ok(size>=10);animFlag=Boolean(buffer[start]&2);width=1+buffer.readUIntLE(start+4,3);height=1+buffer.readUIntLE(start+7,3);}
    if(tag==="VP8 "&&!width){assert.ok(size>=10);assert.equal(buffer.readUIntLE(start+3,3),0x2a019d);width=buffer.readUInt16LE(start+6)&0x3fff;height=buffer.readUInt16LE(start+8)&0x3fff;}
    if(tag==="VP8L"&&!width){assert.ok(size>=5&&buffer[start]===0x2f);const bits=buffer.readUInt32LE(start+1);width=1+(bits&0x3fff);height=1+((bits>>>14)&0x3fff);}
    if(tag==="ANIM"){assert.ok(size>=6);hasAnim=true;}
    if(tag==="ANMF"){assert.ok(size>=16);frames++;durationMs+=buffer.readUIntLE(start+12,3);}
    offset=end+(size%2);
  }
  assert.ok(width>0&&height>0,"Missing dimensions");
  assert.ok(animated?animFlag&&hasAnim&&frames>=2:!animFlag&&!frames,"Incorrect WebP animation format");
  return {width,height,frames,durationMs};
}

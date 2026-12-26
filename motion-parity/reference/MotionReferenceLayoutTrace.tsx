// Capture-only geometry trace. Real pinned HeroUI components and Reanimated
// native UI-thread measure() calls. No replacement animation or synthesized
// frame/video; actual native layout measurements are a separate evidence mode.
import React,{useState} from 'react';
import {Text,View,StatusBar,Pressable} from 'react-native';
import {registerRootComponent} from 'expo';
import {GestureHandlerRootView} from 'react-native-gesture-handler';
import {HeroUINativeProvider,Accordion,Checkbox} from 'heroui-native';
import {Uniwind} from 'uniwind';
import Animated,{measure,useAnimatedRef,useFrameCallback,useSharedValue} from 'react-native-reanimated';
import './global.css';
Uniwind.setTheme('light');
type Row=[number,number|null,number,number,number,number,number|null,number|null,number|null,number|null];
function MotionReferenceTrace(){
 const [checked,setChecked]=useState(false);
 const [status,setStatus]=useState('idle');
 const [chunks,setChunks]=useState<string[]>([]);
 const [captureId,setCaptureId]=useState(0);
 const active=useSharedValue(false);
 const rows=useSharedValue<Row[]>([]);
 const skipped=useSharedValue(0);
 const itemRef=useAnimatedRef<any>();
 const triggerRef=useAnimatedRef<any>();
 const followerRef=useAnimatedRef<any>();
 useFrameCallback(frame=>{
   if(!active.get())return;
   if(rows.get().length>=900){active.set(false);return;}
   const f=measure(followerRef), item=measure(itemRef), trigger=measure(triggerRef);
   if(!f){skipped.set(skipped.get()+1);return;}
   const row:Row=[frame.timestamp,frame.timeSincePreviousFrame??null,f.pageX,f.pageY,f.width,f.height,
     item?.pageY??null,item?.height??null,trigger?.pageY??null,trigger?.height??null];
   // Only native measurement values; one bounded collection on UI runtime.
   rows.modify(v=>{v.push(row);return v;},true);
 });
 const arm=()=>{
   active.set(false);rows.set([]);skipped.set(0);setChunks([]);setCaptureId(n=>n+1);
   active.set(true);setStatus('armed');
 };
 const dump=()=>{
   active.set(false);
   const actual=rows.get();const lost=skipped.get();
   const result:string[]=[];
   for(let i=0;i<actual.length;i+=12){
     const part=JSON.stringify(actual.slice(i,i+12));result.push(part);
     console.log('SPAN_NATIVE_GEOMETRY_TRACE '+captureId+' '+Math.floor(i/12)+' '+part);
   }
   setChunks(result);setStatus('exported '+captureId+' '+actual.length+' '+lost+' '+result.length);
 };
 return <GestureHandlerRootView style={{flex:1}}>
  <HeroUINativeProvider config={{devInfo:{stylingPrinciples:false}}}>
   <StatusBar barStyle="dark-content"/>
   <View style={{flex:1,backgroundColor:'#fff',paddingHorizontal:20,paddingTop:90}}>
    <Text style={{color:'#111',fontSize:18,marginBottom:12}}>Accordion · normal motion</Text>
    <Accordion className="w-full">
     <Accordion.Item ref={itemRef} value="one" collapsable={false}>
      <Accordion.Trigger ref={triggerRef} accessibilityLabel="motion accordion" collapsable={false}>
       <Text style={{flex:1,fontSize:16,color:'#111'}}>Motion probe</Text><Accordion.Indicator/>
      </Accordion.Trigger>
      <Accordion.Content>
       <View accessible accessibilityLabel="motion content visible" style={{height:96,backgroundColor:'#d600a6',borderRadius:0}}/>
      </Accordion.Content>
     </Accordion.Item>
     <Accordion.Item value="two">
      <Accordion.Trigger accessibilityLabel="motion follower">
       <Animated.View ref={followerRef} collapsable={false} style={{width:24,height:12,backgroundColor:'#00a050',marginRight:8}}/>
       <Text style={{flex:1,fontSize:16,color:'#111'}}>Follower</Text><Accordion.Indicator/>
      </Accordion.Trigger>
      <Accordion.Content><Text>Second item</Text></Accordion.Content>
     </Accordion.Item>
    </Accordion>
    <View style={{position:'absolute',left:20,right:20,bottom:130}}>
     <Text style={{fontSize:18,color:'#111',marginBottom:20}}>Checkbox · normal motion</Text>
     <Checkbox accessibilityLabel="motion checkbox" isSelected={checked} onSelectedChange={setChecked}/>
    </View>
    {/* Capture-only controls below all measured component regions. */}
    <View style={{position:'absolute',right:8,bottom:8,width:130,gap:4}}>
     <Text accessibilityLabel={'trace status: '+status} style={{fontSize:10,color:'#111'}}>{status}</Text>
     <View style={{flexDirection:'row',gap:4}}>
      <Pressable accessibilityLabel="trace arm" onPress={arm} style={{backgroundColor:'#eee',padding:6}}><Text>Arm</Text></Pressable>
      <Pressable accessibilityLabel="trace export" onPress={dump} style={{backgroundColor:'#eee',padding:6}}><Text>Export</Text></Pressable>
     </View>
    </View>
    {chunks.map((part,index)=><View key={index} accessible importantForAccessibility="yes"
      accessibilityLabel={'trace chunk '+captureId+' '+index+': '+part}
      style={{position:'absolute',right:0,bottom:8+index*2,width:2,height:2,opacity:0.02,backgroundColor:'#fff'}}/>)}
   </View>
  </HeroUINativeProvider>
 </GestureHandlerRootView>;
}
registerRootComponent(MotionReferenceTrace);

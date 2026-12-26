// Original measurement harness. The widgets are the pinned upstream HeroUI
// Native components, imported through the upstream example's Babel alias.
// No custom implementation of their animation is used.
import React, {useState,useEffect} from 'react';
import {Text, View, StatusBar, Platform, Pressable} from 'react-native';
import {registerRootComponent} from 'expo';
import {GestureHandlerRootView} from 'react-native-gesture-handler';
import {HeroUINativeProvider, Accordion, Checkbox} from 'heroui-native';
import {Uniwind} from 'uniwind';
import Animated,{useSharedValue,useAnimatedStyle,useFrameCallback} from 'react-native-reanimated';
import './global.css';

Uniwind.setTheme('light');

// Internal sample-density witness only. Four binary cells visibly change
// every UI-frame in the bottom-right corner outside all measured regions.
// No update to the React component subtree, and no generated motion frames.
function CadenceWitness() {
  const phase=useSharedValue(0);
  const [active,setActive]=useState(Platform.OS!=='android');
  const ticker=useFrameCallback(()=>{phase.value=(phase.value+1)%16;},false);
  useEffect(()=>{
    ticker.setActive(active);
    if(!active)phase.value=0;
    return ()=>ticker.setActive(false);
  },[active,phase,ticker]);
  const a=useAnimatedStyle(()=>({backgroundColor:phase.value&1?'#000':'#fff'}));
  const b=useAnimatedStyle(()=>({backgroundColor:phase.value&2?'#000':'#fff'}));
  const c=useAnimatedStyle(()=>({backgroundColor:phase.value&4?'#000':'#fff'}));
  const d=useAnimatedStyle(()=>({backgroundColor:phase.value&8?'#000':'#fff'}));
  const cell={width:4,height:4};
  const witness=<View pointerEvents="none" accessible={false} importantForAccessibility="no-hide-descendants"
      accessibilityElementsHidden style={{width:8,height:8,flexDirection:'row',flexWrap:'wrap'}}>
    <Animated.View style={[cell,a]}/><Animated.View style={[cell,b]}/>
    <Animated.View style={[cell,c]}/><Animated.View style={[cell,d]}/>
  </View>;
  if(Platform.OS==='android'){
    // The Android native accessibility hierarchy may not become idle while
    // the witness is continuously redrawn. A capture-fixture-only control
    // toggles it before recording and after recorder completion.
    return <Pressable accessibilityLabel="cadence witness control" accessibilityState={{selected:active}}
      onPress={()=>setActive(v=>!v)}
      style={{position:'absolute',right:8,bottom:40,width:24,height:24,alignItems:'center',justifyContent:'center'}}>
      {witness}
    </Pressable>;
  }
  return <View pointerEvents="none" accessible={false} importantForAccessibility="no-hide-descendants"
    accessibilityElementsHidden style={{position:'absolute',right:8,bottom:8,width:8,height:8}}>
    {witness}
  </View>;
}
function MotionReference() {
  const [checked, setChecked] = useState(false);
  return (
    <GestureHandlerRootView style={{flex:1}}>
      <HeroUINativeProvider config={{devInfo:{stylingPrinciples:false}}}>
        <StatusBar barStyle="dark-content" />
        <View style={{flex:1,backgroundColor:'#fff',paddingHorizontal:20,paddingTop:90}}>
          <Text style={{color:'#111',fontSize:18,marginBottom:12}}>Accordion · normal motion</Text>
          <Accordion className="w-full">
            <Accordion.Item value="one">
              <Accordion.Trigger accessibilityLabel="motion accordion">
                <Text style={{flex:1,fontSize:16,color:'#111'}}>Motion probe</Text>
                <Accordion.Indicator />
              </Accordion.Trigger>
              <Accordion.Content>
                {/* Probe tile changes only content pixels, not component animation. */}
                <View accessible accessibilityLabel="motion content visible" style={{height:96,backgroundColor:'#d600a6',borderRadius:0}} />
              </Accordion.Content>
            </Accordion.Item>
            <Accordion.Item value="two">
              <Accordion.Trigger accessibilityLabel="motion follower">
                <View style={{width:24,height:12,backgroundColor:'#00a050',marginRight:8}} />
                <Text style={{flex:1,fontSize:16,color:'#111'}}>Follower</Text>
                <Accordion.Indicator />
              </Accordion.Trigger>
              <Accordion.Content><Text>Second item</Text></Accordion.Content>
            </Accordion.Item>
          </Accordion>
          <View style={{position:'absolute',left:20,right:20,bottom:130}}>
            <Text style={{fontSize:18,color:'#111',marginBottom:20}}>Checkbox · normal motion</Text>
            <Checkbox accessibilityLabel="motion checkbox" accessibilityValue={{text:checked ? "selected" : "unselected"}} isSelected={checked}
              onSelectedChange={setChecked} />
          </View>
          <CadenceWitness/>
        </View>
      </HeroUINativeProvider>
    </GestureHandlerRootView>
  );
}
registerRootComponent(MotionReference);

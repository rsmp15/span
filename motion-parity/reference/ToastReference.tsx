// Actual pinned HeroUI Native Toast provider/stack, no rewritten animation.
// Persistent source option used only for manual stack/dismiss gesture cases.
import React,{useState} from 'react';
import {View,Text,StatusBar} from 'react-native';
import {registerRootComponent} from 'expo';
import {GestureHandlerRootView} from 'react-native-gesture-handler';
import {SafeAreaProvider,initialWindowMetrics} from 'react-native-safe-area-context';
import {HeroUINativeProvider,Button,useToast} from 'heroui-native';
import {Uniwind} from 'uniwind';
import './global.css';
Uniwind.setTheme('light');
function ToastFixture(){
 const {toast}=useToast();
 const [active,setActive]=useState<string[]>([]);
 const [events,setEvents]=useState<string[]>([]);
 function show(name:string,timed:boolean=false){
  const id=name.toLowerCase();
  toast.show({
   id,variant:'default',placement:'top',label:name+' notification',description:'Saved for later',
   actionLabel:'Dismiss '+id,onActionPress:({hide})=>hide(id),
   ...(timed?{}:{duration:'persistent' as const}),
   onShow:()=>{setActive(old=>old.includes(name)?old:[...old,name]);setEvents(old=>[...old,'Shown '+name]);},
   onHide:()=>{setActive(old=>old.filter(x=>x!==name));setEvents(old=>[...old,'Hidden '+name]);},
  });
 }
 return <View style={{flex:1,backgroundColor:'#fff',paddingHorizontal:20,justifyContent:'center',gap:12}}>
   <Text style={{fontSize:18,color:'#111'}}>Toast</Text>
   <Text accessibilityLabel={'Toast stack: '+(active.length?active.join(','):'Empty')} style={{fontSize:14,color:'#111'}}>{active.length?active.join(','):'Empty'}</Text>
   <Button accessibilityLabel="Show first toast" onPress={()=>show('First')}>Show first toast</Button>
   <Button accessibilityLabel="Show second toast" onPress={()=>show('Second')}>Show second toast</Button>
   <Button accessibilityLabel="Show third toast" onPress={()=>show('Third')}>Show third toast</Button>
   <Button accessibilityLabel="Show timed toast" onPress={()=>show('Timed',true)}>Show timed toast</Button>
   <Text accessibilityLabel={'Toast events: '+events.join(',')} style={{fontSize:11,color:'#111'}}>{events.join(', ')}</Text>
 </View>;
}
function App(){
 return <GestureHandlerRootView style={{flex:1}}>
  <SafeAreaProvider initialMetrics={initialWindowMetrics}>
   <HeroUINativeProvider config={{devInfo:{stylingPrinciples:false}}}><StatusBar barStyle="dark-content"/><ToastFixture/></HeroUINativeProvider>
  </SafeAreaProvider>
 </GestureHandlerRootView>;
}
registerRootComponent(App);

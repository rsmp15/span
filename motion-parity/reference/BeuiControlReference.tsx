// Actual MIT source controls, independent from HeroUI similarly named controls.
import React,{useState} from 'react';
import {View,Text,StatusBar,Pressable,ScrollView} from 'react-native';
import {registerRootComponent} from 'expo';
import {GestureHandlerRootView} from 'react-native-gesture-handler';
import {Uniwind} from 'uniwind';
import Svg,{Path} from 'react-native-svg';
import {RadioGroup,RadioGroupItem} from '../src/components/radio';
import {Switch} from '../src/components/switch';
import {RangeSlider} from '../src/components/range-slider';
import {Tabs,TabsList,TabsTrigger,TabsContent} from '../src/components/tabs';
import './global.css';
Uniwind.setTheme('light');
const families=['radio','switch','range-slider','tabs'];
function Controls({family}:{family:string}){
 const [radio,setRadio]=useState('a'),[checked,setChecked]=useState(false),[value,setValue]=useState(25),[tab,setTab]=useState('short');
 const status=family==='radio'?'Radio state: '+radio.toUpperCase():family==='switch'?'Switch state: '+(checked?'On':'Off'):
  family==='range-slider'?'Slider state: '+Math.round(value):'Tabs state: '+(tab==='short'?'Short':'Longer tab');
 return <View style={{gap:16,alignItems:'flex-start',width:'100%'}}>
  <Text style={{fontSize:18,fontWeight:'600',color:'#111'}}>{status}</Text>
  {family==='radio'?<RadioGroup value={radio} onValueChange={setRadio}>
    <RadioGroupItem value="a" label="Option A"/>
    <RadioGroupItem value="b" label="Option B"/>
    <RadioGroupItem value="c" label="Unavailable" disabled/>
   </RadioGroup>:family==='switch'?<Switch checked={checked} onCheckedChange={setChecked} label="Enable notifications"/>
   :family==='range-slider'?<RangeSlider value={value} onValueChange={setValue} step={5} accessibilityLabel="Volume" formatValueText={v=>Math.round(v)+'%'}/>
   :<Tabs value={tab} onValueChange={setTab}>
     <TabsList><TabsTrigger value="short">Short</TabsTrigger><TabsTrigger value="long">Longer tab</TabsTrigger></TabsList>
     <TabsContent value="short"><Text style={{fontSize:14,color:'#111'}}>Short content</Text></TabsContent>
     <TabsContent value="long"><Text style={{fontSize:14,color:'#111'}}>Longer content</Text></TabsContent>
    </Tabs>}
 </View>;
}
function App(){
 const [index,setIndex]=useState(0);
 return <GestureHandlerRootView style={{flex:1}}>
  <StatusBar barStyle="dark-content"/>
  <View style={{flex:1,backgroundColor:'#fcfcfc',paddingTop:52}}>
   <View style={{height:56,paddingLeft:16,flexDirection:'row',alignItems:'center',justifyContent:'space-between'}}>
    <Text style={{fontSize:22,color:'#111'}}>motion-{families[index]}</Text>
    <Pressable accessibilityRole="button" accessibilityLabel="Next control demo" style={{width:48,height:48,alignItems:'center',justifyContent:'center'}} onPress={()=>setIndex(i=>(i+1)%families.length)}>
      <Svg width={24} height={24} viewBox="0 0 24 24"><Path d="M5 12h14m-6-6 6 6-6 6" fill="none" stroke="#111" strokeWidth={2}/></Svg>
    </Pressable>
   </View>
   <ScrollView contentContainerStyle={{padding:20}}><Controls key={index} family={families[index]!}/></ScrollView>
  </View>
 </GestureHandlerRootView>;
}
registerRootComponent(App);

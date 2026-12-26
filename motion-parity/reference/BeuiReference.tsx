// Original measurement fixture wrapping the actual public MIT beUI Native
// widgets from the pinned example workspace. No custom animation substitution.
import React,{useState} from 'react';
import {View,Text,StatusBar} from 'react-native';
import {registerRootComponent} from 'expo';
import {GestureHandlerRootView} from 'react-native-gesture-handler';
import {Uniwind} from 'uniwind';
import {Checkbox} from '../src/components/checkbox';
import {BouncyAccordion} from '../src/components/bouncy-accordion';
import {AddToCart} from '../src/components/add-to-cart';
import './global.css';
Uniwind.setTheme('light');

function Section({title,state,children}:{title:string,state:string,children:React.ReactNode}){
  return <View style={{gap:8}}>
    <View style={{flexDirection:'row',alignItems:'center',justifyContent:'space-between'}}>
      <Text style={{fontSize:18,color:'#111'}}>{title}</Text>
      <Text style={{fontSize:14,color:'#111'}} accessibilityLabel={title+' state: '+state}>{state}</Text>
    </View>
    {children}
  </View>;
}
function BeuiReference(){
  const [checked,setChecked]=useState(false);
  const [opened,setOpened]=useState<string|null>(null);
  const [quantity,setQuantity]=useState(0);
  return <GestureHandlerRootView style={{flex:1}}>
    <StatusBar barStyle="dark-content"/>
    <View style={{flex:1,backgroundColor:'#fff',paddingTop:90,paddingHorizontal:20,gap:24}}>
      <Section title="Checkbox" state={checked?'Selected':'Unselected'}>
        <Checkbox label="Accept" accessibilityLabel="motion beui checkbox" checked={checked} onCheckedChange={setChecked}/>
      </Section>
      <Section title="Accordion" state={opened==='probe'?'Expanded':'Collapsed'}>
        <BouncyAccordion value={opened} onValueChange={setOpened} items={[
          {id:'probe',title:'Motion accordion probe',description:<View style={{height:96,backgroundColor:'#d600a6'}}/>},
          {id:'follower',title:'Motion follower',description:'Follower content'},
        ]}/>
      </Section>
      <Section title="Cart" state={String(quantity)}>
        <AddToCart quantity={quantity} onQuantityChange={setQuantity}/>
      </Section>
    </View>
  </GestureHandlerRootView>;
}
registerRootComponent(BeuiReference);

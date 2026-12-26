// Original measurement harness. The widgets are the pinned upstream HeroUI
// Native components, imported through the upstream example's Babel alias.
// No custom implementation of their animation is used.
import React, {useState} from 'react';
import {Text, View, StatusBar} from 'react-native';
import {registerRootComponent} from 'expo';
import {GestureHandlerRootView} from 'react-native-gesture-handler';
import {HeroUINativeProvider, Accordion, Checkbox} from 'heroui-native';
import {Uniwind} from 'uniwind';
import './global.css';

Uniwind.setTheme('light');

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
        </View>
      </HeroUINativeProvider>
    </GestureHandlerRootView>
  );
}
registerRootComponent(MotionReference);

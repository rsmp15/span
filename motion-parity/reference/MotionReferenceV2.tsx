// Original deterministic measurement fixture, using real pinned HeroUI
// Native controls. No replacement of their native animation or gestures.
import React, {useState} from 'react';
import {Text, View, StatusBar} from 'react-native';
import {registerRootComponent} from 'expo';
import {GestureHandlerRootView} from 'react-native-gesture-handler';
import {SafeAreaProvider,initialWindowMetrics} from 'react-native-safe-area-context';
import {HeroUINativeProvider, Button, Switch, Slider, Tabs, Select} from 'heroui-native';
import {Uniwind} from 'uniwind';
import './global.css';

Uniwind.setTheme('light');
const one={value:'one',label:'One'};
const two={value:'two',label:'Two'};

function Section({title,state,children}:{title:string,state:string,children:React.ReactNode}) {
  return <View style={{gap:8}}>
    <View style={{flexDirection:'row',justifyContent:'space-between',alignItems:'center'}}>
      <Text style={{fontSize:18,color:'#111'}}>{title}</Text>
      <Text style={{fontSize:14,color:'#111'}} accessibilityLabel={title+' state: '+state}>{state}</Text>
    </View>
    {children}
  </View>;
}
function MotionReferenceV2(){
  const [presses,setPresses]=useState(0);
  const [selected,setSelected]=useState(false);
  const [slider,setSlider]=useState(25);
  const [tab,setTab]=useState('short');
  const [option,setOption]=useState<{value:string,label:string}|undefined>(one);
  const [open,setOpen]=useState(false);
  return (
    <GestureHandlerRootView style={{flex:1}}>
      <SafeAreaProvider initialMetrics={initialWindowMetrics}>
      <HeroUINativeProvider config={{devInfo:{stylingPrinciples:false}}}>
        <StatusBar barStyle="dark-content" />
        <View style={{flex:1,backgroundColor:'#fff',paddingHorizontal:20,paddingTop:90,gap:24}}>
          <Section title="Button" state={'Count '+presses}>
            <Button accessibilityLabel="motion button" onPress={()=>setPresses(n=>n+1)}>
              Press
            </Button>
          </Section>
          <Section title="Switch" state={selected?'On':'Off'}>
            <Switch accessibilityLabel="motion switch" isSelected={selected} onSelectedChange={setSelected}/>
          </Section>
          <Section title="Slider" state={String(slider)}>
            <Slider value={slider} onChange={value=>setSlider(Array.isArray(value)?(value[0]??25):value)}
                minValue={0} maxValue={100} step={1}>
              <Slider.Track accessibilityLabel="motion slider track">
                <Slider.Fill/>
                <Slider.Thumb accessibilityLabel="motion slider thumb"/>
              </Slider.Track>
            </Slider>
          </Section>
          <Section title="Tabs" state={tab==='short'?'Short':'Longer label'}>
            <Tabs value={tab} onValueChange={setTab} variant="primary">
              <Tabs.List>
                <Tabs.Indicator/>
                <Tabs.Trigger value="short" accessibilityLabel="motion tab short"><Tabs.Label>Short</Tabs.Label></Tabs.Trigger>
                <Tabs.Trigger value="long" accessibilityLabel="motion tab long"><Tabs.Label>Longer label</Tabs.Label></Tabs.Trigger>
              </Tabs.List>
            </Tabs>
          </Section>
          <Section title="Select" state={(open?'Open ':'Closed ')+(option?.label??'None')}>
            <Select value={option} onValueChange={setOption} isOpen={open} onOpenChange={setOpen}>
              <Select.Trigger accessibilityLabel="motion select"><Select.Value/><Select.TriggerIndicator/></Select.Trigger>
              <Select.Portal>
                <Select.Overlay/>
                <Select.Content presentation="popover" placement="bottom" align="center" width="trigger">
                  <Select.Item value={one.value} label={one.label} accessibilityLabel="motion option one"/>
                  <Select.Item value={two.value} label={two.label} accessibilityLabel="motion option two"/>
                </Select.Content>
              </Select.Portal>
            </Select>
          </Section>
        </View>
      </HeroUINativeProvider>
      </SafeAreaProvider>
    </GestureHandlerRootView>
  );
}
registerRootComponent(MotionReferenceV2);

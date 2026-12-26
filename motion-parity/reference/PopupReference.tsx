// Actual HeroUI native popup reference, pinned upstream, not a replica.
import React,{useState} from 'react';
import {View,Text,StatusBar,ScrollView} from 'react-native';
import {registerRootComponent} from 'expo';
import {GestureHandlerRootView} from 'react-native-gesture-handler';
import {SafeAreaProvider,SafeAreaView,initialWindowMetrics} from 'react-native-safe-area-context';
import {HeroUINativeProvider,Button,Radio,Popover,Menu,Dialog} from 'heroui-native';
import {Uniwind} from 'uniwind';
import './global.css';
Uniwind.setTheme('light');

function Section({title,state,children}:{title:string,state:string,children:React.ReactNode}){
 return <View style={{gap:8}}>
   <View style={{flexDirection:'row',justifyContent:'space-between',alignItems:'center'}}>
     <Text style={{fontSize:18,color:'#111'}}>{title}</Text>
     <Text style={{fontSize:14,color:'#111'}} accessibilityLabel={title+' state: '+state}>{state}</Text>
   </View>{children}
 </View>;
}
function Fixture(){
 const [radio,setRadio]=useState(false);
 const [popover,setPopover]=useState(false);
 const [menuOpen,setMenuOpen]=useState(false);
 const [menu,setMenu]=useState('Closed');
 const [dialog,setDialog]=useState(false);
 return <GestureHandlerRootView style={{flex:1}}>
   <SafeAreaProvider initialMetrics={initialWindowMetrics}>
     <HeroUINativeProvider config={{devInfo:{stylingPrinciples:false}}}>
       <StatusBar barStyle="dark-content"/>
       <SafeAreaView style={{flex:1,backgroundColor:'#fff'}}>
         <ScrollView contentContainerStyle={{paddingHorizontal:20,paddingTop:50,paddingBottom:20,gap:24}}>
           <Section title="Radio" state={radio?'B':'A'}>
             <View style={{flexDirection:'row',alignItems:'center'}}>
               <Radio accessibilityLabel="radio a" isSelected={!radio} onSelectedChange={()=>setRadio(false)}/>
               <Text style={{marginLeft:12,marginRight:30,fontSize:14,color:'#111'}}>A</Text>
               <Radio accessibilityLabel="radio b" isSelected={radio} onSelectedChange={()=>setRadio(true)}/>
               <Text style={{marginLeft:12,fontSize:14,color:'#111'}}>B</Text>
             </View>
           </Section>
           <Section title="Popover" state={popover?'Open':'Closed'}>
             <Popover isOpen={popover} onOpenChange={setPopover}>
               <Popover.Trigger asChild><Button accessibilityLabel="Open popover">Open popover</Button></Popover.Trigger>
               <Popover.Portal><Popover.Overlay/>
                 <Popover.Content presentation="popover" placement="bottom" align="center" width={240}>
                   <View style={{alignItems:'center'}}>
                     <Text style={{fontSize:14,color:'#111'}}>Popover content</Text>
                     <Button variant="ghost" accessibilityLabel="Close popover" onPress={()=>setPopover(false)}>Close popover</Button>
                   </View>
                 </Popover.Content>
               </Popover.Portal>
             </Popover>
           </Section>
           <Section title="Menu" state={menuOpen?'Open':menu}>
             <Menu isOpen={menuOpen} onOpenChange={setMenuOpen}>
               <Menu.Trigger asChild><Button accessibilityLabel="Open menu">Open menu</Button></Menu.Trigger>
               <Menu.Portal><Menu.Overlay/>
                 <Menu.Content presentation="popover" placement="bottom" align="start" width={240}>
                   <Menu.Item accessibilityLabel="First option" onPress={()=>setMenu('First')}><Menu.ItemTitle>First option</Menu.ItemTitle></Menu.Item>
                   <Menu.Item accessibilityLabel="Second option" onPress={()=>setMenu('Second')}><Menu.ItemTitle>Second option</Menu.ItemTitle></Menu.Item>
                 </Menu.Content>
               </Menu.Portal>
             </Menu>
           </Section>
           <Section title="Dialog" state={dialog?'Open':'Closed'}>
             <Dialog isOpen={dialog} onOpenChange={setDialog}>
               <Dialog.Trigger asChild><Button accessibilityLabel="Open dialog">Open dialog</Button></Dialog.Trigger>
               <Dialog.Portal><Dialog.Overlay/>
                 <Dialog.Content>
                   <View style={{height:80,alignItems:'center',justifyContent:'center'}}>
                     <Text style={{fontSize:14,color:'#111'}}>Dialog surface</Text>
                   </View>
                   <View style={{alignItems:'center'}}>
                     <Button variant="ghost" accessibilityLabel="Close dialog" onPress={()=>setDialog(false)}>Close dialog</Button>
                   </View>
                 </Dialog.Content>
               </Dialog.Portal>
             </Dialog>
           </Section>
         </ScrollView>
       </SafeAreaView>
     </HeroUINativeProvider>
   </SafeAreaProvider>
 </GestureHandlerRootView>;
}
registerRootComponent(Fixture);

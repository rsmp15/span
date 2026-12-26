// Actual pinned MIT beUI Native components; original fixture content only.
import React,{useState} from 'react';
import {View,Text,StatusBar,Pressable,ScrollView} from 'react-native';
import {registerRootComponent} from 'expo';
import {GestureHandlerRootView} from 'react-native-gesture-handler';
import {Uniwind} from 'uniwind';
import Svg,{Defs,LinearGradient,Stop,Rect,Path} from 'react-native-svg';
import {SwipeDeck} from '../src/components/swipe-deck';
import {SwipeableList} from '../src/components/swipeable-list';
import {SortableList} from '../src/components/sortable-stack';
import {Card,CardContent} from '../src/components/card';
import './global.css';
Uniwind.setTheme('light');
const names=['Maya','Kai','Noor','Ravi','Lee'];
const itemNames=['Inspect data flow','Build component','Verify behavior'];
const labels=['motion-swipe-deck','motion-swipeable-list','motion-sortable-stack','motion-card'];
const deck=names.map((label,i)=>({id:String(i),label,color:['#315f91','#087c86','#98516b','#6151a1','#527a5f'][i]!}));
function LineIcon({kind,size=20,color='#fff'}:{kind:string,size?:number,color?:string}){
 const paths:Record<string,string>={pin:'M9 3h6l1 6 3 3v2H5v-2l3-3 1-6ZM12 14v7',archive:'M3 5h18v4H3zM5 9v11h14V9M10 13h4',trash:'M4 6h16M9 6V3h6v3M6 6l1 14h10l1-14M10 10v6M14 10v6',landscape:'M3 20V4h18v16H3Zm1-4 5-6 4 5 3-3 4 4'};
 return <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
  <Path d={paths[kind]??paths.landscape!} stroke={color} strokeWidth={1.8} strokeLinecap="round" strokeLinejoin="round"/>
 </Svg>;
}
function DeckCard({item}:{item:typeof deck[number]}){
 return <View style={{flex:1,alignItems:'center',justifyContent:'center'}}>
   <Svg width="100%" height="100%" style={{position:'absolute',top:0,left:0}}>
     <Defs><LinearGradient id={'card-'+item.id} x1="0%" y1="0%" x2="100%" y2="100%"><Stop offset="0%" stopColor={item.color}/><Stop offset="100%" stopColor="#1d2836"/></LinearGradient></Defs>
     <Rect width="100%" height="100%" fill={'url(#card-'+item.id+')'}/>
   </Svg>
   <LineIcon kind="landscape" size={52}/><Text style={{marginTop:12,fontSize:24,fontWeight:'600',color:'#fff'}}>{item.label}</Text>
 </View>;
}
function Family({family}:{family:number}){
 const [state,setState]=useState('Ready');
 const [items,setItems]=useState(itemNames.map(id=>({id,title:id})));
 const [selected,setSelected]=useState(false);
 const actionItems=items.map(item=>({...item,description:'Swipe to reveal actions',
     leftActions:[{id:'pin',label:'Pin',icon:<LineIcon kind="pin"/>,tone:'neutral' as const}],
     rightActions:[{id:'archive',label:'Archive',icon:<LineIcon kind="archive"/>,tone:'success' as const},
       {id:'delete',label:'Delete',icon:<LineIcon kind="trash"/>,tone:'danger' as const}]}));
 return <View style={{gap:10}}>
   {family===0? <View style={{width:300,maxWidth:'100%',alignSelf:'center'}}>
      <SwipeDeck items={deck} renderCard={item=><DeckCard item={item}/>}
       onSwipe={(item,direction)=>setState((direction==='right'?'Liked ':'Passed ')+item.label)}
       onUndo={item=>setState('Restored '+item.label)}/>
    </View>:family===1?<SwipeableList items={actionItems}
      onItemPress={item=>setState('Opened '+item.title)}
      onAction={({item,action})=>{setState(action.label+' '+item.title);if(action.id!=='pin')setItems(list=>list.filter(i=>i.id!==item.id));}}/>
    :family===2?<SortableList items={items} getItemLabel={item=>item.title}
       renderItem={item=><Text style={{fontSize:14,color:'#111'}}>{item.title}</Text>}
       onItemsChange={next=>{setItems(next);setState('Reordered');}}/>
    :<Card selected={selected} accessibilityRole="checkbox" accessibilityLabel="Press to select this surface."
      onPress={()=>{setSelected(v=>!v);setState(selected?'Unselected':'Selected');}}>
       <CardContent style={{gap:10}}>
         <Text style={{fontSize:16,fontWeight:'600',color:'#111'}}>Project card</Text>
         <Text style={{fontSize:14,color:'#111'}}>Press to select this surface.</Text>
       </CardContent>
     </Card>}
   <Text style={{fontSize:14,color:'#111'}} accessibilityLiveRegion="polite">{state}</Text>
 </View>;
}
function Fixture(){
 const [index,setIndex]=useState(0);
 return <GestureHandlerRootView style={{flex:1}}>
   <StatusBar barStyle="dark-content"/>
   <View style={{flex:1,backgroundColor:'#fff',paddingTop:52}}>
     <View style={{height:56,paddingLeft:16,flexDirection:'row',alignItems:'center',justifyContent:'space-between'}}>
       <Text style={{fontSize:22,color:'#111'}}>{labels[index]}</Text>
       <Pressable accessibilityRole="button" accessibilityLabel="Next gesture demo" disabled={index===3}
         style={{height:48,width:48,alignItems:'center',justifyContent:'center'}} onPress={()=>setIndex(i=>i+1)}>
          <Svg width={24} height={24} viewBox="0 0 24 24"><Path d="m9 6 6 6-6 6" fill="none" stroke="#111" strokeWidth={2}/></Svg>
       </Pressable>
     </View>
     <ScrollView contentContainerStyle={{padding:20}}>
       <Family key={index} family={index}/>
     </ScrollView>
   </View>
 </GestureHandlerRootView>;
}
registerRootComponent(Fixture);

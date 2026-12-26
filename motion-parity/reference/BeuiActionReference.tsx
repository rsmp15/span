// Native fixture around exact pinned MIT beUI action-family components.
// No component animation is rewritten; state witness follows actual callbacks.
import React,{useState} from 'react';
import {View,Text,StatusBar,Pressable,ScrollView} from 'react-native';
import {registerRootComponent} from 'expo';
import * as Clipboard from 'expo-clipboard';
import {GestureHandlerRootView} from 'react-native-gesture-handler';
import {Uniwind} from 'uniwind';
import Svg,{Path} from 'react-native-svg';
import {Button} from '../src/components/button';
import {BookmarkButton} from '../src/components/bookmark-button';
import {LikeButton} from '../src/components/like-button';
import {FollowButton} from '../src/components/follow-button';
import {LockToggle} from '../src/components/lock-toggle';
import {MuteToggle} from '../src/components/mute-toggle';
import {NotificationBell} from '../src/components/notification-bell';
import {CopyButton} from '../src/components/copy-button';
import {UpvoteButton} from '../src/components/upvote-button';
import './global.css';
Uniwind.setTheme('light');
const families=['button','bookmark-button','like-button','follow-button','lock-toggle','mute-toggle','notification-bell','copy-button','upvote-button'];
function SaveIcon({size=20,color='#fff'}:{size?:number;color?:any}){return <Svg width={size} height={size} viewBox="0 0 24 24" fill="none"><Path d="M4 4H17L20 7V20H4ZM8 4V10H15V4M8 20V14H16V20" stroke={color} strokeWidth={1.8} strokeLinecap="round" strokeLinejoin="round"/></Svg>;}
function CheckIcon({size=20,color='#fff'}:{size?:number;color?:any}){return <Svg width={size} height={size} viewBox="0 0 24 24" fill="none"><Path d="m5 12 4 4 10-10" stroke={color} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round"/></Svg>;}
function Actions({family}:{family:string}){
 const [state,setState]=useState('Ready');
 const [value,setValue]=useState(false);
 const [count,setCount]=useState(2);
 function toggle(v:boolean,on:string,off:string){setValue(v);setState(v?on:off);}
 return <View style={{gap:16}}>
  <View style={{alignItems:'flex-start',gap:10}}>
   {family==='button'?<>
     <Button ripple startIcon={value?CheckIcon:SaveIcon} accessibilityLabel={value?'Saved':'Save changes'} onPress={()=>toggle(!value,'Saved','Restore')}>{value?'Saved':'Save changes'}</Button>
     <Button variant="secondary" onPress={()=>setState('Secondary')}>Secondary button</Button>
    </>:family==='bookmark-button'?<BookmarkButton saved={value} onSavedChange={v=>toggle(v,'Saved','Unsaved')}/>
    :family==='like-button'?<LikeButton liked={value} count={128} accessibilityLabel={String(128+Number(value))+', Like'} onLikedChange={v=>toggle(v,'Liked','Unliked')}/>
    :family==='follow-button'?<><FollowButton following={value} onFollowingChange={v=>toggle(v,'Following','Unfollowed')}/>{value?<Text style={{fontSize:14,color:'#111'}}>Following Maya</Text>:null}</>
    :family==='lock-toggle'?<LockToggle locked={value} onLockedChange={v=>toggle(v,'Locked','Unlocked')}/>
    :family==='mute-toggle'?<MuteToggle muted={value} onMutedChange={v=>toggle(v,'Muted','Sound on')}/>
    :family==='notification-bell'?<>
      <NotificationBell count={count} accessibilityLabel={count===0?'Notifications':String(count)+' unread notifications'} onCountChange={v=>{setCount(v);setState('Cleared');}}/>
      <Button variant="outline" accessibilityLabel="New notification" onPress={()=>{setCount(c=>c+1);setState('Unread '+(count+1));}}>New notification</Button>
    </>:family==='copy-button'?<CopyButton showLabel onCopy={async()=>{if(!await Clipboard.setStringAsync('Span motion'))throw Error('Native clipboard write rejected');if(await Clipboard.getStringAsync()!=='Span motion')throw Error('Native clipboard verification failed');setState('Copied');}}/>
    :<UpvoteButton voted={value} orientation="vertical" count={412} accessibilityLabel={String(412+Number(value))+', Upvote'} onVotedChange={v=>toggle(v,'Voted','Unvoted')}/>}
  </View>
  <Text style={{fontSize:14,color:'#111'}} accessibilityLiveRegion="polite">Action state: {state}</Text>
 </View>;
}
function App(){
 const [index,setIndex]=useState(0);
 return <GestureHandlerRootView style={{flex:1}}>
   <StatusBar barStyle="dark-content"/>
   <View style={{flex:1,backgroundColor:'#fff',paddingTop:52}}>
    <View style={{height:56,paddingLeft:16,flexDirection:'row',alignItems:'center',justifyContent:'space-between'}}>
     <Text style={{fontSize:22,color:'#111'}}>motion-{families[index]}</Text>
     <Pressable accessibilityRole="button" accessibilityLabel="Next action demo" disabled={index===families.length-1}
       style={{height:48,width:48,alignItems:'center',justifyContent:'center'}} onPress={()=>setIndex(i=>i+1)}>
       <Svg width={24} height={24} viewBox="0 0 24 24"><Path d="m9 6 6 6-6 6" fill="none" stroke="#111" strokeWidth={2}/></Svg>
     </Pressable>
    </View>
    <ScrollView contentContainerStyle={{padding:20}}><Actions key={index} family={families[index]!}/></ScrollView>
   </View>
 </GestureHandlerRootView>;
}
registerRootComponent(App);

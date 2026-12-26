import React,{useState} from 'react';
import {View,Text,ScrollView,Pressable,NativeModules,Platform,requireNativeComponent,StyleSheet} from 'react-native';
import {useSafeAreaInsets} from 'react-native-safe-area-context';
import {useAppTheme} from '../../contexts/app-theme-context';
import snippets from '../../span-data/snippets.json';
import media from '../../span-data/manifest.json';

type Framework='flutter'|'kotlin'|'swift';
type Snippet={code:string;source:string;implementation?:string};
type Recording={componentId:string;framework:string;file:string;interaction:string;device?:{name:string;platform:string}};
type NativeProps={framework:string;componentId:string;theme:string;variant:string;file?:string;style?:any};
const NativeSurface=Platform.OS==='android'?requireNativeComponent<NativeProps>('SpanNativePreview'):null;
const names:Record<Framework,string>={flutter:'Flutter',kotlin:'Kotlin',swift:'Swift'};
const languages:Framework[]=['flutter','kotlin','swift'];
const sourceMap=snippets as Record<string,Record<Framework,Snippet>>;
const recordings=(media as {videos:Recording[]}).videos??[];
export function SpanFrameworkTabs({componentId,referenceVariant,children}:{componentId:string;referenceVariant?:string;children?:React.ReactNode}){
 const insets=useSafeAreaInsets(), {isDark}=useAppTheme();
 const [language,setLanguage]=useState<Framework>('flutter');
 const [mode,setMode]=useState<'native'|'reference'|'source'>('native');
 const [copied,setCopied]=useState(false);
 const id=componentId==='typography'?'text':componentId, theme=isDark?'dark':'light';
 const source=sourceMap[id]?.[language], recording=recordings.find(v=>v.componentId===id&&v.framework==='swiftui');
 const fg=isDark?'#fafafa':'#18181b',bg=isDark?'#18181b':'#ffffff',muted=isDark?'#a1a1aa':'#71717a',segment=isDark?'#27272a':'#eeeef0';
 const live=Platform.OS==='android'&&(language==='flutter'||language==='kotlin');
 const video=Platform.OS==='android'&&language==='swift'&&!!recording;
 return <View style={{flex:1,backgroundColor:bg}}>
 {mode==='reference'&&children?children:<View style={[styles.panel,{paddingTop:insets.top+138,paddingBottom:insets.bottom+12}]}>
 {mode==='source'?<View style={{flex:1,gap:8}}><View style={styles.row}>
 <Text style={{color:fg,fontWeight:'700'}}>{names[language]} · Family usage source</Text>
 <Pressable testID="copy-code" accessibilityRole="button" style={styles.action} onPress={()=>{NativeModules.SpanHost?.copyText(source?.code??'');setCopied(true)}}>
 <Text style={{color:'#0485f7',fontWeight:'700'}}>{copied?'Copied ✓':'Copy'}</Text></Pressable></View>
 <ScrollView horizontal style={{flex:1,backgroundColor:segment,borderRadius:14}} contentContainerStyle={{flexGrow:1}}><ScrollView contentContainerStyle={{padding:12}}>
 <Text testID="source-code" selectable style={{fontFamily:'monospace',fontSize:12,lineHeight:18,color:fg}}>{source?.code??'Source unavailable'}</Text>
 </ScrollView></ScrollView><Text selectable style={{fontSize:10,color:muted}}>{source?.implementation??source?.source}</Text></View>
 :live&&NativeSurface?<View style={{flex:1,gap:8}}><Text testID="native-preview-label" style={{fontSize:12,color:muted}}>{names[language]} · Live native family example</Text>
 <View style={{flex:1,overflow:'hidden',borderRadius:20,backgroundColor:segment}}><NativeSurface key={language+':'+id+':'+theme} framework={language} componentId={id} theme={theme} variant={referenceVariant??''} style={{flex:1}}/></View>
 {referenceVariant?<Text style={{color:muted,fontSize:10}}>Reference: {referenceVariant.replace(/-/g,' ')}. Native preview displays the supported family example.</Text>:null}</View>
 :video&&NativeSurface?<View style={{flex:1,gap:8}}><Text style={{fontSize:12,color:muted}}>SwiftUI · Recorded native iOS preview</Text><NativeSurface framework="video" componentId={id} variant="" theme={theme} file={recording!.file} style={{flex:1}}/><Text style={{fontSize:11,color:muted}}>{recording!.device?.name} · {recording!.interaction}</Text></View>
 :<View style={{flex:1,alignItems:'center',justifyContent:'center',gap:10,padding:24}}><Text style={{color:fg,fontWeight:'700',fontSize:18}}>{names[language]} preview unavailable</Text><Text style={{color:muted,textAlign:'center'}}>SwiftUI runs on iOS, not Android. A genuine iOS recording will appear when bundled; the source is available.</Text><Pressable onPress={()=>setMode('source')}><Text style={{color:'#0485f7'}}>View source</Text></Pressable></View>}
 </View>}
 <View style={[styles.top,{top:insets.top+48,backgroundColor:bg,borderColor:segment}]}><View style={[styles.seg,{backgroundColor:segment}]}>
 {languages.map(f=><Pressable key={f} testID={'language-'+f} accessibilityRole="tab" accessibilityState={{selected:language===f}} onPress={()=>{setLanguage(f);setMode('native');setCopied(false)}} style={[styles.tab,language===f&&{backgroundColor:bg}]}><Text style={{color:language===f?fg:muted,fontSize:13,fontWeight:language===f?'700':'500'}}>{names[f]}</Text></Pressable>)}
 </View><View style={styles.row}>
 <Pressable testID="native-mode" onPress={()=>setMode('native')} style={styles.action}><Text style={{color:mode==='native'?'#0485f7':muted,fontSize:12}}>Preview</Text></Pressable>
 <Pressable testID="source-mode" onPress={()=>{setMode('source');setCopied(false)}} style={styles.action}><Text style={{color:mode==='source'?'#0485f7':muted,fontSize:12}}>Code</Text></Pressable>
 {children?<Pressable testID="reference-mode" onPress={()=>setMode('reference')} style={styles.action}><Text style={{color:mode==='reference'?'#0485f7':muted,fontSize:12}}>RN reference</Text></Pressable>:null}
 </View></View></View>;
}
const styles=StyleSheet.create({top:{position:'absolute',left:16,right:16,zIndex:80,borderWidth:1,borderRadius:14,padding:6,elevation:3},seg:{flexDirection:'row',borderRadius:11,padding:3,gap:3},tab:{flex:1,minHeight:36,borderRadius:8,alignItems:'center',justifyContent:'center'},action:{minHeight:34,paddingHorizontal:8,justifyContent:'center',alignItems:'center'},row:{flexDirection:'row',justifyContent:'space-between',alignItems:'center'},panel:{flex:1,paddingHorizontal:16}});

import React,{useEffect,useState} from 'react';
import {View,Text,ScrollView,Pressable,NativeModules,Platform,requireNativeComponent,StyleSheet} from 'react-native';
import {useSafeAreaInsets} from 'react-native-safe-area-context';
import {useAppTheme} from '../../contexts/app-theme-context';
import snippets from '../../span-data/snippets.json';
import media from '../../span-data/manifest.json';
import focused from '../../span-data/focused.json';
import flutterRegistry from '../../span-data/flutter-registry.json';

type Framework='flutter'|'kotlin'|'swift';
type Snippet={code:string;source:string;implementation?:string};
type Recording={componentId:string;framework:string;file:string;interaction:string;sha256:string;bytes:number;device?:{name:string;platform:string};sourceCommit?:string};
type ReferenceChoice={id:string;label:string};
const publicManifest='https://span-ui-gallery.ritesh-shash-9553.chatgpt.site/native-videos/manifest.json';
const verifiedRecording=(v:Recording,id:string)=>v.componentId===id&&v.framework==='swiftui'&&v.file==='swiftui/'+id+'.mp4'&&/^[0-9a-f]{64}$/.test(v.sha256)&&Number.isInteger(v.bytes)&&v.bytes>0&&v.bytes<=50*1024*1024&&v.device?.platform==='ios';
type NativeProps={framework:string;componentId:string;theme:string;variant:string;file?:string;sha256?:string;bytes?:number;style?:any};
const NativeSurface=Platform.OS==='android'?requireNativeComponent<NativeProps>('SpanNativePreview'):null;
const names:Record<Framework,string>={flutter:'Flutter',kotlin:'Kotlin',swift:'Swift'};
const languages:Framework[]=['flutter','kotlin','swift'];
const sourceMap=snippets as Record<string,Partial<Record<Framework,Snippet>>>;
const recordings=(media as {videos:Recording[]}).videos??[];
const flutterIds=new Set<string>(flutterRegistry as string[]);
export function SpanFrameworkTabs({componentId,referenceVariant,referenceChoices,onReferenceSelect,children}:{componentId:string;referenceVariant?:string;referenceChoices?:ReferenceChoice[];onReferenceSelect?:(id:string)=>void;children?:React.ReactNode}){
 const insets=useSafeAreaInsets(), {isDark}=useAppTheme();
 const [language,setLanguage]=useState<Framework>('flutter');
 const [mode,setMode]=useState<'native'|'reference'|'source'>('native');
 const [copied,setCopied]=useState(false);
 const [remoteRecording,setRemoteRecording]=useState<Recording>();
 const [loadingRecording,setLoadingRecording]=useState(false);
 const [kotlinCatalog,setKotlinCatalog]=useState<string[]>();
 useEffect(()=>{
   let active=true;
   if(Platform.OS!=='android')return;
   Promise.resolve(NativeModules.SpanHost?.getKotlinCatalog?.()).then(ids=>{
     if(active)setKotlinCatalog(Array.isArray(ids)?ids.filter(id=>typeof id==='string'):[]);
   }).catch(()=>{if(active)setKotlinCatalog([])});
   return()=>{active=false};
 },[]);
 const id=componentId==='typography'?'text':componentId, theme=isDark?'dark':'light';
 const focusedConfig=(focused as {variants:Record<string,string[]>;source:Partial<Record<Framework,Snippet>>});
 const nativeSupported=language==='flutter'?flutterIds.has(id):language==='kotlin'?Boolean(kotlinCatalog?.includes(id)):false;
 const isFocused=nativeSupported&&Boolean(referenceVariant&&focusedConfig.variants[id]?.includes(referenceVariant));
 const source=isFocused?focusedConfig.source[language]:sourceMap[id]?.[language], localRecording=recordings.find(v=>verifiedRecording(v,id));
 const recording=localRecording??(remoteRecording&&verifiedRecording(remoteRecording,id)?remoteRecording:undefined);
 const sourceAvailable=typeof source?.code==='string'&&source.code.trim().length>0;
 useEffect(()=>{
   if(language!=='swift'||localRecording||Platform.OS!=='android')return;
   let active=true;const abort=new AbortController(), timer=setTimeout(()=>abort.abort(),8000);
   setLoadingRecording(true);
   fetch(publicManifest,{signal:abort.signal}).then(r=>{if(!r.ok||r.url&&r.url!==publicManifest)throw new Error('Invalid manifest response');return r.json()}).then(m=>{
     if(active&&m.schemaVersion===1&&Array.isArray(m.videos))setRemoteRecording(m.videos.find((v:Recording)=>verifiedRecording(v,id)));
   }).catch(()=>{}).finally(()=>{clearTimeout(timer);if(active)setLoadingRecording(false)});
   return()=>{active=false;abort.abort();clearTimeout(timer)};
 },[language,id,localRecording]);
 const fg=isDark?'#fafafa':'#18181b',bg=isDark?'#18181b':'#ffffff',muted=isDark?'#a1a1aa':'#71717a',segment=isDark?'#27272a':'#eeeef0';
 const live=Platform.OS==='android'&&nativeSupported;
 const video=Platform.OS==='android'&&language==='swift'&&!!recording;
 return <View style={{flex:1,backgroundColor:bg}}>
 {mode==='reference'&&children?children:<View style={[styles.panel,{paddingTop:insets.top+138,paddingBottom:insets.bottom+12}]}>
 {mode!=='reference'&&referenceChoices&&referenceChoices.length>1?<View style={{gap:4}}><Text style={{fontSize:11,color:muted}}>Reference variant</Text><ScrollView testID="reference-variant-strip" horizontal showsHorizontalScrollIndicator={false} style={{flexGrow:0}} contentContainerStyle={{gap:6}}>{referenceChoices.map(choice=><Pressable key={choice.id} testID={'variant-'+choice.id} accessibilityRole="button" accessibilityState={{selected:referenceVariant===choice.id}} onPress={()=>{setCopied(false);onReferenceSelect?.(choice.id)}} style={{backgroundColor:referenceVariant===choice.id?segment:bg,borderColor:segment,borderWidth:1,borderRadius:8,paddingHorizontal:9,paddingVertical:6}}><Text style={{color:fg,fontSize:11,fontWeight:referenceVariant===choice.id?'700':'400'}}>{choice.label}</Text></Pressable>)}</ScrollView></View>:null}
 {mode==='source'?<View style={{flex:1,gap:8}}><View style={styles.row}>
 <Text style={{color:fg,fontWeight:'700'}}>{names[language]} · {sourceAvailable?(isFocused?"Focused usage source":"Family usage source"):"Source unavailable"}</Text>
 {sourceAvailable?<Pressable testID="copy-code" accessibilityRole="button" style={styles.action} onPress={()=>{if(source?.code){NativeModules.SpanHost?.copyText(source.code);setCopied(true)}}}>
 <Text style={{color:'#0485f7',fontWeight:'700'}}>{copied?'Copied ✓':'Copy'}</Text></Pressable>:null}</View>
 <ScrollView horizontal style={{flex:1,backgroundColor:segment,borderRadius:14}} contentContainerStyle={{flexGrow:1}}><ScrollView contentContainerStyle={{padding:12}}>
 <Text testID="source-code" selectable style={{fontFamily:'monospace',fontSize:12,lineHeight:18,color:fg}}>{sourceAvailable?source!.code:'No verified source snippet for this framework in the current catalog.'}</Text>
 </ScrollView></ScrollView><Text selectable style={{fontSize:10,color:muted}}>{source?.implementation??source?.source}</Text>{sourceAvailable&&!isFocused?<Text style={{fontSize:10,color:muted}}>Published source is pinned to the linked revision. The embedded native runtime may include newer verified fixes.</Text>:null}</View>
 :live&&NativeSurface?<View style={{flex:1,gap:8}}><Text testID="native-preview-label" style={{fontSize:12,color:muted}}>{names[language]} · Live native {isFocused?"focused example":"family example"}</Text>
 <View style={{flex:1,overflow:'hidden',borderRadius:20,backgroundColor:segment}}><NativeSurface key={language+':'+id+':'+theme+':'+(isFocused?referenceVariant:'family')} framework={language} componentId={id} theme={theme} variant={referenceVariant??''} style={{flex:1}}/></View>
 {referenceVariant?<Text style={{color:muted,fontSize:10}}>Reference: {referenceVariant.replace(/-/g,' ')}. {isFocused?"This usage example has a dedicated native implementation.":"Native preview displays the supported family example."}</Text>:null}</View>
 :video&&NativeSurface?<View style={{flex:1,gap:8}}><Text style={{fontSize:12,color:muted}}>SwiftUI · Verified native iOS recording</Text><NativeSurface framework="video" componentId={id} variant="" theme={theme} file={recording!.file} sha256={recording!.sha256} bytes={recording!.bytes} style={{flex:1}}/><Text style={{fontSize:11,color:muted}}>{recording!.device?.name} · {recording!.interaction}</Text></View>
 :<View style={{flex:1,alignItems:'center',justifyContent:'center',gap:10,padding:24}}><Text style={{color:fg,fontWeight:'700',fontSize:18}}>{language==='swift'&&loadingRecording?'Checking for verified iOS preview…':language==='kotlin'&&!kotlinCatalog?'Checking native Kotlin registry…':names[language]+' preview unavailable'}</Text><Text style={{color:muted,textAlign:'center'}}>{language==='swift'?'SwiftUI runs on iOS, not Android. A genuine iOS recording will appear when published.':names[language]+' has no live preview for this component in this build.'+(sourceAvailable?' The source remains available.':' No verified source is documented.')}</Text><Pressable onPress={()=>setMode('source')}><Text style={{color:'#0485f7'}}>View source</Text></Pressable></View>}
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

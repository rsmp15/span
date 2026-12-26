import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';
import 'package:span/src/source_motion.dart';

Widget host(Widget child)=>MaterialApp(home:Scaffold(body:Center(child:child)));

void main(){
 testWidgets('source spring clips away-target momentum on interruption',(tester)async{
   final spring=SpanSourceSpring(vsync:const TestVSync(),position:0,mass:2,damping:120,stiffness:1600);
   spring.animateTo(18);
   await tester.pump();await tester.pump(const Duration(milliseconds:48));
   final before=spring.position;
   expect(before,greaterThan(0));expect(spring.velocity,greaterThan(0));
   spring.animateTo(0);expect(spring.velocity,0);
   await tester.pump();await tester.pump(const Duration(milliseconds:16));
   expect(spring.position,lessThan(before));
   await tester.pumpAndSettle();expect(spring.position,0);spring.dispose();
 });
 testWidgets('actual controlled like, bookmark, upvote, lock and mute toggle through native press',(tester)async{
   final semantics=tester.ensureSemantics();
   for(final id in ['like','bookmark','upvote','lock','mute']){
     var value=false;
     await tester.pumpWidget(host(StatefulBuilder(builder:(context,update){
       void changed(bool next)=>update(()=>value=next);
       return switch(id){
         'like'=>SpanBeUiLikeButton(liked:value,onLikedChange:changed,count:128),
         'bookmark'=>SpanBeUiBookmarkButton(saved:value,onSavedChange:changed),
         'upvote'=>SpanBeUiUpvoteButton(voted:value,count:412,onVotedChange:changed),
         'lock'=>SpanBeUiLockToggle(locked:value,onLockedChange:changed),
         _=>SpanBeUiMuteToggle(muted:value,onMutedChange:changed),
       };
     })));
     final label={'like':'Like','bookmark':'Save','upvote':'Upvote','lock':'Lock','mute':'Mute'}[id]!;
     await tester.tap(find.bySemanticsLabel(label));await tester.pump();await tester.pumpAndSettle();
     expect(value,isTrue,reason:id);expect(tester.takeException(),isNull,reason:id);
     await tester.tap(find.bySemanticsLabel(label));await tester.pump();await tester.pumpAndSettle();
     expect(value,isFalse,reason:id);
   }
   semantics.dispose();
 });
 testWidgets('copy confirms only actual callback completion and expires',(tester)async{
   final semantics=tester.ensureSemantics();
   bool fail=true;var confirmed=0;
   await tester.pumpWidget(host(SpanBeUiCopyButton(showLabel:true,onCopy:()async{
     if(fail)throw StateError('copy unavailable');
   },onConfirmed:()=>confirmed++)));
   await tester.tap(find.bySemanticsLabel('Copy'));await tester.pumpAndSettle();expect(confirmed,0);
   fail=false;
   await tester.tap(find.bySemanticsLabel('Copy'));await tester.pump();await tester.pump(const Duration(milliseconds:400));
   expect(confirmed,1);
   final node=find.byWidgetPredicate((w)=>w is Semantics&&w.properties.label=='Copy');
   expect(tester.widget<Semantics>(node).properties.value,'Copied');
   await tester.pump(const Duration(seconds:2));await tester.pumpAndSettle();
   expect(tester.widget<Semantics>(node).properties.value,isNull);
   semantics.dispose();
 });
 testWidgets('follow shrinks into confirmation and springs back to measured label',(tester)async{
   var value=false;
   await tester.pumpWidget(host(StatefulBuilder(builder:(context,update)=>SpanBeUiFollowButton(following:value,onFollowingChange:(v)=>update(()=>value=v)))));
   final f=find.byType(SpanBeUiFollowButton),initial=testterRect(tester,f);
   await tester.tap(f);await tester.pump();await tester.pump(const Duration(milliseconds:300));
   expect(value,isTrue);expect(testterRect(tester,f),lessThan(initial));
   await tester.pump(const Duration(milliseconds:500));await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
   expect(testterRect(tester,f),greaterThan(initial));
   await tester.tap(f);await tester.pumpAndSettle();expect(value,isFalse);
 });
 testWidgets('bell clears real unread count and external arrival rings again',(tester)async{
   final semantics=tester.ensureSemantics();int count=2;
   await tester.pumpWidget(host(StatefulBuilder(builder:(context,update)=>Column(mainAxisSize:MainAxisSize.min,children:[
     SpanBeUiNotificationBell(count:count,onCountChange:(n)=>update(()=>count=n)),
     TextButton(onPressed:()=>update(()=>count++),child:const Text('Arrive')),
   ]))));
   await tester.tap(find.bySemanticsLabel('2 unread notifications'));await tester.pumpAndSettle();
   expect(count,0);expect(find.bySemanticsLabel('Notifications'),findsOneWidget);
   await tester.tap(find.text('Arrive'));await tester.pumpAndSettle();
   expect(count,1);expect(find.bySemanticsLabel('1 unread notifications'),findsOneWidget);
   semantics.dispose();
 });
 testWidgets('native button activates caller and reduced motion remains functional',(tester)async{
   var presses=0;
   await tester.pumpWidget(MaterialApp(home:MediaQuery(data:const MediaQueryData(disableAnimations:true),child:Scaffold(body:Center(
      child:SpanBeUiButton(label:'Perform',ripple:true,onPressed:()=>presses++))))));
   await tester.tap(find.text('Perform'));await tester.pumpAndSettle();expect(presses,1);
 });
}
double testterRect(WidgetTester tester,Finder finder)=>tester.getSize(finder).width;

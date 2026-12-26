// MIT (c) 2026 beUI and Saurabh; adapted native behavior.
// Source: https://github.com/starc007/beui-native/tree/2398ef944a08417486b57e2882cb7d887a8b1c3e
import SwiftUI
import Foundation

public enum SpanMotionSwipeDirection:String,Equatable {case left,right}
public struct SpanMotionSwipeDecision:Equatable {
    public let item:String
    public let direction:SpanMotionSwipeDirection
    public init(item:String,direction:SpanMotionSwipeDirection){self.item=item;self.direction=direction}
}

enum SpanDeckPhysics {
    static let threshold:CGFloat=110
    static let depthOffset:CGFloat=12
    static let depthScale:CGFloat=0.05
    static let flickVelocity:CGFloat=600
    static let flickDistance:CGFloat=30
    static let maxTilt:CGFloat=20
    static let tiltPerPoint:CGFloat=0.07
    static let maxLift:CGFloat=90
    static let wobble=Animation.interpolatingSpring(mass:0.6,stiffness:260,damping:12)
    static let springBack=Animation.interpolatingSpring(mass:0.8,stiffness:320,damping:16)
    static func rubber(_ value:CGFloat)->CGFloat {
        let sign:CGFloat=value<0 ? -1:1
        return sign*maxLift*(1-1/(1+abs(value)*0.55/maxLift))
    }
    static func tilt(_ x:CGFloat,grabTop:Bool)->Double {
        Double(min(maxTilt,max(-maxTilt,x*tiltPerPoint*(grabTop ? 1:-1))))
    }
    static func release(x:CGFloat,velocity:CGFloat,threshold:CGFloat)->SpanMotionSwipeDirection? {
        if x>threshold || (velocity>flickVelocity && x>flickDistance){return .right}
        if x < -threshold || (velocity < -flickVelocity && x < -flickDistance){return .left}
        return nil
    }
}

struct SpanGestureVelocity {
    private(set) var lastTime:Date?
    private(set) var lastTranslation=CGSize.zero
    private(set) var value=CGSize.zero
    mutating func observe(_ sample:DragGesture.Value) {
        if let t=lastTime {
            let dt=sample.time.timeIntervalSince(t)
            if dt>0.001 {
                value=CGSize(width:(sample.translation.width-lastTranslation.width)/CGFloat(dt),
                             height:(sample.translation.height-lastTranslation.height)/CGFloat(dt))
            }
        }
        lastTime=sample.time;lastTranslation=sample.translation
    }
    mutating func reset(){lastTime=nil;lastTranslation = .zero;value = .zero}
}

public enum SpanMotionSwipeListSide:String {case left,right}
public struct SpanMotionListAction:Identifiable {
    public let id:String
    public let label:String
    public let icon:String
    public let tint:Color
    public let removesItem:Bool
    public init(id:String,label:String,icon:String,tint:Color,removesItem:Bool=false){
        self.id=id;self.label=label;self.icon=icon;self.tint=tint;self.removesItem=removesItem
    }
    public static let favorite=Self(id:"favorite",label:"Favorite",icon:"star.fill",tint:.orange)
    public static let archive=Self(id:"archive",label:"Archive",icon:"archivebox",tint:.indigo,removesItem:true)
    public static let delete=Self(id:"delete",label:"Delete",icon:"trash",tint:.red,removesItem:true)
}

enum SpanSwipeListPhysics {
    static let actionWidth:CGFloat=72
    static let openRatio:CGFloat=0.4
    static let closeRatio:CGFloat=0.6
    static let openVelocity:CGFloat=600
    static let closeVelocity:CGFloat=300
    static let flingDistance:CGFloat=14
    static let settle=Animation.interpolatingSpring(mass:0.9,stiffness:420,damping:38)
    static let arm=Animation.interpolatingSpring(mass:0.7,stiffness:520,damping:30)
    static let commit=Animation.timingCurve(0.16,1,0.3,1,duration:0.22)
    static func threshold(actionExtent:CGFloat,rowWidth:CGFloat)->CGFloat {max(actionExtent+64,rowWidth*0.55)}
    static func rubber(_ overflow:CGFloat, dimension:CGFloat)->CGFloat {
        let sign:CGFloat=overflow<0 ? -1:1,dist=abs(overflow),size=max(1,dimension)
        return sign*((dist*size*0.55)/(size+0.55*dist))
    }
    static func release(offset:CGFloat,velocity:CGFloat,open:SpanMotionSwipeListSide?,
                        leftWidth:CGFloat,rightWidth:CGFloat)->SpanMotionSwipeListSide?{
        if open == .left {return offset<leftWidth*closeRatio || velocity < -closeVelocity ? nil:.left}
        if open == .right {return -offset<rightWidth*closeRatio || velocity>closeVelocity ? nil:.right}
        if leftWidth>0 && offset>0 && (offset>leftWidth*openRatio || (velocity>openVelocity && offset>flingDistance)){return .left}
        if rightWidth>0 && offset<0 && (-offset>rightWidth*openRatio || (velocity < -openVelocity && -offset>flingDistance)){return .right}
        return nil
    }
}

enum SpanSortablePhysics {
    static let reflow=Animation.timingCurve(0.16,1,0.3,1,duration:0.22)
    static let overdrag:CGFloat=24
    static func top(of id:String,in order:[String],heights:[String:CGFloat],gap:CGFloat)->CGFloat{
        var top:CGFloat=0
        for item in order {if item==id{return top};top+=(heights[item] ?? 52)+gap}
        return top
    }
    static func target(top:CGFloat,excluding id:String,order:[String],heights:[String:CGFloat],gap:CGFloat)->Int{
        var running:CGFloat=0;var position=0
        for item in order where item != id {
            let size=heights[item] ?? 52
            if top>running+(size+gap)/2 {position+=1}
            running+=size+gap
        }
        return position
    }
}

import Foundation

/// Time-domain native presentation spring. The analytic underdamped and
/// critical branches, directional velocity clipping and relative energy
/// threshold match Reanimated 4.7.1's public spring equations. Actual SwiftUI
/// native views evaluate this state on display ticks; no frames are generated
/// offline. Reanimated clamps individual integration deltas to 64ms whereas
/// this evaluates physical elapsed time, so dropped-frame behavior must be
/// measured independently.
struct SpanPhysicalSpring {
    struct Sample {
        let position: Double
        let velocity: Double
    }
    let from: Double
    let to: Double
    let velocity: Double
    let start: Date
    let mass: Double
    let stiffness: Double
    let damping: Double
    static let energyThreshold=6e-9

    var initialEnergy:Double {
        let error=from-to
        return 0.5*stiffness*error*error+0.5*mass*velocity*velocity
    }
    private func physicalSample(elapsed:Double)->Sample {
        let t=max(0,elapsed), x0=from-to
        let omega0=sqrt(stiffness/mass)
        let zeta=damping/(2*sqrt(stiffness*mass))
        if zeta<1 {
            let omega1=omega0*sqrt(1-zeta*zeta)
            let sine=sin(omega1*t),cosine=cos(omega1*t)
            let envelope=exp(-zeta*omega0*t)
            let fragment=envelope*(sine*((velocity+zeta*omega0*x0)/omega1)+x0*cosine)
            let v = -zeta*omega0*fragment + envelope*(cosine*(velocity+zeta*omega0*x0)-omega1*x0*sine)
            return Sample(position:to+fragment,velocity:v)
        }else{
            let envelope=exp(-omega0*t)
            let amplitude=x0+(velocity+omega0*x0)*t
            let v = envelope*(-omega0*amplitude+velocity+omega0*x0)
            return Sample(position:to+envelope*amplitude,velocity:v)
        }
    }
    private func isSettled(_ sample:Sample)->Bool {
        if initialEnergy<=0{return true}
        let error=to-sample.position
        let energy=0.5*stiffness*error*error+0.5*mass*sample.velocity*sample.velocity
        return energy/initialEnergy <= Self.energyThreshold
    }
    func sample(at time:Date)->Sample {
        let raw=physicalSample(elapsed:time.timeIntervalSince(start))
        return isSettled(raw) ? Sample(position:to,velocity:0):raw
    }
    var deadline:Date {
        if initialEnergy<=0{return start}
        var t=0.0
        while t<5 && !isSettled(physicalSample(elapsed:t)){t+=1.0/120.0}
        return start.addingTimeInterval(t)
    }
    static func settled(_ value:Double,at time:Date,mass:Double,stiffness:Double,damping:Double)->Self {
        Self(from:value,to:value,velocity:0,start:time,mass:mass,stiffness:stiffness,damping:damping)
    }
    func retarget(_ target:Double,at time:Date)->Self {
        let current=sample(at:time)
        var v=current.velocity
        if (target>current.position && v<0)||(target<current.position && v>0){v=0}
        return Self(from:current.position,to:target,velocity:v,start:time,mass:mass,stiffness:stiffness,damping:damping)
    }
}

struct SpanAccordionPhysicalMotion {
    var layout:SpanPhysicalSpring
    var indicator:SpanPhysicalSpring
    var opacity:SpanNativeTween
    var revision=UUID()
    init(expanded:Bool,at time:Date=Date()){
        let v=expanded ? 1.0:0.0
        layout = .settled(v,at:time,mass:4,stiffness:1600,damping:140)
        indicator = .settled(v,at:time,mass:4,stiffness:1000,damping:140)
        opacity = .settled(v,at:time)
    }
    var deadline:Date{[layout.deadline,indicator.deadline,opacity.deadline].max()!}
    mutating func select(_ expanded:Bool,at time:Date){
        let value=expanded ? 1.0:0.0
        layout=layout.retarget(value,at:time)
        indicator=indicator.retarget(value,at:time)
        opacity=opacity.retarget(value,at:time,duration:0.2,easing:expanded ? .easeOut:.easeIn)
        revision=UUID()
    }
}

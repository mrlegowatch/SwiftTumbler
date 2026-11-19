//
//  Box2DTumbler.swift
//  SwiftTumblerBox2D
//
//  Created by Brian Arnold on 11/19/26.
//  Copyright © 2026 Brian Arnold. All rights reserved.
//

// Nothing public uses a C++ type, but C++ interoperability is viral: a Swift module that imports
// this one must turn it on too.
internal import CBox2Dv2
public import SwiftTumbler

/// A tumbler on Box2D 2.0 (Erin Catto's 2007 release), called from Swift directly through C++
/// interoperability.
@MainActor
public final class Box2DTumbler: Tumbler {

    public let tuning: TumblerTuning
    public let bodyCount: Int
    /// The world, made for the box's size when the tumbler starts, and again if it changes.
    private var box: WorldBox?

    /// - Parameters:
    ///   - tuning: The engine's tuning.
    ///   - bodyCount: The number of bodies, 1 to 4.
    public init(tuning: TumblerTuning = .classicPhone, bodyCount: Int) {
        self.tuning = tuning
        self.bodyCount = min(max(bodyCount, 1), 4)
    }

    public func start(in size: SIMD2<Double>, at positions: [SIMD2<Double>]) {
        if box?.size != size {
            box = WorldBox(size: size, bodyCount: bodyCount, tuning: tuning)
        }
        guard let box else { return }
        for (index, position) in positions.prefix(bodyCount).enumerated() {
            box.world.setPosition(Int32(index), position.x, position.y)
        }
        box.world.start()
    }

    public func step(acceleration: SIMD2<Double>, interval: Double) -> TumbleStep {
        guard let box else { return TumbleStep(positions: [], impacts: []) }
        box.world.step(interval, acceleration.x, acceleration.y)
        let positions = (0..<Int32(bodyCount)).map { SIMD2(box.world.positionX($0), box.world.positionY($0)) }
        let impacts = (0..<box.world.impactCount()).compactMap { Self.impact(box.world.impact($0)) }
        return TumbleStep(positions: positions, impacts: impacts)
    }

    public func stop() {
        box?.world.stop()
    }

    private static func impact(_ impact: TumblerImpact) -> Impact? {
        if impact.other >= 0 {
            return .bodies(Int(impact.body), Int(impact.other))
        }
        return Impact.Side(rawValue: Int(impact.wall)).map { .wall(body: Int(impact.body), side: $0) }
    }
}

/// Holds the C++ world, which is noncopyable in Swift, behind a class, so the tumbler can make a
/// new one when the box's size changes.
private final class WorldBox {
    let size: SIMD2<Double>
    var world: TumblerWorld

    init(size: SIMD2<Double>, bodyCount: Int, tuning: TumblerTuning) {
        self.size = size
        world = TumblerWorld(size.x, size.y, Int32(bodyCount),
                             tuning.metersPerPoint, tuning.gravityPerG,
                             tuning.bodyRadius, tuning.linearDamping, tuning.density,
                             tuning.friction, tuning.restitution,
                             tuning.wallInset, tuning.wallFriction)
    }
}

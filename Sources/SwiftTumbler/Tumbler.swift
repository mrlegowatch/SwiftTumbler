//
//  Tumbler.swift
//  SwiftTumbler
//
//  Created by Brian Arnold on 11/19/26.
//  Copyright © 2026 Brian Arnold. All rights reserved.
//

/// A box of a few small bodies that tumble around under the device's acceleration: they bounce
/// off the box's walls and each other, and each step reports where they are and what they hit.
/// An app draws whatever the bodies stand for (coins, dice, tokens) at their positions, and decides
/// what each impact means (a coin turning over, a die showing a new face, a sound).
///
/// Engines adopt it so they can be swapped and compared: `Box2DTumbler` (SwiftTumblerBox2D) and
/// `SpriteKitTumbler` (SwiftTumblerSpriteKit). A tumbler is driven from the main actor, by the
/// accelerometer's updates or the display.
///
/// Positions are the bodies' centers in points, with y down, as SwiftUI and UIKit lay them out.
@MainActor
public protocol Tumbler: AnyObject {

    /// The engine's tuning.
    var tuning: TumblerTuning { get }

    /// The number of bodies.
    var bodyCount: Int { get }

    /// Places the bodies in a box of the given size, at rest, and wakes them.
    func start(in size: SIMD2<Double>, at positions: [SIMD2<Double>])

    /// Advances the box by one acceleration sample.
    ///
    /// - Parameters:
    ///   - acceleration: The device's acceleration in g, in the box's axes (x right, y down).
    ///   - interval: The time since the last sample, in seconds.
    /// - Returns: Where the bodies are, and the impacts that began in this step.
    func step(acceleration: SIMD2<Double>, interval: Double) -> TumbleStep

    /// Stops the bodies and puts them to sleep.
    func stop()
}

/// What a step of a tumbler produced.
public struct TumbleStep: Equatable, Sendable {
    /// The bodies' centers, in points with y down.
    public var positions: [SIMD2<Double>]
    /// The impacts that began in this step.
    public var impacts: [Impact]

    public init(positions: [SIMD2<Double>], impacts: [Impact]) {
        self.positions = positions
        self.impacts = impacts
    }
}

/// A body hitting a wall of the box, or two bodies hitting each other.
public enum Impact: Hashable, Sendable {
    case wall(body: Int, side: Side)
    case bodies(Int, Int)

    /// A wall of the box.
    public enum Side: Int, CaseIterable, Sendable {
        case top, left, bottom, right

        /// Whether the wall runs across the box (top or bottom) rather than down its side.
        public var isHorizontal: Bool { self == .top || self == .bottom }
    }

    /// The bodies in the impact.
    public var bodies: [Int] {
        switch self {
        case .wall(let body, _): [body]
        case .bodies(let first, let second): [first, second]
        }
    }
}

/// A tumbler's tuning, in the units of a Box2D-style engine: points are scaled into meters, and the
/// device's acceleration in g is multiplied into gravity in meters per second squared.
public struct TumblerTuning: Equatable, Sendable {
    public var metersPerPoint: Double
    public var gravityPerG: Double
    /// Each body's radius in meters. In the classic tunings it's much smaller than what an app
    /// draws for it, so the drawings can overlap.
    public var bodyRadius = 0.5
    public var linearDamping = 4.0
    public var density = 2.0
    public var friction = 0.2
    public var restitution = 0.1
    /// The walls: their inset from the box's edges, and their thickness, in points.
    public var wallInset = 4.0
    public var wallFriction = 0.3

    public init(metersPerPoint: Double, gravityPerG: Double) {
        self.metersPerPoint = metersPerPoint
        self.gravityPerG = gravityPerG
    }

    /// The classic tuning for a phone: a few bodies shaken across a box about a phone's width,
    /// heavy and quick to settle.
    public static let classicPhone = TumblerTuning(metersPerPoint: 0.1, gravityPerG: 3000)
    /// The classic tuning for a tablet, whose box is larger.
    public static let classicPad = TumblerTuning(metersPerPoint: 0.08, gravityPerG: 10000)
}

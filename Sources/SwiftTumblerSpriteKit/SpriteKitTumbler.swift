//
//  SpriteKitTumbler.swift
//  SwiftTumblerSpriteKit
//
//  Created by Brian Arnold on 11/19/26.
//  Copyright © 2026 Brian Arnold. All rights reserved.
//

#if canImport(SpriteKit)
public import SpriteKit
public import SwiftTumbler

/// A tumbler on SpriteKit's physics, with a Box2D-style tuning converted from meters.
///
/// SpriteKit steps its physics on its own clock, in a scene that must be on screen: show `scene`
/// (in a `SpriteView` with `.allowsTransparency`, or an `SKView`) behind what the bodies stand for;
/// it draws nothing. A step sets gravity and reports where the bodies are, and the impacts that
/// began since the last step, found by comparing each body's contacts with the last step's.
@MainActor
public final class SpriteKitTumbler: Tumbler {

    public let tuning: TumblerTuning
    public let bodyCount: Int
    /// The scene the physics runs in.
    public let scene = SKScene(size: CGSize(width: 1, height: 1))

    private var bodies: [SKNode] = []
    private var walls: [SKNode] = []
    private var size = SIMD2<Double>.zero
    private var previousImpacts: Set<Impact> = []

    /// SpriteKit's physics counts 150 points to the meter.
    private static let pointsPerSpriteKitMeter = 150.0
    private static let bodyCategory: UInt32 = 1
    private static let wallCategory: UInt32 = 2

    /// - Parameters:
    ///   - tuning: The engine's tuning.
    ///   - bodyCount: The number of bodies.
    public init(tuning: TumblerTuning = .classicPhone, bodyCount: Int) {
        self.tuning = tuning
        self.bodyCount = max(bodyCount, 1)
        scene.backgroundColor = .clear
        scene.scaleMode = .resizeFill
        scene.physicsWorld.gravity = .zero
        scene.isPaused = true
        bodies = (0..<self.bodyCount).map(makeBody)
        bodies.forEach(scene.addChild)
    }

    public func start(in size: SIMD2<Double>, at positions: [SIMD2<Double>]) {
        if size != self.size {
            self.size = size
            scene.size = CGSize(width: size.x, height: size.y)
            makeWalls()
        }
        for (body, position) in zip(bodies, positions) {
            body.position = scenePoint(position)
            body.physicsBody?.velocity = .zero
        }
        previousImpacts = currentImpacts()
        scene.isPaused = false
    }

    public func step(acceleration: SIMD2<Double>, interval: Double) -> TumbleStep {
        let gravity = acceleration * tuning.gravityPerG / tuning.metersPerPoint / Self.pointsPerSpriteKitMeter
        scene.physicsWorld.gravity = CGVector(dx: gravity.x, dy: -gravity.y)
        let impacts = currentImpacts()
        let began = impacts.subtracting(previousImpacts)
        previousImpacts = impacts
        return TumbleStep(positions: bodies.map { boxPoint($0.position) },
                          impacts: began.sorted { $0.bodies.lexicographicallyPrecedes($1.bodies) })
    }

    public func stop() {
        scene.physicsWorld.gravity = .zero
        bodies.forEach { $0.physicsBody?.velocity = .zero }
        scene.isPaused = true
    }

    // MARK: Impacts

    /// The contacts each body has now, as impacts.
    private func currentImpacts() -> Set<Impact> {
        var impacts = Set<Impact>()
        for (index, body) in bodies.enumerated() {
            for contact in body.physicsBody?.allContactedBodies() ?? [] {
                guard let name = contact.node?.name else { continue }
                if let other = Self.index(in: name, prefix: "body") {
                    impacts.insert(.bodies(min(index, other), max(index, other)))
                } else if let wall = Self.index(in: name, prefix: "wall").flatMap(Impact.Side.init(rawValue:)) {
                    impacts.insert(.wall(body: index, side: wall))
                }
            }
        }
        return impacts
    }

    // MARK: Building the box

    private func makeBody(_ index: Int) -> SKNode {
        let node = SKNode()
        node.name = "body\(index)"
        let body = SKPhysicsBody(circleOfRadius: tuning.bodyRadius / tuning.metersPerPoint)
        body.allowsRotation = false
        body.linearDamping = tuning.linearDamping
        body.density = tuning.density
        body.friction = tuning.friction
        body.restitution = tuning.restitution
        body.categoryBitMask = Self.bodyCategory
        body.collisionBitMask = Self.bodyCategory | Self.wallCategory
        body.contactTestBitMask = Self.bodyCategory | Self.wallCategory
        node.physicsBody = body
        return node
    }

    /// The four walls, inset and as thick as the tuning says: top, left, bottom, right.
    private func makeWalls() {
        walls.forEach { $0.removeFromParent() }
        let width = size.x, height = size.y, inset = tuning.wallInset
        let sides: [(center: SIMD2<Double>, size: SIMD2<Double>)] = [
            ([width / 2, inset], [width - 2 * inset, inset]),
            ([inset, height / 2], [inset, height - 2 * inset]),
            ([width / 2, height - inset], [width - 2 * inset, inset]),
            ([width - inset, height / 2], [inset, height - 2 * inset]),
        ]
        walls = sides.enumerated().map { index, side in
            let node = SKNode()
            node.name = "wall\(index)"
            node.position = scenePoint(side.center)
            let body = SKPhysicsBody(rectangleOf: CGSize(width: side.size.x, height: side.size.y))
            body.isDynamic = false
            body.friction = tuning.wallFriction
            body.categoryBitMask = Self.wallCategory
            body.contactTestBitMask = Self.bodyCategory
            node.physicsBody = body
            return node
        }
        walls.forEach(scene.addChild)
    }

    // MARK: Coordinates: the box's y is down, the scene's is up

    private func scenePoint(_ point: SIMD2<Double>) -> CGPoint {
        CGPoint(x: point.x, y: size.y - point.y)
    }

    private func boxPoint(_ point: CGPoint) -> SIMD2<Double> {
        [point.x, size.y - point.y]
    }

    private static func index(in name: String, prefix: String) -> Int? {
        name.hasPrefix(prefix) ? Int(name.dropFirst(prefix.count)) : nil
    }
}
#endif

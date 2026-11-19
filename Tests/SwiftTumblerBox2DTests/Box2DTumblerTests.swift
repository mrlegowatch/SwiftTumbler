//
//  Box2DTumblerTests.swift
//  SwiftTumblerBox2DTests
//
//  Created by Brian Arnold on 11/19/26.
//  Copyright © 2026 Brian Arnold. All rights reserved.
//

import Testing
import SwiftTumbler
import SwiftTumblerBox2D

/// Tests the Box2D tumbler through its Swift interface.
@MainActor
struct Box2DTumblerTests {

    let size = SIMD2<Double>(300, 400)
    let start: [SIMD2<Double>] = [[100, 200], [150, 200], [200, 200]]
    let interval = 1.0 / 30

    @Test func staysPutWithoutAcceleration() {
        let tumbler = Box2DTumbler(bodyCount: 3)
        tumbler.start(in: size, at: start)
        let step = tumbler.step(acceleration: .zero, interval: interval)
        #expect(step.positions.count == 3)
        #expect(step.impacts.isEmpty)
        for (position, expected) in zip(step.positions, start) {
            #expect(abs(position.x - expected.x) < 0.5 && abs(position.y - expected.y) < 0.5)
        }
    }

    @Test func fallsToTheBottomWall() {
        let tumbler = Box2DTumbler(bodyCount: 3)
        tumbler.start(in: size, at: start)
        var step = TumbleStep(positions: [], impacts: [])
        var impacts: [Impact] = []
        for _ in 0..<90 {
            step = tumbler.step(acceleration: [0, 1], interval: interval)
            impacts += step.impacts
        }
        #expect(step.positions.allSatisfy { $0.y > 370 && $0.y < 400 }, "resting on the bottom wall")
        for body in 0..<3 {
            #expect(impacts.contains(.wall(body: body, side: .bottom)))
        }
        #expect(step.impacts.isEmpty, "resting isn't a new impact")
    }

    @Test func bodiesHitEachOther() {
        let tumbler = Box2DTumbler(bodyCount: 2)
        tumbler.start(in: size, at: [[50, 200], [250, 200]])
        var impacts: [Impact] = []
        for _ in 0..<60 {
            impacts += tumbler.step(acceleration: [1, 0], interval: interval).impacts
        }
        #expect(impacts.contains(.bodies(0, 1)), "the left body runs into the right one")
    }

    @Test func aNewSizeMakesANewWorld() {
        let tumbler = Box2DTumbler(bodyCount: 4)
        tumbler.start(in: size, at: start + [[250, 200]])
        tumbler.start(in: [600, 300], at: [[500, 100], [500, 150], [500, 200], [500, 250]])
        let step = tumbler.step(acceleration: [1, 0], interval: interval)
        #expect(step.positions.count == 4)
        #expect(step.positions.allSatisfy { $0.x > 400 }, "in the new world, moving right")
    }
}

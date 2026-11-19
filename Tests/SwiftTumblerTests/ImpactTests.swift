//
//  ImpactTests.swift
//  SwiftTumblerTests
//
//  Created by Brian Arnold on 11/19/26.
//  Copyright © 2026 Brian Arnold. All rights reserved.
//

import Testing
import SwiftTumbler

/// Tests the impacts' bodies and walls, and the classic tunings.
struct ImpactTests {

    @Test func bodies() {
        #expect(Impact.wall(body: 2, side: .left).bodies == [2])
        #expect(Impact.bodies(0, 3).bodies == [0, 3])
    }

    @Test func horizontalWalls() {
        #expect(Impact.Side.allCases.filter(\.isHorizontal) == [.top, .bottom])
    }

    @Test func classicTunings() {
        #expect(TumblerTuning.classicPhone.metersPerPoint == 0.1)
        #expect(TumblerTuning.classicPad.gravityPerG == 10000)
        #expect(TumblerTuning.classicPhone.bodyRadius / TumblerTuning.classicPhone.metersPerPoint == 5,
                "a 5-point body")
    }
}

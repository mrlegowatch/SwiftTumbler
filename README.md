# SwiftTumbler

A box of a few small bodies that tumble around under a device's acceleration: they bounce off the
box's walls and each other, and each step reports where they are and what they hit. An app draws
whatever the bodies stand for (coins, dice, tokens) at their positions, and decides what each impact
means: a coin turning over, a die showing a new face, a sound, a haptic.

## Products

- **SwiftTumbler**: the `Tumbler` protocol and its value types (`TumbleStep`, `Impact`,
  `TumblerTuning`). Swift only.
- **SwiftTumblerBox2D**: `Box2DTumbler`, on Box2D 2.0 through Swift's C++ interoperability. A
  module that imports it must turn on C++ interoperability too
  (`SWIFT_OBJC_INTEROP_MODE = objcxx` in Xcode, `.interoperabilityMode(.Cxx)` in a package).
- **SwiftTumblerSpriteKit**: `SpriteKitTumbler`, on SpriteKit's physics. Its `scene` must be on
  screen (it draws nothing), since SpriteKit steps its physics on its own clock.

The engines share the same tuning, so they can be swapped and compared.

## Using it

```swift
let tumbler: any Tumbler = Box2DTumbler(tuning: .classicPhone, bodyCount: 3)
tumbler.start(in: [width, height], at: restingPositions)

// With each accelerometer update, in the box's axes (x right, y down), in g:
let step = tumbler.step(acceleration: [x, y], interval: 1 / 30)
for impact in step.impacts {
    if case .wall(let body, let side) = impact, side.isHorizontal { /* turn body over */ }
}
```

Positions are the bodies' centers in points, with y down.

## Box2D

`Sources/CBox2Dv2/Box2D` is Erin Catto's Box2D 2.0 (2007), unchanged, under its zlib license
(`Box2D/License.txt`). `TumblerWorld` is a small C++ class over it with a plain interface that
Swift imports directly.

## License

SwiftTumbler is available under the MIT license (`LICENSE`). Box2D keeps its own zlib license, above.

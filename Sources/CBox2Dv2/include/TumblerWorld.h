//
//  TumblerWorld.h
//  CBox2Dv2
//
//  Created by Brian Arnold on 11/19/26.
//  Copyright © 2026 Brian Arnold. All rights reserved.
//

#ifndef TUMBLERWORLD_H
#define TUMBLERWORLD_H

class TumblerWorldImpl;

/// An impact that began in the last step: a body hitting a wall (`wall` is 0 top, 1 left,
/// 2 bottom, 3 right, and `other` is -1) or another body (`other` is its index, and `wall` is -1).
struct TumblerImpact {
    int body;
    int other;
    int wall;
};

/// A Box2D 2.0 box with four walls and up to four small round bodies that gravity (the device's
/// acceleration) tumbles around, for Swift to call directly through C++ interoperability.
///
/// Positions are in points with y down; Box2D's meters are hidden inside. It can be moved but not
/// copied, so Swift imports it as a noncopyable type.
class TumblerWorld {
public:
    /// Creates the box, `width` by `height` points, with `bodyCount` bodies (at most 4) at its
    /// origin until `setPosition` places them.
    TumblerWorld(double width, double height, int bodyCount,
                 double metersPerPoint, double gravityPerG,
                 double bodyRadius, double linearDamping, double density, double friction,
                 double restitution, double wallInset, double wallFriction);
    ~TumblerWorld();

    TumblerWorld(TumblerWorld &&other) noexcept;
    TumblerWorld(const TumblerWorld &) = delete;
    TumblerWorld &operator=(const TumblerWorld &) = delete;
    TumblerWorld &operator=(TumblerWorld &&) = delete;

    /// The number of bodies.
    int bodyCount() const;

    /// Moves a body, in points, and stops it.
    void setPosition(int index, double x, double y);

    /// Clears the impacts, and wakes the bodies.
    void start();

    /// Puts the bodies to sleep.
    void stop();

    /// Steps the box by `interval` seconds, with the device's acceleration in g (x right, y down)
    /// as gravity.
    void step(double interval, double accelerationX, double accelerationY);

    /// A body's position, in points.
    double positionX(int index) const;
    double positionY(int index) const;

    /// The impacts that began in the last step.
    int impactCount() const;
    TumblerImpact impact(int index) const;

private:
    TumblerWorldImpl *impl;
};

#endif

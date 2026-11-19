//
//  TumblerWorld.cpp
//  CBox2Dv2
//
//  Created by Brian Arnold on 11/19/26.
//  Copyright © 2026 Brian Arnold. All rights reserved.
//

#include "TumblerWorld.h"
#include "Box2D/Include/Box2D.h"
#include <map>
#include <set>
#include <utility>
#include <vector>

namespace {

const int maxBodyCount = 4;
const int wallCount = 4;
const int solverIterations = 10;

/// Two things touching: a body, and another body (its index) or a wall (-1 - its index).
using Contact = std::pair<int, int>;

}

/// The Box2D world, its walls and bodies, what's touching, and the impacts of the last step.
///
/// Box2D reports contact points, and a body resting against a wall can lose and gain points from
/// step to step while it stays in contact. So the world counts each pair's points, and an impact is
/// a pair touching at the end of a step that wasn't touching at the end of the one before.
class TumblerWorldImpl : public b2ContactListener {
public:
    TumblerWorldImpl(double width, double height, int count, double metersPerPoint, double gravityPerG)
        : bodyCount(count < 1 ? 1 : (count < maxBodyCount ? count : maxBodyCount)),
          scale(metersPerPoint), gravityPerG(gravityPerG) {
        b2AABB worldAABB;
        worldAABB.lowerBound.Set(0, 0);
        worldAABB.upperBound.Set(width * scale, height * scale);
        world = new b2World(worldAABB, b2Vec2(0, 0), true);
        world->SetContactListener(this);
    }

    ~TumblerWorldImpl() {
        delete world; // destroys its bodies and shapes
    }

    /// The walls, inset from the edges: top, left, bottom, right.
    void createWalls(double width, double height, double inset, double friction) {
        double halfWidth = width / 2, halfHeight = height / 2;
        createWall(0, halfWidth, inset, halfWidth - inset, inset / 2, friction);
        createWall(1, inset, halfHeight, inset / 2, halfHeight - inset, friction);
        createWall(2, halfWidth, height - inset, halfWidth - inset, inset / 2, friction);
        createWall(3, width - inset, halfHeight, inset / 2, halfHeight - inset, friction);
    }

    void createBodies(double radius, double damping, double density, double friction, double restitution) {
        for (int i = 0; i < bodyCount; ++i) {
            b2BodyDef bodyDef;
            bodyDef.linearDamping = damping;
            bodyDef.fixedRotation = true;
            b2Body *body = world->CreateBody(&bodyDef);
            b2CircleDef def;
            def.density = density;
            def.friction = friction;
            def.radius = radius;
            def.restitution = restitution;
            def.localPosition.Set(0, 0);
            bodyShape[i] = body->CreateShape(&def);
            body->SetMassFromShapes();
            bodies[i] = body;
        }
    }

    void wake() {
        for (int i = 0; i < bodyCount; ++i) bodies[i]->WakeUp();
    }

    void sleep() {
        for (int i = 0; i < bodyCount; ++i) bodies[i]->PutToSleep();
    }

    void step(double interval, double accelerationX, double accelerationY) {
        world->SetGravity(b2Vec2(gravityPerG * accelerationX, gravityPerG * accelerationY));
        wake(); // gravity changed
        world->Step(interval, solverIterations);
        std::set<Contact> now = touchingNow();
        impacts.clear();
        for (const Contact &contact : now) {
            if (previous.count(contact) == 0) impacts.push_back(impact(contact));
        }
        previous = now;
    }

    /// Starts counting impacts from what's touching now.
    void resetImpacts() {
        impacts.clear();
        previous = touchingNow();
    }

    // b2ContactListener: a contact point began or ended.

    void Add(const b2ContactPoint *point) override {
        Contact contact;
        if (contactFor(point, contact)) ++touching[contact];
    }

    void Remove(const b2ContactPoint *point) override {
        Contact contact;
        if (!contactFor(point, contact)) return;
        auto found = touching.find(contact);
        if (found != touching.end() && --found->second <= 0) touching.erase(found);
    }

    const int bodyCount;
    const double scale;
    const double gravityPerG;
    b2World *world = nullptr;
    b2Body *bodies[maxBodyCount] = {};
    std::vector<TumblerImpact> impacts;

private:
    /// The number of contact points of each pair touching now.
    std::map<Contact, int> touching;
    /// The pairs touching at the end of the last step.
    std::set<Contact> previous;

    std::set<Contact> touchingNow() const {
        std::set<Contact> now;
        for (const auto &entry : touching) now.insert(entry.first);
        return now;
    }

    /// The pair a contact point is between, if it's a body and a wall or two bodies.
    bool contactFor(const b2ContactPoint *point, Contact &contact) const {
        int first = bodyIndex(point->shape1), second = bodyIndex(point->shape2);
        if (first >= 0 && second >= 0) {
            contact = first < second ? Contact(first, second) : Contact(second, first);
            return true;
        }
        if (first < 0 && second < 0) return false;
        int wall = wallIndex(first >= 0 ? point->shape2 : point->shape1);
        if (wall < 0) return false;
        contact = Contact(first >= 0 ? first : second, -1 - wall);
        return true;
    }

    static TumblerImpact impact(const Contact &contact) {
        if (contact.second >= 0) return { contact.first, contact.second, -1 };
        return { contact.first, -1, -1 - contact.second };
    }

    b2Shape *bodyShape[maxBodyCount] = {};
    b2Shape *wallShape[wallCount] = {};

    int bodyIndex(const b2Shape *shape) const {
        for (int i = 0; i < bodyCount; ++i) if (bodyShape[i] == shape) return i;
        return -1;
    }

    int wallIndex(const b2Shape *shape) const {
        for (int i = 0; i < wallCount; ++i) if (wallShape[i] == shape) return i;
        return -1;
    }

    void createWall(int index, double x, double y, double halfWidth, double halfHeight, double friction) {
        b2BodyDef bodyDef;
        bodyDef.position.Set(x * scale, y * scale);
        b2Body *body = world->CreateBody(&bodyDef);
        b2PolygonDef shapeDef;
        shapeDef.friction = friction;
        shapeDef.SetAsBox(halfWidth * scale, halfHeight * scale);
        wallShape[index] = body->CreateShape(&shapeDef);
    }
};

TumblerWorld::TumblerWorld(double width, double height, int bodyCount,
                           double metersPerPoint, double gravityPerG,
                           double bodyRadius, double linearDamping, double density, double friction,
                           double restitution, double wallInset, double wallFriction)
    : impl(new TumblerWorldImpl(width, height, bodyCount, metersPerPoint, gravityPerG)) {
    impl->createWalls(width, height, wallInset, wallFriction);
    impl->createBodies(bodyRadius, linearDamping, density, friction, restitution);
}

TumblerWorld::~TumblerWorld() {
    delete impl;
}

TumblerWorld::TumblerWorld(TumblerWorld &&other) noexcept : impl(other.impl) {
    other.impl = nullptr;
}

int TumblerWorld::bodyCount() const {
    return impl ? impl->bodyCount : 0;
}

void TumblerWorld::setPosition(int index, double x, double y) {
    if (!impl || index < 0 || index >= impl->bodyCount) return;
    b2Body *body = impl->bodies[index];
    body->SetXForm(b2Vec2(x * impl->scale, y * impl->scale), 0);
    body->SetLinearVelocity(b2Vec2(0, 0));
}

void TumblerWorld::start() {
    if (!impl) return;
    impl->resetImpacts();
    impl->wake();
}

void TumblerWorld::stop() {
    if (!impl) return;
    for (int i = 0; i < impl->bodyCount; ++i) impl->bodies[i]->SetLinearVelocity(b2Vec2(0, 0));
    impl->sleep();
}

void TumblerWorld::step(double interval, double accelerationX, double accelerationY) {
    if (impl && interval > 0) impl->step(interval, accelerationX, accelerationY);
}

double TumblerWorld::positionX(int index) const {
    if (!impl || index < 0 || index >= impl->bodyCount) return 0;
    return impl->bodies[index]->GetPosition().x / impl->scale;
}

double TumblerWorld::positionY(int index) const {
    if (!impl || index < 0 || index >= impl->bodyCount) return 0;
    return impl->bodies[index]->GetPosition().y / impl->scale;
}

int TumblerWorld::impactCount() const {
    return impl ? static_cast<int>(impl->impacts.size()) : 0;
}

TumblerImpact TumblerWorld::impact(int index) const {
    if (!impl || index < 0 || index >= impactCount()) return { -1, -1, -1 };
    return impl->impacts[index];
}

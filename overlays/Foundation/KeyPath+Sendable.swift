// Copyright (C) 2026 Lubos Dolezel
//
// The package helper that swift-foundation's KeyPathComparator stores its key paths through. Upstream defines it in
// Predicate/PredicateExpression.swift, which the overlay does not compile.

extension KeyPath {
    package var _unsafeAssumeSendable: KeyPath<Root, Value> & Sendable {
        unsafeBitCast(self, to: (KeyPath<Root, Value> & Sendable).self)
    }
}

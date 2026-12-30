// SPDX-License-Identifier: BSD-2-Clause
// Exports of Apple's libswiftCore that the published standard library sources do not have: Apple builds with a longer list of
// pre-specializations than Prespecialize.swift.  The stubs are declared as the Swift.swiftinterface of the macOS SDK declares
// them (@_specializeExtension, @usableFromInline); the type arguments are the ones the exported names of Apple's library carry.
// Added to the Core build by cmake/concurrency-extra.cmake; the Swift checkout stays untouched.

@_specializeExtension
extension Dictionary._Variant {
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: setValue(_:forKey:), where Key == String, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: setValue(_:forKey:), where Key == String, Value == AnyHashable)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: setValue(_:forKey:), where Key == String, Value == Any)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: setValue(_:forKey:), where Key == AnyHashable, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: setValue(_:forKey:), where Key == AnyHashable, Value == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_setValue(_: __owned Value, forKey: Key) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: removeValue(forKey:), where Key == String, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: removeValue(forKey:), where Key == String, Value == AnyHashable)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: removeValue(forKey:), where Key == String, Value == Any)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: removeValue(forKey:), where Key == AnyHashable, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: removeValue(forKey:), where Key == AnyHashable, Value == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_removeValue(forKey: Key) -> Value? { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: isUniquelyReferenced(), where Key == String, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: isUniquelyReferenced(), where Key == String, Value == AnyHashable)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: isUniquelyReferenced(), where Key == String, Value == Any)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: isUniquelyReferenced(), where Key == AnyHashable, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: isUniquelyReferenced(), where Key == AnyHashable, Value == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_isUniquelyReferenced() -> Bool { Builtin.unreachable() }
}

@_specializeExtension
extension _NativeDictionary {
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _copyOrMoveAndResize(capacity:moveElements:), where Key == String, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _copyOrMoveAndResize(capacity:moveElements:), where Key == String, Value == AnyHashable)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _copyOrMoveAndResize(capacity:moveElements:), where Key == String, Value == Any)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _copyOrMoveAndResize(capacity:moveElements:), where Key == AnyHashable, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _copyOrMoveAndResize(capacity:moveElements:), where Key == AnyHashable, Value == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize__copyOrMoveAndResize(capacity: Int, moveElements: Bool) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: copy(), where Key == String, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: copy(), where Key == String, Value == AnyHashable)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: copy(), where Key == String, Value == Any)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: copy(), where Key == AnyHashable, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: copy(), where Key == AnyHashable, Value == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_copy() { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: mutatingFind(_:isUnique:), where Key == String, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: mutatingFind(_:isUnique:), where Key == String, Value == AnyHashable)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: mutatingFind(_:isUnique:), where Key == String, Value == Any)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: mutatingFind(_:isUnique:), where Key == AnyHashable, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: mutatingFind(_:isUnique:), where Key == AnyHashable, Value == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_mutatingFind(_ key: Key, isUnique: Bool) -> (bucket: _HashTable.Bucket, found: Bool) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _insert(at:key:value:), where Key == String, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _insert(at:key:value:), where Key == String, Value == AnyHashable)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _insert(at:key:value:), where Key == String, Value == Any)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _insert(at:key:value:), where Key == AnyHashable, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _insert(at:key:value:), where Key == AnyHashable, Value == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  func __specialize__insert(at: _NativeDictionary<Key, Value>.Bucket, key: __owned Key, value: __owned Value) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: ensureUnique(isUnique:capacity:), where Key == String, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: ensureUnique(isUnique:capacity:), where Key == String, Value == AnyHashable)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: ensureUnique(isUnique:capacity:), where Key == String, Value == Any)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: ensureUnique(isUnique:capacity:), where Key == AnyHashable, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: ensureUnique(isUnique:capacity:), where Key == AnyHashable, Value == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_ensureUnique(isUnique: Bool, capacity: Int) -> Bool { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: uncheckedRemove(at:isUnique:), where Key == String, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: uncheckedRemove(at:isUnique:), where Key == String, Value == AnyHashable)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: uncheckedRemove(at:isUnique:), where Key == String, Value == Any)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: uncheckedRemove(at:isUnique:), where Key == AnyHashable, Value == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: uncheckedRemove(at:isUnique:), where Key == AnyHashable, Value == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_uncheckedRemove(at: _HashTable.Bucket, isUnique: Bool) -> (key: Key, value: Value) { Builtin.unreachable() }
}

@_specializeExtension
extension __RawDictionaryStorage {
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: find(_:hashValue:), where T == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: find(_:hashValue:), where T == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  func __specialize_find<T: Hashable>(_: T, hashValue: Int) -> (bucket: _HashTable.Bucket, found: Bool) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: find(_:), where T == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: find(_:), where T == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  func __specialize_find<T: Hashable>(_: T) -> (bucket: _HashTable.Bucket, found: Bool) { Builtin.unreachable() }
}

@_specializeExtension
extension Array {
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _checkSubscript(_:wasNativeTypeChecked:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _checkSubscript(_:wasNativeTypeChecked:), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  func __specialize__checkSubscript(_: Int, wasNativeTypeChecked: Bool) -> _DependenceToken { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _adoptStorage(_:count:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _adoptStorage(_:count:), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  static func __specialize__adoptStorage(_: __owned _ContiguousArrayStorage<Element>, count: Int) -> ([Element], UnsafeMutablePointer<Element>) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _endMutation(), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _endMutation(), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize__endMutation() { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _createNewBuffer(bufferIsUnique:minimumCapacity:growForAppend:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _createNewBuffer(bufferIsUnique:minimumCapacity:growForAppend:), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize__createNewBuffer(bufferIsUnique: Bool, minimumCapacity: Int, growForAppend: Bool) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _makeUniqueAndReserveCapacityIfNotUnique(), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _makeUniqueAndReserveCapacityIfNotUnique(), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize__makeUniqueAndReserveCapacityIfNotUnique() { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _appendElementAssumeUniqueAndCapacity(_:newElement:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _appendElementAssumeUniqueAndCapacity(_:newElement:), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize__appendElementAssumeUniqueAndCapacity(_: Int, newElement: __owned Element) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: append(_:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: append(_:), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_append(_: __owned Element) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: append(contentsOf:), where Element == String, S == Array<String>)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: append(contentsOf:), where Element == String, S == Set<String>)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: append(contentsOf:), where Element == Any, S == Array<Any>)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_append<S: Sequence>(contentsOf: __owned S) where Element == S.Element { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _reserveCapacityImpl(minimumCapacity:growForAppend:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _reserveCapacityImpl(minimumCapacity:growForAppend:), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize__reserveCapacityImpl(minimumCapacity: Int, growForAppend: Bool) { Builtin.unreachable() }
}

@_specializeExtension
extension _ArrayBuffer {
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _consumeAndCreateNew(bufferIsUnique:minimumCapacity:growForAppend:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _consumeAndCreateNew(bufferIsUnique:minimumCapacity:growForAppend:), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  func __specialize__consumeAndCreateNew(bufferIsUnique: Bool, minimumCapacity: Int, growForAppend: Bool) -> _ArrayBuffer<Element> { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: isMutableAndUniquelyReferenced(), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: isMutableAndUniquelyReferenced(), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_isMutableAndUniquelyReferenced() -> Bool { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: isUniquelyReferenced(), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: isUniquelyReferenced(), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_isUniquelyReferenced() -> Bool { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: beginCOWMutation(), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: beginCOWMutation(), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_beginCOWMutation() -> Bool { Builtin.unreachable() }

  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  var __specialize_firstElementAddress: UnsafeMutablePointer<Element> {
    @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: firstElementAddress, where Element == String)
    @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: firstElementAddress, where Element == Any)
    get { Builtin.unreachable() }
  }

  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  var __specialize__native: _ContiguousArrayBuffer<Element> {
    @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _native, where Element == String)
    @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _native, where Element == Any)
    get { Builtin.unreachable() }
  }

  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  var __specialize_immutableCount: Int {
    @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: immutableCount, where Element == String)
    @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: immutableCount, where Element == Any)
    get { Builtin.unreachable() }
  }
}

@_specializeExtension
extension ContiguousArray {
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _endMutation(), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _endMutation(), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize__endMutation() { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _createNewBuffer(bufferIsUnique:minimumCapacity:growForAppend:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _createNewBuffer(bufferIsUnique:minimumCapacity:growForAppend:), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize__createNewBuffer(bufferIsUnique: Bool, minimumCapacity: Int, growForAppend: Bool) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _makeUniqueAndReserveCapacityIfNotUnique(), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _makeUniqueAndReserveCapacityIfNotUnique(), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize__makeUniqueAndReserveCapacityIfNotUnique() { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _appendElementAssumeUniqueAndCapacity(_:newElement:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _appendElementAssumeUniqueAndCapacity(_:newElement:), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize__appendElementAssumeUniqueAndCapacity(_: Int, newElement: __owned Element) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: append(_:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: append(_:), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_append(_: __owned Element) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: append(contentsOf:), where Element == String, S == Array<String>)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: append(contentsOf:), where Element == String, S == Set<String>)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: append(contentsOf:), where Element == Any, S == Array<Any>)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_append<S: Sequence>(contentsOf: __owned S) where Element == S.Element { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _reserveCapacityImpl(minimumCapacity:growForAppend:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _reserveCapacityImpl(minimumCapacity:growForAppend:), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize__reserveCapacityImpl(minimumCapacity: Int, growForAppend: Bool) { Builtin.unreachable() }
}

@_specializeExtension
extension _ContiguousArrayBuffer {
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _consumeAndCreateNew(bufferIsUnique:minimumCapacity:growForAppend:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _consumeAndCreateNew(bufferIsUnique:minimumCapacity:growForAppend:), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  func __specialize__consumeAndCreateNew(bufferIsUnique: Bool, minimumCapacity: Int, growForAppend: Bool) -> _ContiguousArrayBuffer<Element> { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: isMutableAndUniquelyReferenced(), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: isMutableAndUniquelyReferenced(), where Element == Any)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_isMutableAndUniquelyReferenced() -> Bool { Builtin.unreachable() }
}

@_specializeExtension
extension Set {
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: contains(_:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: contains(_:), where Element == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  func __specialize_contains(_: Element) -> Bool { Builtin.unreachable() }
}

@_specializeExtension
extension Set._Variant {
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: insert(_:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: insert(_:), where Element == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_insert(_: __owned Element) -> (inserted: Bool, memberAfterInsert: Element) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: remove(_:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: remove(_:), where Element == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_remove(_: Element) -> Element? { Builtin.unreachable() }
}

@_specializeExtension
extension Sequence {
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _copyContents(initializing:), where Self == Array<String>)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _copyContents(initializing:), where Self == Set<String>)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  __consuming func __specialize__copyContents(initializing: UnsafeMutableBufferPointer<Element>) -> (Iterator, Int) { Builtin.unreachable() }
}

@_specializeExtension
extension _NativeSet {
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: copyAndResize(capacity:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: copyAndResize(capacity:), where Element == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_copyAndResize(capacity: Int) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: copy(), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: copy(), where Element == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_copy() { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: index(after:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: index(after:), where Element == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  func __specialize_index(after: Set<Element>.Index) -> Set<Element>.Index { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: resize(capacity:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: resize(capacity:), where Element == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_resize(capacity: Int) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _delete(at:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _delete(at:), where Element == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize__delete(at: _HashTable.Bucket) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: insertNew(_:at:isUnique:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: insertNew(_:at:isUnique:), where Element == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  mutating func __specialize_insertNew(_: __owned Element, at: _HashTable.Bucket, isUnique: Bool) { Builtin.unreachable() }

  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _unsafeInsertNew(_:at:), where Element == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _unsafeInsertNew(_:at:), where Element == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  func __specialize__unsafeInsertNew(_: __owned Element, at: _HashTable.Bucket) { Builtin.unreachable() }
}

@_specializeExtension
extension Optional {
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: ==(_:_:), where Wrapped == String)
  @_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: ==(_:_:), where Wrapped == AnyHashable)
  @available(SwiftStdlib 5.5, *)
  @usableFromInline
  static func __specialize_equals(lhs: Wrapped?, rhs: Wrapped?) -> Bool { Builtin.unreachable() }
}

@_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _dictionaryUpCast(_:), where DerivedKey == String, DerivedValue == AnyHashable, BaseKey == AnyHashable, BaseValue == Any)
@_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _dictionaryUpCast(_:), where DerivedKey == String, DerivedValue == AnyHashable, BaseKey == String, BaseValue == Any)
@available(SwiftStdlib 5.5, *)
@usableFromInline
func __specialize_dictionaryUpCast<DerivedKey: Hashable, DerivedValue, BaseKey: Hashable, BaseValue>(_ source: Dictionary<DerivedKey, DerivedValue>) -> Dictionary<BaseKey, BaseValue> { Builtin.unreachable() }

@_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _copyCollectionToContiguousArray(_:), where C == Array<String>)
@_specialize(exported: true, availability: SwiftStdlib 5.5, *; target: _copyCollectionToContiguousArray(_:), where C == Set<String>)
@available(SwiftStdlib 5.5, *)
@usableFromInline
func __specialize_copyCollectionToContiguousArray<C: Collection>(_ source: C) -> ContiguousArray<C.Element> { Builtin.unreachable() }

"
Regressions for duplicate close, stale cleanup, reopening, and retained native parent ownership.
"
Class {
	#name : 'GtkPopoverLifecycleTest',
	#superclass : 'TestCase',
	#instVars : [
		'adapter',
		'popover',
		'parent'
	],
	#category : 'Spec-GtkBackendTests',
	#package : 'Spec-GtkBackendTests'
}

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTest >> assertReleased [

	self assert: popover referenceCount equals: 0.
	self assert: parent referenceCount equals: 1.
	self assert: popover getHandle isNull.
	self assert: adapter releaseCount equals: 1
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTest >> setUp [

	super setUp.
	adapter := GtkPopoverLifecycleProbeAdapter new.
	popover := GtkPopoverLifecycleTestWidget new.
	parent := GtkPopoverLifecycleTestWidget new.
	adapter openPopover: popover relativeTo: parent
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTest >> testChildIsRetainedWhileItIsDetached [
	| child |

	child := GtkPopoverLifecycleTestWidget new.
	popover child: child.
	adapter unregister: popover.
	adapter flushCleanup.
	self assert: popover childReferencesOnRemoval equals: 2.
	self assert: child referenceCount equals: 0.
	self assertReleased
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTest >> testCleanupFailureStillReleasesOwnedReferences [

	popover afterUnparent: [ self error: 'Injected cleanup error' ].
	adapter unregister: popover.
	self should: [ adapter flushCleanup ] raise: Error.
	self assertReleased
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTest >> testDuplicateCloseQueuesOneCleanup [

	adapter unregister: popover.
	adapter unregister: popover.
	self assert: adapter cleanupCount equals: 1.
	self assert: adapter focusCount equals: 1.
	adapter flushSystem.
	adapter flushCleanup.
	self assert: adapter closedCount equals: 1.
	self assert: popover unparentCount equals: 1.
	self assertReleased
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTest >> testNewPopoverCanOpenDuringOldNativeCleanup [
	| nextPopover nextParent |

	nextPopover := GtkPopoverLifecycleTestWidget new.
	nextParent := GtkPopoverLifecycleTestWidget new.
	popover afterUnparent: [ adapter openPopover: nextPopover relativeTo: nextParent ].
	adapter unregister: popover.
	adapter flushCleanup.
	self assertReleased.
	self assert: adapter widget identicalTo: nextPopover.
	self assert: nextPopover referenceCount equals: 2.
	adapter unregister: nextPopover.
	adapter flushCleanup.
	self assert: nextPopover referenceCount equals: 0.
	self assert: nextParent referenceCount equals: 1.
	self assert: adapter releaseCount equals: 2
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTest >> testParentRemainsRetainedUntilCleanup [

	adapter unregister: popover.
	popover unparent.
	parent objectUnref.
	self assert: parent referenceCount equals: 1.
	adapter flushCleanup.
	self assert: parent referenceCount equals: 0.
	self assert: popover referenceCount equals: 0.
	self assert: popover unparentCount equals: 1
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTest >> testProbeIsExcludedFromProductionAdapterBindings [

	self assert: GtkPopoverLifecycleProbeAdapter isAbstract
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTest >> testReentrantCloseDoesNotScheduleAnotherCleanup [

	popover afterUnparent: [ adapter unregister: popover ].
	adapter unregister: popover.
	adapter flushCleanup.
	self assert: adapter cleanupCount equals: 0.
	self assert: adapter focusCount equals: 1.
	self assertReleased
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTest >> testReopenCancelsOldCleanupWithoutTakingMoreReferences [

	adapter unregister: popover.
	adapter openPopover: popover relativeTo: parent.
	adapter flushCleanup.
	adapter flushSystem.
	self assert: popover isValidHandle.
	self assert: popover referenceCount equals: 2.
	self assert: parent referenceCount equals: 2.
	self assert: popover unparentCount equals: 0.
	self assert: adapter closedCount equals: 0.
	self assert: adapter openedCount equals: 1.
	adapter unregister: popover.
	adapter flushCleanup.
	self assertReleased
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTest >> testReopenThenCloseRejectsTheOlderCleanupEpoch [

	adapter unregister: popover.
	adapter openPopover: popover relativeTo: parent.
	adapter unregister: popover.
	self assert: adapter cleanupCount equals: 2.
	adapter flushCleanup.
	adapter flushSystem.
	self assert: adapter closedCount equals: 1.
	self assert: popover unparentCount equals: 1.
	self assertReleased
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTest >> testReopenUnderDifferentParentBalancesBothParents [
	| nextParent |

	nextParent := GtkPopoverLifecycleTestWidget new.
	adapter unregister: popover.
	adapter openPopover: popover relativeTo: nextParent.
	adapter flushCleanup.
	self assert: parent referenceCount equals: 1.
	self assert: nextParent referenceCount equals: 2.
	self assert: popover isValidHandle.
	adapter unregister: popover.
	adapter flushCleanup.
	self assert: popover referenceCount equals: 0.
	self assert: nextParent referenceCount equals: 1.
	self assert: adapter releaseCount equals: 1
]

"
Runs the real popover lifecycle with deterministic queues and fake native reference release.
"
Class {
	#name : 'GtkPopoverLifecycleProbeAdapter',
	#superclass : 'GtkPopoverAdapter',
	#instVars : [
		'cleanupActions',
		'systemActions',
		'registeredWindows',
		'nativeWidgets',
		'releasedHandles',
		'closedCount',
		'openedCount',
		'focusCount'
	],
	#category : 'Spec-GtkBackendTests',
	#package : 'Spec-GtkBackendTests'
}

{ #category : 'testing' }
GtkPopoverLifecycleProbeAdapter class >> isAbstract [

	^ true
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> announceClosed [

	closedCount := closedCount + 1
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> announceOpened [

	openedCount := openedCount + 1
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> cleanupCount [

	^ cleanupActions size
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> closedCount [

	^ closedCount
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> enqueuePopoverCleanup: aBlock [

	cleanupActions add: aBlock
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> flushCleanup [

	[ cleanupActions isNotEmpty ] whileTrue: [ cleanupActions removeFirst value ]
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> flushSystem [

	[ systemActions isNotEmpty ] whileTrue: [ systemActions removeFirst value ]
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> focusCount [

	^ focusCount
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> initialize [

	super initialize.
	cleanupActions := OrderedCollection new.
	systemActions := OrderedCollection new.
	registeredWindows := IdentitySet new.
	nativeWidgets := Dictionary new.
	releasedHandles := OrderedCollection new.
	closedCount := 0.
	openedCount := 0.
	focusCount := 0
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> openPopover: aPopover relativeTo: aParent [

	widget := aPopover.
	self register: aPopover relativeTo: aParent.
	self announceOpenedFor: popoverEpoch
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> openedCount [

	^ openedCount
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> popoverPresenterAdapters [

	^ #()
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> registerPopoverWindow: aPopover [

	registeredWindows add: aPopover.
	nativeWidgets at: aPopover getHandle asInteger put: aPopover
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> releaseCount [

	^ releasedHandles size
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> restorePopoverFocus [

	focusCount := focusCount + 1
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> runInSystem: aBlock [

	systemActions add: aBlock
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> unrefPopoverHandle: aHandle [

	releasedHandles add: aHandle asInteger.
	(nativeWidgets removeKey: aHandle asInteger) objectUnref
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleProbeAdapter >> unregisterPopoverWindow: aPopover [

	registeredWindows remove: aPopover ifAbsent: [ ]
]

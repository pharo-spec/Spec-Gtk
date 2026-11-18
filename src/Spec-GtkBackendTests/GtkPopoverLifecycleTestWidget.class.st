"
Test double for native widget and parent reference ownership. It never calls GTK.
"
Class {
	#name : 'GtkPopoverLifecycleTestWidget',
	#superclass : 'Object',
	#instVars : [
		'handle',
		'references',
		'floating',
		'parent',
		'child',
		'unparentCount',
		'afterUnparent',
		'childReferencesOnRemoval'
	],
	#category : 'Spec-GtkBackendTests',
	#package : 'Spec-GtkBackendTests'
}

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> afterUnparent: aBlock [

	afterUnparent := aBlock
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> child [

	^ child
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> child: aWidget [

	child ifNotNil: [
		childReferencesOnRemoval := child referenceCount.
		child objectUnref ].
	child := aWidget isNullOrNil ifTrue: [ nil ] ifFalse: [ aWidget ]
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> childReferencesOnRemoval [

	^ childReferencesOnRemoval
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> getHandle [

	^ handle
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> initialize [

	super initialize.
	handle := ExternalAddress fromAddress: self identityHash + 1024.
	references := 1.
	floating := true.
	unparentCount := 0
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> isNullOrNil [

	^ handle isNull
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> isValidHandle [

	^ handle isNull not
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> objectRef [

	references := references + 1
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> objectUnref [

	references := references - 1.
	references < 0 ifTrue: [ self error: 'Native reference released twice' ]
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> parent [

	^ parent
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> parent: aWidget [

	parent := aWidget.
	floating
		ifTrue: [ floating := false ]
		ifFalse: [ self objectRef ]
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> referenceCount [

	^ references
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> unparent [

	parent ifNil: [ self error: 'Already unparented' ].
	unparentCount := unparentCount + 1.
	parent := nil.
	self objectUnref.
	afterUnparent ifNotNil: [ afterUnparent value ]
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> unparentCount [

	^ unparentCount
]

{ #category : 'tests - lifecycle' }
GtkPopoverLifecycleTestWidget >> withObjectReferenceDo: aBlock [

	self objectRef.
	^ aBlock ensure: [ self objectUnref ]
]

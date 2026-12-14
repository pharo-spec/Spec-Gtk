"
I model native text-buffer reference ownership without GTK. Styling lifetime tests use me to simulate a view dropping its last reference during a style pass.
"
Class {
	#name : 'GtkCodeStylingLifetimeBuffer',
	#superclass : 'Object',
	#instVars : [
		'references',
		'events'
	],
	#category : 'Spec-GtkBackendTests',
	#package : 'Spec-GtkBackendTests'
}

{ #category : 'accessing' }
GtkCodeStylingLifetimeBuffer >> events [

	^ events asArray
]

{ #category : 'initialization' }
GtkCodeStylingLifetimeBuffer >> initialize [

	super initialize.
	references := 1.
	events := OrderedCollection new
]

{ #category : 'referencing' }
GtkCodeStylingLifetimeBuffer >> objectRef [

	references := references + 1.
	events add: #ref
]

{ #category : 'referencing' }
GtkCodeStylingLifetimeBuffer >> objectUnref [

	references := references - 1.
	events add: #unref
]

{ #category : 'accessing' }
GtkCodeStylingLifetimeBuffer >> references [

	^ references
]

{ #category : 'referencing' }
GtkCodeStylingLifetimeBuffer >> releaseViewReference [

	references := references - 1.
	events add: #releaseView
]

{ #category : 'accessing' }
GtkCodeStylingLifetimeBuffer >> text [

	references > 0 ifFalse: [ self error: 'The native buffer was destroyed' ].
	events add: #read.
	^ '42'
]

{ #category : 'accessing' }
GtkCodeStylingLifetimeBuffer >> userActionDuring: aBlock [

	events add: #begin.
	^ aBlock ensure: [ events add: #end ]
]

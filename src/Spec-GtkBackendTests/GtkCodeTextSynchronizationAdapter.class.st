"
A code adapter fixture with a real GTK source buffer and a controllable system queue. It exposes callback interleavings deterministically without changing the application's run loop.
"
Class {
	#name : 'GtkCodeTextSynchronizationAdapter',
	#superclass : 'GtkCodeAdapter',
	#instVars : [
		'textBuffer',
		'systemActions'
	],
	#category : 'Spec-GtkBackendTests',
	#package : 'Spec-GtkBackendTests'
}

{ #category : 'initialization' }
GtkCodeTextSynchronizationAdapter >> createTextBuffer [

	textBuffer := GRunLoop defer: [ self newTextBufferForText: '' ]
]

{ #category : 'testing' }
GtkCodeTextSynchronizationAdapter >> deleteAllText [

	GRunLoop defer: [ textBuffer deleteAll ]
]

{ #category : 'initialization' }
GtkCodeTextSynchronizationAdapter >> initialize [

	super initialize.
	systemActions := OrderedCollection new.
	model := SpCodePresenter newApplication: (SpApplication new useBackend: #Gtk).
	model withoutSyntaxHighlight.
	model adapter: self
]

{ #category : 'api' }
GtkCodeTextSynchronizationAdapter >> innerWidgetDo: aBlock [

	self isNativeViewRetired ifTrue: [ ^ nil ].
	^ GRunLoop defer: [ aBlock value: textBuffer ]
]

{ #category : 'testing' }
GtkCodeTextSynchronizationAdapter >> insertText: aString [

	GRunLoop defer: [ textBuffer appendText: aString ]
]

{ #category : 'testing' }
GtkCodeTextSynchronizationAdapter >> nativeText [

	^ GRunLoop defer: [ textBuffer text ]
]

{ #category : 'testing' }
GtkCodeTextSynchronizationAdapter >> redo [

	GRunLoop defer: [ textBuffer redo ]
]

{ #category : 'releasing' }
GtkCodeTextSynchronizationAdapter >> releaseTestBuffer [

	self retireNativeView.
	systemActions removeAll.
	textBuffer ifNotNil: [
		GRunLoop defer: [
			textBuffer disconnectAll.
			textBuffer objectUnrefNow ].
		textBuffer := nil ]
]

{ #category : 'testing' }
GtkCodeTextSynchronizationAdapter >> runAllSystemActions [

	[ systemActions isEmpty ] whileFalse: [
		systemActions removeFirst value ]
]

{ #category : 'private' }
GtkCodeTextSynchronizationAdapter >> runInSystem: aBlock [

	systemActions add: aBlock
]

{ #category : 'testing' }
GtkCodeTextSynchronizationAdapter >> runLastSystemAction [

	systemActions removeLast value
]

{ #category : 'building' }
GtkCodeTextSynchronizationAdapter >> setText: aString to: aBuffer [
	"Emulate replacement of a code buffer without emitting its initial changed signal."

	GRunLoop defer: [
		aBuffer blockCallback: GChangedCallback signalName during: [
			aBuffer text: aString ] ]
]

{ #category : 'testing' }
GtkCodeTextSynchronizationAdapter >> undo [

	GRunLoop defer: [ textBuffer undo ]
]

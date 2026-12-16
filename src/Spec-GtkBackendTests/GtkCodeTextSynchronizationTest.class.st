"
Regression tests for GTK source-buffer changes reaching a code presenter across asynchronous system updates. The fixture controls dispatch order while retaining real GTK changed signals.
"
Class {
	#name : 'GtkCodeTextSynchronizationTest',
	#superclass : 'TestCase',
	#instVars : [
		'adapter'
	],
	#category : 'Spec-GtkBackendTests',
	#package : 'Spec-GtkBackendTests'
}

{ #category : 'running' }
GtkCodeTextSynchronizationTest >> setUp [

	super setUp.
	adapter := GtkCodeTextSynchronizationAdapter new.
	adapter createTextBuffer
]

{ #category : 'running' }
GtkCodeTextSynchronizationTest >> tearDown [

	[ adapter ifNotNil: [ adapter releaseTestBuffer ] ]
		ensure: [ super tearDown ]
]

{ #category : 'tests' }
GtkCodeTextSynchronizationTest >> testChangeDuringPresenterNotificationIsNotLost [

	adapter presenter whenTextChangedDo: [ :text |
		text = 'first' ifTrue: [ adapter insertText: ' second' ] ].
	adapter insertText: 'first'.
	adapter runAllSystemActions.
	self assert: adapter nativeText equals: 'first second'.
	self assert: adapter presenter text equals: adapter nativeText
]

{ #category : 'tests' }
GtkCodeTextSynchronizationTest >> testEmptyBufferReachesPresenter [

	adapter insertText: 'first'.
	adapter runAllSystemActions.
	adapter deleteAllText.
	adapter runAllSystemActions.
	self assert: adapter nativeText equals: ''.
	self assert: adapter presenter text equals: ''
]

{ #category : 'tests' }
GtkCodeTextSynchronizationTest >> testIndependentEditorsDoNotSharePendingText [
	| otherAdapter |

	otherAdapter := GtkCodeTextSynchronizationAdapter new.
	[
		otherAdapter createTextBuffer.
		adapter insertText: 'first editor'.
		otherAdapter insertText: 'second editor'.
		otherAdapter runAllSystemActions.
		adapter runAllSystemActions.
		self assert: adapter presenter text equals: 'first editor'.
		self assert: otherAdapter presenter text equals: 'second editor'
	] ensure: [ otherAdapter releaseTestBuffer ]
]

{ #category : 'tests' }
GtkCodeTextSynchronizationTest >> testMultilineUnicodeTextReachesPresenter [
	| text |

	text := 'café λ', String lf, 'second line'.
	adapter insertText: text.
	adapter runAllSystemActions.
	self assert: adapter nativeText equals: text.
	self assert: adapter presenter text equals: text
]

{ #category : 'tests' }
GtkCodeTextSynchronizationTest >> testOlderWorkerCannotOverwriteNewerText [

	adapter insertText: 'first'.
	adapter insertText: ' second'.
	adapter runLastSystemAction.
	adapter runAllSystemActions.
	self assert: adapter nativeText equals: 'first second'.
	self assert: adapter presenter text equals: adapter nativeText
]

{ #category : 'tests' }
GtkCodeTextSynchronizationTest >> testPresenterReplacementSupersedesQueuedBufferText [

	adapter insertText: 'obsolete'.
	adapter presenter text: 'replacement'.
	adapter runAllSystemActions.
	self assert: adapter nativeText equals: 'replacement'.
	self assert: adapter presenter text equals: 'replacement'
]

{ #category : 'tests' }
GtkCodeTextSynchronizationTest >> testQueuedChangeAfterRetirementIsIgnored [

	adapter insertText: 'first'.
	adapter retireNativeView.
	adapter runAllSystemActions.
	self assert: adapter presenter text equals: ''
]

{ #category : 'tests' }
GtkCodeTextSynchronizationTest >> testUndoAndRedoReachPresenter [

	adapter insertText: 'first'.
	adapter runAllSystemActions.
	adapter undo.
	adapter runAllSystemActions.
	self assert: adapter presenter text equals: adapter nativeText.
	self assert: adapter presenter text equals: ''.
	adapter redo.
	adapter runAllSystemActions.
	self assert: adapter presenter text equals: adapter nativeText.
	self assert: adapter presenter text equals: 'first'
]

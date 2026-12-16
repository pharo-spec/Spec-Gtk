Class {
	#name : 'GtkTextAdapter',
	#superclass : 'GtkAbstractTextAdapter',
	#traits : 'GtkTHaveWrappingScrollBars',
	#classTraits : 'GtkTHaveWrappingScrollBars classTrait',
	#instVars : [
		'mutex',
		'pendingTextUpdate'
	],
	#category : 'Spec-Gtk-Adapter',
	#package : 'Spec-Gtk',
	#tag : 'Adapter'
}

{ #category : 'visiting' }
GtkTextAdapter >> accept [

	self innerWidgetDo: [ :w | 
		self model acceptText: w text ]
]

{ #category : 'building' }
GtkTextAdapter >> addEditionContextMenuTo: menuPresenter [
	

	self presenter hasEditionContextMenu ifFalse: [ ^ self ].
	
	menuPresenter addMenuGroup: self presenter editionContextMenu menuGroups last 
]

{ #category : 'building' }
GtkTextAdapter >> addModelTo: gtkTextView [

	super addModelTo: gtkTextView.

	gtkTextView editable: self presenter isEditable.
	self presenter whenEditableChangedDo: [ :value | 
		self setEditable: value ].
	
	self setWrapWord: self presenter isWrapWord to: gtkTextView. 
	self presenter whenWrapWordChangedDo: [ :value |
		self setWrapWord: value to: gtkTextView ].
	
	self addTextBufferTo: gtkTextView
]

{ #category : 'building' }
GtkTextAdapter >> addTextBufferTo: gtkTextView [

	gtkTextView textBuffer
		undoEnabled: self presenter hasUndoRedoHistory;
		connectChanged: [ self updatePresenterText: gtkTextView text ]
]

{ #category : 'api' }
GtkTextAdapter >> appendText: aString [

	self innerWidgetDo: [ :w |
		w textBuffer appendText: aString ]
]

{ #category : 'api' }
GtkTextAdapter >> backendIncludesEditionMenu [

	^ true
]

{ #category : 'building' }
GtkTextAdapter >> bufferClass [

	^ GtkTextBuffer
]

{ #category : 'spec protocol' }
GtkTextAdapter >> cursorPosition [
	
	^ self innerWidgetDo: [ :w |
		w textBuffer cursorPositionAtLine ]
]

{ #category : 'spec protocol' }
GtkTextAdapter >> cursorPositionIndex: index [
	
	^ self innerWidgetDo: [ :w |
		w textBuffer cursorPosition: index - 1 ]
]

{ #category : 'commands' }
GtkTextAdapter >> cutText [

]

{ #category : 'api' }
GtkTextAdapter >> enabled: aBoolean [

	self innerWidgetDo: [ :w |
		w sensitive: aBoolean ]
]

{ #category : 'spec protocol' }
GtkTextAdapter >> lineAtCursorPosition [

	^ self innerWidgetDo: [ :w | w textBuffer lineAtCursorPosition ]
]

{ #category : 'private' }
GtkTextAdapter >> mutex [

	^ mutex ifNil: [ mutex := Mutex new ]
]

{ #category : 'commands' }
GtkTextAdapter >> pasteText [
]

{ #category : 'private' }
GtkTextAdapter >> performScrollToLine: aNumberZeroBased [

	self innerWidgetDo: [ :w |
		self mutex critical: [
			| iter |
			iter := w textBuffer iterAtLine: aNumberZeroBased.
			self scrollToIter: iter in: w.
			w textBuffer placeCursor: iter. 
			self innerWidget placeCursorOnScreen
				ifTrue: [ self scrollToLine: aNumberZeroBased ] ] ]
]

{ #category : 'private' }
GtkTextAdapter >> scrollToLine: aNumberZeroBased [

	[ 
		self flag: #MAGIC. "Waiting 250 milliseconds to ensure the buffer is updated or something. 
		For some reason the scroll will not happen if done immediately... current number is taken
		by proove and error :)"
		250 milliSeconds wait.
		"I need to check this is running because system would be stop 
		 while waiting (yes, that happens)"
		GEngine isRunning 
			ifTrue: [ self performScrollToLine: aNumberZeroBased ]
	] fork
]

{ #category : 'private' }
GtkTextAdapter >> setEditable: aBoolean [ 

	self innerWidgetDo: [ :w | w editable: aBoolean ]
]

{ #category : 'initialization' }
GtkTextAdapter >> setScrollValue: aPoint [

	"I am ignoring x value for the moment"
	self scrollToLine: aPoint y	
]

{ #category : 'building' }
GtkTextAdapter >> setText: aString to: gtkWidget [
	self mutex critical: [
		self withCycleDetectionOnBackendDo: [
			"gtkWidget textBuffer 
				blockCallback: GChangedCallback signalName
				during: [" super setText: aString to: gtkWidget "]" ] ]
]

{ #category : 'private' }
GtkTextAdapter >> setWrapWord: value to: gtkTextView [

	self presenter isWrapWord 
		ifTrue: [ gtkTextView beWrapWord ]
		ifFalse: [ gtkTextView beWrapNone ]
]

{ #category : 'private' }
GtkTextAdapter >> updatePresenterText: aString [
	"Coalesce buffer changes before dispatch so older workers cannot restore stale text."

	pendingTextUpdate := aString.
	self runInSystem: [
		self mutex critical: [
			| currentText |

			currentText := pendingTextUpdate.
			pendingTextUpdate := nil.
			(currentText isNotNil and: [ self isNativeViewRetired not ]) ifTrue: [
				self backendUpdatingDo: [
					self presenter text: currentText ] ] ] ]
]

{ #category : 'private - updating' }
GtkTextAdapter >> updateTextFromPresenter: aString [
	"A presenter replacement supersedes queued buffer changes, but feedback does not."

	self withCycleDetectionOnBackendDo: [
		pendingTextUpdate := nil.
		super updateTextFromPresenter: aString ]
]

{ #category : 'building' }
GtkTextAdapter >> widgetClass [

	^ GtkTextView
]

Class {
	#name : 'GtkDialogWindowAdapter',
	#superclass : 'GtkBaseWindowAdapter',
	#instVars : [
		'runLoop',
		'buttonBox'
	],
	#category : 'Spec-Gtk-Adapter-Window',
	#package : 'Spec-Gtk',
	#tag : 'Adapter-Window'
}

{ #category : 'private' }
GtkDialogWindowAdapter >> add: gtkBox toWindow: gtkDialog [
	| containerBox responseAreaPresenter hasSuggested |
	
	containerBox := GtkBox newVertical.
	containerBox append: gtkBox.
	
	hasSuggested := false.
	responseAreaPresenter := self presenter instantiate: SpResponseAreaPresenter.
	self presenter buttons do: [ :buttonPresenter |
		(buttonPresenter = self presenter defaultButton) 
			ifTrue: [ 
				responseAreaPresenter makeSuggested: buttonPresenter.
				hasSuggested := true.].
		responseAreaPresenter add: buttonPresenter ]. 
	buttonBox := responseAreaPresenter build.
	buttonBox visible: self presenter hasButtonDecorations.
	containerBox append: buttonBox.
	hasSuggested 
		ifFalse: [ gtkDialog defaultWidget: GtkWidget null ].
	
	super add: containerBox toWindow: gtkDialog
]

{ #category : 'private - building' }
GtkDialogWindowAdapter >> addSpecialActionsToTextWidget: anAdapter [
	
	super addSpecialActionsToTextWidget: anAdapter.
	anAdapter addActionGroup: self defaultActionGroup
]

{ #category : 'accessing' }
GtkDialogWindowAdapter >> centeredRelativeTo: aWindowPresenter [

	"in dialogs, centering a window relative to a presenter would mean 
	 make it transient to that window (to blur the main window). This does not 
	 seems to work if applied to a regular window (but we need to verify)"
	self widgetDo: [ :w | w transientTo: aWindowPresenter window ]
]

{ #category : 'private' }
GtkDialogWindowAdapter >> close [

	logger trace.
	super close
]

{ #category : 'private' }
GtkDialogWindowAdapter >> closeFromSignal [
	logger trace.
	
	[ super closeFromSignal ] 
	ensure: [
		runLoop ifNotNil: [ runLoop done ] ]
]

{ #category : 'private - building' }
GtkDialogWindowAdapter >> defaultActionGroup [
	
	^ super defaultActionGroup
		addShortcutWith: [ :action | action 
			name: 'cancelDialog';
			shortcutKey: Character escape asKeyCombination;
			action: [ self closeFromKeyboard ] ];
		addShortcutWith: [ :action | action
			name: 'acceptDialog';
			shortcutKey: $s actionModifier | Character cr asKeyCombination;
			action: [ self defaultFromKeyboard ] ];
		yourself
]

{ #category : 'private - building' }
GtkDialogWindowAdapter >> defaultFromKeyboard [

	self presenter hasDefaultButton ifFalse: [ ^ self ].

	self presenter 
		executeDefaultAction;
		beOk
]

{ #category : 'private' }
GtkDialogWindowAdapter >> deferredAddPresenterIn: gtkWindow withSpecLayout: aSpec [

	"self model isCentered ifTrue: [ gtkWindow center ]."
	super
		deferredAddPresenterIn: gtkWindow
		withSpecLayout: aSpec.
		
	self presenter whenButtonDecorationsChangedDo: [
		self updateButtonDecorations ]
]

{ #category : 'building' }
GtkDialogWindowAdapter >> newWidget [

	^ super newWidget
		hideOnClose: true;
		defaultSize: self presenter initialExtent;
		yourself
]

{ #category : 'building' }
GtkDialogWindowAdapter >> openWithDeferredAction: aBlock [

	runLoop := GtkContextRunLoop forContext: GRunLoop current isInCallback.
	self widgetDo: [ :w |
		self presenter owner 
			ifNotNil: [ :parent | w transientTo: parent adapter widget ].
		w beModal.
		w present.
		self processInitializationDeferredActions.
		self presenter presenter takeKeyboardFocus ].
	self announceOpened.
	[ aBlock value.	
	  runLoop start ]
	ensure: [ 
		self widgetDo: [ :w | adapterHelper destroy: w ] ]
]

{ #category : 'private - updating' }
GtkDialogWindowAdapter >> updateButtonDecorations [

	self widgetDo: [ :w | buttonBox visible: self presenter hasButtonDecorations ]
]

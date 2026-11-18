Class {
	#name : 'GtkPopoverAdapter',
	#superclass : 'GtkAdapter',
	#instVars : [
		'runLoop',
		'popupTimestamp',
		'presented',
		'mutex',
		'popoverEpoch',
		'pendingCleanup',
		'ownedPopover',
		'ownedPopoverParent'
	],
	#category : 'Spec-Gtk-Adapter',
	#package : 'Spec-Gtk',
	#tag : 'Adapter'
}

{ #category : 'building' }
GtkPopoverAdapter >> addModelTo: gtkPopover [

	gtkPopover child: self presenterWidget.	
	gtkPopover connectClosed: [ self unregister: gtkPopover ].
	
	self setPopoverPositionTo: gtkPopover.
	
	self presenter whenPresenterChangedDo: [
		self replaceChildPresenterOn: gtkPopover ]
]

{ #category : 'building' }
GtkPopoverAdapter >> addVisibleSettingsTo: gtkWidget [
	"popovers fo not have visibility settings, they are shown or hide"
]

{ #category : 'private - announcing' }
GtkPopoverAdapter >> announceClosed [

	self presenter popoverClosed
]

{ #category : 'private - announcing' }
GtkPopoverAdapter >> announceOpened [

	self presenter popoverOpened
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> announceOpenedFor: epoch [

	self runInSystem: [
		(self mutex critical: [ popoverEpoch == epoch and: [ presented ] ])
			ifTrue: [ self announceOpened ] ]
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> cleanupPopover: gtkPopover epoch: epoch [
	| parentWidget adapterSnapshot |

	self mutex critical: [
		(ownedPopover == gtkPopover
			and: [ popoverEpoch == epoch
			and: [ pendingCleanup == epoch and: [ presented not ] ] ])
			ifFalse: [ ^ self ].
		parentWidget := ownedPopoverParent.
		adapterSnapshot := self popoverPresenterAdapters.
		ownedPopover := nil.
		ownedPopoverParent := nil.
		widget == gtkPopover ifTrue: [ widget := nil ] ].
	[
		self unregisterPopoverWindow: gtkPopover.
		adapterSnapshot do: [ :association |
			association key adapter == association value
				ifTrue: [ association key adapter: nil ] ]
	] ensure: [ self releasePopover: gtkPopover parent: parentWidget ]
]

{ #category : 'api' }
GtkPopoverAdapter >> dismiss [

	presented ifFalse: [ ^ self ].
	self widgetDo: [ :w | w popdown ]
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> enqueuePopoverCleanup: aBlock [

	GRunLoop asyncDefer: aBlock
]

{ #category : 'initialization' }
GtkPopoverAdapter >> initialize [

	presented := false.
	super initialize
]

{ #category : 'accessing' }
GtkPopoverAdapter >> mutex [

	^ mutex ifNil: [ mutex := Mutex new ]
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> popoverPresenterAdapters [
	| adapters |

	adapters := OrderedCollection new.
	self presenter presenter traversePresentersDo: [ :each |
		adapters add: each -> each adapter ].
	^ adapters
]

{ #category : 'api' }
GtkPopoverAdapter >> popupModal: isModal pointingTo: aRectangle [

	isModal ifTrue: [ ^ self popupModalPointingTo: aRectangle ].
	self withPopoverDo: [ :gtkPopover |
		gtkPopover autohide: false.
		self register: gtkPopover relativeTo: self presenter relativeTo adapter innerWidget.
		aRectangle ifNotNil: [ gtkPopover setPointingTo: aRectangle asGdkRectangle ].
		popupTimestamp := DateAndTime now.
		gtkPopover popup.
		self processInitializationDeferredActions ].
	self presenter isTransferFocus ifTrue: [ self presenter takeKeyboardFocus ].
	self announceOpenedFor: popoverEpoch.
	runLoop := nil
]

{ #category : 'api' }
GtkPopoverAdapter >> popupModalPointingTo: aRectangle [
	| currentRunLoop |

	currentRunLoop := GtkContextRunLoop forContext: GRunLoop current isInCallback.
	runLoop := currentRunLoop.
	self withPopoverDo: [ :gtkPopover |
		gtkPopover autohide: true.
		self register: gtkPopover relativeTo: self presenter relativeTo adapter innerWidget.
		aRectangle ifNotNil: [ gtkPopover setPointingTo: aRectangle asGdkRectangle ].
		popupTimestamp := DateAndTime now.
		gtkPopover popup.
		self processInitializationDeferredActions ].
	self presenter isTransferFocus ifTrue: [ self presenter takeKeyboardFocus ].
	self announceOpenedFor: popoverEpoch.
	currentRunLoop run
]

{ #category : 'building' }
GtkPopoverAdapter >> presenterWidget [

	^ self presenter presenter build
]

{ #category : 'private' }
GtkPopoverAdapter >> processInitializationDeferredActions [
	
	logger trace.
	self presenter traversePresentersDo: [ :each | 
		each adapter ifNotNil: [ :anAdapter |
			anAdapter doInitializationDeferredActions ] ]
]

{ #category : 'building' }
GtkPopoverAdapter >> rebuild [
	
	self widgetDo: [ :w |
		self replaceChildPresenterOn: w ]
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> register: aPopover [

	^ self register: aPopover relativeTo: aPopover parent
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> register: gtkPopover relativeTo: parentWidget [
	| firstRegistration previousParent |

	self mutex critical: [
		(ownedPopover notNil and: [ ownedPopover ~~ gtkPopover ])
			ifTrue: [ self error: 'A different popover is still registered' ].
		firstRegistration := ownedPopover isNil.
		previousParent := ownedPopoverParent.
		popoverEpoch := Object new.
		pendingCleanup := nil.
		presented := false.
		ownedPopover := gtkPopover.
		ownedPopoverParent := parentWidget ].
	firstRegistration ifTrue: [ gtkPopover objectRef ].
	previousParent ~~ parentWidget ifTrue: [ parentWidget objectRef ].
	[
		| currentParent |
		currentParent := gtkPopover parent.
		(currentParent isNullOrNil or: [ currentParent getHandle ~= parentWidget getHandle ])
			ifTrue: [
				currentParent isNullOrNil ifFalse: [ gtkPopover unparent ].
				gtkPopover parent: parentWidget ].
		self registerPopoverWindow: gtkPopover
	] ensure: [
		(previousParent notNil and: [ previousParent ~~ parentWidget ])
			ifTrue: [ previousParent objectUnref ] ].
	self mutex critical: [ presented := true ]
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> registerPopoverWindow: aPopover [

	(GEngine current isWindowRegistered: aPopover)
		ifFalse: [ GEngine current registerWindow: aPopover ]
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> releasePopover: gtkPopover parent: parentWidget [
	| handle child |

	handle := gtkPopover getHandle copy.
	[
		child := gtkPopover child.
		child isNullOrNil ifFalse: [
			child withObjectReferenceDo: [ gtkPopover child: GtkWidget null ] ].
		gtkPopover parent isNullOrNil ifFalse: [ gtkPopover unparent ]
	] ensure: [
		[
			gtkPopover getHandle beNull.
			self unrefPopoverHandle: handle
		] ensure: [ parentWidget objectUnref ] ]
]

{ #category : 'private' }
GtkPopoverAdapter >> replaceChildPresenterOn: gtkPopover [

	gtkPopover child: self presenterWidget
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> restorePopoverFocus [

	self presenter owner takeKeyboardFocus
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> scheduleCleanupOf: gtkPopover [
	| epoch |

	epoch := self mutex critical: [
		(ownedPopover == gtkPopover and: [ presented == true and: [ pendingCleanup isNil ] ])
			ifFalse: [ ^ nil ].
		pendingCleanup := popoverEpoch.
		presented := false.
		popoverEpoch ].
	self enqueuePopoverCleanup: [ self cleanupPopover: gtkPopover epoch: epoch ].
	^ epoch
]

{ #category : 'building' }
GtkPopoverAdapter >> setPopoverPositionTo: gtkPopover [
		
	^ self presenter position applyTo: gtkPopover
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> unrefPopoverHandle: aHandle [

	GObject objectUnref: aHandle
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> unregister: gtkPopover [
	| epoch closingRunLoop |

	closingRunLoop := runLoop.
	epoch := self scheduleCleanupOf: gtkPopover.
	epoch ifNil: [ ^ self ].
	closingRunLoop ifNotNil: [ closingRunLoop done ].
	self restorePopoverFocus.
	self runInSystem: [
		(self mutex critical: [ popoverEpoch == epoch and: [ presented not ] ])
			ifTrue: [ self announceClosed ] ]
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> unregisterPopoverWindow: aPopover [

	GEngine current unregisterWindow: aPopover
]

{ #category : 'building' }
GtkPopoverAdapter >> widgetClass [

	^ GtkPopover
]

{ #category : 'private - lifecycle' }
GtkPopoverAdapter >> withPopoverDo: aBlock [

	^ GRunLoop defer: [
		(widget isNil or: [ widget isValidHandle not ])
			ifTrue: [ widget := self buildWidget ].
		aBlock value: widget ]
]

"
Gtk adaptor for `SpListViewPresenter`.
"
Class {
	#name : 'GtkListViewAdapter',
	#superclass : 'GtkBaseListViewAdapter',
	#category : 'Spec-Gtk-Adapter-ListView',
	#package : 'Spec-Gtk',
	#tag : 'Adapter-ListView'
}

{ #category : 'building' }
GtkListViewAdapter >> addModelTo: gtkListView [

	super addModelTo: gtkListView.

	gtkListView tabBehavior: GtkListTabBehavior GTK_LIST_TAB_ITEM.
	
	"gtkListView showSeparators: true."
	"gtkListView enableRubberband: true."

	"self configureDragAndDrop: gtkListView."
	"self addSearchTo: gtkListView"
	
	self critical: [
		gtkListView factory: self newItemFactory ].
	self refreshSelectionModelIn: gtkListView.

	gtkListView singleClickActivate: self presenter isActiveOnSingleClick.

	self presenter hasHeaderTitle ifTrue: [ 
		gtkListView headerFactory: self newHeaderFactory ].
		
	self presenter selection isEmpty 
		ifFalse: [ self setDeferredAction: [ self updateSelectionFromPresenter ] ].
	self presenter selection 
		whenChangedDo: [ self updateSelectionFromPresenter ].

	gtkListView connectRowActivated: [ :position |
		self announceActivated: position ].
	
	self configureScrolling
]

{ #category : 'api' }
GtkListViewAdapter >> alternateRowsColor [
	"since gtk does not plays nice with alternate row colors (and I need to 
	 hack it if I want it), instead I am just showinf row separators, for now."
	self innerWidgetDo: [ :w | 
		w showSeparators: true ]
]

{ #category : 'private' }
GtkListViewAdapter >> announceActivated: position [

	self runInSystem: [
		self critical: [
			self presenter doActivateAtIndex: position + 1 ] ]
]

{ #category : 'building' }
GtkListViewAdapter >> configureScrolling [
	| vAlignment |

	vAlignment := self presenter verticalAlignment.
	vAlignment whenChangedDo: [ 
		self scrollToSelectionIfNeeded: vAlignment desiredVisibleRow ].
	self presenter whenDisplayDo: [
		self scrollToSelectionIfNeeded: vAlignment desiredVisibleRow ]
]

{ #category : 'private' }
GtkListViewAdapter >> doInitializationDeferredActions [

	deferredAction ifNil: [ ^ self ].
	deferredAction ensure: [ deferredAction := nil ]
]

{ #category : 'accessing' }
GtkListViewAdapter >> elementAt: index [
	| item currentItems |
	
	currentItems := self presenter items.
	(currentItems isEmpty 
		or: [ (index between: 1 and: currentItems size) not ])
		ifTrue: [ ^ nil ].

	item := nil.
	self withCycleDetectionOnBackendDo: [
		item := self innerWidgetDo: [ :w | 
			[ 
				self isAlive 
					ifTrue: [ w selectionModel model itemAt: index ]
					ifFalse: [ nil ] ] 
			on: Error 
			fork: [ :e | e pass ]
			return: [ nil ] ] ].

	^ item ifNil: [ currentItems at: index ]
]

{ #category : 'testing' }
GtkListViewAdapter >> isAlive [ 
	"if there is no factory around, means component has been destroyed. 
	 NOTE: I am using a trick that somehow violates demeters law: in spec-gtk factories 
	 are registered to know when they are destroyed in gtk (to avoid crashed), and its 
	 handle is reset when this happens. So, if I have a factory without a handle... 
	 then the list is not there anymore.
	 This is just a trick to avoid rwgistering *also the list* to the finalizeOnGtk 
	 mechanism... it may be ugly, but it avoids too many registrations :P"
	
	self innerWidget ifNil: [ ^ false ].
	^ self innerWidget factory isNullOrNil not
]

{ #category : 'private - factory' }
GtkListViewAdapter >> newHeaderFactory [

	^ GtkListViewAdapterHeaderFactory newPresenter: self presenter
]

{ #category : 'private - factory' }
GtkListViewAdapter >> newItemFactory [

	^ GtkListViewAdapterItemFactory newPresenter: self presenter
]

{ #category : 'private - factory' }
GtkListViewAdapter >> newSelectionModel [
	| selectionModel |

	selectionModel := self selectionCompanion newModel: self newStore.
	self connectSelectionChangedOn: selectionModel.
	
	^ selectionModel
]

{ #category : 'private - factory' }
GtkListViewAdapter >> newStore [
	
	^ GtkListViewAdapterDataStore newPresenter: self presenter
]

{ #category : 'private - updating' }
GtkListViewAdapter >> refreshList [

	"GTK can call back into the refresh from the same thread but a different
	 Pharo process. A process mutex would deadlock there; ignore the nested
	 refresh and let the outer one finish."
	refreshInProgress == true ifTrue: [ ^ self ].
	refreshInProgress := true.

	[ self backendUpdatingDo: [
		self isAlive ifFalse: [ ^ self ].
		self innerWidgetDo: [ :w |
			"IMPORTANT: Do not attempt to change the inner model of the selection model!
			 GTK will try to inform/notice the removal/addition of elements on it (and calling
			 back a non existing anymore model reference objects), causing a crash."
			self critical: [ w factory reset ].
			self basicRefreshSelectionModelIn: w ] ] ]
		ensure: [ refreshInProgress := false ]
]

{ #category : 'building' }
GtkListViewAdapter >> basicRefreshSelectionModelIn: gtkListView [
	gtkListView selectionModel: self newSelectionModel
]

{ #category : 'building' }
GtkListViewAdapter >> refreshSelectionModelIn: gtkListView [

	refreshInProgress == true ifTrue: [ ^ self ].
	refreshInProgress := true.
	[ self basicRefreshSelectionModelIn: gtkListView ]
		ensure: [ refreshInProgress := false ]
]

{ #category : 'private - updating' }
GtkListViewAdapter >> refreshWidgetSelection [

	self flag: #TODO. "not sure this is needed?"

	"self innerWidgetDo: [ :w |
		| rowIndex selection |
		rowIndex := self presenter selection selectedIndex.
		selection :=  w selectionModel selected.
		selection = rowIndex ifTrue: [ ^ self ].
		rowIndex > 0
			ifTrue: [ w selectionModel select: rowIndex ]
			ifFalse: [ w selectionModel unselectAll ] ]"
]

{ #category : 'private' }
GtkListViewAdapter >> scrollToSelectionIfNeeded: index [
	
	(index between: 1 and: self presenter items size) ifFalse: [ ^ self ].

	logger trace: index.

	self innerWidgetDo: [ :w |
		w 
			scrollToPosition: index - 1 
			flags: GtkListScrollFlags GTK_LIST_SCROLL_FOCUS ]
]

{ #category : 'api - selection' }
GtkListViewAdapter >> selectedRowPresenter [
	"answers the selected presenter. 
	 This will just work if the presenters are model based presenter (so I can get them). "
	| item |

	self flag: #TODO. "Maybe I need to generalize this using a presenter property to 
	weak-keep the calling object?"

	item := self presenter selection selectedItem.
	item ifNil: [ ^ nil ].
	
	^ self innerWidget factory storedPresenters
		detect: [ :each | each model = item ]
		ifNone: [ nil ]
]

{ #category : 'private' }
GtkListViewAdapter >> setDeferredAction: aBlock [

	deferredAction := aBlock
]

{ #category : 'private - updating' }
GtkListViewAdapter >> updateSelectionFromPresenter [

	self withCycleDetectionOnBackendDo: [ 
		self isAlive ifFalse: [ ^ self ].	
		self selectionCompanion updateSelectionFromPresenter ]
]

{ #category : 'building' }
GtkListViewAdapter >> widgetClass [

	^ GtkListView
]

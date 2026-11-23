Class {
	#name : 'GtkBaseListViewAdapter',
	#superclass : 'GtkAdapter',
	#traits : 'GtkTHaveWrappingScrollBars',
	#classTraits : 'GtkTHaveWrappingScrollBars classTrait',
	#instVars : [
		'mutex',
		'deferredAction',
		'selectionCompanion',
		'selectionModelGeneration',
		'refreshStateMutex',
		'refreshInProgress',
		'refreshPending'
	],
	#pools : [
		'GtkListScrollFlags'
	],
	#category : 'Spec-Gtk-Adapter-ListView',
	#package : 'Spec-Gtk',
	#tag : 'Adapter-ListView'
}

{ #category : 'building' }
GtkBaseListViewAdapter >> addModelTo: gtkWidget [

	super addModelTo: gtkWidget.
		
	gtkWidget connectRealize: [
		 self addSpecialActions.
		"I want this just once"
		gtkWidget disconnect: 'realize' ]
]

{ #category : 'building' }
GtkBaseListViewAdapter >> addSpecialActions [

	self presenter allWindowLike do: [ :each |
		each withAdapterDo: [ :anAdapter |
			anAdapter addSpecialActionsToListWidget: self ] ]
]

{ #category : 'private - selection' }
GtkBaseListViewAdapter >> connectSelectionChangedOn: aSelectionModel [
	| generation |

	generation := self nextSelectionModelGeneration.
	aSelectionModel connectSelectionChanged: [ :position :numItems |
		(self isCurrentSelectionModelGeneration: generation) ifTrue: [
			self updatePresenterSelection: position numItems: numItems ] ].
	^ aSelectionModel
]

{ #category : 'private' }
GtkBaseListViewAdapter >> critical: aBlock [ 

	^ self mutex critical: aBlock
]

{ #category : 'testing' }
GtkBaseListViewAdapter >> isAlive [

	^ self subclassResponsibility
]

{ #category : 'private - selection' }
GtkBaseListViewAdapter >> isCurrentSelectionModelGeneration: aGeneration [

	^ self selectionModelGeneration = aGeneration
]

{ #category : 'private' }
GtkBaseListViewAdapter >> mutex [

	^ mutex ifNil: [ mutex := Mutex new ]
]

{ #category : 'private - actions' }
GtkBaseListViewAdapter >> newActionManager [

	^ GtkAdapterActionListViewManager on: self
]

{ #category : 'private - selection' }
GtkBaseListViewAdapter >> nextSelectionModelGeneration [

	selectionModelGeneration := self selectionModelGeneration + 1.
	^ selectionModelGeneration
]

{ #category : 'private' }
GtkBaseListViewAdapter >> rebuild [

	"when updating a row, as its owner is the list, it may arrive here."
	self refreshList
]

{ #category : 'private' }
GtkBaseListViewAdapter >> refreshList [

	self subclassResponsibility
]

{ #category : 'private' }
GtkBaseListViewAdapter >> refreshList: anAnnouncement [

	"if this is not a generator, continue the regular path"
	(anAnnouncement isKindOf: SpListValueChangedByGeneration) ifFalse: [ ^ self refreshList ].
	
	"otherwise, we added rows from a generator, update that"
	self 
		refreshListGeneratedFrom: anAnnouncement oldValue 
		to: anAnnouncement newValue	
]

{ #category : 'private' }
GtkBaseListViewAdapter >> refreshListGeneratedFrom: oldSize to: newSize [

	oldSize < newSize ifFalse: [ ^ self ].

	logger trace.

	self runInSystem: [
		self innerWidgetDo: [ :w |
			"update items (do not reset!)"
			w selectionModel model basicItems: self presenter items copy.
			"inform modification"
			w selectionModel
				itemsChangedAt: oldSize
				removed: 0
				added: newSize
		] 
	]
]

{ #category : 'private' }
GtkBaseListViewAdapter >> refreshStateMutex [
	^ refreshStateMutex ifNil: [ refreshStateMutex := Mutex new ]
]

{ #category : 'private - updating' }
GtkBaseListViewAdapter >> schedulePendingSelectionModelRefresh [
	GRunLoop asyncDefer: [ self refreshList ]
]

{ #category : 'private' }
GtkBaseListViewAdapter >> selectionCompanion [

	^ selectionCompanion ifNil: [ 
		selectionCompanion := self presenter selectionMode gtkAdapterCompanion on: self ]
]

{ #category : 'private - selection' }
GtkBaseListViewAdapter >> selectionModelGeneration [

	^ selectionModelGeneration ifNil: [ selectionModelGeneration := 0 ]
]

{ #category : 'enumerating' }
GtkBaseListViewAdapter >> traversePresentersDo: aBlock excluding: aSet [

	self innerWidget factory storedPresenters do: [ :each | 
		each 
			traversePresentersDo: aBlock 
			excluding: aSet ]
]

{ #category : 'private - updating' }
GtkBaseListViewAdapter >> updateMultiSelectionFromGtk [
	| indexes |
	
	self critical: [ 
		indexes := self innerWidgetDo: [ :w | w selectionModel allSelected ] ].
		
	self runInSystem: [
		self backendUpdatingDo: [
			self presenter selection selectIndexes: indexes ] ]
]

{ #category : 'private - updating' }
GtkBaseListViewAdapter >> updateMultiSelectionFromPresenter: pathsArray [
	| rowIndexes newIndexes removedIndexes oldIndexes |

	self isBackendUpdating ifTrue: [ ^ self ].

	oldIndexes := pathsArray ifNil: [ #(  ) ].
	rowIndexes := self presenter selection selectedIndexes.
	rowIndexes ifEmpty: [
		self innerWidgetDo: [ :w | w selectionModel unselectAll ].
		^ rowIndexes ].

	removedIndexes := oldIndexes \ rowIndexes.
	newIndexes := rowIndexes \ oldIndexes.

	self innerWidgetDo: [ :w |
		self withCycleDetectionOnBackendDo: [ 
			removedIndexes do: [ :index |
				w selectionModel unselectItem: index ].
			newIndexes do: [ :index |
				w selectionModel selectItem: index unselectRest: false ] ] ].
	
	^ newIndexes
]

{ #category : 'private - updating' }
GtkBaseListViewAdapter >> updatePresenterSelection: position numItems: numItems [
	
	self critical: [
		self backendUpdatingDo: [
			self selectionCompanion updateSelectionFromGtk ] ]
]

{ #category : 'private - updating' }
GtkBaseListViewAdapter >> updateSingleSelectionFromGtk [
	| index |

	self critical: [ 
		index := self innerWidgetDo: [ :w | w selectionModel selected ] ].
	
	self runInSystem: [
		self backendUpdatingDo: [
			self presenter selection selectIndex: index ] ]
]

{ #category : 'private - updating' }
GtkBaseListViewAdapter >> updateSingleSelectionFromPresenter: oldIndex [
	| index |

	self isBackendUpdating ifTrue: [ ^ self ].

	index := self presenter selection selectedIndex. 
	oldIndex = index ifFalse: [
		self innerWidgetDo: [ :w |
			self withCycleDetectionOnBackendDo: [  
				index > 0 
					ifTrue: [ 
						"w selectionModel selectItem: index unselectRest: true."
						w 
							scrollToPosition: index - 1
							flags: GTK_LIST_SCROLL_FOCUS | GTK_LIST_SCROLL_SELECT ]
					ifFalse: [ 
						"w selectionModel unselectAll" ] ] ] ].

	^ index
]

{ #category : 'private - updating' }
GtkBaseListViewAdapter >> withSelectionModelRefreshDo: aBlock [
	| shouldRefresh scheduleAgain |

	"GTK can call back into the refresh from the same thread but a different
	 Pharo process. Do not hold a process mutex across the GTK call; use the
	 mutex only to serialize these refresh flags. A nested request is
	 scheduled after the current refresh finishes."

	shouldRefresh := self refreshStateMutex critical: [
		refreshInProgress == true
			ifTrue: [ refreshPending := true. false ]
			ifFalse: [ refreshInProgress := true. true ] ].
	shouldRefresh ifFalse: [ ^ self ].

	^ aBlock ensure: [
		scheduleAgain := self refreshStateMutex critical: [
			refreshInProgress := false.
			refreshPending == true
				ifTrue: [ refreshPending := false. true ]
				ifFalse: [ false ] ].
		scheduleAgain ifTrue: [ self schedulePendingSelectionModelRefresh ] ]
]

"
I test that retired GTK adapters never access their native widget and that closing a window retires the adapters owned by that window.
"
Class {
	#name : 'GtkAdapterRetirementTest',
	#superclass : 'TestCase',
	#category : 'Spec-GtkBackendTests',
	#package : 'Spec-GtkBackendTests'
}

{ #category : 'tests' }
GtkAdapterRetirementTest >> testClosingWindowRetiresInfoArea [

	| app presenter windowAdapter infoAdapter |
	app := SpApplication new useBackend: #Gtk.
	presenter := SpLabelPresenter newApplication: app.
	presenter label: 'info area retirement'.
	[
		presenter open.
		50 milliSeconds wait.
		windowAdapter := presenter window adapter.
		windowAdapter notifyInfo: 'retirement info'.
		infoAdapter := windowAdapter infoArea adapter.
		presenter window close.
		50 milliSeconds wait.
		self assert: infoAdapter isNativeViewRetired.
		self assert: windowAdapter isNativeViewRetired ]
		ensure: [
			presenter window ifNotNil: [ :aWindow |
				aWindow isOpen ifTrue: [ aWindow close ] ] ]
]

{ #category : 'tests' }
GtkAdapterRetirementTest >> testClosingWindowRetiresNestedAdapters [

	| app container label button nestedLayout containerAdapter nestedAdapter labelAdapter buttonAdapter windowAdapter |
	app := SpApplication new useBackend: #Gtk.
	container := SpPresenter newApplication: app.
	label := SpLabelPresenter newApplication: app.
	label label: 'nested retirement label'.
	button := SpButtonPresenter newApplication: app.
	button label: 'nested retirement button'.
	nestedLayout := SpBoxLayout newLeftToRight
		add: label;
		yourself.
	container layout: (SpBoxLayout newTopToBottom
		add: nestedLayout;
		add: button;
		yourself).
	[
		container open.
		50 milliSeconds wait.
		containerAdapter := container adapter.
		nestedAdapter := nestedLayout adapter.
		labelAdapter := label adapter.
		buttonAdapter := button adapter.
		windowAdapter := container window adapter.
		container window close.
		50 milliSeconds wait.
		self assert: containerAdapter isNativeViewRetired.
		self assert: nestedAdapter isNativeViewRetired.
		self assert: labelAdapter isNativeViewRetired.
		self assert: buttonAdapter isNativeViewRetired.
		self assert: windowAdapter isNativeViewRetired ]
		ensure: [
			container window ifNotNil: [ :aWindow |
				aWindow isOpen ifTrue: [ aWindow close ] ] ]
]

{ #category : 'tests' }
GtkAdapterRetirementTest >> testEnabledBeforeMaterializationIsPreserved [

	| app presenter widget |
	app := SpApplication new useBackend: #Gtk.
	presenter := SpButtonPresenter newApplication: app.
	presenter label: 'enabled before materialization'.
	presenter enabled: false.
	presenter build.
	widget := presenter adapter widget.
	self deny: presenter isEnabled.
	self deny: widget sensitive
]

{ #category : 'tests' }
GtkAdapterRetirementTest >> testLiveAdapterStillAccessesWidget [

	| app presenter adapter accessed |
	app := SpApplication new useBackend: #Gtk.
	presenter := SpLabelPresenter newApplication: app.
	presenter label: 'live widget access'.
	presenter build.
	adapter := presenter adapter.
	accessed := false.
	adapter widgetDo: [ :aWidget | accessed := true ].
	self assert: accessed.
	self deny: adapter isNativeViewRetired
]

{ #category : 'tests' }
GtkAdapterRetirementTest >> testRetireNativeViewIsIdempotent [

	| app presenter adapter |
	app := SpApplication new useBackend: #Gtk.
	presenter := SpLabelPresenter newApplication: app.
	presenter label: 'retirement idempotence'.
	presenter build.
	adapter := presenter adapter.
	adapter retireNativeView.
	adapter retireNativeView.
	self assert: adapter isNativeViewRetired
]

{ #category : 'tests' }
GtkAdapterRetirementTest >> testRetireNativeViewSkipsInnerWidgetAccess [

	| app presenter adapter accessed |
	app := SpApplication new useBackend: #Gtk.
	presenter := SpLabelPresenter newApplication: app.
	presenter label: 'retirement inner widget access'.
	presenter build.
	adapter := presenter adapter.
	adapter retireNativeView.
	accessed := false.
	adapter innerWidgetDo: [ :aWidget | accessed := true ].
	self deny: accessed.
	self assert: adapter isNativeViewRetired
]

{ #category : 'tests' }
GtkAdapterRetirementTest >> testRetireNativeViewSkipsWidgetAccess [

	| app presenter adapter accessed |
	app := SpApplication new useBackend: #Gtk.
	presenter := SpLabelPresenter newApplication: app.
	presenter label: 'retirement widget access'.
	presenter build.
	adapter := presenter adapter.
	adapter retireNativeView.
	accessed := false.
	adapter widgetDo: [ :aWidget | accessed := true ].
	self deny: accessed.
	self assert: adapter isNativeViewRetired
]

{ #category : 'tests' }
GtkAdapterRetirementTest >> testUnsubscribeRetiresAdapter [

	| app presenter adapter |
	app := SpApplication new useBackend: #Gtk.
	presenter := SpLabelPresenter newApplication: app.
	presenter label: 'unsubscribe retires adapter'.
	presenter build.
	adapter := presenter adapter.
	adapter unsubscribe.
	self assert: adapter isNativeViewRetired
]

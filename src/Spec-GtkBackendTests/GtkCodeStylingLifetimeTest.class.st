"
I verify that syntax styling retains a native buffer across callbacks and releases it on success or error. My collaborators simulate native ownership so these regression tests do not touch GTK.
"
Class {
	#name : 'GtkCodeStylingLifetimeTest',
	#superclass : 'TestCase',
	#category : 'Spec-GtkBackendTests',
	#package : 'Spec-GtkBackendTests'
}

{ #category : 'tests' }
GtkCodeStylingLifetimeTest >> testRetiredAdapterDoesNotStartStyling [
	| adapter buffer styled |

	adapter := GtkCodeStylingLifetimeAdapter new.
	buffer := GtkCodeStylingLifetimeBuffer new.
	styled := false.
	adapter styleAction: [ :ignored | styled := true ].
	adapter retireNativeView.
	adapter applyFullStyleTo: buffer.
	self deny: styled.
	self assert: buffer references equals: 1.
	self assert: buffer events isEmpty
]

{ #category : 'tests' }
GtkCodeStylingLifetimeTest >> testStyleReleasesBufferWhenStylingFails [
	| adapter buffer |

	adapter := GtkCodeStylingLifetimeAdapter new.
	buffer := GtkCodeStylingLifetimeBuffer new.
	adapter styleAction: [ :ignored | Error signal: 'Expected styling failure' ].
	self should: [ adapter applyFullStyleTo: buffer ] raise: Error.
	self assert: buffer references equals: 1.
	self assert: buffer events equals: #(ref begin end unref)
]

{ #category : 'tests' }
GtkCodeStylingLifetimeTest >> testStyleRetainsBufferAcrossViewRetirement [
	| adapter buffer |

	adapter := GtkCodeStylingLifetimeAdapter new.
	buffer := GtkCodeStylingLifetimeBuffer new.
	adapter styleAction: [ :eachBuffer |
		adapter retireNativeView.
		eachBuffer releaseViewReference.
		self assert: eachBuffer text equals: '42' ].
	adapter applyFullStyleTo: buffer.
	self assert: buffer references equals: 0.
	self assert: buffer events equals: #(ref begin releaseView read end unref)
]

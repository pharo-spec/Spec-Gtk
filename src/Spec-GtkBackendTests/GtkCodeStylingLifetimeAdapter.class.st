"
I replace native syntax styling with an injected action. GtkCodeStylingLifetimeTest uses me to check buffer ownership and adapter retirement without constructing native widgets.
"
Class {
	#name : 'GtkCodeStylingLifetimeAdapter',
	#superclass : 'GtkCodeAdapter',
	#instVars : [
		'styleAction'
	],
	#category : 'Spec-GtkBackendTests',
	#package : 'Spec-GtkBackendTests'
}

{ #category : 'visiting' }
GtkCodeStylingLifetimeAdapter >> applyStyleTo: aBuffer [

	^ styleAction value: aBuffer
]

{ #category : 'testing' }
GtkCodeStylingLifetimeAdapter >> styleAction: aBlock [

	styleAction := aBlock
]

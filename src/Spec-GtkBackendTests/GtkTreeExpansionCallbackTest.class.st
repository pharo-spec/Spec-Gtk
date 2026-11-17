Class {
	#name : 'GtkTreeExpansionCallbackTest',
	#superclass : 'TestCase',
	#category : 'Spec-GtkBackendTests',
	#package : 'Spec-GtkBackendTests'
}

{ #category : 'tests' }
GtkTreeExpansionCallbackTest >> testTreeColumnFactoryUsesOneThunkPerConnection [
	| factory first second |

	factory := GtkTreeColumnViewExpanderAdapterItemFactory basicNew.
	first := factory expandCallback.
	second := factory expandCallback.

	self deny: first identicalTo: second
]

{ #category : 'tests' }
GtkTreeExpansionCallbackTest >> testTreeListFactoryUsesOneThunkPerConnection [
	| factory first second |

	factory := GtkTreeListViewAdapterItemFactory basicNew.
	first := factory expandCallback.
	second := factory expandCallback.

	self deny: first identicalTo: second
]

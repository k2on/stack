## A name for a view, as SwiftUI's .accessibilityIdentifier: for tests and tools to find it by, not read to anyone.
## In a debug build on Apple platforms the fact server can take a picture of it (see ui_platform_apple's
## fact_server).
import ../view

modifier View.accessibilityIdentifier(identifier: string)

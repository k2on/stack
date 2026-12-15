// The app's core, as the SwiftUI shell calls it: include this in the app's bridging header. Messages and view
// models are in data's binary format.
#include <stddef.h>
#include <stdint.h>

/// Starts the Nim runtime: once, before the other two.
void NimMain(void);

/// Sends the core a message and returns the effects it asks for, a bit each: 1 is render.
uint32_t core_update(const uint8_t *msg, size_t len);

/// The view model; the bytes stay valid until the next core_update.
const uint8_t *core_view(size_t *len);

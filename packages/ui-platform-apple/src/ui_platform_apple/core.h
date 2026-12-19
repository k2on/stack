// The app's core, as the SwiftUI shell calls it: include this in the app's bridging header. Messages, requests and
// view models are in data's binary format.
#include <stddef.h>
#include <stdint.h>

/// Starts the Nim runtime: once, before the other two.
void NimMain(void);

/// Sends the core a message and returns what it asks the shell to do: a list of requests, each its kind's name
/// ("render": show core_view again) and what that kind carries; the bytes stay valid until the next core_update.
const uint8_t *core_update(const uint8_t *msg, size_t len, size_t *out_len);

/// The view model; the bytes stay valid until the next core_update.
const uint8_t *core_view(size_t *len);

/// The code's runs as ui's highlight finds them, for a language (nim, html or swift): each its kind, a byte, its
/// length, 4 bytes, least significant first, and its text; the bytes stay valid until the next core_highlight.
const uint8_t *core_highlight(const uint8_t *code, size_t len, const char *language, size_t *out_len);

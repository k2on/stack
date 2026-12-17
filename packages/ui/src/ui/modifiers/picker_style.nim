## How a picker shows its options, as SwiftUI's .pickerStyle: the platform's usual one, a menu, or segmented, every
## option in a row with the chosen one marked.
import ../view

propEnum:
  type PickerStyle* = enum
    automatic, menu, segmented

modifier View.pickerStyle(style: PickerStyle)

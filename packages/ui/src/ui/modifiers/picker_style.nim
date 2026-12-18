## How a picker shows its options, as SwiftUI's .pickerStyle: the platform's usual one, a menu, segmented, every
## option in a row with the chosen one marked, or tabs, every option's icon and label in a row, nothing behind them,
## the chosen one's underlined (as shadcn's tabs), which each platform draws of its own.
import ../view

propEnum:
  type PickerStyle* = enum
    automatic, menu, segmented, tabs

modifier View.pickerStyle(style: PickerStyle)

## A view's background, by color role: vstack(...).background(surface). Unlike the foreground, only the view's.
## With an opacity, in percent, a tint of the role's color over what is behind: .background(primary, 4) is a
## faint shade, darker in light mode and lighter in dark.
import ../view, foreground_style
export ColorRole

modifier View.background(color: ColorRole, opacity: Option[int])

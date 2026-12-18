## How a tool builds and starts an app on a platform's devices: each platform's package gives one (platform_apple's
## and platform_web's driver), for its own devices, so a tool such as platform/pictures works every platform alike.
import ../platform

type Driver* = object
  build*: proc (device: Device)              ## builds the app for the device
  launch*: proc (device: Device, port: int)  ## starts it, its fact server on the port (see platform/protocol)
  stop*: proc (device: Device)               ## stops what launch started

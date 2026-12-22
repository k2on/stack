## Android's driver: builds an app's Gradle project (as router_platform_android's gradleProject makes it), its debug
## build, with its own application id, so a copy of the app someone is running is left as it is, and starts it with
## its fact server on a port (see platform/protocol), forwarded from this computer, in the emulator: the one running,
## or the AVD's, started now with no window, read-only, so the AVD is left as it is, and stopped when the tool is
## done, as it ends or fails; one that was running is left running. Each device is the emulator's screen made its
## size, at 2 pixels to a dp (wm size and wm density), so its screenshots are drawn at 2x; stopping the app puts the
## screen back. It needs the Android SDK, with its NDK, CMake and an AVD,
## Gradle, and a JDK of 17 or later, and no Android Studio.
##
## Its options (an app's platform_android gives its own: see android):
##   name          the app's name; required
##   bundle        the app's application id; required
##   project       the Gradle project's folder: build/android
##   work          where the emulator's log is: <the system's temporary folder>/<bundle>
##   sdk           the Android SDK: ANDROID_HOME, or ~/Library/Android/sdk
##   avd           the AVD to start if no emulator is running: the first there is
##   java          a JDK of 17 or later: Android Studio's, or JAVA_HOME
##   gradle        Gradle: on the PATH, or the newest a Gradle wrapper has downloaded
import std/[algorithm, exitprocs, os, osproc, sequtils, strtabs, strutils, tables, times]
import platform, platform/protocol

proc run(command: string, env: StringTableRef = nil): string =
  let (output, code) = execCmdEx(command, env = env)
  if code != 0: raise newException(OSError, command & " failed:\n" & output)
  output

proc environment(extra: openArray[(string, string)]): StringTableRef =
  result = newStringTable()
  for k, v in envPairs(): result[k] = v
  for (k, v) in extra: result[k] = v

proc javaHome(given: string): string =
  ## A JDK for Gradle: the one given, Android Studio's, or JAVA_HOME's.
  if given != "": return given
  for studio in ["/Applications/Android Studio.app/Contents/jbr/Contents/Home", "/opt/android-studio/jbr"]:
    if dirExists(studio): return studio
  getEnv("JAVA_HOME")

proc gradleExe(given: string): string =
  ## Gradle: the one given, on the PATH, or the newest a wrapper downloaded.
  if given != "": return given
  if findExe("gradle") != "": return findExe("gradle")
  var found: seq[string]
  for dist in walkDirs(getHomeDir() / ".gradle" / "wrapper" / "dists" / "gradle-*"):
    for g in walkFiles(dist / "*" / "gradle-*" / "bin" / "gradle"): found.add g
  if found.len == 0: quit "Android's driver needs Gradle: put it on the PATH, or give --gradle:<path>"
  found.sortedByIt(it.extractFilename & it)[^1]

var started: tuple[adb, serial: string, process: Process]
  ## The emulator this tool started, if it did.

proc stopStarted() =
  ## Stops the emulator this tool started, if it did, as the tool ends or fails.
  if started.serial != "":
    # after every device's stop, as it's done once, at the end of the run
    discard execCmdEx(started.adb & " -s " & started.serial & " emu kill")
    started.serial = ""
  if started.process != nil:
    discard started.process.waitForExit(30_000)
    if started.process.running: started.process.terminate()
    started.process.close()
    started.process = nil

proc stopStartedHook(e: ref Exception) {.nimcall, gcsafe, raises: [], tags: [].} =
  {.cast(gcsafe), cast(tags: []).}:
    try: stopStarted()
    except CatchableError: discard

proc androidDriver*(options: Table[string, string]): Driver =
  for required in ["name", "bundle"]:
    if options.getOrDefault(required) == "": quit "Android's driver needs --" & required & ":<value>"
  let sdk = options.getOrDefault("sdk", getEnv("ANDROID_HOME", getHomeDir() / "Library" / "Android" / "sdk"))
  let project = absolutePath(options.getOrDefault("project", "build/android"))
  let work = absolutePath(options.getOrDefault("work", getTempDir() / options["bundle"]))
  let bundle = options["bundle"]
  let adb = quoteShell(sdk / "platform-tools" / "adb")
  let env = environment([("ANDROID_HOME", sdk), ("JAVA_HOME", javaHome(options.getOrDefault("java")))])
  createDir(work)
  var serial, pid = ""
  var installed = false
  var built = false

  proc shell(command: string): string = run(adb & " -s " & serial & " shell " & quoteShell(command))

  proc emulator(): string =
    ## The emulator running, or the AVD's, started now: its serial, once it has booted.
    proc running(): string =
      for line in run(adb & " devices").splitLines:
        if line.startsWith("emulator-") and line.endsWith("device"): return line.split('\t')[0]
    # adb's server first, on its own: started by a command whose output is read, it would hold it open
    discard execShellCmd(adb & " start-server > /dev/null 2>&1")
    result = running()
    if result == "":
      let exe = sdk / "emulator" / "emulator"
      var avd = options.getOrDefault("avd")
      if avd == "":
        # its list, after any lines of the emulator's own
        for line in run(quoteShell(exe) & " -list-avds").splitLines:
          if avd == "" and line != "" and ' ' notin line and '|' notin line: avd = line
      if avd == "": raise newException(OSError, "no AVD to start: make one, or start an emulator")
      echo "Starting the emulator, ", avd
      # its own process, which outlives this one, its output in emulator.log
      started.adb = adb
      started.process = startProcess("/bin/sh", args = ["-c", "exec \"$0\" -avd \"$1\" -no-window -no-audio " &
        "-no-boot-anim -read-only -no-snapshot-save > \"$2\" 2>&1", exe, avd, work / "emulator.log"])
      # stopped when the tool is done, as it ends or fails, as it was started for it
      addExitProc(stopStarted)
      unhandledExceptionHook = stopStartedHook
      let start = epochTime()
      while result == "":
        if epochTime() - start > 300: raise newException(OSError, "the emulator didn't start: see " & work / "emulator.log")
        sleep 1000
        result = running()
      started.serial = result
    let start = epochTime()
    while execCmdEx(adb & " -s " & result & " shell getprop sys.boot_completed").output.strip != "1":
      if epochTime() - start > 300: raise newException(OSError, "the emulator didn't boot")
      sleep 1000

  result.build = proc (d: Device) =
    # one build for every device
    if built: return
    discard run(quoteShellCommand([gradleExe(options.getOrDefault("gradle")), "-p", project, "--quiet",
                                   ":app:assembleDebug", "-PstackApplicationId=" & bundle]), env)
    built = true
  result.launch = proc (d: Device, port: int, facts: seq[Fact]) =
    if serial == "": serial = emulator()
    discard shell("wm size " & $(d.size.width * 2) & "x" & $(d.size.height * 2) & " && wm density 320")
    if not installed:
      discard run(adb & " -s " & serial & " install -r -t " &
                  quoteShell(project / "app" / "build" / "outputs" / "apk" / "debug" / "app-debug.apk"))
      installed = true
    discard run(adb & " -s " & serial & " forward tcp:" & $port & " tcp:" & $port)
    discard shell("am start -W -S -n " & bundle & "/dev.stack.MainActivity --ei STACK_FACTS_PORT " & $port &
                  " --es STACK_FACTS " & quoteShell(json(facts)))
    pid = execCmdEx(adb & " -s " & serial & " shell pidof " & bundle).output.strip
  result.stop = proc (d: Device) =
    # the device still there, as adb would wait for one that isn't
    if serial == "" or execCmdEx(adb & " -s " & serial & " get-state").output.strip != "device": return
    # what the app failed with
    if pid != "":
      let log = execCmdEx(adb & " -s " & serial & " logcat -d --pid=" & pid & " '*:E'").output.strip.splitLines
        .filterIt(it != "" and not it.startsWith("-"))
      if log.len > 0: echo "the app said:\n", log[max(0, log.len - 20) .. ^1].join("\n")
    discard execCmdEx(adb & " -s " & serial & " shell am force-stop " & bundle)
    discard execCmdEx(adb & " -s " & serial & " forward --remove-all")
    discard execCmdEx(adb & " -s " & serial & " shell 'wm size reset && wm density reset'")

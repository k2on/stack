# The Mac that runs the Apple workflow

The Apple workflow's `apple` job runs on a self-hosted runner labelled `stack-mac`: a Mac with Xcode, ImageMagick
(`magick`), and an iPhone simulator, which the job keeps booted between runs, so it doesn't wait for a hosted runner
or a fresh simulator's first boot, and builds incrementally. Its screen is Retina, so the Mac's screenshots are
drawn at 2x. The job builds Nim from source the first time, into the runner's tool cache (`_work/_tool`), and runs
Apple's driver (`packages/platform-apple`) with it, which builds the app, starts it on each device and takes the
screenshots (`app screenshot apple`).

The job is careful of the Mac being someone's own: the apps it runs are its own copies, `dev.stack.docs.ci`, with
their fact servers on ports 8775 (macOS) and 8776 (the simulator, `STACK_SCREENSHOT_PORT` and the next), each drawn
dark or light by the app itself (the fact server's `/appearance`), never by switching the Mac's or the simulator's
appearance, and stopped by process when the job ends. It does bring its window to the front while it takes the Mac's
screenshots, as only a key window's controls are drawn as they are, and the Mac's screenshots need its screen
unlocked: with it locked, the window server draws no window.

## Setting it up

    mkdir ~/actions-runner && cd ~/actions-runner
    # the runner for macOS on Apple silicon, from https://github.com/actions/runner/releases, checked against its
    # release's SHA-256
    tar xzf actions-runner-osx-arm64-<version>.tar.gz
    ./config.sh --url https://github.com/k2on/stack --labels stack-mac \
      --token "$(gh api -X POST repos/k2on/stack/actions/runners/registration-token -q .token)"
    ./svc.sh install
    # in the login session itself: svc.sh's agent creates a session of its own (SessionCreate), whose apps have no
    # windows, so the Mac's screenshots find none
    /usr/libexec/PlistBuddy -c "Delete :SessionCreate" ~/Library/LaunchAgents/actions.runner.k2on-stack.*.plist
    ./svc.sh start

`./svc.sh stop` and `./svc.sh uninstall`, then `./config.sh remove`, take it away.

## Keep it to pushes

The repository is public. A workflow that ran on `pull_request` would run a fork's code on this Mac, so none of
the workflows that reach it do: Docs runs on push, and Apple after Docs. Keep it that way, and keep "Require
approval for all outside collaborators" on, under Settings, Actions.

## macOS 26

This Mac takes the `mac` and `iphone` devices' screenshots, as its macOS and Xcode draw them. The workflow's
`apple-26` job takes `mac-26` and `iphone-26`'s, in Liquid Glass, on GitHub's own `macos-26` runner, with Xcode 26,
and pushes them to a branch of their own, `screenshots-26`, so neither Mac waits for the other.

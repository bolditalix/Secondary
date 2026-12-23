![The Claude icon next to a purple one](Resources/banner.png)

# Secondary

Run two Claude apps on your Mac, each signed in to a different account. Works with most other Chromium and Electron apps too.

Drag an app onto Secondary, pick a name and icon, and you get a second one with its own account and its own spot in the Dock.

And delete Secondary when you're done, it's that simple.

## How it works

Most apps like Claude can keep their data in any folder you point them to. Give one a different folder and it acts like a fresh install, ready for another account.

The hard part is the Dock, where both would normally show the same icon. So Secondary makes a tiny app with its own name and icon. When you open it, it takes its spot in the Dock, then turns into the real Claude, pointed at its own folder. macOS keeps the icon it started with.

There's no second copy of Claude and nothing in it is changed, so it stays signed by Anthropic, and one update covers both.

## Install

1. [Download Secondary](https://github.com/bolditalix/Secondary/releases/latest/download/Secondary.zip), unzip it, and drag it to Applications.
2. Open it. If macOS blocks it, go to **System Settings → Privacy & Security** and click **Open Anyway**.

Needs macOS 13 or later and an administrator account.

## Tips

- Open the original app before the second one. If you forget, use **••• → Open the Original**.
- If signing in opens your browser, use **••• → Sign In…** so the right app gets the account.
- If an app reopens as the original after an update, quit it and open your second one again.
- If a new app opens already signed in, it can't keep two accounts apart. Remove it.
- Keep the original installed. Your second app runs it.

## Build from source

```sh
./build.sh
```

Needs Swift 6. Run the tests with `swift test`.

## License

[MIT](LICENSE)

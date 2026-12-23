![The Claude icon next to a purple one](Resources/banner.png)

# Secondary

Run two Claude apps on your Mac, each signed in to a different account. Works with most other Chromium and Electron apps too.

Drag an app onto Secondary, pick a name and icon, and you get a second one with its own account and its own spot in the Dock.

And delete Secondary when you're done, it's that simple.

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

## How it works

Your second app is a tiny launcher with its own icon. It starts the original app with a separate data folder. The original is never copied or modified, so it stays signed and updates normally.

## Build from source

```sh
./build.sh
```

Needs Swift 6. Run the tests with `swift test`.

## License

[MIT](LICENSE)

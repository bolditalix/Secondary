![The Claude icon next to a purple one](Resources/banner.png)

# Secondary

Run two Claude apps on your Mac, each signed in to a different account. Should work with most Chromium and Electron apps.

Drag an app onto Secondary, pick a name and icon, and you get a copy with its own account and its own spot in the dock.

And you can delete secondary when you're done, everything will function normally.

## How it works

Apps can keep their data in any folder you point them to. Give one a different folder and it acts like a fresh install, so you can get two apps with two accounts.

Secondary also makes a tiny app that takes its spot in the Dock, then turns into the real Claude, pointed at its own folder. So you can have different icons for your two apps/accounts.

You get two distinct fully functional apps. It's still the same copy of Claude though so it stays signed by Anthropic, so both get any updates.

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

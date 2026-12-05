# Contributing to SnowMac

## Report a bug

Open a [GitHub issue](https://github.com/babikovasofi/SnowMac/issues/new). Include your SnowMac version, macOS version, what you did, and what you expected to happen. For snow over windows or the Dock, include your Dock position, auto-hide setting, and whether you use an external display. Crop private information out of screenshots.

## Send a change

1. Fork the repository and create a branch from `main`.
2. Open `SnowMac.xcodeproj` in Xcode. Select the **SnowMac** scheme and run it on your Mac.
3. Make the smallest change that addresses the issue. Run the tests:

   ```sh
   xcodebuild test -project SnowMac.xcodeproj -scheme SnowMac -destination 'platform=macOS'
   ```

4. Open a pull request. Describe the change and how you tested it. For visual changes, add a screenshot or short recording.

Submit work you have permission to share under SnowMac’s [GPL-3.0-only license](LICENSE). If your change includes material from another project, identify the source and its license in the pull request.

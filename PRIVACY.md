# LivingRoom Privacy Policy

Last updated: December 2, 2026

This policy covers the official LivingRoom macOS app. LivingRoom does not require an account and does not include analytics, advertising, or automatic crash reporting.

## What stays on your Mac

LivingRoom uses macOS Accessibility and Automation permissions to find and select your AirPlay output. It does not record or upload audio. The AirPlay device name you enter is stored in `~/.config/LivingRoom/config.json` and may appear in local diagnostic output. The update preference and last check time are stored in macOS preferences. LivingRoom does not send those settings, your AirPlay device name, or its diagnostic logs to the project or to GitHub.

## What GitHub receives for updates

Automatic checks are off by default. If you choose **Check for Updates…**, or enable **Automatically Check for Updates** to check at startup and periodically, Sparkle fetches the public release feed from [GitHub Releases](https://github.com/lookfirst/LivingRoom/releases) over HTTPS. The request's `User-Agent` identifies LivingRoom and includes the installed LivingRoom version and the Sparkle version. GitHub also receives ordinary request information such as your IP address, the requested URL, and the time of the request. Sparkle's optional system profiling is not enabled. No sign-in is required.

Your Mac compares the release feed with the installed version. The release notes are included in the feed, and the app downloads the update from GitHub only after you approve it. Opening a link in the release notes is a separate visit to that site.

LivingRoom does not operate an update server. The maintainers don't receive, review, or retain individual update request logs. GitHub may provide aggregate download counts and handles request data under its own [Privacy Statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement).

## Your choices and questions

Turn off **Automatically Check for Updates** in the LivingRoom menu to stop future automatic checks. You can still choose **Check for Updates…** to check manually. To remove the saved AirPlay device name, quit LivingRoom and delete `~/.config/LivingRoom/config.json`.

For privacy questions, use the project's [GitHub Issues](https://github.com/lookfirst/LivingRoom/issues). Issues and attachments are public. Remove device names and any other private information from logs or screenshots before posting.

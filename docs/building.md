# Building LivingRoom

Clone the repository:

```bash
git clone https://github.com/lookfirst/LivingRoom.git
cd LivingRoom
```

## Building

```bash
./build.sh
```

`./build.sh --universal` builds for both Apple silicon and Intel. GitHub Actions uses this mode and uploads an ad-hoc-signed `LivingRoom.zip` on pull requests and pushes to `main`. macOS may require manual approval to open these test builds.

For editor support, open the repository root and run `./build.sh` once with the default build directory. This generates `compile_flags.txt` so SourceKit-LSP can find the active macOS SDK and Sparkle. Reload the workspace if it was already open.

## Running

```bash
open build/LivingRoom.app
```

## Installing

```bash
cp -r build/LivingRoom.app /Applications/
```

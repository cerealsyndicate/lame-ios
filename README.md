# lame-ios

The official source of [LAME](https://lame.sourceforge.io), the MP3 encoder, with a script that builds it as a dynamic framework for iOS.

This isn't the LAME project, and it isn't affiliated with it. Report encoder bugs to [LAME](https://sourceforge.net/projects/lame/).

## What's here

| File | |
|---|---|
| `lame-4.1.tar.gz` | LAME 4.1, unmodified, from [SourceForge](https://sourceforge.net/projects/lame/files/lame/4.1/) |
| `build.sh` | Builds `LAME.xcframework` from it |
| `COPYING` | LAME's license |

SHA-256 of the source: `9e429838b6f7d222c1c8b13aba22adf51a3dbb5e85ef835a1a9dc3d17967bb11`

Each LAME version has its own tag.

## Build

Needs Xcode 27 on a Mac with Apple silicon.

```bash
./build.sh
```

This makes `LAME.xcframework` for iPhone, iPad, the simulator and macOS, all arm64, for iOS 27 and macOS 27 or later. To support older systems, change `minimum` in the script. It contains only the encoder, without LAME's decoder or command line tools.

## Use your own version

LAME is a separate dynamic framework so that it can be replaced. Change the source, build it, and put your `LAME.framework` in the app's `Frameworks` folder. Then sign the app again.

## License

LAME is licensed under the GNU Library General Public License, version 2 or later. See `COPYING`. The build script is under the same license.

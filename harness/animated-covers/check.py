import errno
import json
import os
from pathlib import Path
import platform
import plistlib
import re
import runpy
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[2]
src = root / "tweak/Sources"
kit = src / "Redesigned/Kit"
art = src / "Shared/AnimatedArtwork"


def run(*args, **kwargs):
    return subprocess.run(args, check=True, **kwargs)


def reply_pixel(pipe, pixel, launch):
    # The app opens its reader before requesting a pixel.
    for _ in range(2):
        if launch.poll() is not None:
            break
        try:
            with os.fdopen(os.open(pipe, os.O_WRONLY | os.O_NONBLOCK), "wb", buffering=0) as writer:
                writer.write(bytes(pixel))
            return
        except OSError as error:
            if error.errno not in (errno.ENXIO, errno.EPIPE, errno.ENOENT):
                raise
            try:
                launch.wait(timeout=0.1)
            except subprocess.TimeoutExpired:
                continue
    raise RuntimeError("cover fixture closed its pixel reader")


def build(out, host=False):
    app = out / "Covers.app"
    contents = app / "Contents" if host else app
    binary = contents / "MacOS/Covers" if host else app / "Covers"
    binary.parent.mkdir(parents=True)
    sdk = run("xcrun", "--sdk", "macosx" if host else "iphonesimulator", "--show-sdk-path", capture_output=True, text=True).stdout.strip()
    search = ["-iframework", sdk + "/System/iOSSupport/System/Library/Frameworks"] if host else []
    generated = out / "library.m"
    logos = Path(os.environ.get("THEOS", Path.home() / "theos")) / "bin/logos.pl"
    with (out / "poster.m").open("w") as f:
        subprocess.run([logos, "-c", "generator=internal", art / "SGListCoverHook.x"], stdout=f, check=True)
    with (out / "Artist.gen.m").open("w") as f:
        subprocess.run([logos, "-c", "generator=internal", src / "Redesigned/Artist/ArtistSections.x"], stdout=f, check=True)
    field = (src / "Redesigned/Player/PlayerField.x").read_text()
    hook = "%hook _TtC21NowPlaying_ScrollImpl27NPVBackgroundViewController"
    methods = field[field.index(hook):field.index("- (void)viewDidLayoutSubviews", field.index(hook))]
    field_hooks = out / "appearance.x"
    field_hooks.write_text('#import "Redesigned/Kit/SGRAnimatedCovers.h"\nstatic BOOL sg_appeared, sg_closing, sg_disappeared;\n'
                           'static void visibilityChanged(void) {}\n' + methods + '%end\n%ctor { %init; }\n')
    with (out / "appearance.m").open("w") as f:
        run(logos, "-c", "generator=internal", field_hooks, stdout=f)
    with generated.open("w") as f:
        subprocess.run([Path(os.environ.get("THEOS", Path.home() / "theos")) / "bin/logos.pl", "-c", "generator=internal",
            src / "Redesigned/Library/LibraryRows.x"], stdout=f, check=True)
    with (out / "Bar.gen.m").open("w") as f:
        subprocess.run([Path(os.environ.get("THEOS", Path.home() / "theos")) / "bin/logos.pl", "-c", "generator=internal",
            src / "Redesigned/NowPlayingBar/NowPlayingBar.x"], stdout=f, check=True)
    with (out / "Morph.m").open("w") as f:
        subprocess.run([Path(os.environ.get("THEOS", Path.home() / "theos")) / "bin/logos.pl", "-c", "generator=internal",
            src / "Redesigned/Player/PlayerMorph.x"], stdout=f, check=True)
    target = platform.machine() + ("-apple-ios17.0-macabi" if host else "-apple-ios17.0-simulator")
    swift_search = ["-F", sdk + "/System/iOSSupport/System/Library/Frameworks"] if host else []
    subprocess.run(["xcrun", "swiftc", "-target", target, "-sdk", sdk, *swift_search, "-parse-as-library", "-emit-object", "-wmo",
        src / "Shared/AlbumQueue/AlbumPage.swift", src / "Redesigned/Home/HomeCardAlbum.swift",
        root / "harness/animated-covers/HomeCard.swift", "-o", out / "fields.o"], check=True)
    swift = Path(run("xcrun", "--find", "swiftc", capture_output=True, text=True).stdout.strip()).parent.parent
    run("xcrun", "clang", "-target", target, "-isysroot", sdk, *search, "-I", src, "-fobjc-arc",
        "-DdataTaskWithRequest=fixtureCoverTask", "-c", art / "SGMotionStore.m", "-o", out / "store.o")
    run("xcrun", "clang", "-target", target, "-isysroot", sdk, *search, "-I", src, "-fobjc-arc",
        "-include", root / "harness/animated-covers/wifi.h", "-c", kit / "SGRRestingCovers.m", "-o", out / "resting.o")
    run("xcrun", "clang", "-target", target, "-isysroot", sdk, *search, "-I", src, "-fobjc-arc",
        "-DUIAccessibilityIsVideoAutoplayEnabled=CoverFixtureAutoplay", "-c", kit / "SGRMovingCover.m", "-o", out / "moving.o")
    subprocess.run(["xcrun", "clang", "-target", target, "-isysroot", sdk, *search,
        "-I", src, "-fobjc-arc", "-DCOVER_EXTRA_GRAPH", "-include", root / "harness/animated-covers/graph-meter.h",
        "-DUIAccessibilityIsReduceMotionEnabled=CoverFixtureReduced", "-DUIAccessibilityIsVideoAutoplayEnabled=CoverFixtureAutoplay",
        "-DSGAlbumCoverPeek=fixturePeek", "-DSGAlbumCoverUniqueAlbum=fixtureUnique",
        "-c", kit / "SGRAnimatedCovers.m", "-o", out / "election.o"], check=True)
    subprocess.run(["xcrun", "clang", "-target", target, "-isysroot", sdk, *search, "-I", src, "-fobjc-arc",
        "-DMeasuredCoverPlayer=MeasuredHeroPlayer", "-include", root / "harness/animated-covers/graph-meter.h",
        "-c", kit / "SGRHeaderClip.m", "-o", out / "hero.o"], check=True)
    subprocess.run(["xcrun", "clang", "-target", target, "-isysroot", sdk, *search,
        "-I", src, "-I", src / "Redesigned/Library", "-I", src / "Redesigned/NowPlayingBar", "-I", out,
        "-fobjc-arc", "-Wno-deprecated-declarations", root / "harness/animated-covers/bar-surface.m",
        root / "harness/animated-covers/transition.m", out / "Morph.m", out / "fields.o", "-I", src / "Redesigned/Player",
        out / "resting.o", out / "moving.o", src / "Redesigned/Home/HomeMovingCovers.m",
        src / "Redesigned/NowPlayingBar/BarMotion.m", "-framework", "Network",
        src / "Redesigned/Player/PlayerCoverCD.m",
        src / "Core/SGVisualMode.m", src / "Core/SGAccentWash.m", kit / "SGRModeCover.m",
        src / "Redesigned/Library/SGRLikedArtwork.m", kit / "SGRDrawnCover.m", src / "Shared/Navigation/TabIcons.m",
        out / "appearance.m", out / "poster.m", "-I", art, "-I", src / "Redesigned/Artist",
        root / "harness/animated-covers/media-fixture.m",
        root / "harness/animated-covers/artist-surface.m",
        root / "harness/animated-covers/compositor.m",
        root / "harness/scene.m",
        art / "SGAlbumCovers.m", art / "SGLocalCover.m", art / "SGCoverMedia.m", art / "SGMotionClip.m", out / "store.o",
        "-framework", "ImageIO", "-framework", "IOKit", "-framework", "UniformTypeIdentifiers",
        "-L", swift / ("lib/swift/maccatalyst" if host else "lib/swift/iphonesimulator"), "-L", sdk + "/usr/lib/swift",
        "-DEXTRA_COVERS_FIXTURE", "-Wl,-dead_strip", "-O1", generated, root / "harness/player/queue-check.m",
        src / "Redesigned/Player/PlayerQueue.m", kit / "SGRMotionPolicy.m", kit / "SGRPlayingBarsView.m", out / "election.o",
        kit / "SGRRestyle.m", out / "hero.o", src / "Core/SGLog.m", src / "Core/SGViewTree.m",
        src / "Settings/SGMarquee.m",
        src / "Shared/AnimatedArtwork/SGMotionTicket.m",
        "-framework", "UIKit", "-framework", "Foundation", "-framework", "CoreGraphics", "-framework", "QuartzCore",
        "-framework", "AVFoundation", "-framework", "CoreMedia", "-framework", "CoreVideo", "-o", binary], check=True)
    resources = contents / "Resources" if host else app
    resources.mkdir(exist_ok=True)
    run("ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi", "-i", "color=green:s=64x64:r=12:d=2",
        "-c:v", "libx264", resources / "cover.mp4")
    run("ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi", "-i", "sine=d=1", "-c:a", "aac", resources / "audio.mp4")
    movie = resources / "cover.mp4"
    packets = json.loads(run("ffprobe", "-v", "error", "-show_entries", "packet=pos,size", "-of", "json",
                             movie, capture_output=True).stdout)["packets"]
    damaged = bytearray(movie.read_bytes())
    # Keep the MP4 sample table and H.264 configuration, but replace every picture with a filler NAL.
    for packet in packets:
        pos, size = int(packet["pos"]), int(packet["size"])
        damaged[pos:pos+size] = (size-4).to_bytes(4, "big") + b"\x0c" + b"\xff" * (size-6) + b"\x80"
    (resources / "damaged.mp4").write_bytes(damaged)
    run("ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi", "-i", "color=red:s=64x64", "-frames:v", "1", resources / "poster.jpg")
    (contents / "Info.plist").write_bytes(plistlib.dumps(dict(CFBundleExecutable="Covers", CFBundleVersion="1",
        CFBundleIdentifier="app.retrine.harness.extra-covers", CFBundleName="Covers", UILaunchScreen={},
        UIApplicationSceneManifest={"UIApplicationSupportsMultipleScenes":False,"UISceneConfigurations":
            {"UIWindowSceneSessionRoleApplication":[{"UISceneConfigurationName":"Default","UISceneDelegateClassName":"SGRHarnessScene"}]}})))
    if host:
        run("codesign", "-f", "-s", "-", app)
        return binary
    return app


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as d:
        if sys.argv[1:] == ["--host"]:
            run(build(Path(d), host=True))
            sys.exit(0)
        app = build(Path(d))
        simulator = runpy.run_path(str(root / "harness/sim-pool.py"))["simulator"]
        with simulator("create", "CoverElection", "com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro") as device:
            run("xcrun", "simctl", "install", device, app)
            from PIL import Image
            with subprocess.Popen(["python3", root / "harness/sim-launch.py", "--live", device, "app.retrine.harness.extra-covers"],
                                  stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) as launch:
                try:
                    for line in launch.stdout:
                        print(line.rstrip(), flush=True)
                        sample = re.search(r"\[harness\] COVER_PIXEL (\d+) (\d+) (.+)", line.rstrip())
                        if sample:
                            png = Path(d) / "screen.png"
                            run("xcrun", "simctl", "io", device, "screenshot", png)
                            with Image.open(png) as image:
                                pixel = image.convert("RGB").getpixel((int(sample[1]), int(sample[2])))
                            reply_pixel(sample[3], pixel, launch)
                    if launch.wait():
                        raise SystemExit("cover fixture failed")
                finally:
                    if launch.poll() is None:
                        launch.terminate()

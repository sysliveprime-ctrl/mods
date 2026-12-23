"""Build the install ZIP from an explicit list. Run from any working directory."""
import argparse
import hashlib
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import zipfile

ROOT = Path(__file__).resolve().parents[1]
NAME = "Yandaxi-0.5.0.zip"
PLUGIN = "plugins/yandaxi-locale.asi"
FILES = ["INSTALL.txt", "LICENSE", "THIRD_PARTY_NOTICES.md", "scripts/yandaxi.luau"]
FILES += [f"scripts/lib/yandaxi_{module}.luau" for module in (
    "game", "dispatch", "routes", "vehicle", "payments", "passenger", "models",
    "phone", "places", "ride", "quality", "ui", "display", "atlas", "controls", "city", "profile",
)]
MEDIA = "scripts/media/yandaxi/"
FILES += [MEDIA + "pixel.png", MEDIA + "dev_ru.png", MEDIA + "dev_en.png", MEDIA + "atlas_trip.png"]
FILES += [MEDIA + f"atlas_driver_{lang}.png" for lang in ("ru","en")]
FILES += [MEDIA + f"atlas_city_{lang}.png" for lang in ("ru","en")]
FILES += [MEDIA + f"atlas_{lang}{page}.png" for lang in ("ru","en") for page in (1,2)]
FILES += [MEDIA + f for f in ("order.wav", "Ober-LICENSE.txt", "VISE-LICENSE.txt", "OFL.txt")]
IMAGES = {
    "": "accept digits icon online",
    "e04_": "new profile rating star unrated",
    "r_": "ab bill board rates damage damage_speed damage_turn drive inside offer pickup places row speed turn",
    "r_zone_": "board drive exit full move pickup searching stop",
    "state_": ("bank blocked cancel checking damage driver expired full lost mission money "
               "offline road skipped unknown vehicle wallet wanted"),
    "v2_": ("board cancelled comfort confirm eco economy empty exit home income move off "
            "on search waiting"),
}
for pad in ("kb", "ps", "xbox"):
    IMAGES[pad + "_"] = "offer receipt trip"
    IMAGES["v2_" + pad + "_"] = "again back confirm home income profile search trip"
SHARED_IMAGES = {"icon", "e04_star", "r_places", "v2_on", "v2_off"}
image_names = [prefix + image for prefix, names in IMAGES.items() for image in names.split()]
FILES += [MEDIA + name + ".png" for name in image_names]
FILES += [MEDIA + "en/" + name + ".png" for name in image_names if name not in SHARED_IMAGES]
FILES += [MEDIA + folder + f"reaction_{key}.png" for folder in ("", "en/")
          for key in ("speed", "turn", "damage", "stop")]


def build_locale_plugin(sdk_headers, zig):
    with TemporaryDirectory() as directory:
        binary = Path(directory) / Path(PLUGIN).name
        subprocess.run(
            [zig, "cc", "-target", "x86_64-windows-gnu", "-O2",
             "-Wall", "-Wextra", "-Werror", "-shared", "-I", str(sdk_headers),
             str(ROOT / "plugin" / "locale.c"), "-lkernel32", "-luser32", "-o", str(binary)],
            cwd=directory, check=True,
        )
        return binary.read_bytes()

def normalized(name):
    data = (ROOT / name).read_bytes()
    if name.endswith((".luau", ".md")) or name == "LICENSE":
        data = data.replace(b"\r\n", b"\n")
    if name == "INSTALL.txt":
        data = data.decode("utf-8-sig").replace("\r\n", "\n").replace("\n", "\r\n").encode("utf-8-sig")
    if not data:
        raise ValueError(f"Empty input: {name}")
    return data

def build(sdk_headers, zig):
    if hashlib.sha256(normalized(MEDIA + "order.wav")).hexdigest() != (
        "7ddc17fe3c0a4b10bacc790efc6a8a2f7c8bf591585fc827e10d9dc506c03deb"
    ):
        raise ValueError("Unexpected sound. Run python tools/chime.py to restore the public chime.")
    plugin = build_locale_plugin(sdk_headers, zig)
    package = {name: normalized(name) for name in FILES}
    package[PLUGIN] = plugin
    paths = sorted(name for name in package if name.startswith(("plugins/", "scripts/")))
    installer = (ROOT / "tools/Install.ps1").read_text(encoding="utf-8")
    entries = "\n".join(f"    '{name}'" for name in paths)
    installer = installer.replace("    # PACKAGE_FILES", entries)
    launcher = (ROOT / "tools/Install.cmd").read_text(encoding="ascii")
    package["Install.ps1"] = installer.replace("\n", "\r\n").encode("utf-8-sig")
    package["Install.cmd"] = launcher.replace("\n", "\r\n").encode("ascii")
    target = ROOT / "dist" / NAME
    target.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(target, "w") as archive:
        for name in sorted(package):
            entry = zipfile.ZipInfo(name)
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, package[name], compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(target) as archive:
        if archive.testzip() or sorted(archive.namelist()) != sorted(package):
            raise ValueError("ZIP verification failed")
    digest = hashlib.sha256(target.read_bytes()).hexdigest()
    target.with_suffix(".zip.sha256").write_bytes(f"{digest}  {NAME}\n".encode("ascii"))
    print(f"{target.name}: {len(package)} files, SHA-256 {digest}")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--vise-sdk", required=True, type=Path,
                        help="Directory containing vise.h from the VISE 0.9.0 developer SDK")
    parser.add_argument("--zig", default="zig", help="Path to Zig when it is not on PATH")
    args = parser.parse_args()
    sdk_headers = args.vise_sdk.resolve()
    zig = str(Path(args.zig).resolve()) if args.zig != "zig" else args.zig
    if not (sdk_headers / "vise.h").is_file():
        parser.error("--vise-sdk must point to the directory containing vise.h")
    build(sdk_headers, zig)

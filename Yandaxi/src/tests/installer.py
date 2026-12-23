"""Smoke-test the Windows release installer in disposable folders."""
from pathlib import Path
import subprocess
import sys
import tempfile
import zipfile


def check(package, target, *, language="ru", success=True):
    run = subprocess.run(
        ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass",
         "-File", str(package / "Install.ps1"), "-Folder", str(target), "-Language", language],
        capture_output=True, timeout=30,
    )
    if (run.returncode == 0) != success:
        raise AssertionError((run.stdout, run.stderr))


def test_install(archive):
    with tempfile.TemporaryDirectory() as temp:
        target = Path(temp) / "VODKA [test]"
        package = Path(temp) / "Яндекс тест"
        with zipfile.ZipFile(archive) as release:
            assert release.read("Install.ps1").startswith(b"\xef\xbb\xbf")
            release.extractall(package)
        (target / "plugins").mkdir(parents=True)
        for path in ["vodka.exe", "vise_core.dll", "plugins/other.asi"]:
            (target / path).write_bytes(b"test")
        ini = target / "vise.ini"
        original = "\ufeff[vise]\r\nenable_overlay = false ; тест\r\n[other]\r\nenable_overlay=false\r\n".encode()
        ini.write_bytes(original)
        check(package, target, success=False)
        assert not (target / "scripts").exists()
        assert ini.read_bytes() == original

        (target / "plugins/vise-luau.asi").touch()
        preference = target / "plugins/yandaxi-locale.ini"
        check(package, target, language="de", success=False)
        assert not preference.exists() and ini.read_bytes() == original
        preference.mkdir()
        check(package, target, success=False)
        preference.rmdir()
        assert not (target / "scripts").exists() and ini.read_bytes() == original
        outside = Path(temp) / "outside"
        outside.mkdir()
        junction = target / "scripts"
        subprocess.run(["cmd.exe", "/d", "/c", "mklink", "/J", "scripts", r"..\outside"],
                       cwd=target, capture_output=True, check=True)
        try:
            check(package, target, success=False)
            assert not list(outside.iterdir())
        finally:
            junction.rmdir()
        (package / "plugins/other.asi").write_bytes(b"extra")
        check(package, target)
        assert preference.read_text("ascii") == "[Yandaxi]\nLanguage=ru\n"
        assert ini.read_bytes() == original.replace(b"false", b"true", 1)
        assert next(target.glob("vise.ini.*.bak")).read_bytes() == original
        assert (target / "plugins/other.asi").read_bytes() == b"test"
        assert (target / "plugins/yandaxi-locale.asi").read_bytes()[:2] == b"MZ"
        sound = target / "scripts/media/yandaxi/order.wav"
        assert sound.read_bytes()[:4] == b"RIFF"
        sound.write_bytes(b"custom")
        settings = target / "scripts/.data/yandaxi.json"
        settings.parent.mkdir()
        settings.write_bytes(b"{}")
        script = target / "scripts/yandaxi.luau"
        script.write_bytes(b"old")
        # Close the real picker on an existing installation without touching the desktop.
        installer = (package / "Install.ps1").read_text("utf-8-sig")
        cancelled = package / "Cancel.ps1"
        marker = "switch ($form.ShowDialog())"
        assert marker in installer
        cancelled.write_text(installer.replace(marker, """
            $form.Opacity = 0
            $form.ShowInTaskbar = $false
            $form.Add_Shown({ $form.Close() })
        """ + marker), "utf-8-sig")
        def snapshot():
            return {p: p.read_bytes() for p in target.rglob("*") if p.is_file()}
        before = snapshot()
        subprocess.run(["powershell.exe", "-NoProfile", "-STA", "-ExecutionPolicy", "Bypass",
                        "-File", str(cancelled), "-Folder", str(target)], check=True, timeout=30)
        assert snapshot() == before
        preference.chmod(0o444)
        try:
            check(package, target, language="en", success=False)
            assert snapshot() == before
        finally:
            preference.chmod(0o666)
        check(package, target, language="en")
        assert preference.read_text("ascii") == "[Yandaxi]\nLanguage=en\n"
        assert script.read_bytes() == (package / "scripts/yandaxi.luau").read_bytes()
        assert sound.read_bytes() == b"custom" and settings.read_bytes() == b"{}"
        assert len(list(target.glob("vise.ini.*.bak"))) == 1

        ini.write_bytes(b"[vise]\nlog_level = info\n")
        check(package, target)
        assert preference.read_text("ascii") == "[Yandaxi]\nLanguage=ru\n"
        assert ini.read_bytes() == b"[vise]\nenable_overlay = true\nlog_level = info\n"
        ini.write_bytes(b"[other]\n")
        check(package, target)
        assert ini.read_bytes().endswith(b"[vise]\nenable_overlay = true\n")

        ini.write_bytes(b"[vise]\n")
        check(package, package, success=False)
        for file in ("vodka.exe", "vise_core.dll", "plugins/vise-luau.asi"):
            (package / file).touch()
        (package / "vise.ini").write_bytes(b"[vise]\n")
        check(package, package)
        assert b"enable_overlay = true" in (package / "vise.ini").read_bytes()
        (package / "scripts/yandaxi.luau").unlink()
        script.write_bytes(b"old")
        check(package, target, success=False)
        assert script.read_bytes() == b"old"
    print("PASS installer validation, VISE settings, Russian install and English update")


if __name__ == "__main__":
    test_install(sys.argv[1])

"""Patch generated Flutter Android Gradle and manifest files for CI APK builds."""

import re
import sys
from pathlib import Path

BASE_PERMISSIONS = [
    "android.permission.INTERNET",
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.POST_NOTIFICATIONS",
]

FLAVOR_PERMISSIONS = {
    "customer": [
        *BASE_PERMISSIONS,
        "android.permission.RECORD_AUDIO",
        "android.permission.CAMERA",
    ],
    "pro": [
        *BASE_PERMISSIONS,
        "android.permission.CAMERA",
        "android.permission.ACCESS_BACKGROUND_LOCATION",
        "android.permission.FOREGROUND_SERVICE",
        "android.permission.FOREGROUND_SERVICE_LOCATION",
        "android.permission.USE_FULL_SCREEN_INTENT",
        "android.permission.WAKE_LOCK",
        "android.permission.VIBRATE",
    ],
    "admin": [
        *BASE_PERMISSIONS,
    ],
}

PRO_SERVICE_XML = (
    '        <service\n'
    '            android:name="id.flutter.flutter_background_service.BackgroundService"\n'
    '            android:foregroundServiceType="location" />\n'
)


def patch_gradle(app_dir: Path) -> None:
    kts = app_dir / "android" / "app" / "build.gradle.kts"
    groovy = app_dir / "android" / "app" / "build.gradle"

    if kts.exists():
        text = kts.read_text(encoding="utf-8")
        text = text.replace("minSdk = flutter.minSdkVersion", "minSdk = 23")
        if "isCoreLibraryDesugaringEnabled" not in text:
            text = re.sub(
                r"(compileOptions\s*\{)",
                r"\1\n        isCoreLibraryDesugaringEnabled = true",
                text,
                count=1,
            )
        if "checkReleaseBuilds" not in text:
            text = re.sub(
                r"(android\s*\{)",
                r"\1\n    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }",
                text,
                count=1,
            )
        if "desugar_jdk_libs" not in text:
            text += (
                '\ndependencies {\n'
                '    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n'
                '}\n'
            )
        kts.write_text(text, encoding="utf-8")
        return

    if groovy.exists():
        text = groovy.read_text(encoding="utf-8")
        text = text.replace("minSdkVersion flutter.minSdkVersion", "minSdkVersion 23")
        text = text.replace("minSdk = flutter.minSdkVersion", "minSdk = 23")
        if "coreLibraryDesugaringEnabled" not in text:
            text = re.sub(
                r"(compileOptions\s*\{)",
                r"\1\n        coreLibraryDesugaringEnabled true",
                text,
                count=1,
            )
        if "checkReleaseBuilds" not in text:
            text = re.sub(
                r"(android\s*\{)",
                r"\1\n    lint {\n        checkReleaseBuilds false\n        abortOnError false\n    }",
                text,
                count=1,
            )
        if "desugar_jdk_libs" not in text:
            text += (
                "\ndependencies {\n"
                "    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n"
                "}\n"
            )
        groovy.write_text(text, encoding="utf-8")


def patch_manifest(app_dir: Path, flavor: str) -> None:
    manifest = app_dir / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
    if not manifest.exists():
        return

    text = manifest.read_text(encoding="utf-8")
    perms = FLAVOR_PERMISSIONS[flavor]
    perm_lines = [
        f'    <uses-permission android:name="{perm}" />'
        for perm in perms
        if perm not in text
    ]
    if perm_lines:
        block = "\n".join(perm_lines) + "\n"
        text = re.sub(r"(<application\b)", block + r"\1", text, count=1)

    if flavor == "pro" and "flutter_background_service.BackgroundService" not in text:
        text = text.replace("    </application>", f"{PRO_SERVICE_XML}    </application>", 1)

    manifest.write_text(text, encoding="utf-8")


def main() -> None:
    if len(sys.argv) != 3 or sys.argv[2] not in FLAVOR_PERMISSIONS:
        raise SystemExit("Usage: configure_flutter_android.py <app_dir> <customer|pro>")
    app_dir = Path(sys.argv[1])
    flavor = sys.argv[2]
    patch_gradle(app_dir)
    patch_manifest(app_dir, flavor)


if __name__ == "__main__":
    main()

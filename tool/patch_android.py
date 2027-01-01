import os
import sys


def fail(msg, content):
    print(f"ERROR: {msg}", file=sys.stderr)
    print("----- FILE CONTENT -----", file=sys.stderr)
    print(content, file=sys.stderr)
    sys.exit(1)


def patch_kts(path):
    with open(path, "r", encoding="utf-8") as f:
        s = f.read()

    # (a) Core library desugaring
    if "compileOptions {" not in s:
        fail("Anchor 'compileOptions {' not found", s)
    if "isCoreLibraryDesugaringEnabled" not in s:
        s = s.replace(
            "compileOptions {",
            "compileOptions {\n        isCoreLibraryDesugaringEnabled = true",
            1,
        )
    if "desugar_jdk_libs" not in s:
        if "dependencies {" in s:
            s = s.replace(
                "dependencies {",
                'dependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")',
                1,
            )
        else:
            s += (
                '\ndependencies {\n'
                '    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n'
                '}\n'
            )

    # (b) packaging + signingConfigs before first buildTypes {
    if "buildTypes {" not in s:
        fail("Anchor 'buildTypes {' not found", s)

    inject = (
        "    packaging {\n"
        "        jniLibs {\n"
        "            useLegacyPackaging = true\n"
        "        }\n"
        "    }\n\n"
        "    signingConfigs {\n"
        '        create("release") {\n'
        '            storeFile = file(System.getenv("VARDIYAM_KEYSTORE_PATH") ?: "missing.p12")\n'
        '            storeType = "pkcs12"\n'
        '            storePassword = System.getenv("VARDIYAM_KEYSTORE_PASSWORD")\n'
        '            keyAlias = System.getenv("VARDIYAM_KEY_ALIAS")\n'
        '            keyPassword = System.getenv("VARDIYAM_KEYSTORE_PASSWORD")\n'
        "        }\n"
        "    }\n\n"
        "    buildTypes {"
    )
    if "useLegacyPackaging" not in s:
        s = s.replace("    buildTypes {", inject, 1)
        if "useLegacyPackaging" not in s:
            s = s.replace("buildTypes {", inject.lstrip(), 1)

    # (c) Release signing config + ProGuard keep rules (flutter_local_notifications / Gson)
    debug_anchor = 'signingConfigs.getByName("debug")'
    if debug_anchor not in s:
        fail(f"Anchor '{debug_anchor}' not found", s)
    s = s.replace(
        debug_anchor,
        'signingConfigs.getByName("release")\n'
        '            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")',
        1,
    )

    with open(path, "w", encoding="utf-8") as f:
        f.write(s)
    print(f"Successfully patched {path}")


def patch_groovy(path):
    with open(path, "r", encoding="utf-8") as f:
        s = f.read()

    if "compileOptions {" not in s:
        fail("Anchor 'compileOptions {' not found", s)
    if "coreLibraryDesugaringEnabled" not in s:
        s = s.replace(
            "compileOptions {",
            "compileOptions {\n        coreLibraryDesugaringEnabled true",
            1,
        )
    if "desugar_jdk_libs" not in s:
        if "dependencies {" in s:
            s = s.replace(
                "dependencies {",
                "dependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'",
                1,
            )
        else:
            s += (
                "\ndependencies {\n"
                "    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n"
                "}\n"
            )

    if "buildTypes {" not in s:
        fail("Anchor 'buildTypes {' not found", s)

    inject = (
        "    packagingOptions {\n"
        "        jniLibs {\n"
        "            useLegacyPackaging = true\n"
        "        }\n"
        "    }\n\n"
        "    signingConfigs {\n"
        "        release {\n"
        '            storeFile file(System.getenv("VARDIYAM_KEYSTORE_PATH") ?: "missing.p12")\n'
        '            storeType "pkcs12"\n'
        '            storePassword System.getenv("VARDIYAM_KEYSTORE_PASSWORD")\n'
        '            keyAlias System.getenv("VARDIYAM_KEY_ALIAS")\n'
        '            keyPassword System.getenv("VARDIYAM_KEYSTORE_PASSWORD")\n'
        "        }\n"
        "    }\n\n"
        "    buildTypes {"
    )
    if "useLegacyPackaging" not in s:
        s = s.replace("    buildTypes {", inject, 1)
        if "useLegacyPackaging" not in s:
            s = s.replace("buildTypes {", inject.lstrip(), 1)

    debug_anchor = "signingConfigs.debug"
    if debug_anchor not in s:
        fail(f"Anchor '{debug_anchor}' not found", s)
    s = s.replace(
        debug_anchor,
        "signingConfigs.release\n"
        "            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'",
        1,
    )

    with open(path, "w", encoding="utf-8") as f:
        f.write(s)
    print(f"Successfully patched {path}")


def main():
    kts = "android/app/build.gradle.kts"
    groovy = "android/app/build.gradle"
    if os.path.exists(kts):
        patch_kts(kts)
    elif os.path.exists(groovy):
        patch_groovy(groovy)
    else:
        print("ERROR: Neither build.gradle.kts nor build.gradle found!", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()

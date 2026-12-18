#!/usr/bin/env python3
"""Генератор Xcode-проекта Life Reset RU.

Создаёт LifeResetRU.xcodeproj с тремя таргетами:
  * LifeResetRU       — приложение (SwiftUI, iOS 17+, только iPhone)
  * LifeResetRUWidget — расширение WidgetKit
  * LifeResetRUTests  — модульные тесты (XCTest)

Проект собирается скриптом, чтобы его можно было воспроизвести:
    source /home/sandbox/venv/bin/activate
    python Tools/generate_xcodeproj.py

Формат project.pbxproj генерируется вручную (стабильный, детерминированный),
а готовый файл дополнительно проверяется библиотекой pbxproj — она должна
уметь его прочитать и пересохранить без ошибок.
"""

from __future__ import annotations

import hashlib
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJECT_NAME = "LifeResetRU"
APP_DIR = ROOT / "LifeResetRU"
WIDGET_DIR = ROOT / "LifeResetRUWidget"
TESTS_DIR = ROOT / "LifeResetRUTests"
PROJECT_PATH = ROOT / f"{PROJECT_NAME}.xcodeproj"

OBJECT_VERSION = "56"          # совместим с Xcode 14…16+
COMPATIBILITY_VERSION = "Xcode 14.0"
DEPLOYMENT_TARGET = "17.0"
SWIFT_VERSION = "5.0"
BUNDLE_ID = "ru.lifereset.app"
WIDGET_BUNDLE_ID = "ru.lifereset.app.widget"
TESTS_BUNDLE_ID = "ru.lifereset.app.tests"
APP_GROUP = "group.ru.lifereset.shared"

used_ids: set[str] = set()


def uid(key: str) -> str:
    """Детерминированный 24-символьный идентификатор объекта."""
    digest = hashlib.sha1(key.encode("utf-8")).hexdigest().upper()[:24]
    used_ids.add(digest)
    return digest


def quote(value: str) -> str:
    """Экранирование строки для pbxproj."""
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def collect_sources(directory: Path) -> list[Path]:
    return sorted(p for p in directory.rglob("*.swift") if p.is_file())


class Project:
    def __init__(self) -> None:
        self.objects: list[str] = []
        self.file_refs: dict[str, str] = {}   # relative path -> uid
        self.build_files: list[tuple[str, str, str]] = []  # (uid, fileRef, name)

    def add_object(self, text: str) -> None:
        self.objects.append(text)


def file_reference(project: Project, rel_path: str, file_type: str | None = None) -> str:
    """Создаёт (или переиспользует) ссылку на файл."""
    if rel_path in project.file_refs:
        return project.file_refs[rel_path]
    ident = uid(f"fileref:{rel_path}")
    if file_type is None:
        file_type = {
            ".swift": "sourcecode.swift",
            ".plist": "text.plist.xml",
            ".entitlements": "text.plist.entitlements",
            ".xcassets": "folder.assetcatalog",
            ".md": "net.daringfireball.markdown",
        }.get(Path(rel_path).suffix, "text")
    # Путь указывается относительно корня группы (LifeResetRU/…),
    # иначе вложенные файлы (Models/Books/*.swift) не найдутся в Xcode.
    parts = Path(rel_path).parts
    display_path = "/".join(parts[1:]) if len(parts) > 1 else Path(rel_path).name
    project.add_object(
        f"\t\t{ident} /* {Path(rel_path).name} */ = {{isa = PBXFileReference; "
        f"lastKnownFileType = {file_type}; path = {quote(display_path)}; "
        f"sourceTree = \"<group>\"; }};"
    )
    project.file_refs[rel_path] = ident
    return ident


def build_phases(project: Project, target_name: str, source_paths: list[str],
                 resources: list[str], frameworks: list[str]) -> list[str]:
    """Создаёт build-фазы для таргета и возвращает их uid-ы."""
    phase_ids: list[str] = []

    # Sources
    file_ids: list[str] = []
    for rel in source_paths:
        ref = file_reference(project, rel)
        build_uid = uid(f"buildfile:{target_name}:{rel}")
        project.build_files.append((build_uid, ref, Path(rel).name))
        file_ids.append(build_uid)
    sources_uid = uid(f"phase:sources:{target_name}")
    project.add_object(
        f"\t\t{sources_uid} /* Sources */ = {{\n"
        f"\t\t\tisa = PBXSourcesBuildPhase;\n"
        f"\t\t\tbuildActionMask = 2147483647;\n"
        f"\t\t\tfiles = (\n" + "".join(f"\t\t\t\t{i} /* {n} in Sources */,\n" for i, _, n in project.build_files[-len(file_ids):]) +
        f"\t\t\t);\n"
        f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        f"\t\t}};"
    )
    phase_ids.append(sources_uid)

    # Frameworks
    fw_ids: list[str] = []
    for rel in frameworks:
        ref = file_reference(project, rel)
        build_uid = uid(f"buildfile:fw:{target_name}:{rel}")
        project.add_object(
            f"\t\t{build_uid} /* {Path(rel).name} in Frameworks */ = {{isa = PBXBuildFile; "
            f"fileRef = {ref} /* {Path(rel).name} */; }};"
        )
        fw_ids.append(build_uid)
    frameworks_uid = uid(f"phase:frameworks:{target_name}")
    project.add_object(
        f"\t\t{frameworks_uid} /* Frameworks */ = {{\n"
        f"\t\t\tisa = PBXFrameworksBuildPhase;\n"
        f"\t\t\tbuildActionMask = 2147483647;\n"
        f"\t\t\tfiles = (\n" + "".join(f"\t\t\t\t{i} /* {Path(rel).name} in Frameworks */,\n" for i, rel in zip(fw_ids, frameworks)) +
        f"\t\t\t);\n"
        f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        f"\t\t}};"
    )
    phase_ids.append(frameworks_uid)

    # Resources
    res_ids: list[str] = []
    for rel in resources:
        ref = file_reference(project, rel)
        build_uid = uid(f"buildfile:res:{target_name}:{rel}")
        project.add_object(
            f"\t\t{build_uid} /* {Path(rel).name} in Resources */ = {{isa = PBXBuildFile; "
            f"fileRef = {ref} /* {Path(rel).name} */; }};"
        )
        res_ids.append(build_uid)
    resources_uid = uid(f"phase:resources:{target_name}")
    project.add_object(
        f"\t\t{resources_uid} /* Resources */ = {{\n"
        f"\t\t\tisa = PBXResourcesBuildPhase;\n"
        f"\t\t\tbuildActionMask = 2147483647;\n"
        f"\t\t\tfiles = (\n" + "".join(f"\t\t\t\t{i} /* {Path(rel).name} in Resources */,\n" for i, rel in zip(res_ids, resources)) +
        f"\t\t\t);\n"
        f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        f"\t\t}};"
    )
    phase_ids.append(resources_uid)
    return phase_ids


def build_settings(entries: dict[str, str]) -> str:
    return "\n".join(f"\t\t\t\t{key} = {quote(value)};" for key, value in entries.items())


def config_list(project: Project, owner: str, configs: dict[str, dict[str, str]],
                default_name: str) -> str:
    """Создаёт XCConfigurationList и XCBuildConfiguration."""
    ids: list[str] = []
    for name, settings in configs.items():
        config_uid = uid(f"config:{owner}:{name}")
        project.add_object(
            f"\t\t{config_uid} /* {name} */ = {{\n"
            f"\t\t\tisa = XCBuildConfiguration;\n"
            f"\t\t\tbuildSettings = {{\n{build_settings(settings)}\n\t\t\t}};\n"
            f"\t\t\tname = {name};\n"
            f"\t\t}};"
        )
        ids.append(config_uid)
    list_uid = uid(f"configlist:{owner}")
    default_id = uid(f"config:{owner}:{default_name}")
    project.add_object(
        f"\t\t{list_uid} /* Build configuration list for {owner} */ = {{\n"
        f"\t\t\tisa = XCConfigurationList;\n"
        f"\t\t\tbuildConfigurations = (\n" + "".join(f"\t\t\t\t{i} /* {n} */,\n" for i, n in zip(ids, configs)) +
        f"\t\t\t);\n"
        f"\t\t\tdefaultConfigurationIsVisible = 0;\n"
        f"\t\t\tdefaultConfigurationName = {default_name};\n"
        f"\t\t}};"
    )
    return list_uid


def main() -> int:
    app_sources = [str(p.relative_to(ROOT)) for p in collect_sources(APP_DIR)]
    widget_sources = [str(p.relative_to(ROOT)) for p in collect_sources(WIDGET_DIR)]
    tests_sources = [str(p.relative_to(ROOT)) for p in collect_sources(TESTS_DIR)]
    if not app_sources or not widget_sources or not tests_sources:
        print("Нет исходников — нечего генерировать.", file=sys.stderr)
        return 1

    project = Project()
    # --- Файлы ---
    for rel in app_sources + widget_sources + tests_sources:
        file_reference(project, rel)
    app_plist = "LifeResetRU/Info.plist"
    widget_plist = "LifeResetRUWidget/Info.plist"
    tests_plist = "LifeResetRUTests/Info.plist"
    entitlements = "LifeResetRU/LifeResetRU.entitlements"
    widget_entitlements = "LifeResetRUWidget/LifeResetRUWidget.entitlements"
    for rel in (app_plist, widget_plist, tests_plist, entitlements, widget_entitlements):
        file_reference(project, rel)
    file_reference(project, "LifeResetRU/Assets.xcassets", "folder.assetcatalog")
    file_reference(project, "LifeResetRUWidget/Assets.xcassets", "folder.assetcatalog")

    # --- Группы ---
    def make_group(name: str, path: str | None, children: list[tuple[str, str]]) -> str:
        group_uid = uid(f"group:{name}:{path}")
        child_ids = "".join(f"\t\t\t\t{c} /* {n} */,\n" for c, n in children)
        path_line = f"\t\t\tpath = {quote(path)};\n" if path else ""
        project.add_object(
            f"\t\t{group_uid} /* {name} */ = {{\n"
            f"\t\t\tisa = PBXGroup;\n"
            f"\t\t\tchildren = (\n{child_ids}\t\t\t);\n"
            f"{path_line}"
            f"\t\t\tname = {name};\n"
            f"\t\t\tsourceTree = \"<group>\";\n"
            f"\t\t}};"
        )
        return group_uid

    app_files = [(project.file_refs[rel], Path(rel).name) for rel in app_sources] + [
        (project.file_refs[app_plist], "Info.plist"),
        (project.file_refs[entitlements], "LifeResetRU.entitlements"),
        (project.file_refs["LifeResetRU/Assets.xcassets"], "Assets.xcassets"),
    ]
    widget_files = [(project.file_refs[rel], Path(rel).name) for rel in widget_sources] + [
        (project.file_refs[widget_plist], "Info.plist"),
        (project.file_refs[widget_entitlements], "LifeResetRUWidget.entitlements"),
        (project.file_refs["LifeResetRUWidget/Assets.xcassets"], "Assets.xcassets"),
    ]
    tests_files = [(project.file_refs[rel], Path(rel).name) for rel in tests_sources] + [
        (project.file_refs[tests_plist], "Info.plist")
    ]

    app_group = make_group("LifeResetRU", "LifeResetRU", app_files)
    widget_group = make_group("LifeResetRUWidget", "LifeResetRUWidget", widget_files)
    tests_group = make_group("LifeResetRUTests", "LifeResetRUTests", tests_files)

    products_group = uid("group:Products")
    app_product = uid("product:app")
    widget_product = uid("product:widget")
    tests_product = uid("product:tests")
    project.add_object(
        f"\t\t{products_group} /* Products */ = {{\n"
        f"\t\t\tisa = PBXGroup;\n"
        f"\t\t\tchildren = (\n"
        f"\t\t\t\t{app_product} /* LifeResetRU.app */,\n"
        f"\t\t\t\t{widget_product} /* LifeResetRUWidget.appex */,\n"
        f"\t\t\t\t{tests_product} /* LifeResetRUTests.xctest */,\n"
        f"\t\t\t);\n"
        f"\t\t\tname = Products;\n"
        f"\t\t\tsourceTree = \"<group>\";\n"
        f"\t\t}};"
    )
    for product_uid, name, file_type in (
        (app_product, "LifeResetRU.app", "wrapper.application"),
        (widget_product, "LifeResetRUWidget.appex", "wrapper.app-extension"),
        (tests_product, "LifeResetRUTests.xctest", "wrapper.cfbundle"),
    ):
        project.add_object(
            f"\t\t{product_uid} /* {name} */ = {{isa = PBXFileReference; explicitFileType = {file_type}; "
            f"includeInIndex = 0; path = {quote(name)}; sourceTree = BUILT_PRODUCTS_DIR; }};"
        )

    root_group = uid("group:root")
    project.add_object(
        f"\t\t{root_group} = {{\n"
        f"\t\t\tisa = PBXGroup;\n"
        f"\t\t\tchildren = (\n"
        f"\t\t\t\t{app_group} /* LifeResetRU */,\n"
        f"\t\t\t\t{widget_group} /* LifeResetRUWidget */,\n"
        f"\t\t\t\t{tests_group} /* LifeResetRUTests */,\n"
        f"\t\t\t\t{products_group} /* Products */,\n"
        f"\t\t\t);\n"
        f"\t\t\tsourceTree = \"<group>\";\n"
        f"\t\t}};"
    )

    # --- Build-фазы таргетов ---
    app_resources = ["LifeResetRU/Assets.xcassets"]
    widget_resources = ["LifeResetRUWidget/Assets.xcassets"]
    app_phases = build_phases(project, "LifeResetRU", app_sources, app_resources, [])
    widget_phases = build_phases(project, "LifeResetRUWidget", widget_sources, widget_resources, [])
    tests_phases = build_phases(project, "LifeResetRUTests", tests_sources, [], [])

    # --- Настройки сборки ---
    common_project = {
        "ALWAYS_SEARCH_USER_PATHS": "NO",
        "CLANG_ENABLE_MODULES": "YES",
        "CLANG_ENABLE_OBJC_ARC": "YES",
        "ENABLE_STRICT_OBJC_MSGSEND": "YES",
        "GCC_C_LANGUAGE_STANDARD": "gnu17",
        "IPHONEOS_DEPLOYMENT_TARGET": DEPLOYMENT_TARGET,
        "SDKROOT": "iphoneos",
        "SWIFT_VERSION": SWIFT_VERSION,
        "TARGETED_DEVICE_FAMILY": "1",
        "SUPPORTS_MACCATALYST": "NO",
        "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
        "SWIFT_EMIT_LOC_STRINGS": "YES",
    }
    project_configs = {
        "Debug": dict(common_project, **{
            "DEBUG_INFORMATION_FORMAT": "dwarf",
            "ENABLE_TESTABILITY": "YES",
            "GCC_OPTIMIZATION_LEVEL": "0",
            "ONLY_ACTIVE_ARCH": "YES",
            "SWIFT_OPTIMIZATION_LEVEL": "-Onone",
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG",
            "GCC_PREPROCESSOR_DEFINITIONS": "\"DEBUG=1\" \"$(inherited)\"",
            "MTL_ENABLE_DEBUG_INFO": "INCLUDE_SOURCE",
        }),
        "Release": dict(common_project, **{
            "DEBUG_INFORMATION_FORMAT": "\"dwarf-with-dsym\"",
            "ENABLE_NS_ASSERTIONS": "NO",
            "SWIFT_COMPILATION_MODE": "wholemodule",
            "SWIFT_OPTIMIZATION_LEVEL": "-O",
            "VALIDATE_PRODUCT": "YES",
        }),
        "HealthKit": dict(common_project, **{
            "DEBUG_INFORMATION_FORMAT": "dwarf",
            "ENABLE_TESTABILITY": "YES",
            "GCC_OPTIMIZATION_LEVEL": "0",
            "ONLY_ACTIVE_ARCH": "YES",
            "SWIFT_OPTIMIZATION_LEVEL": "-Onone",
            # Включается доступ к «Здоровью»: требует entitlement.
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "\"HEALTHKIT_ENABLED\" \"DEBUG\"",
        }),
    }
    project_config_list = config_list(project, "PBXProject", project_configs, "Release")

    app_base = {
        "PRODUCT_NAME": "\"$(TARGET_NAME)\"",
        "PRODUCT_BUNDLE_IDENTIFIER": BUNDLE_ID,
        "INFOPLIST_FILE": app_plist,
        "GENERATE_INFOPLIST_FILE": "NO",
        "CURRENT_PROJECT_VERSION": "1",
        "MARKETING_VERSION": "1.0",
        "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
        "CODE_SIGN_STYLE": "Automatic",
        "SWIFT_EMIT_LOC_STRINGS": "YES",
        "TARGETED_DEVICE_FAMILY": "1",
        "ENABLE_PREVIEWS": "YES",
        "LD_RUNPATH_SEARCH_PATHS": "\"$(inherited) @executable_path/Frameworks\"",
    }
    app_configs = {
        "Debug": dict(app_base, **{
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG",
            "ONLY_ACTIVE_ARCH": "YES",
        }),
        # Обычная сборка (Debug/Release) идёт БЕЗ entitlements:
        # ни App Group, ни HealthKit. Такой .ipa ставится через
        # AltStore/Sideloadly бесплатной подписью без аккаунта разработчика.
        "Release": dict(app_base, **{
            "CODE_SIGN_ENTITLEMENTS": "",
        }),
        # Конфигурация с доступом к «Здоровью» (нужен entitlement).
        "HealthKit": dict(app_base, **{
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "\"HEALTHKIT_ENABLED\"",
            "CODE_SIGN_ENTITLEMENTS": entitlements,
        }),
    }
    app_config_list = config_list(project, "LifeResetRU", app_configs, "Release")

    widget_base = {
        "PRODUCT_NAME": "\"$(TARGET_NAME)\"",
        "PRODUCT_BUNDLE_IDENTIFIER": WIDGET_BUNDLE_ID,
        "INFOPLIST_FILE": widget_plist,
        "GENERATE_INFOPLIST_FILE": "NO",
        "CURRENT_PROJECT_VERSION": "1",
        "MARKETING_VERSION": "1.0",
        "CODE_SIGN_STYLE": "Automatic",
        "SKIP_INSTALL": "YES",
        "APPLICATION_EXTENSION_API_ONLY": "YES",
        "TARGETED_DEVICE_FAMILY": "1",
        "LD_RUNPATH_SEARCH_PATHS": "\"$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks\"",
    }
    widget_configs = {
        "Debug": dict(widget_base, **{
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG",
            "ONLY_ACTIVE_ARCH": "YES",
        }),
        # Виджет в обычной сборке тоже без entitlements (без App Group).
        "Release": dict(widget_base, **{
            "CODE_SIGN_ENTITLEMENTS": "",
        }),
        "HealthKit": dict(widget_base, **{
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "\"HEALTHKIT_ENABLED\"",
            "CODE_SIGN_ENTITLEMENTS": widget_entitlements,
        }),
    }
    widget_config_list = config_list(project, "LifeResetRUWidget", widget_configs, "Release")

    tests_base = {
        "PRODUCT_NAME": "\"$(TARGET_NAME)\"",
        "PRODUCT_BUNDLE_IDENTIFIER": TESTS_BUNDLE_ID,
        "INFOPLIST_FILE": tests_plist,
        "GENERATE_INFOPLIST_FILE": "NO",
        "BUNDLE_LOADER": "\"$(TEST_HOST)\"",
        "TEST_HOST": "\"$(BUILT_PRODUCTS_DIR)/LifeResetRU.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/LifeResetRU\"",
        "CODE_SIGN_STYLE": "Automatic",
        "SWIFT_EMIT_LOC_STRINGS": "NO",
        "LD_RUNPATH_SEARCH_PATHS": "\"$(inherited) @executable_path/Frameworks @loader_path/Frameworks\"",
    }
    tests_configs = {
        "Debug": dict(tests_base, **{
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG",
            "ONLY_ACTIVE_ARCH": "YES",
        }),
        "Release": dict(tests_base),
        "HealthKit": dict(tests_base, **{
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "\"HEALTHKIT_ENABLED\"",
        }),
    }
    tests_config_list = config_list(project, "LifeResetRUTests", tests_configs, "Release")

    # --- Таргеты ---
    app_target = uid("target:app")
    widget_target = uid("target:widget")
    tests_target = uid("target:tests")

    project.add_object(
        f"\t\t{app_target} /* LifeResetRU */ = {{\n"
        f"\t\t\tisa = PBXNativeTarget;\n"
        f"\t\t\tbuildConfigurationList = {app_config_list} /* Build configuration list */;\n"
        f"\t\t\tbuildPhases = (\n" + "".join(f"\t\t\t\t{p} /* {p} */,\n" for p in app_phases) +
        f"\t\t\t);\n"
        f"\t\t\tbuildRules = (\n\t\t\t);\n"
        f"\t\t\tdependencies = (\n\t\t\t);\n"
        f"\t\t\tname = LifeResetRU;\n"
        f"\t\t\tproductName = LifeResetRU;\n"
        f"\t\t\tproductReference = {app_product} /* LifeResetRU.app */;\n"
        f"\t\t\tproductType = \"com.apple.product-type.application\";\n"
        f"\t\t}};"
    )
    project.add_object(
        f"\t\t{widget_target} /* LifeResetRUWidget */ = {{\n"
        f"\t\t\tisa = PBXNativeTarget;\n"
        f"\t\t\tbuildConfigurationList = {widget_config_list} /* Build configuration list */;\n"
        f"\t\t\tbuildPhases = (\n" + "".join(f"\t\t\t\t{p} /* {p} */,\n" for p in widget_phases) +
        f"\t\t\t);\n"
        f"\t\t\tbuildRules = (\n\t\t\t);\n"
        f"\t\t\tdependencies = (\n\t\t\t);\n"
        f"\t\t\tname = LifeResetRUWidget;\n"
        f"\t\t\tproductName = LifeResetRUWidget;\n"
        f"\t\t\tproductReference = {widget_product} /* LifeResetRUWidget.appex */;\n"
        f"\t\t\tproductType = \"com.apple.product-type.app-extension\";\n"
        f"\t\t}};"
    )
    project.add_object(
        f"\t\t{tests_target} /* LifeResetRUTests */ = {{\n"
        f"\t\t\tisa = PBXNativeTarget;\n"
        f"\t\t\tbuildConfigurationList = {tests_config_list} /* Build configuration list */;\n"
        f"\t\t\tbuildPhases = (\n" + "".join(f"\t\t\t\t{p} /* {p} */,\n" for p in tests_phases) +
        f"\t\t\t);\n"
        f"\t\t\tbuildRules = (\n\t\t\t);\n"
        f"\t\t\tdependencies = (\n\t\t\t);\n"
        f"\t\t\tname = LifeResetRUTests;\n"
        f"\t\t\tproductName = LifeResetRUTests;\n"
        f"\t\t\tproductReference = {tests_product} /* LifeResetRUTests.xctest */;\n"
        f"\t\t\tproductType = \"com.apple.product-type.bundle.unit-test\";\n"
        f"\t\t}};"
    )

    # --- Зависимость: приложение зависит от виджета ---
    proxy = uid("proxy:widget")
    project.add_object(
        f"\t\t{proxy} /* PBXContainerItemProxy */ = {{\n"
        f"\t\t\tisa = PBXContainerItemProxy;\n"
        f"\t\t\tcontainerPortal = {uid('project')} /* Project object */;\n"
        f"\t\t\tproxyType = 1;\n"
        f"\t\t\tremoteGlobalIDString = {widget_target};\n"
        f"\t\t\tremoteInfo = LifeResetRUWidget;\n"
        f"\t\t}};"
    )
    dependency = uid("dependency:widget")
    project.add_object(
        f"\t\t{dependency} /* PBXTargetDependency */ = {{\n"
        f"\t\t\tisa = PBXTargetDependency;\n"
        f"\t\t\ttarget = {widget_target} /* LifeResetRUWidget */;\n"
        f"\t\t\ttargetProxy = {proxy} /* PBXContainerItemProxy */;\n"
        f"\t\t}};"
    )
    # Встраивание виджета в приложение.
    embed_phase = uid("phase:embed:widget")
    embed_build = uid("buildfile:embed:widget")
    project.add_object(
        f"\t\t{embed_build} /* LifeResetRUWidget.appex in Embed App Extensions */ = {{isa = PBXBuildFile; "
        f"fileRef = {widget_product} /* LifeResetRUWidget.appex */; "
        f"settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};"
    )
    project.add_object(
        f"\t\t{embed_phase} /* Embed App Extensions */ = {{\n"
        f"\t\t\tisa = PBXCopyFilesBuildPhase;\n"
        f"\t\t\tbuildActionMask = 2147483647;\n"
        f"\t\t\tdstPath = \"\";\n"
        f"\t\t\tdstSubfolderSpec = 13;\n"
        f"\t\t\tfiles = (\n\t\t\t\t{embed_build} /* LifeResetRUWidget.appex in Embed App Extensions */,\n\t\t\t);\n"
        f"\t\t\tname = \"Embed App Extensions\";\n"
        f"\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        f"\t\t}};"
    )
    # Встраиваем фазу в таргет приложения: заменяем список фаз.
    for index, obj in enumerate(project.objects):
        if f"\t\t{app_target} /* LifeResetRU */ = {{" in obj:
            project.objects[index] = obj.replace(
                f"\t\t\tdependencies = (\n\t\t\t);\n",
                f"\t\t\tdependencies = (\n\t\t\t\t{dependency} /* PBXTargetDependency */,\n\t\t\t);\n",
            ).replace(
                f"\t\t\tbuildPhases = (\n",
                f"\t\t\tbuildPhases = (\n\t\t\t\t{embed_phase} /* Embed App Extensions */,\n",
            )
            break

    # Тесты зависят от приложения.
    tests_proxy = uid("proxy:app")
    project.add_object(
        f"\t\t{tests_proxy} /* PBXContainerItemProxy */ = {{\n"
        f"\t\t\tisa = PBXContainerItemProxy;\n"
        f"\t\t\tcontainerPortal = {uid('project')} /* Project object */;\n"
        f"\t\t\tproxyType = 1;\n"
        f"\t\t\tremoteGlobalIDString = {app_target};\n"
        f"\t\t\tremoteInfo = LifeResetRU;\n"
        f"\t\t}};"
    )
    tests_dependency = uid("dependency:app")
    project.add_object(
        f"\t\t{tests_dependency} /* PBXTargetDependency */ = {{\n"
        f"\t\t\tisa = PBXTargetDependency;\n"
        f"\t\t\ttarget = {app_target} /* LifeResetRU */;\n"
        f"\t\t\ttargetProxy = {tests_proxy} /* PBXContainerItemProxy */;\n"
        f"\t\t}};"
    )
    for obj in project.objects:
        if f"\t\t{tests_target} /* LifeResetRUTests */ = {{" in obj:
            project.objects[project.objects.index(obj)] = obj.replace(
                f"\t\t\tdependencies = (\n\t\t\t);\n",
                f"\t\t\tdependencies = (\n\t\t\t\t{tests_dependency} /* PBXTargetDependency */,\n\t\t\t);\n",
            )
            break

    # --- Объект проекта ---
    project_uid = uid("project")
    project.add_object(
        f"\t\t{project_uid} /* Project object */ = {{\n"
        f"\t\t\tisa = PBXProject;\n"
        f"\t\t\tattributes = {{\n"
        f"\t\t\t\tBuildIndependentTargetsInParallel = 1;\n"
        f"\t\t\t\tLastSwiftUpdateCheck = 1600;\n"
        f"\t\t\t\tLastUpgradeCheck = 1600;\n"
        f"\t\t\t\tTargetAttributes = {{\n"
        f"\t\t\t\t\t{app_target} = {{CreatedOnToolsVersion = 16.0; }};\n"
        f"\t\t\t\t\t{widget_target} = {{CreatedOnToolsVersion = 16.0; }};\n"
        f"\t\t\t\t\t{tests_target} = {{CreatedOnToolsVersion = 16.0; }};\n"
        f"\t\t\t\t}};\n"
        f"\t\t\t}};\n"
        f"\t\t\tbuildConfigurationList = {project_config_list} /* Build configuration list */;\n"
        f"\t\t\tcompatibilityVersion = {quote(COMPATIBILITY_VERSION)};\n"
        f"\t\t\tdevelopmentRegion = ru;\n"
        f"\t\t\thasScannedForEncodings = 0;\n"
        f"\t\t\tknownRegions = (\n\t\t\t\tru,\n\t\t\t\tBase,\n\t\t\t);\n"
        f"\t\t\tmainGroup = {root_group};\n"
        f"\t\t\tproductRefGroup = {products_group} /* Products */;\n"
        f"\t\t\tprojectDirPath = \"\";\n"
        f"\t\t\tprojectRoot = \"\";\n"
        f"\t\t\ttargets = (\n"
        f"\t\t\t\t{app_target} /* LifeResetRU */,\n"
        f"\t\t\t\t{widget_target} /* LifeResetRUWidget */,\n"
        f"\t\t\t\t{tests_target} /* LifeResetRUTests */,\n"
        f"\t\t\t);\n"
        f"\t\t}};"
    )

    # --- Сборка файла ---
    build_files = "\n".join(
        f"\t\t{build_uid} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {ref} /* {name} */; }};"
        for build_uid, ref, name in project.build_files
    )
    body = "\n".join(project.objects)
    pbxproj = (
        "// !$*UTF8*$!\n"
        "{\n"
        "\tarchiveVersion = 1;\n"
        "\tclasses = {\n\t};\n"
        "\tobjectVersion = " + OBJECT_VERSION + ";\n"
        "\tobjects = {\n"
        f"{build_files}\n"
        f"{body}\n"
        "\t};\n"
        f"\trootObject = {project_uid} /* Project object */;\n"
        "}\n"
    )

    PROJECT_PATH.mkdir(parents=True, exist_ok=True)
    pbxproj_path = PROJECT_PATH / "project.pbxproj"
    pbxproj_path.write_text(pbxproj, encoding="utf-8")

    # --- Схема (xcscheme) для удобства запуска ---
    schemes_dir = PROJECT_PATH / "xcshareddata" / "xcschemes"
    schemes_dir.mkdir(parents=True, exist_ok=True)
    # Схема с тестами: у таргета приложения и у самого тестового таргета
    # в TestAction есть TestableReference — иначе `xcodebuild test` не
    # запустит ни одного теста («0 tests»).
    def testables_block() -> str:
        return (
            '      <TestableReference\n'
            '         skipped = "NO">\n'
            '         <BuildableReference\n'
            '            BuildableIdentifier = "primary"\n'
            f'            BlueprintIdentifier = "{tests_target}"\n'
            '            BuildableName = "LifeResetRUTests"\n'
            '            BlueprintName = "LifeResetRUTests"\n'
            f'            ReferencedContainer = "container:{PROJECT_NAME}.xcodeproj">\n'
            '         </BuildableReference>\n'
            '      </TestableReference>\n'
        )

    for target_name, target_uid, with_tests in (
        ("LifeResetRU", app_target, True),
        ("LifeResetRUWidget", widget_target, False),
        ("LifeResetRUTests", tests_target, True),
    ):
        testables = testables_block() if with_tests else ""
        scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion = "1600" version = "1.7">
   <BuildAction parallelizeBuildables = "YES" buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting = "YES" buildForRunning = "YES" buildForProfiling = "YES" buildForArchiving = "YES" buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{target_uid}"
               BuildableName = "{target_name}"
               BlueprintName = "{target_name}"
               ReferencedContainer = "container:{PROJECT_NAME}.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
{testables}      </Testables>
   </TestAction>
   <LaunchAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle = "0" useCustomWorkingDirectory = "NO" ignoresPersistentStateOnLaunch = "NO" debugDocumentVersioning = "YES" debugServiceExtension = "internal" allowLocationSimulation = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{target_uid}"
            BuildableName = "{target_name}"
            BlueprintName = "{target_name}"
            ReferencedContainer = "container:{PROJECT_NAME}.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration = "Release" shouldUseLaunchSchemeArgsEnv = "YES" savedToolIdentifier = "" useCustomWorkingDirectory = "NO" debugDocumentVersioning = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{target_uid}"
            BuildableName = "{target_name}"
            BlueprintName = "{target_name}"
            ReferencedContainer = "container:{PROJECT_NAME}.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction buildConfiguration = "Release" revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""
        (schemes_dir / f"{target_name}.xcscheme").write_text(scheme, encoding="utf-8")

    print(f"Создан {PROJECT_PATH.relative_to(ROOT)}")
    print(f"  исходников приложения: {len(app_sources)}")
    print(f"  исходников виджета:   {len(widget_sources)}")
    print(f"  файлов тестов:        {len(tests_sources)}")
    print(f"  objectVersion:         {OBJECT_VERSION}")
    print(f"  App Group:            {APP_GROUP}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

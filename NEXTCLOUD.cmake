# SPDX-License-Identifier: GPL-2.0-or-later
#
# FANTDRIVE.cmake — 芬特企业盘 (FantDrive) 品牌文件
# 基于 upstream/desktop/NEXTCLOUD.cmake (v35.0.3) 改写。
#
# 用法：构建时把本文件复制为源码树（构建克隆，非只读参考目录）根部的
#   NEXTCLOUD.cmake 覆盖原文件，例如：
#     cp branding/FANTDRIVE.cmake <build-clone>/NEXTCLOUD.cmake
# 源码树在 CMakeLists.txt:30 / NextcloudCPack.cmake:8 / CPackOptions.cmake.in:17
# 三处硬编码 include NEXTCLOUD.cmake，无 -DOEM_THEME_DIR 机制。
#
# 本文件在 configure 阶段会把 ../branding 下的素材按 theme/ 目录命名约定
# 拷入构建克隆的 theme/colored/（构建体系只认源码树内固定路径，见
# src/gui/CMakeLists.txt:36 `set(theme_dir ${CMAKE_SOURCE_DIR}/theme)`）。

# ---------------------------------------------------------------------------
# 0. 品牌素材路径（可用 -DFANTDRIVE_BRANDING_DIR=... 覆盖）
# ---------------------------------------------------------------------------
set(FANTDRIVE_BRANDING_DIR "${CMAKE_SOURCE_DIR}/branding" CACHE PATH
    "Directory containing FantDrive brand assets (fantdrive-icon.svg etc.)")

# 按 theme/ 命名约定铺素材（写入的是构建克隆，不是只读参考树）
#   <ICON_NAME>-icon.svg          应用主图标（Win .ico / macOS .icns / QRC 全部由它生成）
#   <ICON_NAME>-w10startmenu.svg  Windows 开始菜单磁贴（缺失会导致 configure FATAL_ERROR）
#   wizard_logo.svg               账号向导 Logo（APPLICATION_WIZARD_USE_CUSTOM_LOGO=ON 时生效）
#   <EXECUTABLE>.VisualElementsManifest.xml  开始菜单磁贴清单（文件名跟随 EXECUTABLE）
if(EXISTS "${FANTDRIVE_BRANDING_DIR}/fantdrive-icon.svg")
    file(COPY "${FANTDRIVE_BRANDING_DIR}/fantdrive-icon.svg"
         DESTINATION "${CMAKE_SOURCE_DIR}/theme/colored"
         FILE_PERMISSIONS OWNER_READ OWNER_WRITE GROUP_READ WORLD_READ)
    file(RENAME "${CMAKE_SOURCE_DIR}/theme/colored/fantdrive-icon.svg"
                "${CMAKE_SOURCE_DIR}/theme/colored/FantDrive-icon.svg")
    file(COPY "${FANTDRIVE_BRANDING_DIR}/fantdrive-icon.svg"
         DESTINATION "${CMAKE_SOURCE_DIR}/theme/colored")
    file(RENAME "${CMAKE_SOURCE_DIR}/theme/colored/fantdrive-icon.svg"
                "${CMAKE_SOURCE_DIR}/theme/colored/FantDrive-w10startmenu.svg")
else()
    message(WARNING "FANTDRIVE: ${FANTDRIVE_BRANDING_DIR}/fantdrive-icon.svg 不存在，"
                    "将回落到源码树内已有图标（需手工放置 FantDrive-icon.svg）")
endif()
if(EXISTS "${FANTDRIVE_BRANDING_DIR}/fantdrive-logo.svg")
    file(COPY "${FANTDRIVE_BRANDING_DIR}/fantdrive-logo.svg"
         DESTINATION "${CMAKE_SOURCE_DIR}/theme/colored")
    file(RENAME "${CMAKE_SOURCE_DIR}/theme/colored/fantdrive-logo.svg"
                "${CMAKE_SOURCE_DIR}/theme/colored/wizard_logo.svg")
endif()
# VisualElementsManifest 文件名跟随 APPLICATION_EXECUTABLE
if(EXISTS "${CMAKE_SOURCE_DIR}/theme/nextcloud.VisualElementsManifest.xml"
   AND NOT EXISTS "${CMAKE_SOURCE_DIR}/theme/fantdrive.VisualElementsManifest.xml")
    file(COPY "${CMAKE_SOURCE_DIR}/theme/nextcloud.VisualElementsManifest.xml"
         DESTINATION "${CMAKE_SOURCE_DIR}/theme")
    file(RENAME "${CMAKE_SOURCE_DIR}/theme/nextcloud.VisualElementsManifest.xml"
                "${CMAKE_SOURCE_DIR}/theme/fantdrive.VisualElementsManifest.xml")
endif()

# ---------------------------------------------------------------------------
# 1. 应用命名（全部保持 ASCII —— 这些值进入文件名、注册表键、MSI 字符串表
#    （代码页 1252）、macOS bundle 名，中文会损坏，详见 docs/branding-analysis.md §1）
# ---------------------------------------------------------------------------
# 注：GUI 显示名 = APPLICATION_NAME（src/libsync/theme.cpp:152 appNameGUI()）。
# 若要让界面显示「芬特企业盘」而文件名保持 ASCII，需用下方 THEME_CLASS/
# THEME_INCLUDE 机制提供 Theme 子类重写 appNameGUI()（见 §7 注释块）。
if(NEXTCLOUD_DEV)
    set( APPLICATION_NAME       "FantDriveDev" )
    set( APPLICATION_SHORTNAME  "FantDriveDev" )
    set( APPLICATION_EXECUTABLE "fantdrivedev" )
    set( APPLICATION_ICON_NAME  "FantDrive" )
else()
    set( APPLICATION_NAME       "FantDrive" )
    set( APPLICATION_SHORTNAME  "FantDrive" )
    set( APPLICATION_EXECUTABLE "fantdrive" )
    set( APPLICATION_ICON_NAME  "FantDrive" )
endif()

set( APPLICATION_CONFIG_NAME "${APPLICATION_EXECUTABLE}" )
set( APPLICATION_DOMAIN     "fant.dev" )                # TODO: 确认对外域名
set( APPLICATION_VENDOR     "Fantlabs" )                # TODO: 确认厂商名（进注册表 HKLM\Software\<Vendor>\<AppName>，保持 ASCII）
set( APPLICATION_UPDATE_URL "" CACHE STRING "URL for updater" )  # 不使用官方更新通道；配合 BUILD_UPDATER=OFF
set( APPLICATION_HELP_URL   "" CACHE STRING "URL for the help menu" ) # TODO: 可指向内部文档

# macOS 图标：品牌构建（APPLICATION_NAME != "Nextcloud"）自动走 legacy
# Inkscape + ECM .icns 管线（NEXTCLOUD.cmake 原 L58-78 逻辑对本品牌不适用，
# 无需保留 Icon Composer 探测；保留开关以便与上游文件结构对齐）
if(APPLE)
    set(MACOS_USE_ICON_COMPOSER OFF)
    message(STATUS "FantDrive: macOS app icon uses legacy ECM .icns pipeline (branded build).")
endif()

set( APPLICATION_ICON_SET   "SVG" )

# ---------------------------------------------------------------------------
# 2. 预置服务器地址（芬特企业盘 = Nextcloud 测试实例 CT112）
# ---------------------------------------------------------------------------
set( APPLICATION_SERVER_URL "http://100.88.0.5" CACHE STRING "URL for the server to use. If entered, the UI field will be pre-filled with it" )
set( APPLICATION_SERVER_URL_ENFORCE ON ) # 锁定服务器地址，用户不可修改

set( APPLICATION_REV_DOMAIN "dev.fant.fantdrive" )       # macOS bundle id / app group 后缀 / QSettings domain
set( APPLICATION_REV_DOMAIN_DBUS "fantdrive.fant.dev" )
set( DEVELOPMENT_TEAM "TODO_TEAM_ID" CACHE STRING "Apple Development Team ID" ) # TODO: 换成自己的 Team ID（免费 Personal Team 亦可，见 doc/macOS-development.md）
# 注意：还需同步修改 shell_integration/MacOSX/NextcloudIntegration/NextcloudDev/Build.xcconfig
# 中的 DEVELOPMENT_TEAM（doc/macOS-development.md:31-48）
set( APPLICATION_VIRTUALFILE_SUFFIX "fantdrive" CACHE STRING "Virtual file suffix (not including the .)" )
set( APPLICATION_OCSP_STAPLING_ENABLED OFF )
set( APPLICATION_FORBID_BAD_SSL OFF )                    # 服务器为 http://（tailnet 内网），不能强制 SSL

set( LINUX_PACKAGE_SHORTNAME "fantdrive" )
set( LINUX_APPLICATION_ID "${APPLICATION_REV_DOMAIN}.${LINUX_PACKAGE_SHORTNAME}")
if(LINUX)
    set( APPLICATION_ICON_NAME "${LINUX_APPLICATION_ID}" )
endif()

set( THEME_CLASS            "NextcloudTheme" )
set( WIN_SETUP_BITMAP_PATH  "${CMAKE_SOURCE_DIR}/admin/win/nsi" )  # TODO: 可替换 NSIS 位图

set( MAC_INSTALLER_BACKGROUND_FILE "${CMAKE_SOURCE_DIR}/admin/osx/installer-background.png" CACHE STRING "The MacOSX installer background image") # TODO: 品牌背景图

# ---------------------------------------------------------------------------
# 7 (预留). 中文 GUI 显示名机制（默认关闭）
# 取消注释并提供 branding/mytheme.h，内容示例：
#   namespace OCC {
#   class FantDriveTheme : public NextcloudTheme {
#   public:
#       QString appNameGUI() const override { return QString::fromUtf8("芬特企业盘"); }
#   };
#   }
# THEME_INCLUDE 会被 #include 进 src/libsync/theme.cpp（theme.cpp:38-45），
# THEME_CLASS 决定单例实例化的类（theme.cpp:99）。
# ---------------------------------------------------------------------------
# set( THEME_CLASS            "FantDriveTheme" )
# set( THEME_INCLUDE          "${FANTDRIVE_BRANDING_DIR}/mytheme.h" )
# set( APPLICATION_LICENSE    "${FANTDRIVE_BRANDING_DIR}/license.txt" )

## Updater options —— 品牌版关闭内置更新器（不指向 nextcloud.org 更新服务；
## 后续自建更新服务时再打开并设置 APPLICATION_UPDATE_URL）
option( BUILD_UPDATER "Build updater" OFF )

option( WITH_PROVIDERS "Build with providers list" ON )

option( ENFORCE_VIRTUAL_FILES_SYNC_FOLDER "Enforce use of virtual files sync folder when available" OFF )
option( DISABLE_VIRTUAL_FILES_SYNC_FOLDER "Disable use of virtual files sync folder even when available" OFF )

option(ENFORCE_SINGLE_ACCOUNT "Enforce use of a single account in desktop client" OFF) # 企业单租户场景可改 ON

option( DO_NOT_USE_PROXY "Do not use system wide proxy, instead always do a direct connection to server" OFF )

option( WIN_DISABLE_USERNAME_PREFILL "Do not prefill the Windows user name when creating a new account" OFF )

## Theming options
set(NEXTCLOUD_BACKGROUND_COLOR "#2a55b0" CACHE STRING "Default background color") # 芬特蓝（与服务器 theming primary_color 一致）
set( APPLICATION_WIZARD_HEADER_BACKGROUND_COLOR ${NEXTCLOUD_BACKGROUND_COLOR} CACHE STRING "Hex color of the wizard header background")
set( APPLICATION_WIZARD_HEADER_TITLE_COLOR "#ffffff" CACHE STRING "Hex color of the text in the wizard header")
option( APPLICATION_WIZARD_USE_CUSTOM_LOGO "Use the logo from ':/client/theme/colored/wizard_logo.(png|svg)' else the default application icon is used" ON )

#
## Windows Shell Extensions & MSI —— 以下 GUID 全部为 FantDrive 新生成
## （2026-11-28 uuidgen），与官方 Nextcloud 客户端不冲突
#
if(WIN32)
    # Context Menu
    set( WIN_SHELLEXT_CONTEXT_MENU_GUID      "{278F06A2-4BBD-44DE-913D-805B3A5496DA}" )

    # Overlays
    set( WIN_SHELLEXT_OVERLAY_GUID_ERROR     "{17A36EB7-2F23-4870-843A-B1F34EC8F2A2}" )
    set( WIN_SHELLEXT_OVERLAY_GUID_OK        "{F0B6B1E0-5B51-4792-898C-C83E84BD2DEA}" )
    set( WIN_SHELLEXT_OVERLAY_GUID_OK_SHARED "{71C25514-7EDB-4361-B8CB-3170E6135D73}" )
    set( WIN_SHELLEXT_OVERLAY_GUID_SYNC      "{CF7A45EA-F8DF-4F18-BA54-094F5E747368}" )
    set( WIN_SHELLEXT_OVERLAY_GUID_WARNING   "{E9D12F5A-BA03-4106-8FD8-1EDD608E30D5}" )

    # MSI Upgrade Code (without brackets)
    set( WIN_MSI_UPGRADE_CODE                "920E1A67-2B4D-4001-A05A-7A9100152585" )

    # Windows build options
    option( BUILD_WIN_MSI "Build MSI scripts and helper DLL" ON )
    option( BUILD_WIN_TOOLS "Build Win32 migration tools" OFF )
    # 注意：CMakeLists.txt:39-48 还有 3 个硬编码的 CfAPI shell extension GUID
    # （CFAPI_SHELLEXT_APPID_REG / CUSTOM_STATE_HANDLER_CLASS_ID / THUMBNAIL_HANDLER_CLASS_ID），
    # 不在本文件覆盖范围内；如需与官方客户端共存，需补丁修改。
endif()

if (APPLE AND CMAKE_OSX_DEPLOYMENT_TARGET VERSION_GREATER_EQUAL 11.0)
    # File Provider 需要 Apple 开发者签名（app group entitlement），
    # 无证书环境保持 OFF；有证书（含免费 Personal Team）后改 ON
    option( BUILD_FILE_PROVIDER_MODULE "Build the macOS virtual files File Provider module" OFF )
endif()

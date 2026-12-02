#
# device.mk — 设备配置
#
LOCAL_PATH := device/youxuepai/yxp_771_pad

# ===== 拷贝 recovery ramdisk 内容 =====
# ⚠️ 关键：init.recovery.<ro.hardware>.rc 才是运行时真正被 init 读取的文件。
#    本机 ro.hardware = mt8788，所以必须拷 mt8788.rc；
#    mt6771.rc 作为冗余副本一起拷（部分 init 分支会按 ro.board.platform 回退）。
#
# recovery.fstab 不要拷到 system/etc —— TWRP 通过 TARGET_RECOVERY_FSTAB
# 在编译期直接打包到 ramdisk 根目录（/etc/recovery.fstab）。
# 再拷一份到 system/etc 会产生两份 fstab，TWRP 以 /etc/recovery.fstab 为准，
# 多余的副本只会占用空间并可能造成混淆。
# ⭐ 2026-12-02 修正：完全照搬 U86（洋葱落叶）的 rc 集合。
#   U86 能用同样内核启动 TWRP，它的 rc 是关键参考。
#   之前我自写的 mt8788.rc 用 configfs 方式配 USB，但内核实际基于 android_usb，
#   导致 init 阶段 USB 初始化失败 → 无限重启。
#   U86 的做法：
#     1. mt8788.rc / mt6771.rc 完全保持原厂内容（1361 B，未改动）
#     2. USB 由独立的 init.recovery.usb.rc（4988 B）处理，走 android_usb 框架
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/recovery/root/init.recovery.mt8788.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.mt8788.rc \
    $(LOCAL_PATH)/recovery/root/init.recovery.mt6771.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.mt6771.rc \
    $(LOCAL_PATH)/recovery/root/init.recovery.usb.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.usb.rc \
    $(LOCAL_PATH)/recovery/root/init.recovery.hlthchrg.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.hlthchrg.rc \
    $(LOCAL_PATH)/recovery/root/init.recovery.ldconfig.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.ldconfig.rc \
    $(LOCAL_PATH)/recovery/root/init.recovery.service.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.service.rc

# 触摸 / 显示 / 传感器驱动全部内建在内核里，无需 external .ko
# wifi/bt 的 .ko 在 TWRP 中不使用，不拷

# ===== TWRP 内需要的可执行组件 =====
# ⚠️ 不列 fastbootd —— 它需要 android.hardware.fastboot@1.0-impl-mock 配合，
#    本机是 A-only（无 slot），fastbootd 的价值很低，
#    TWRP 自身的刷写界面已覆盖所有需求。
#    少一个包 = 少一个编译失败点。
PRODUCT_PACKAGES += \
    e2fsck \
    mke2fs \
    tune2fs \
    resize2fs \
    linker \
    toybox \
    sh \
    toolbox

# Android 12 强制校验：host 模块必须放 PRODUCT_HOST_PACKAGES，
# 不能混在 PRODUCT_PACKAGES 里（否则 main.mk:1330 直接 Build failed）
PRODUCT_HOST_PACKAGES += \
    adb

# ===== 属性 =====
# 注意：ro.hardware / ro.board.platform 这两个属性在 recovery 里由 kernel
# 的 bootconfig / cmdline 注入（ro.boot.hardware 等），
# 这里写死只是为了在没有 bootconfig 时有个兜底值。
PRODUCT_PROPERTY_OVERRIDES += \
    ro.hardware=mt8788 \
    ro.board.platform=mt6771 \
    ro.sf.lcd_density=240 \
    persist.sys.usb.config=adb

# ===== 分区布局 =====
# 本机是 A-only（AB_OTA_UPDATER=false），但 system/vendor/product 在 super 里
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# ===== 动态分区的分组定义 =====
# 必须与 BoardConfig.mk 里 BOARD_SUPER_PARTITION_GROUPS 的组名一致
# 组名为 yxp_dynamic_partitions，对应变量前缀 BOARD_YXP_DYNAMIC_PARTITIONS_*
# （PRODUCT_LOCALES 在 twrp_yxp_771_pad.mk 里统一定义，此处不重复）
# ===== 精简：移除 TWRP 不需要的组件，给中文语言包腾空间 =====
# 背景：Run #20 启用 TW_EXTRA_LANGUAGES 后镜像 35,256,320 B > 33,554,432 B 分区
# 超出 1,701,888 B。以下三个模块可以安全移除：
#   - fastbootd             1,244,448 B  本机 A-only，无 fastbootd 需求
#   - bash                  1,067,768 B  只用 sh (toybox) 就够
#   - libclang_rt.ubsan..     784,096 B  UBSan 运行时，仅调试用
# 合计可减 ~2.95 MB，中文语言包约需 1.6 MB，净赚约 1.3 MB。
# 注：Android 的 PRODUCT_PACKAGES 支持 "-pkg" 语法做排除。
PRODUCT_PACKAGES += \
    -fastbootd \
    -bash \
    -libclang_rt.ubsan_standalone

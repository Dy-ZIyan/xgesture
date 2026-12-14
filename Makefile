TARGET = iphone:clang:latest:15.0
ARCHS = arm64
INSTALL_TARGET_PROCESSES = SpringBoard backboardd

# RootHide 打包方案 (与 Dopamine RootHide 环境匹配)
export THEOS_PACKAGE_SCHEME = roothide

# 在 GitHub Actions 中运行时的特殊配置
ifeq ($(GITHUB_ACTIONS),true)
export INSTALL = 0
export FINALPACKAGE = 1
endif

export DEBUG = 0

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = XGesture

XGesture_FILES = Tweak.xm
XGesture_CFLAGS = -fobjc-arc

include $(THEOS)/makefiles/tweak.mk

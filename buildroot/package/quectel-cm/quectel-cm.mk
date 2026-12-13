################################################################################
#
## quectel-cm
#
#################################################################################

QUECTEL_CM_VERSION = V1.6.4
#QUECTEL_CM_SITE = https://github.com/coin-haha/quectel-cm.git
QUECTEL_CM_SITE = https://gitee.com/masterLuuer/quectel-cm.git
QUECTEL_CM_SITE_METHOD = git
QUECTEL_CM_AUTORECONF = YES
QUECTEL_CM_INSTALL_STAGING = YES
#QUECTEL_CM_DEPENDENCIES = ...

QUECTEL_CM_MAKE_OPTS = \
	CFLAGS="-O2 -g"

$(eval $(autotools-package))

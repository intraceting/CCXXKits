#!/bin/bash
#
# This file is part of CCXXKits.
#  
# Copyright (c) 2026 The CCXXKits project authors. All Rights Reserved.
##

#
SHELLDIR=$(cd `dirname "$0"`; pwd)

#
exit_if_error()
#errno
#errstr
#exitcode
{
    if [ $# -ne 3 ];then
    {
        echo "Requires three parameters: errno, errstr, exitcode."
        exit 1
    }
    fi 
    
    if [ $1 -ne 0 ];then
    {
        echo $2
        exit $3
    }
    fi
}

#
check_keyword()
# $1 keywords
# $2 word
{
    ${SHELLKITS_HOME}/handy-utils/check-keyword.sh "$1" "$2"
}

#Build flags.
BUILD_FLAGS=${1}


#
PROJECT_NAME=$(basename ${SHELLDIR})
PROJECT_NAME=${PROJECT_NAME^^}

#
if [ $(check_keyword ${BUILD_FLAGS} "rebuild-libfuse") -eq 0 ];then
{
CHECK_LISTS[0]="${C2X2K_TARGET_PREFIX}/lib${C2X2K_TARGET_BITWIDE}/libfuse3.a"
CHECK_LISTS[1]="${C2X2K_TARGET_PREFIX}/lib${C2X2K_TARGET_BITWIDE}/libfuse3.so"
CHECK_LISTS[2]="${C2X2K_TARGET_PREFIX}/lib/libfuse3.a"
CHECK_LISTS[3]="${C2X2K_TARGET_PREFIX}/lib/libfuse3.so"
}
else
{
CHECK_LISTS[0]="/tmp/rebuild-libfuse"
}
fi

#
for CHECK_ONE in "${CHECK_LISTS[@]}"; do
{
    if [ -f "${CHECK_ONE}" ];then
        echo "${PROJECT_NAME} is already built; no rebuild is required."
        exit 0
    fi
}
done

#
echo "Building ${PROJECT_NAME}, ..."

#
SRC_FILE=${SHELLDIR}/libfuse-fuse-3.15.0.tar.gz
#
SRC_PATH=${C2X2K_BUILD_PATH}/${PROJECT_NAME}/

#Clean outdated source code if the path exists; otherwise, create the path if it does not exist.
if [ -d "${SRC_PATH}" ];then
rm -rf "${SRC_PATH}"
fi

#创建不存的路径.
mkdir -p "${SRC_PATH}"

#
tar --strip-components=1 -xvf "${SRC_FILE}" -C "${SRC_PATH}" >>${C2X2K_BUILD_LOG_FILE} 2>&1

#
BUILD_PATH_TMP=${SRC_PATH}/build.tmp/
#创建不存的路径.
mkdir -p "${BUILD_PATH_TMP}"

#Switch to the temporary directory.
cd ${BUILD_PATH_TMP}


echo "#####################################################################################" >>${C2X2K_BUILD_LOG_FILE}

#
CROSS_FILE=${BUILD_PATH_TMP}/cross-file.ini

#
cat > ${CROSS_FILE} <<EOF
[host_machine]
system = 'linux'
cpu_family = '${C2X2K_TARGET_PLATFORM}'
cpu = '${C2X2K_TARGET_PLATFORM}'
endian = 'little'

[binaries]
c = '${C2X2K_TARGET_COMPILER_C}'
cpp = '${C2X2K_TARGET_COMPILER_CXX}'
ar = '${C2X2K_TARGET_COMPILER_AR}'
strip = '${C2X2K_TARGET_COMPILER_PREFIX}strip'
ld = '${C2X2K_TARGET_COMPILER_LD}'
pkg-config = '${C2X2K_NATIVE_PKGCONFIG_BIN}'
EOF

#
# 如果平台不同还需要借助虚拟机.
# Ubuntu/Debian/Mint
# sudo apt install qemu-user qemu-user-static
# CentOS/RHEL/Rocky
# sudo yum install qemu-user 
#
if [ "${C2X2K_TARGET_PLATFORM}" != "${C2X2K_NATIVE_PLATFORM}" ];then
cat >> ${CROSS_FILE} <<EOF
exe_wrapper = ['qemu-${C2X2K_TARGET_PLATFORM}','-L', '${C2X2K_TARGET_COMPILER_SYSROOT}']
EOF
fi

#
${C2X2K_NATIVE_MESON_BIN} setup ${SRC_PATH} \
    --prefix=${C2X2K_TARGET_PREFIX} \
     --cross-file ${CROSS_FILE} \
     -Dexamples=false \
     -Dtests=false \
     -Dutils=false \
     -Duseroot=false \
     -Dudevrulesdir=${C2X2K_TARGET_PREFIX}/etc/udev/rules.d \
     -Dinitscriptdir= \
    >>${C2X2K_BUILD_LOG_FILE} 2>&1
exit_if_error $? "Failed to configure ${PROJECT_NAME}." $?


echo "#####################################################################################" >>${C2X2K_BUILD_LOG_FILE}

#编译.
${C2X2K_NATIVE_NINJA_BIN} -j${C2X2K_BUILD_NPROC}  >>${C2X2K_BUILD_LOG_FILE} 2>&1 
exit_if_error $? "${PROJECT_NAME} build failed during compilation." $?

echo "#####################################################################################" >>${C2X2K_BUILD_LOG_FILE}

#安装.
${C2X2K_NATIVE_NINJA_BIN} install  >>${C2X2K_BUILD_LOG_FILE} 2>&1 
exit_if_error $? "Failed to install ${PROJECT_NAME}." $?

echo "#####################################################################################" >>${C2X2K_BUILD_LOG_FILE}

#恢复工作目录.
cd ${SHELLDIR}

#
echo "${PROJECT_NAME} build completed."
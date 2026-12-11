#!/bin/bash
#
# This file is part of CCXXKits.
#  
# Copyright (c) 2025 The CCXXKits project authors. All Rights Reserved.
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
if [ $(check_keyword ${BUILD_FLAGS} "rebuild-qt6") -eq 0 ];then
{
CHECK_LISTS[0]="${C2X2K_TARGET_PREFIX}/qt6/bin/qmake"
}
else
{
CHECK_LISTS[0]="/tmp/rebuild-qt6"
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
SRC_FILE=${SHELLDIR}/qt-everywhere-opensource-src-6.8.5.tar.xz
#SRC_FILE=${SHELLDIR}/qt-everywhere-src-6.12.1.tar.xz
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

#指定交叉编译环境的目录
#set(CMAKE_FIND_ROOT_PATH ${C2X2K_TARGET_COMPILER_SYSROOT})
#从来不在指定目录(交叉编译)下查找工具程序.(编译时利用的是宿主的工具)
#set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
#只在指定目录(交叉编译)下查找库文件
#set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
 #只在指定目录(交叉编译)下查找头文件
#set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
#只在指定的目录(交叉编译)下查找依赖包
#set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

echo "#####################################################################################" >>${C2X2K_BUILD_LOG_FILE}

#更新PATH和LD_LIBRARY_PATH环境变量,用于后续编译时找到宿主机工具(如qt-cmake等).
export PATH=${C2X2K_NATIVE_PREFIX}/bin:$PATH
export LD_LIBRARY_PATH=${C2X2K_NATIVE_PREFIX}/lib${C2X2K_NATIVE_BITWIDE}:${C2X2K_NATIVE_PREFIX}/lib:${LD_LIBRARY_PATH}
export LD_LIBRARY_PATH=${C2X2K_NATIVE_PREFIX}/qt6/lib${C2X2K_NATIVE_BITWIDE}:${C2X2K_NATIVE_PREFIX}/qt6/lib:${LD_LIBRARY_PATH}

#统一使用同一份交叉编译配置(不区分本地/交叉);
#仅交叉时额外传入QT_HOST_PATH(交叉必需),本地不传.
if [ "${C2X2K_NATIVE_COMPILER_PREFIX}" != "${C2X2K_TARGET_COMPILER_PREFIX}" ];then
CMAKE_MORE_CONF="-DQT_HOST_PATH=${C2X2K_NATIVE_PREFIX}/qt6"
else
CMAKE_MORE_CONF=
fi

${C2X2K_NATIVE_CMAKE_BIN} ${SRC_PATH} \
    -DCMAKE_PREFIX_PATH=${C2X2K_TARGET_PREFIX},${C2X2K_TARGET_PREFIX}/qt6 \
    -DCMAKE_INSTALL_PREFIX=${C2X2K_TARGET_PREFIX}/qt6 \
    -DCMAKE_C_COMPILER=${C2X2K_TARGET_COMPILER_C} \
    -DCMAKE_CXX_COMPILER=${C2X2K_TARGET_COMPILER_CXX} \
    -DCMAKE_FIND_ROOT_PATH=${C2X2K_TARGET_PREFIX}/ \
    -DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER \
    -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY \
    -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY \
    -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY \
    -DCMAKE_C_FLAGS="-fPIC" \
    -DCMAKE_CXX_FLAGS="-fPIC" \
    -DCMAKE_BUILD_TYPE="Release" \
    -DCMAKE_EXE_LINKER_FLAGS="-L${C2X2K_TARGET_PREFIX}/lib -L${C2X2K_TARGET_PREFIX}/lib${C2X2K_TARGET_BITWIDE} -Wl,-rpath-link,${C2X2K_TARGET_PREFIX}/lib -Wl,-rpath-link,${C2X2K_TARGET_PREFIX}/lib${C2X2K_TARGET_BITWIDE}" \
    -DQT_QMAKE_TARGET_MKSPEC=devices/linux-generic-g++ \
    -DQT_QMAKE_DEVICE_OPTIONS=CROSS_COMPILE=${C2X2K_TARGET_COMPILER_PREFIX} \
    -DQT_BUILD_EXAMPLES=OFF \
    -DQT_BUILD_TESTS=OFF \
    -DINPUT_opengl=no \
    -DFEATURE_opengl=OFF \
    -DFEATURE_wayland=OFF \
    -DBUILD_qtwayland=OFF \
    -DFEATURE_quick3d_assimp=OFF \
    -DBUILD_qtwebengine=OFF \
    -DBUILD_qtwebview=OFF \
    ${CMAKE_MORE_CONF} \
    >>${C2X2K_BUILD_LOG_FILE} 2>&1
exit_if_error $? "Failed to configure ${PROJECT_NAME}." $?

echo "#####################################################################################" >>${C2X2K_BUILD_LOG_FILE}

#编译.
make -j${C2X2K_BUILD_NPROC}  >>${C2X2K_BUILD_LOG_FILE} 2>&1 
exit_if_error $? "${PROJECT_NAME} build failed during compilation." $?

echo "#####################################################################################" >>${C2X2K_BUILD_LOG_FILE}

#安装.
make install  >>${C2X2K_BUILD_LOG_FILE} 2>&1 
exit_if_error $? "Failed to install ${PROJECT_NAME}." $?

echo "#####################################################################################" >>${C2X2K_BUILD_LOG_FILE}


#恢复工作目录.
cd ${SHELLDIR}

#
echo "${PROJECT_NAME} build completed."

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
SUFFIX_NAME=opencv-cuda${C2X2K_TARGET_CUDA_VERSION}

#
if [ $(check_keyword ${BUILD_FLAGS} "rebuild-${SUFFIX_NAME}") -eq 0 ];then
{
CHECK_LISTS[0]="${C2X2K_TARGET_PREFIX}/${SUFFIX_NAME}/lib${C2X2K_TARGET_BITWIDE}/libopencv_core.a"
CHECK_LISTS[1]="${C2X2K_TARGET_PREFIX}/${SUFFIX_NAME}/lib${C2X2K_TARGET_BITWIDE}/libopencv_core.so"
CHECK_LISTS[2]="${C2X2K_TARGET_PREFIX}/${SUFFIX_NAME}/lib/libopencv_core.a"
CHECK_LISTS[3]="${C2X2K_TARGET_PREFIX}/${SUFFIX_NAME}/lib/libopencv_core.so"
}
else
{
CHECK_LISTS[0]="/tmp/rebuild-opencv"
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
# SRC_FILE=${SHELLDIR}/opencv-4.10.0.tar.xz
# SRC_CONTRIB_FILE=${SHELLDIR}/opencv_contrib-4.10.0.tar.xz
#
#SRC_FILE=${SHELLDIR}/opencv-4.12.0.tar.gz
#SRC_CONTRIB_FILE=${SHELLDIR}/opencv_contrib-4.12.0.tar.gz
#
SRC_FILE=${SHELLDIR}/../opencv/opencv-4.13.0.tar.gz
SRC_CONTRIB_FILE=${SHELLDIR}/../opencv/opencv_contrib-4.13.0.tar.gz

#
SRC_PATH=${C2X2K_BUILD_PATH}/${PROJECT_NAME}/

#Clean outdated source code if the path exists; otherwise, create the path if it does not exist.
if [ -d "${SRC_PATH}" ];then
rm -rf "${SRC_PATH}"
fi


#
mkdir -p "${SRC_PATH}"
tar --strip-components=1 -xvf "${SRC_FILE}" -C "${SRC_PATH}" >>${C2X2K_BUILD_LOG_FILE} 2>&1
exit_if_error $? "Error decompressing ${PROJECT_NAME}." $?

#
mkdir -p "${SRC_PATH}/contrib"
tar --strip-components=1 -xvf "${SRC_CONTRIB_FILE}" -C "${SRC_PATH}/contrib"  >>${C2X2K_BUILD_LOG_FILE} 2>&1
exit_if_error $? "Error decompressing ${PROJECT_NAME}." $?


#
BUILD_PATH_TMP=${SRC_PATH}/build.tmp/

#创建不存的路径.
mkdir -p "${BUILD_PATH_TMP}"

#Switch to the temporary directory.
cd ${BUILD_PATH_TMP}


echo "#####################################################################################" >>${C2X2K_BUILD_LOG_FILE}

#
if [ "${C2X2K_TARGET_PLATFORM}" == "aarch64" ] || [ "${C2X2K_TARGET_PLATFORM:0:5}" == "armv8" ];then
    CMAKE_MORE_CONF="-DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=aarch64 -DCMAKE_CROSSCOMPILING=ON"
elif [ "${C2X2K_TARGET_PLATFORM}" == "arm" ] || [ "${C2X2K_TARGET_PLATFORM:0:5}" == "armv7" ];then
    CMAKE_MORE_CONF="-DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=armv7 -DCMAKE_CROSSCOMPILING=ON"
else
    CMAKE_MORE_CONF="-DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=x86_64 -DCMAKE_CROSSCOMPILING=ON"
fi

#更新PATH和LD_LIBRARY_PATH环境变量,用于后续編译时找到本地protoc工具.
export PATH=${C2X2K_NATIVE_PREFIX}/bin:$PATH
export LD_LIBRARY_PATH=${C2X2K_NATIVE_PREFIX}/lib${C2X2K_NATIVE_BITWIDE}:${C2X2K_NATIVE_PREFIX}/lib:${LD_LIBRARY_PATH}

#
export CUDA_PATH=${C2X2K_TARGET_CUDA_PREFIX}
export CUDA_TOOLKIT_ROOT=${C2X2K_TARGET_CUDA_PREFIX}
export CUDA_NVCC_EXECUTABLE=${C2X2K_TARGET_COMPILER_NVCC}

#
LDFLAGS="${LDFLAGS} -Wl,-rpath-link=${C2X2K_TARGET_PREFIX}/lib${C2X2K_TARGET_BITWIDE} -Wl,-rpath-link=${C2X2K_TARGET_PREFIX}/lib"
LDFLAGS="${LDFLAGS} -Wl,-rpath-link=${C2X2K_TARGET_CUDA_PREFIX}/targets/${C2X2K_TARGET_CUDA_TOOLKIT_NAME}/lib"

#
${C2X2K_NATIVE_CMAKE_BIN} ${SRC_PATH} \
    ${CMAKE_MORE_CONF} \
    -DCMAKE_PREFIX_PATH=${C2X2K_TARGET_PREFIX}  \
    -DCMAKE_INSTALL_PREFIX=${C2X2K_TARGET_PREFIX}/${SUFFIX_NAME}/ \
    -DCMAKE_C_COMPILER=${C2X2K_TARGET_COMPILER_C} \
    -DCMAKE_CXX_COMPILER=${C2X2K_TARGET_COMPILER_CXX} \
    -DCMAKE_LINKER=${C2X2K_TARGET_COMPILER_LD} \
    -DCMAKE_AR=${C2X2K_TARGET_COMPILER_AR} \
    -DCMAKE_FIND_ROOT_PATH=${C2X2K_TARGET_PREFIX} \
    -DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER \
    -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY \
    -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY \
    -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY \
    -DCMAKE_C_FLAGS="-fPIC" \
    -DCMAKE_CXX_FLAGS="-fPIC" \
    -DCMAKE_BUILD_TYPE="Release" \
    -DCMAKE_CXX_STANDARD=17 \
    -DCMAKE_SKIP_INSTALL_RPATH=ON \
    -DCMAKE_EXE_LINKER_FLAGS="${LDFLAGS}" \
    -DCMAKE_SHARED_LINKER_FLAGS="${LDFLAGS}" \
    -DOPENCV_EXTRA_MODULES_PATH=${SRC_PATH}/contrib/modules \
    -DOPENCV_DOWNLOAD_PATH="${SHELLDIR}/../opencv/3rdparty_download/" \
    -DOPENCV_GENERATE_PKGCONFIG=ON \
    -DOPENCV_ENABLE_NONFREE=ON \
    -DOPENCV_ENABLE_PKG_CONFIG=ON \
    -DOPENCV_FFMPEG_SKIP_BUILD_CHECK=OFF \
    -DBUILD_opencv_python=OFF \
    -DBUILD_opencv_hdf=OFF \
    -DBUILD_opencv_freetype=ON \
    -DBUILD_SHARED_LIBS=ON \
    -DBUILD_TESTS=OFF \
    -DBUILD_PERF_TESTS=OFF \
    -DBUILD_EXAMPLES=OFF \
    -DBUILD_PROTOBUF=OFF \
    -DBUILD_FLATBUFFERS=OFF \
    -DWITH_FFMPEG=ON \
    -DWITH_EIGEN=ON \
    -DWITH_GSTREAMER=OFF \
    -DWITH_FLATBUFFERS=ON \
    -DWITH_PROTOBUF=ON \
    -DWITH_FREETYPE=ON \
    -DWITH_OPENCL=ON \
    -DWITH_ONNX=OFF \
    -DENABLE_FAST_MATH=ON \
    -DWITH_CUDA=ON \
    -DWITH_CUFFT=ON \
    -DWITH_CUBLAS=ON \
    -DCUDA_FAST_MATH=ON \
    -DWITH_NVCUVID=${C2X2K_TARGET_CUDA_WITH_NVCUVID} \
    -DWITH_NVCUVENC=${C2X2K_TARGET_CUDA_WITH_NVCUVENC} \
    -DWITH_CUDNN=${C2X2K_TARGET_CUDA_WITH_CUDNN} \
    -DOPENCV_DNN_CUDA=${C2X2K_TARGET_CUDA_WITH_CUDNN} \
    -DENABLE_CUDA_FIRST_CLASS_LANGUAGE=OFF \
    -DCUDA_USE_STATIC_CUDA_RUNTIME=OFF \
    -DCUDA_HOST_COMPILER=${C2X2K_TARGET_COMPILER_CXX} \
    -DCUDA_TOOLKIT_TARGET_NAME=${C2X2K_TARGET_CUDA_TOOLKIT_NAME} \
    -DCUDA_CUDA_LIBRARY=${C2X2K_TARGET_CUDA_PREFIX}/targets/${C2X2K_TARGET_CUDA_TOOLKIT_NAME}/lib/stubs/libcuda.so \
    -DCMAKE_FIND_DEBUG_MODE=OFF \
    >>${C2X2K_BUILD_LOG_FILE} 2>&1
exit_if_error $? "Failed to configure ${PROJECT_NAME}." $?

#    --trace-expand \

echo "#####################################################################################" >>${C2X2K_BUILD_LOG_FILE}

#编译和安装.(必须这么写, 否则会出现能编译通过, 但是不能安装的问题.)
make -j${C2X2K_BUILD_NPROC} install VERBOSE=1 >>${C2X2K_BUILD_LOG_FILE} 2>&1 
exit_if_error $? "${PROJECT_NAME} build failed during compilation." $?

echo "#####################################################################################" >>${C2X2K_BUILD_LOG_FILE}

# #安装.
# make install VERBOSE=1  >>${C2X2K_BUILD_LOG_FILE} 2>&1
# exit_if_error $? "Failed to install ${PROJECT_NAME}." $?

# echo "#####################################################################################" >>${C2X2K_BUILD_LOG_FILE}


#恢复工作目录.
cd ${SHELLDIR}

#
echo "${PROJECT_NAME} build completed."
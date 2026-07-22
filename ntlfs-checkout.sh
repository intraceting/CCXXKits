#!/bin/bash
#
# This file is part of CCXXKits.
#  
# Copyright (c) 2026 The CCXXKits project authors. All Rights Reserved.
##
#
SHELLDIR=$(cd `dirname "$0"`; pwd)


#
SHELLKITS_HOME_CHECK_LIST+=("${SHELLKITS_HOME}")
SHELLKITS_HOME_CHECK_LIST+=("/usr/shellkits")
SHELLKITS_HOME_CHECK_LIST+=("/usr/local/shellkits")
SHELLKITS_HOME_CHECK_LIST+=("${SHELLDIR}/../SHellKits")
SHELLKITS_HOME_CHECK_LIST+=("${SHELLDIR}/../../SHellKits")
SHELLKITS_HOME_CHECK_LIST+=("${SHELLDIR}/../../../SHellKits")
SHELLKITS_HOME_CHECK_LIST+=("${SHELLDIR}/../../../../SHellKits")
SHELLKITS_HOME_CHECK_LIST+=("${SHELLDIR}/../../../../../SHellKits")

#clear.
SHELLKITS_HOME=""

#
for CHECK_ONE in "${SHELLKITS_HOME_CHECK_LIST[@]}"; do
{
    if [ "${CHECK_ONE}" != "" ];then
        CHECK_ONE=$(realpath -s "${CHECK_ONE}")
    fi

    if [ -d "${CHECK_ONE}" ];then
    {
        SHELLKITS_HOME="${CHECK_ONE}"
        break
    }
    fi
}
done

#
if [ "${SHELLKITS_HOME}" == "" ] || [ ! -d "${SHELLKITS_HOME}" ];then
{
    echo "The environment variable SHELLKITS_HOME points to an invalid or non-existent path."
    echo "The required toolset can be downloaded from 'https://github.com/intraceting/SHellKits.git'."
    exit 1
}
fi 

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

# 进入项目所在目录.
cd ${SHELLDIR}

#
${SHELLKITS_HOME}/no-trouble-lfs/checkout.sh
exit_if_error $? "" $?
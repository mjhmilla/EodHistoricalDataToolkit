#!/usr/bin/env bash
#SPDX-FileCopyrightText: 2023 Matthew Millard millard.matthew@gmail.com
#SPDX-License-Identifier: MIT

EX="$1"
TK="$2"
F="$3"
#rm -r ${EOD_TOOLKIT_HOME}/data/"$EX"/fundamentalData/

#mkdir ${EOD_TOOLKIT_HOME}/data/"$EX"
#mkdir ${EOD_TOOLKIT_HOME}/data/"$EX"/fundamentalData/



cd ${EOD_TOOLKIT_HOME}/build
./fetch -f "$F" -i "$TK" -u ${EOD_FUNDAMENTAL_DATA} -d ${EOD_TOOLKIT_HOME}/data/"$EX"/fundamentalData/ -k ${EOD_API_TOKEN} -t ${EOD_TOOLKIT_HOME}/data/exchange-symbol-list/"$EX".json -x "$EX" -g -v | tee ${EOD_TOOLKIT_HOME}/data/"$EX"/fundamentalData."$EX".log
./fetch -f "$F" -i "$TK" -u ${EOD_FUNDAMENTAL_DATA_CSV} -d ${EOD_TOOLKIT_HOME}/data/"$EX"/fundamentalData/ -k ${EOD_API_TOKEN} -t ${EOD_TOOLKIT_HOME}/data/"$EX".csv -x "$EX" -g -v | tee ${EOD_TOOLKIT_HOME}/data/"$EX"/fundamentalData."$EX".log
cd ..


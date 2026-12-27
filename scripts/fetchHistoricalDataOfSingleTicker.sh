#!/usr/bin/env bash
#SPDX-FileCopyrightText: 2023 Matthew Millard millard.matthew@gmail.com
#SPDX-License-Identifier: MIT


EX="$1"
TK="$2"
#rm -r ${EOD_TOOLKIT_HOME}/data/"$EX"/historicalData/

#mkdir ${EOD_TOOLKIT_HOME}/data/"$EX"/historicalData/


cd ${EOD_TOOLKIT_HOME}/build
./fetch -f ${EOD_TOOLKIT_HOME}/data/"$EX"/historicalData/ -i "$TK" -u ${EOD_HISTORICAL_DATA} -d ${EOD_TOOLKIT_HOME}/data/"$EX"/historicalData/ -x "$EX" -k ${EOD_API_TOKEN} -t ${EOD_TOOLKIT_HOME}/data/exchange-symbol-list/"$EX".json -g -v | tee ${EOD_TOOLKIT_HOME}/data/"$EX"/historicalData."$EX".log
cd ..


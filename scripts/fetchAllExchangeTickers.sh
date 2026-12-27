#!/usr/bin/env bash
#SPDX-FileCopyrightText: 2023 Matthew Millard millard.matthew@gmail.com
#SPDX-License-Identifier: MIT


cd ${EOD_TOOLKIT_HOME}/build
./fetch -f ${EOD_TOOLKIT_HOME}/data/exchange-symbol-list/ -u ${EOD_TICKERS} -l ${EOD_TOOLKIT_HOME}/data/exchange-list.json -k ${EOD_API_TOKEN} 
cd ..


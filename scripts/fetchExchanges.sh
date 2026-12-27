#!/usr/bin/env bash
#SPDX-FileCopyrightText: 2023 Matthew Millard millard.matthew@gmail.com
#SPDX-License-Identifier: MIT

cd ${EOD_TOOLKIT_HOME}/build
./fetch -f ${EOD_TOOLKIT_HOME}/data/ -u ${EOD_EXCHANGES} -k ${EOD_API_TOKEN} -l ${EOD_TOOLKIT_HOME}/data/exchange-list.json
cd ..

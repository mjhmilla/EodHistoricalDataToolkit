#!/usr/bin/env bash

#./workOnTickerList.sh 0 "lists/tickerListAtilla_.csv" "AtillaZambito"
#./workOnTickerList.sh 1 "lists/tickerListAtilla_.csv" "AtillaZambito"
#./workOnTickerList.sh 2 "lists/tickerListAtilla_.csv" "AtillaZambito"
#./workOnTickerList.sh 3 "lists/tickerListAtilla_.csv" "AtillaZambito"
#./workOnTickerList.sh 4 "lists/tickerListAtilla_.csv" "AtillaZambito"
#./workOnTickerList.sh 5 "lists/tickerListAtilla_.csv" "AtillaZambito"

#./workOnTickerList.sh 0 "lists/tickerListMatt_.csv" "MMillard"
#./workOnTickerList.sh 1 "lists/tickerListMatt.csv" "MMillard"
#./workOnTickerList.sh 2 "lists/tickerListMatt.csv" "MMillard"
#./workOnTickerList.sh 3 "lists/tickerListMatt.csv" "MMillard"
#./workOnTickerList.sh 4 "lists/tickerListMatt.csv" "MMillard"


#./workOnTickerList.sh 0 "lists/tickerListFTesting.csv" "FTesting"
#./workOnTickerList.sh 1 "lists/tickerListFTesting.csv" "FTesting"
#./workOnTickerList.sh 2 "lists/tickerListFTesting.csv" "FTesting"
#./workOnTickerList.sh 3 "lists/tickerListFTesting.csv" "FTesting"
#./workOnTickerList.sh 4 "lists/tickerListFTesting.csv" "FTesting"

#./workOnTickerList.sh 0 "lists/sp500Tickers.csv" "SP500" | tee ${EOD_TOOLKIT_HOME}/scripts/log/SP500_00.log
./workOnTickerList.sh 1 "lists/sp500Tickers.csv" "SP500" | tee ${EOD_TOOLKIT_HOME}/scripts/log/SP500_01.log
./workOnTickerList.sh 2 "lists/sp500Tickers.csv" "SP500" | tee ${EOD_TOOLKIT_HOME}/scripts/log/SP500_02.log
./workOnTickerList.sh 3 "lists/sp500Tickers.csv" "SP500" | tee ${EOD_TOOLKIT_HOME}/scripts/log/SP500_03.log
./workOnTickerList.sh 4 "lists/sp500Tickers.csv" "SP500" | tee ${EOD_TOOLKIT_HOME}/scripts/log/SP500_04.log

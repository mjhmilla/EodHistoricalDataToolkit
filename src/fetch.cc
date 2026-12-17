//SPDX-FileCopyrightText: 2023 Matthew Millard millard.matthew@gmail.com
//SPDX-License-Identifier: MIT

#include <sys/stat.h>
#include <cstdio>
#include <fstream>
#include <string>
#include <vector>
#include <numeric>
#include <algorithm>

#include <nlohmann/json.hpp>
#include <tclap/CmdLine.h>


#include "FinancialAnalysisFunctions.h"
#include "JsonFunctions.h"
#include "CurlToolkit.h"

const unsigned int MODE_INVALID                     = 0;

const unsigned int MODE_FETCH_SINGLE_TICKER         = 10;
const unsigned int MODE_FETCH_SINGLE_EXCHANGE       = 20;
const unsigned int MODE_FETCH_EXCHANGE_LIST         = 30;

const unsigned int MODE_FETCH_MULTIPLE_TICKER_FILES     = 100;
const unsigned int MODE_FETCH_MULTIPLE_EXCHANGE_FILES   = 110;
const unsigned int MODE_FETCH_FOREX_FILES_FROM_LIST     = 120;

const unsigned int EOD_HISTORICAL_DATA  = 1000;
const unsigned int EOD_FUNDAMENTAL_DATA = 1001;
const unsigned int EOD_FOREX_DATA       = 1002;
const unsigned int EOD_EXCHANGE_DATA    = 1003;
const unsigned int EOD_INVALID_DATA     = 1999;
//==============================================================================
template <typename T>
std::vector<size_t> sort_indices(const std::vector<T> &v, bool sortAscending){
  std::vector<size_t> idx(v.size());
  std::iota(idx.begin(),idx.end(),0);
  if(sortAscending){
    std::stable_sort(idx.begin(),idx.end(),
            [&v](size_t i1, size_t i2){return v[i1] < v[i2];});
  }else{
    std::stable_sort(idx.begin(),idx.end(),
            [&v](size_t i1, size_t i2){return v[i1] > v[i2];});
  }
  return idx;
};
//==============================================================================
unsigned int getEODFileType(const std::string &url){

  if(url.find(std::string("/fundamentals/")) != std::string::npos){
    return EOD_FUNDAMENTAL_DATA;
  }else if(url.find(std::string(".FOREX?")) != std::string::npos){
    return EOD_FOREX_DATA;
  }else if(url.find(std::string("/exchanges-list/")) != std::string::npos 
        || url.find(std::string("/exchange-symbol-list/"))!= std::string::npos){
    return EOD_EXCHANGE_DATA;
  }else if( url.find(std::string("/eod/")) != std::string::npos){
    return EOD_HISTORICAL_DATA;
  }

  return EOD_INVALID_DATA;

};

//==============================================================================
unsigned int getEODFileType(const std::string &fileName,
                            const nlohmann::ordered_json &jsonData){

  std::string forexEnding("FOREX.json");
  size_t l1 = fileName.length();
  size_t l0 = l1-forexEnding.length();
  std::string fileNameEnding = fileName.substr(l0,forexEnding.size());
  if(std::strcmp(fileNameEnding.c_str(),forexEnding.c_str()) == 0){
    return EOD_FOREX_DATA;
  }

  std::vector< std::string > fundamentalFileField;
  fundamentalFileField.push_back("General");
  if(JsonFunctions::doesFieldExist(jsonData,fundamentalFileField)){
    return EOD_FUNDAMENTAL_DATA;
  }

  std::vector< std::string > historicalFileField;
  historicalFileField.push_back("adjusted_close");
  if(jsonData.size() > 0){
    if(JsonFunctions::doesFieldExist(jsonData[0],historicalFileField)){
      return EOD_HISTORICAL_DATA;
    }
  }

  return EOD_INVALID_DATA;

};

//==============================================================================
void getDateOfMostRecentDataItem( const std::string &fullFilePath,
                            std::string &dateOfLastDownloadUpd ){

  dateOfLastDownloadUpd.clear();

  std::filesystem::directory_entry entry{fullFilePath};
  if(entry.exists()){
    nlohmann::ordered_json jsonData;
    bool jsonFileLoaded=
      JsonFunctions::loadJsonFile(fullFilePath,jsonData,false);
    if(jsonFileLoaded){
      unsigned int EOD_DATA_TYPE = getEODFileType(fullFilePath,jsonData);
      std::string dateA;
      std::string dateB;

      switch(EOD_DATA_TYPE) {
        case EOD_FUNDAMENTAL_DATA:
        {          
          size_t idxEnd = jsonData["Financials"]["Balance_Sheet"]["quarterly"].size();
          if(idxEnd > 1){
            JsonFunctions::getJsonString(
              jsonData["Financials"]["Balance_Sheet"]["quarterly"].front()["date"],
              dateA);
            JsonFunctions::getJsonString(
              jsonData["Financials"]["Balance_Sheet"]["quarterly"].back()["date"],
              dateB);          
          }
        }break;
        case EOD_HISTORICAL_DATA:
        {
          if(jsonData.size()>1){
            size_t idxEnd = jsonData.size();
            idxEnd = idxEnd-1;

            JsonFunctions::getJsonString(
              jsonData[0]["date"],
              dateA);
            JsonFunctions::getJsonString(
              jsonData[idxEnd]["date"],
              dateB);           
          }          
        }break;
        case EOD_FOREX_DATA:
        {
          if(jsonData.size()>1){
            size_t idxEnd = jsonData.size();
            idxEnd = idxEnd-1;

            JsonFunctions::getJsonString(
              jsonData[0]["date"],
              dateA);
            JsonFunctions::getJsonString(
              jsonData[idxEnd]["date"],
              dateB);           
          }
        }
      };
      if(dateA.size() > 0 && dateB.size() > 0){
        double dateANum = DateFunctions::convertToFractionalYear(dateA);
        double dateBNum = DateFunctions::convertToFractionalYear(dateB);
        if(!std::isnan(dateANum) && !std::isnan(dateBNum)){
          if(dateBNum > dateANum){
            dateOfLastDownloadUpd=dateB;
          }else{
            dateOfLastDownloadUpd=dateA;
          }
        }
      }
    }
  }

};
//==============================================================================
bool mergeHistoricalDataJsonFiles(
    const std::string &filePathOriginal,
    const std::string &filePathUpd,
    const std::string &filePathMerged){

      
  nlohmann::ordered_json jsonMerged; 
  bool loadedMerge=
    JsonFunctions::loadJsonFile(filePathOriginal,jsonMerged,false);

  nlohmann::ordered_json jsonUpd;   
  
  bool loadedUpd =
    JsonFunctions::loadJsonFile(filePathUpd,jsonUpd,false);

  unsigned int EOD_DATA_TYPE = getEODFileType(filePathOriginal,jsonMerged); 

  if(EOD_DATA_TYPE != EOD_HISTORICAL_DATA){
    std::cerr << "mergeHistoricalDataJsonFiles::can only be applied"
                 " to historical data files"
              <<  std::endl;
    std::abort();
  } 
  
  bool mergeSuccessful=false;


  //Detect the date ordering and insert the new block
  //of data
  if(jsonMerged.size()>1){
    std::string dateA0("");
    std::string dateB0("");
    std::string dateA1("");
    std::string dateB1("");

    size_t idxMerged=jsonMerged.size()-1;
    JsonFunctions::getJsonString(jsonMerged[0]["date"],dateA0);
    JsonFunctions::getJsonString(jsonMerged[idxMerged]["date"],dateB0);

    size_t idxUpd=jsonUpd.size();
    if(idxUpd > 1){
      idxUpd=idxUpd-1;
      JsonFunctions::getJsonString(jsonUpd[0]["date"],dateA1);
      JsonFunctions::getJsonString(jsonUpd[idxUpd]["date"],dateB1);
    }else if(idxUpd==1){
      JsonFunctions::getJsonString(jsonUpd[0]["date"],dateA1);
      dateB1=dateA1;
    }

    if(     dateA0.size()>0 && dateB0.size()>0 
        &&  dateA1.size()>0 && dateB1.size()>0){

      double dateA0Num= DateFunctions::convertToFractionalYear(dateA0);
      double dateB0Num= DateFunctions::convertToFractionalYear(dateB0);
      double dateA1Num= DateFunctions::convertToFractionalYear(dateA1);
      double dateB1Num= DateFunctions::convertToFractionalYear(dateB1);

      double dateOrigCommon=dateB0Num;
      double dateUpdCommon   =dateA1Num;

      bool append=true;

      if(dateA0Num > dateB0Num){
        append=false;
        dateOrigCommon = dateA0Num;
        dateUpdCommon    = dateB1Num;
      }


      double numericTolerance=std::numeric_limits<double>::epsilon()*10;
      if(std::abs(dateOrigCommon-dateUpdCommon) > numericTolerance){
        std::cerr << "mergeJsonFiles: there is no overlapping"
                  << " date between these files"
                  << std::endl;
        std::cerr << filePathOriginal << std::endl;
        std::cerr << filePathUpd << std::endl;
        std::abort();
      }

      if(append){
        jsonMerged.erase(jsonMerged.size()-1);
        jsonMerged.insert(jsonMerged.end(),jsonUpd.begin(),jsonUpd.end());
      }else{
        jsonMerged.erase(0);
        jsonMerged.insert(jsonMerged.begin(),jsonUpd.begin(),jsonUpd.end());
      }


      mergeSuccessful=true;
    }else{
      mergeSuccessful=false;
    }
  }
  

  if(mergeSuccessful){
    std::ofstream outputFileStream(filePathMerged, 
        std::ios_base::trunc | std::ios_base::out);
    outputFileStream << jsonMerged;
    outputFileStream.close();    
  }

  return mergeSuccessful;

};
//==============================================================================
bool updateAndMergeHistoricalData(
        const std::string& eodUrlIn, 
        const std::string &outputFilePathIn,
        bool verbose){
  

  
  std::string eodUrl(eodUrlIn);
  std::string outputFilePath(outputFilePathIn);

  std::filesystem::path filePath(outputFilePath);

  std::string fileType(filePath.extension().c_str());
  std::string fileName(filePath.filename().c_str());

  std::string outputFilePathNoExt = outputFilePath.substr(0,
                                     outputFilePath.size()-fileType.size());


  std::string origFilePath("");
  std::string fromDate("");
  std::string toDate("");

  getDateOfMostRecentDataItem(outputFilePath,fromDate);
  DateFunctions::getTodaysDate(toDate);


  bool mergeFiles=false;

  if(    fromDate.size()>0 
      && toDate.size()>0 
      && fromDate.compare(toDate.c_str())!=0 ){

    eodUrl.append("&from=");
    eodUrl.append(fromDate);
    eodUrl.append("&to=");
    eodUrl.append(toDate);
    eodUrl.append("&period=d");
    origFilePath   = outputFilePath;
    outputFilePath = outputFilePathNoExt+".part"+fileType;
    mergeFiles=true;

  }
  
  bool success = 
    CurlToolkit::downloadFile(eodUrl,outputFilePath,fileType,verbose);
  

  bool mergeSuccess=false;
  if(success && mergeFiles){
    std::string mergedFilePath = outputFilePathNoExt+".merged"+fileType;
    mergeSuccess = 
      mergeHistoricalDataJsonFiles(origFilePath,outputFilePath,mergedFilePath);  
    if(mergeSuccess){
      bool removedOriginal = std::filesystem::remove(origFilePath.c_str());      
      if(!removedOriginal){
        std::cerr << "updateAndMergeHistoricalData: failed to remove original file "
                  << origFilePath << std::endl;
        std::abort();
      }
      bool removedPart     = std::filesystem::remove(outputFilePath.c_str());
      if(!removedPart){
        std::cerr << "updateAndMergeHistoricalData: failed to remove part file "
                  << outputFilePath << std::endl;
        std::abort();
      }
      std::filesystem::rename(mergedFilePath.c_str(),origFilePath.c_str());                                              
    }    
  }


  if(mergeFiles){
    if(verbose){
      if(!mergeSuccess){
        std::cout << '\t' << fileName << '\t' 
                  << "failed-to-update" << std::endl;
      }     
    }
    return mergeSuccess;
  }else{
    if(verbose){
      if(!success){
        std::cout << '\t' << fileName << '\t' 
                  << "failed to download complete file" << std::endl;
      }
    }
    return success;
  }
};

//==============================================================================
int main (int argc, char* argv[]) {

  std::string apiKey;
  std::string eodUrlTemplate;
  std::string forexListFileName;
  std::string exchangeCode;
  std::string exchangeListFileName;
  std::string tickerFileListPath;
  int firstListEntry;
  int lastListEntry;
  std::string fundamentalDataFolder;
  std::string outputFolder;
  std::string singleTickerNameToFetch;
  bool gapFillPartialDownload;
  bool forceCompleteDownload;
  bool verbose;

  unsigned int eodFileTypeRequested;

  unsigned int mode;

  try{
    TCLAP::CmdLine cmd("The command fetch will download json data from "
    "the web API of https://eodhistoricaldata.com/ and save it to a folder. "
    "The command can be used to fetch individual files (e.g. exchange list, "
    "exchange-symbol-list) or multiple files (e.g. the data from each ticker "
    "in an exchange, or the symbol-list for each exchange listed in an "
    "list of exchanges.).)"
    ,' ', "0.0");


    TCLAP::ValueArg<std::string> apiKeyInput("k","eod_api_key", 
      "The EOD API KEY of your account at https://eodhistoricaldata.com/",
      true,"","string");

    cmd.add(apiKeyInput);

    TCLAP::ValueArg<std::string> eodUrlInput("u","eod_api_url", 
      "The specific EOD API URL. For example: https://eodhistoricaldata.com/api"
      "/exchanges-list/?api_token={YOUR_API_KEY}",
      true,"","string");

    cmd.add(eodUrlInput);

    TCLAP::ValueArg<std::string> exchangeCodeInput("x","exchange_code", 
      "The exchange code. For example: US",
      false,"","string");

    cmd.add(exchangeCodeInput);   
    
    TCLAP::ValueArg<std::string> forexListFileNameInput("r","forex_list_file_name", 
      "The list of foreign exchange codes to download. One entry per line",
      false,"","string");

    cmd.add(forexListFileNameInput);       


    TCLAP::ValueArg<std::string> fundamentalDataFolderInput("d","fundamental_data_folder", 
      "The folder that contains the fundamental data. This argument is optional, but"
      "is used when downloading historical data to retreive the name of the primary"
      " ticker and download it.",
      false,"","string");

    cmd.add(fundamentalDataFolderInput);    


    TCLAP::ValueArg<std::string> exchangeListFileNameInput("l","exchange_list", 
      "The exchanges-list json file generated by EOD",
      false,"","string");

    cmd.add(exchangeListFileNameInput);    

    TCLAP::ValueArg<std::string> tickerFileListPathInput("t","ticker_list_file", 
      "Download the data for the list of tickers contained in this json file",
      false,"","string");

    cmd.add(tickerFileListPathInput);

    TCLAP::ValueArg<int> firstListEntryInput("s","ticker_list_start", 
      "The index of the first entry on the list to download",
      false,-1,"int");

    cmd.add(firstListEntryInput);

    TCLAP::ValueArg<int> lastListEntryInput("e","ticker_list_end", 
      "The index of the last entry on the list to download",
      false,-1,"int");

    cmd.add(lastListEntryInput);    

    TCLAP::ValueArg<std::string> outputFolderInput("f","folder", 
      "path to the folder that will store the downloaded json files",
      true,"","string");

    cmd.add(outputFolderInput);


    TCLAP::ValueArg<std::string> singleTickerNameToFetchInput("i",
      "single_ticker_name", "name of a single ticker to fetch",
      false,"","string");

    cmd.add(singleTickerNameToFetchInput);

    TCLAP::SwitchArg gapFillPartialDownloadInput("g","gapfill",
      "Download the missing files to fill the gaps from an incomplete download",
       false);
    cmd.add(gapFillPartialDownloadInput); 


    TCLAP::SwitchArg forceCompleteDownloadInput("c","complete_download",
      "Complete download of every file, otherwise files are only updated", false);
    cmd.add(forceCompleteDownloadInput);   

    TCLAP::SwitchArg verboseInput("v","verbose",
      "Verbose output printed to screen", false);
    cmd.add(verboseInput);    

    cmd.parse(argc,argv);

    apiKey                    = apiKeyInput.getValue();
    eodUrlTemplate            = eodUrlInput.getValue();
    exchangeCode              = exchangeCodeInput.getValue();
    forexListFileName                 = forexListFileNameInput.getValue();
    fundamentalDataFolder     = fundamentalDataFolderInput.getValue();
    exchangeListFileName      = exchangeListFileNameInput.getValue();
    tickerFileListPath        = tickerFileListPathInput.getValue();
    firstListEntry            = firstListEntryInput.getValue();
    lastListEntry             = lastListEntryInput.getValue();
    outputFolder              = outputFolderInput.getValue();
    singleTickerNameToFetch   = singleTickerNameToFetchInput.getValue();
    gapFillPartialDownload    = gapFillPartialDownloadInput.getValue();
    forceCompleteDownload     = forceCompleteDownloadInput.getValue();
    verbose                   = verboseInput.getValue();
    
    eodFileTypeRequested = getEODFileType(eodUrlTemplate);

    //
    // Identify the mode
    //
    mode = MODE_INVALID;

    if(singleTickerNameToFetch.length()==0){

      if(tickerFileListPath.length() > 0){
        mode = MODE_FETCH_MULTIPLE_TICKER_FILES;
      }else if(exchangeListFileName.length() > 0){
        mode = MODE_FETCH_MULTIPLE_EXCHANGE_FILES;
      }else if(forexListFileName.length() > 0){
        mode = MODE_FETCH_FOREX_FILES_FROM_LIST;
      }else if(exchangeCode.length()>0){
        mode = MODE_FETCH_SINGLE_EXCHANGE;
      }else{ 
        mode = MODE_FETCH_EXCHANGE_LIST;
      }

    }else{
      mode = MODE_FETCH_SINGLE_TICKER;
    }

    if(mode == MODE_INVALID){
      std::cerr << "Error: inputs not consistent with any of files that "
                << "could be fetched from EOD." << std::endl;
      std::abort();                
    }
  


    if(verbose){
      std::cout << "************" <<std::endl;
      std::cout << "Todo: Remove gapFillPartialDownload" << std::endl;
      std::cout << "************" <<std::endl;

      std::cout << "  API Key" << std::endl;
      std::cout << "    " << apiKey << std::endl;

      std::cout << "  EOD Url Template" << std::endl;
      std::cout << "    " << eodUrlTemplate << std::endl;

      std::cout << "  FOREX Code" << std::endl;
      std::cout << "    " << forexListFileName << std::endl;

      std::cout << "  Exchange Code" << std::endl;
      std::cout << "    " << exchangeCode << std::endl;

      std::cout << "  Exchange List File" << std::endl;
      std::cout << "    " << exchangeListFileName << std::endl;

      if(tickerFileListPath.length()>0){
        std::cout << "  Ticker list file" << std::endl;
        std::cout << "    " << tickerFileListPath << std::endl;

        if(firstListEntry != -1){
          std::cout << "  First list entry" << std::endl;
          std::cout << "    " << firstListEntry << std::endl;
        }
        if(lastListEntry != -1){
          std::cout << "  Last list entry" << std::endl;
          std::cout << "    " << lastListEntry << std::endl;
        }
      }
      
      std::cout << "  Fundamental Data Folder" << std::endl;
      std::cout << "    " << fundamentalDataFolder << std::endl;

      std::cout << "  Fill the gaps in an incomplete download" << std::endl;
      std::cout << "    " << gapFillPartialDownload << std::endl;

      std::cout << "  Output Folder" << std::endl;
      std::cout << "    " << outputFolder << std::endl;

      if(singleTickerNameToFetch.length()>0){
        std::cout << "  Name of single ticker to fetch" << std::endl;
        std::cout << "    " << singleTickerNameToFetch << std::endl;
      }

      std::cout << "  Type of data requested " << std::endl;
      switch(eodFileTypeRequested){
        case EOD_FUNDAMENTAL_DATA:{
          std::cout << "    fundamental data" << std::endl;
        }break;
        case EOD_HISTORICAL_DATA:{
          std::cout << "    historical data" << std::endl;
        }break;
        case EOD_FOREX_DATA:{
          std::cout << "    forex data" << std::endl;
        }break;
        case EOD_EXCHANGE_DATA:{
          std::cout << "    exchange data" << std::endl;
        }break;
        case EOD_INVALID_DATA:{
          throw std::invalid_argument(
              "getEODFileType did not recognize the data type in the url");
        }break;
        default:
          throw std::invalid_argument(
              "getEODFileType returned a completely invalid value");
      };
    }
  } catch (TCLAP::ArgException &e){ 
    std::cerr << "TCLAP::ArgException: "   << e.error() 
              << " for arg "  << e.argId() << std::endl;
    abort();
  } catch (std::invalid_argument &e){
    std::cerr << "std::invalid_argument: " << e.what() << std::endl; 
    abort();
  }

  std::string fileType(".json");
  std::string formatTag("&fmt=");
  size_t i0 = eodUrlTemplate.find(formatTag);
  if(i0 != std::string::npos){
    fileType = "." + eodUrlTemplate.substr(i0+formatTag.size(), 
                                             eodUrlTemplate.size()-i0);
  }  

  //============================================================================
  if( mode == MODE_FETCH_EXCHANGE_LIST ){
      std::string eodUrl = eodUrlTemplate;
   
      StringFunctions::findAndReplaceString(eodUrl,"{YOUR_API_TOKEN}",apiKey);  

      std::string fileName("exchange-list"+fileType);

      std::stringstream ss;
      ss << outputFolder << fileName;
      std::string outputFilePath = ss.str();
      std::string removeStr("\"");
      StringFunctions::removeFromString(outputFilePath,removeStr); 

      bool success = 
        CurlToolkit::downloadFile(eodUrl,outputFilePath,fileType,verbose);

      if(verbose && success == true){
        std::cout << '\t' << fileName << std::endl;
      }    
      if( success == false){
        std::cerr << "Error: CurlToolkit::downloadFile failed to get" 
                  << std::endl;
        std::cerr << '\t' << eodUrl << std::endl;
        std::cerr << '\t' << fileName << std::endl;
      }
  }

  //============================================================================
  if( mode == MODE_FETCH_SINGLE_EXCHANGE){

    std::string eodUrl = eodUrlTemplate;
  
    StringFunctions::findAndReplaceString(eodUrl,"{EXCHANGE_CODE}",exchangeCode);      
    StringFunctions::findAndReplaceString(eodUrl,"{YOUR_API_TOKEN}",apiKey);  

    std::string fileName(exchangeCode+fileType);


    std::stringstream ss;
    ss << outputFolder << fileName;
    std::string outputFilePath = ss.str();
    std::string removeStr("\"");
    StringFunctions::removeFromString(outputFilePath,removeStr); 

    bool success = 
      CurlToolkit::downloadFile(eodUrl,outputFilePath,fileType,verbose);

    if(verbose && success == true){
      std::cout << '\t' << fileName << std::endl;
    }    
    if( success == false){
      std::cerr << "Error: CurlToolkit::downloadFile failed to get" 
                << std::endl;
      std::cerr << '\t' << eodUrl << std::endl;
      std::cerr << '\t' << fileName << std::endl;
    }
  }

  //============================================================================
  if(   mode == MODE_FETCH_SINGLE_TICKER){

    std::vector< std::string > tickerNames;
    tickerNames.push_back(singleTickerNameToFetch);    

    //Get the primary ticker    
    if(fundamentalDataFolder.size()>0){

      std::string fileName = singleTickerNameToFetch;
      fileName.append(".json");
      std::string primaryTickerName("");
      FinancialAnalysisFunctions::getPrimaryTickerName(fundamentalDataFolder, 
                                          fileName,
                                          primaryTickerName);

      if(primaryTickerName.compare(singleTickerNameToFetch) != 0 
         && primaryTickerName.length() > 0){
        tickerNames.push_back(primaryTickerName);
      }                                            
    }

    for(auto& ticker : tickerNames){
      std::string eodUrl = eodUrlTemplate;
      std::string fileName;

      unsigned int idx = ticker.find(".");
      std::string tickerCode = ticker.substr(0,idx);          
      std::string tickerExchange = ticker.substr(idx+1,ticker.length()-1);      

      StringFunctions::findAndReplaceString(eodUrl,"{TICKER_CODE}",tickerCode);
      StringFunctions::findAndReplaceString(eodUrl,"{YOUR_API_TOKEN}",apiKey);  
      StringFunctions::findAndReplaceString(eodUrl,"{EXCHANGE_CODE}",tickerExchange);
      fileName=ticker;


      std::stringstream ss;
      ss << outputFolder << fileName;
      std::string outputFilePathNoExt = ss.str();
      std::string outputFilePath = outputFilePathNoExt + fileType;
      std::string removeStr("\"");
      StringFunctions::removeFromString(outputFilePath,removeStr); 


      bool success=false;
      if(eodFileTypeRequested == EOD_HISTORICAL_DATA 
          && !forceCompleteDownload){
        success = updateAndMergeHistoricalData(eodUrl,outputFilePath,verbose);
        if(verbose && success == true){
          std::cout << '\t' << fileName << " (updated)" << std::endl;
        }          
        if( success == false){
          std::cerr << "Error: updateAndMergeHistoricalData failed to update" 
                    << std::endl;
          std::cerr << '\t' << eodUrl << std::endl;
          std::cerr << '\t' << fileName << std::endl;
        }         
      }else{
        success = CurlToolkit::downloadFile(eodUrl,outputFilePath,fileType,verbose);
        if(verbose && success == true){
          std::cout << '\t' << fileName << std::endl;
        }          
        if( success == false){
          std::cerr << "Error: CurlToolkit::downloadFile failed to get" 
                    << std::endl;
          std::cerr << '\t' << eodUrl << std::endl;
          std::cerr << '\t' << fileName << std::endl;
        }        
      }
      
  

    }
    
  }

  //============================================================================
  if(mode==MODE_FETCH_MULTIPLE_TICKER_FILES){

    std::ifstream tickerFileListPathStream(tickerFileListPath.c_str());

    using json = nlohmann::ordered_json;
    json tickerListData = json::parse(tickerFileListPathStream);
    int count = 0;
    if(verbose){
      std::cout << std::endl;
      std::cout << "Fetching data on the ticker list ..." << std::endl;
    }
    
    for(auto& it : tickerListData){
      bool processEntry=true;
      if(count < firstListEntry && firstListEntry != -1){
        processEntry=false;
      }      
      if(count > lastListEntry && lastListEntry != -1){
        processEntry=false;
      }



      if(processEntry){
        std::string eodUrl = eodUrlTemplate;
        std::string ticker = it["Code"];
        StringFunctions::findAndReplaceString(eodUrl,"{YOUR_API_TOKEN}",apiKey);  
        StringFunctions::findAndReplaceString(eodUrl,"{EXCHANGE_CODE}",exchangeCode);
        StringFunctions::findAndReplaceString(eodUrl,"{TICKER_CODE}",ticker);

        std::string eodFileName;
        FinancialAnalysisFunctions::
          createEodFileName(ticker,exchangeCode,fileType,eodFileName);

        std::string filePath;
        StringFunctions::
          createFilePath(outputFolder,eodFileName,filePath);

        bool fileExists=false;
        if(gapFillPartialDownload == true){
          //Check if the file has been downloaded already.
          fileExists = std::filesystem::exists(filePath.c_str());
        }

        bool successTickerDownload=false;
        if( (!fileExists && gapFillPartialDownload) || !gapFillPartialDownload){ 
                                  

          bool successTickerDownload = false;

          if(eodFileTypeRequested == EOD_HISTORICAL_DATA 
              && !forceCompleteDownload){
            successTickerDownload 
              = updateAndMergeHistoricalData(eodUrl,filePath,false);
            if(verbose){
              if(successTickerDownload){
                std::cout << count << "." << '\t' << ticker << "." << exchangeCode 
                          << '\t' << "(updated)" << std::endl;
              }else{
                std::cout << count << "." << '\t' << ticker << "." << exchangeCode 
                          << '\t' << "(update failed)" << std::endl;
              }
            }
          }else{
            successTickerDownload 
              = CurlToolkit::downloadFile(eodUrl,filePath,fileType,false);
            if(verbose){
              if(successTickerDownload){
                std::cout << count << "." << '\t' << ticker << "." << exchangeCode 
                          << std::endl;
              }else{
                std::cout << count << "." 
                          << '\t' << ticker << "." << exchangeCode << std::endl 
                          << '\t' << "Error: failed to download" << std::endl
                          << '\t' << eodUrl << std::endl;                
              }
            }
          }
        
        }else{
          if(verbose && fileExists && gapFillPartialDownload){
            std::cout << count << "." << '\t' << ticker << "." << exchangeCode 
                      << " Skipping: already downloaded" << std::endl;
          }            
        }

        if( ((fileExists && gapFillPartialDownload) || successTickerDownload) 
            && fundamentalDataFolder.size() > 0){
          std::string primaryEodTickerName("");
          FinancialAnalysisFunctions::getPrimaryTickerName(fundamentalDataFolder, 
                                        eodFileName, primaryEodTickerName);

          //If this is not the primary ticker, then we need to download the 
          //primary ticker file  
          bool here=false;
          if(ticker.compare("MMM")==0){
            here=true;
          }
          std::string eodTicker=ticker;
          eodTicker.append(".").append(exchangeCode);

          std::size_t idx = primaryEodTickerName.find(".");
          std::string tickerPrimaryCode("");
          std::string exchangeCodePrimary("");

          if(idx !=std::string::npos){
            tickerPrimaryCode=primaryEodTickerName.substr(0,idx);          
            exchangeCodePrimary =
              primaryEodTickerName.substr(idx+1,primaryEodTickerName.length()-1);
          }

          //If the echange codes don't match then download the primary
          if(std::strcmp(exchangeCode.c_str(),exchangeCodePrimary.c_str())!=0
            && exchangeCode.length() > 0 
            && exchangeCodePrimary.length()>0){

            std::string eodUrlPrimary = eodUrlTemplate;        
            
            StringFunctions::findAndReplaceString(
                eodUrlPrimary,"{YOUR_API_TOKEN}",apiKey);  
            StringFunctions::findAndReplaceString(
                eodUrlPrimary,"{EXCHANGE_CODE}",exchangeCodePrimary);
            StringFunctions::findAndReplaceString(
                eodUrlPrimary,"{TICKER_CODE}",tickerPrimaryCode);

            std::string fileNamePrimary;
            FinancialAnalysisFunctions::createEodFileName(tickerPrimaryCode,
                                        exchangeCodePrimary,fileType,
                                        fileNamePrimary);

            bool filePrimaryExists=false;
            std::string primaryFilePath;
            StringFunctions::createFilePath(outputFolder,fileNamePrimary,
                                              primaryFilePath);            
            if(gapFillPartialDownload == true){
              //Check if the file has been downloaded already.
              //std::string existingPrimaryFilePath = outputFolder;
              //existingPrimaryFilePath.append(fileNamePrimary);

              filePrimaryExists 
                = std::filesystem::exists(primaryFilePath.c_str());
            } 

            if((!filePrimaryExists && gapFillPartialDownload) 
                || !gapFillPartialDownload ){           
              bool successPrimaryDownload = CurlToolkit::downloadFile(
                              eodUrlPrimary,primaryFilePath,fileType,false);  
                 

              if( successPrimaryDownload == false ){
                std::cerr << "Error: CurlToolkit::downloadFile: " 
                          << std::endl;
                std::cerr << '\t' << fileNamePrimary << std::endl;
                std::cerr << '\t' << eodUrlPrimary << std::endl;
              }                          
              if(verbose && successPrimaryDownload == true){
                std::cout << count << ". (PrimaryTicker)" << '\t' 
                          << fileNamePrimary << std::endl;
              }  
            }else{
              if(verbose && filePrimaryExists && gapFillPartialDownload){
                std::cout << count << "." << '\t' << fileNamePrimary 
                          << " Skipping: already downloaded" << std::endl;
              }            
            }
          }
        }

               
      }
      ++count;
    }
    
  }

  //============================================================================

  if(mode==MODE_FETCH_MULTIPLE_EXCHANGE_FILES){
    std::ifstream exchangeListPathStream(exchangeListFileName.c_str());

    using json = nlohmann::ordered_json;
    json exchangeListData = json::parse(exchangeListPathStream);
    int count = 0;
    if(verbose){
      std::cout << std::endl;
      std::cout << "Fetching data on the exchange list ..." << std::endl;
    }

    for(auto& it : exchangeListData){
      bool processEntry=true;
      if(count < firstListEntry && firstListEntry != -1){
        processEntry=false;
      }      
      if(count > lastListEntry && lastListEntry != -1){
        processEntry=false;
      }

      if(processEntry){
        std::string eodUrl = eodUrlTemplate;
        std::string exchangeCode = it["Code"];
        StringFunctions::findAndReplaceString(eodUrl,"{YOUR_API_TOKEN}",apiKey);  
        StringFunctions::findAndReplaceString(eodUrl,"{EXCHANGE_CODE}",exchangeCode);

        std::string exchangeFileName = exchangeCode+fileType;        

        std::string exchangeFilePath=outputFolder;
        exchangeFilePath.append(exchangeFileName);

        bool fileExists=false;

        if(gapFillPartialDownload == true){
          //Check if the file has been downloaded already.
          fileExists = std::filesystem::exists(exchangeFilePath.c_str());
        }

        bool successTickerDownload=false;
        if( (!fileExists && gapFillPartialDownload) || !gapFillPartialDownload){ 
                                  
          successTickerDownload = 
            CurlToolkit::downloadFile(eodUrl,exchangeFilePath,fileType,false);

          if(successTickerDownload == false){
            std::cout << count << "." 
                      << '\t' << exchangeFileName << std::endl 
                      << '\t' << "Error: failed to download" << std::endl
                      << '\t' << eodUrl << std::endl;
          } 
          if(verbose && successTickerDownload == true){
            std::cout << count << "." << '\t' << exchangeFileName << std::endl;
          }         
        
        }
      }      
      ++count;
    }
  }

  //============================================================================
  if(mode == MODE_FETCH_FOREX_FILES_FROM_LIST){
    std::ifstream csvFile(forexListFileName);
    if(csvFile.is_open()){
      std::string line;
      int count = 1;
      while(std::getline(csvFile,line)){
        std::string eodUrl = eodUrlTemplate;
        StringFunctions::findAndReplaceString(eodUrl,"{YOUR_API_TOKEN}",apiKey);  
        StringFunctions::findAndReplaceString(eodUrl,"{FOREX_CODE}",line); 
         
        std::string forexFilePath=outputFolder;
        std::string forexFileName = line+".FOREX"+fileType;
        forexFilePath.append(forexFileName);        

        bool fileExists=false;

        if(gapFillPartialDownload == true){
          //Check if the file has been downloaded already.
          fileExists = std::filesystem::exists(forexFilePath.c_str());
        }

        bool successForexDownload=false;
        if( (!fileExists && gapFillPartialDownload) || !gapFillPartialDownload){ 
                                  
          successForexDownload = 
            CurlToolkit::downloadFile(eodUrl,forexFilePath,fileType,false);

          if(successForexDownload == false){
            std::cout << count << "." 
                      << '\t' << forexFileName << std::endl 
                      << '\t' << "Error: failed to download" << std::endl
                      << '\t' << eodUrl << std::endl;
          } 
          if(verbose && successForexDownload == true){
            std::cout << count << "." << '\t' << forexFileName << std::endl;
          }         
          ++count;
        }        

      }

    }
    
  }

  if(verbose){
    std::cout << "success" << std::endl;
  }

  
  return 0;
}

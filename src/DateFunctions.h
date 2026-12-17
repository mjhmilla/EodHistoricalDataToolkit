//SPDX-FileCopyrightText: 2023 Matthew Millard millard.matthew@gmail.com
//SPDX-License-Identifier: MIT

#ifndef DATE_FUNCTIONS
#define DATE_FUNCTIONS

#include <cmath>
#include <string>
#include <stdlib.h>
#include <algorithm>
#include <sstream>
#include <chrono>

#include "date.h"

const char *DefaultDateFormat = "%Y-%m-%d";


class DateFunctions {

  public:
    static constexpr double DAYS_PER_YEAR = 365.25;

    struct DateSetTTM{
      std::vector< std::string > dates;
      std::vector< double > weights;
      std::vector< double > weightsNormalized;
      std::vector< int > days; 
      bool isQuarterlyData;  
      DateSetTTM():isQuarterlyData(false){
        dates.resize(0);
        weights.resize(0);
        weightsNormalized.resize(0);
        days.resize(0);
      };
      void clear(){
        dates.resize(0);
        weights.resize(0);
        weightsNormalized.resize(0);
        days.resize(0);
      }; 

      void addAnnualData(const std::string &date){
        dates.push_back(date);
        weights.push_back(1.0);
        weightsNormalized.push_back(1.0);
        days.push_back(static_cast<int>(DAYS_PER_YEAR));
        isQuarterlyData=false;
      };

      void normalizeWeights(){
        double daysTotal=0.;
        for(size_t i=0; i<days.size();++i){
          daysTotal += weights[i]*days[i];
        }
        weightsNormalized.resize(0);
        for(size_t i=0; i<weights.size();++i){
          double weightNorm = (weights[i]*static_cast<double>(days[i]))/daysTotal;
          weightsNormalized.push_back(weightNorm);
        }        
      };

      void appendDate(const std::string &date, int dayCount){
        dates.push_back(date);
        days.push_back(dayCount);

        double weight = 0.0;
        if(isQuarterlyData){
          weight =  (0.25 * DateFunctions::DAYS_PER_YEAR) 
                    / static_cast<double>(dayCount);                
        }else{
          weight = (DateFunctions::DAYS_PER_YEAR)
                   / static_cast<double>(dayCount);
        }
        weights.push_back(weight);
        normalizeWeights();        
      };
    };
  //==============================================================================
    static bool isDate(const std::string &dateStr, 
                       const char* format="%Y-%m-%d"){

      if(dateStr.length()==0){
        return false;
      }
                        
      try{
        date::sys_days dateDay;
        std::istringstream dateStrStreamA(dateStr);
        dateStrStreamA.exceptions(std::ios::failbit);
        dateStrStreamA >> date::parse(format,dateDay);
      }catch(std::iostream::failure &e){
        return false;
      }
      return true;      
    }
  //==============================================================================
    static double convertToFractionalYear(const std::string &dateStr,
                                          const char* format="%Y-%m-%d"){
      double date = std::nan("1");

      if(dateStr.size() > 0){
        date::year_month_day dateYmd;
        date::sys_days dateDay, dateDayFirstOfYear, dateDayLastOfYear;

        std::istringstream dateStrStreamA(dateStr);
        dateStrStreamA.exceptions(std::ios::failbit);
        dateStrStreamA >> date::parse(format,dateDay);

        std::istringstream dateStrStreamB(dateStr);
        dateStrStreamB.exceptions(std::ios::failbit);
        dateStrStreamB >> date::parse(format,dateYmd);

        int year = int(dateYmd.year());
        std::string dateStrFirstOfYear(dateStr.substr(0,4));
        dateStrFirstOfYear.append("-01-01");

        std::istringstream dateStrStreamC(dateStrFirstOfYear);
        dateStrStreamC.exceptions(std::ios::failbit);      
        dateStrStreamC >> date::parse(format,dateDayFirstOfYear);

        std::string dateStrLastOfYear(dateStr.substr(0,4));
        dateStrLastOfYear.append("-12-31");

        std::istringstream dateStrStreamD(dateStrLastOfYear);
        dateStrStreamD.exceptions(std::ios::failbit);      
        dateStrStreamD >> date::parse(format,dateDayLastOfYear);

        //Adding 1 here because Jan 1 otherwise doesn't count as a day.
        
        double daysInYear = 
          double((dateDayLastOfYear-dateDayFirstOfYear).count())
          + 1.0;

        //Here 31-12-2025 will be 364 days from 01-01-2025 and the 
        //fraction will be 364/365=0.9973 of a year. This is consistent 
        //with https://www.epochcounter.com
          date = double(year) 
            + double( (dateDay-dateDayFirstOfYear).count() )/daysInYear;
      }

      return date;
    };
    //==========================================================================
    static double getTodaysDate(){

      auto date = date::floor<date::days>(std::chrono::system_clock::now());  
      auto ymd = date::year_month_day{date};
            
      std::stringstream ss;
      ss << ymd;
      std::string dateStr(ss.str());
      return convertToFractionalYear(dateStr);

    }
    //==========================================================================
    static void getTodaysDate(std::string &todaysDateUpd){

      auto date = date::floor<date::days>(std::chrono::system_clock::now());  
      auto ymd = date::year_month_day{date};
            
      std::stringstream ss;
      ss << ymd;
      todaysDateUpd = ss.str();

    }
    //==========================================================================
    static void getYesterdaysDate(std::string &yesterdayDateUpd){

      auto date = date::floor<date::days>(std::chrono::system_clock::now());  
      auto ymd = date::year_month_day{date-date::days(1)};
            
      std::stringstream ss;
      ss << ymd;
      yesterdayDateUpd = ss.str();

    }
    //==========================================================================
    static int getIndexClosestToDate(
                  const std::string &date, 
                  const std::vector< std::string > &dateSet){

      double dateNum = convertToFractionalYear(date);
      double dateErrorBest = std::fabs(dateNum
                                     -convertToFractionalYear(dateSet[0]));
      int indexBest=0;
      
      for(int i=1; i<dateSet.size();++i){
        double dateError = std::fabs(dateNum-convertToFractionalYear(dateSet[i]));
        if(dateError<dateErrorBest){
          indexBest=i;    
        }
      }
      return indexBest;
    };
    //==========================================================================
    static int getIndexClosestToDate(
                  double dateNumerical, 
                  const std::vector< double > &dateSetNumerical){


      int indexBest=-1;
      
      if(dateSetNumerical.size() > 0){
        indexBest=0;
        double dateErrorBest = std::fabs(dateNumerical-dateSetNumerical[0]);
        for(int i=1; i<dateSetNumerical.size();++i){
          double dateError = std::fabs(dateNumerical-dateSetNumerical[i]);
          if(dateError<dateErrorBest){
            indexBest=i;
            dateErrorBest=dateError;   
          }
        }
      }
      return indexBest;
    };
    //==========================================================================
    static int calcDifferenceInDaysBetweenTwoDates(const std::string &dateA,
                                            const char* dateAFormat,
                                            const std::string &dateB,
                                            const char* dateBFormat){

      std::istringstream dateStream(dateA);
      dateStream.exceptions(std::ios::failbit);
      date::sys_days daysA;
      dateStream >> date::parse(dateAFormat,daysA);

      dateStream.clear();
      dateStream.str(dateB);
      date::sys_days daysB;
      dateStream >> date::parse(dateBFormat,daysB);

      int daysDifference = (daysA-daysB).count();

      return daysDifference;

    };

    //std::vector<std::string> &dateSetTTMUpd,
    //std::vector<double> &weightTTMUpd,
    //============================================================================
    static bool extractTTM( int indexA,
                            const std::vector<std::string> &dateSet,
                            const char* dateFormat, 
                            DateSetTTM &dateSetTTMUpd,
                            int maximumTTMDateSetErrorInDays,
                            bool quaterlyTTM){

      if(indexA >= dateSet.size() || indexA < 0 || dateSet.size()==0){
        return false;
      }

      dateSetTTMUpd.clear();
      dateSetTTMUpd.isQuarterlyData = quaterlyTTM;

      if(!quaterlyTTM){
        dateSetTTMUpd.addAnnualData(dateSet[indexA]);
        return true;
      }
        
      int indexB = indexA;

      std::istringstream dateStream(dateSet[indexA]);
      dateStream.exceptions(std::ios::failbit);
      date::sys_days daysA;
      dateStream >> date::parse(dateFormat,daysA);

      //int indexPrevious = indexA;
      date::sys_days daysPrevious = daysA;
      int count = 0;
      bool flagDateSetFilled = false;

      int daysInAYear = static_cast<int>(DAYS_PER_YEAR);
      int daysInterval = 0;

      //If we know the next reporting date, then set the number of days
      //that the data in indexA applies to.
      if(indexA > 0){
        int indexC = indexA-1;
        dateStream.clear();
        dateStream.str(dateSet[indexC]);
        dateStream.exceptions(std::ios::failbit);
        date::sys_days daysC;
        dateStream >> date::parse(dateFormat,daysC);
        daysInterval = (daysC-daysA).count();            
      }
      dateSetTTMUpd.days.push_back(daysInterval);    

      //Store the previous valid date
      dateSetTTMUpd.dates.push_back(dateSet[indexA]);


      while((indexB+1) < dateSet.size() 
              && count < daysInAYear){
        
        ++indexB;

        //Get the current date's day count
        dateStream.clear();
        dateStream.str(dateSet[indexB]);
        dateStream.exceptions(std::ios::failbit);
        date::sys_days daysB;
        dateStream >> date::parse(dateFormat,daysB);

        //Evaluate the time spanned with the current date
        daysInterval      = (daysPrevious-daysB).count();    
        count             = (daysA-daysB).count() + dateSetTTMUpd.days[0];
              
        if(daysInterval < 0){
          std::cerr << "Error: dates should be in reverse chronological order"
                    << std::endl;
          std::abort();                    
        }

        dateSetTTMUpd.dates.push_back(dateSet[indexB]);
        dateSetTTMUpd.days.push_back(daysInterval);

        daysPrevious = daysB;
      }

      if(count ==0 ){
        return false;
      }

      //If we are starting from the first entry, we don't actually 
      //know how long its reporting period is. Estimate the pre
      if(indexA == 0){        
        std::vector< int > daysTTMSort;
        for(size_t i=1; i<dateSetTTMUpd.days.size();++i){
          daysTTMSort.push_back(dateSetTTMUpd.days[i]);
        }
        std::sort(daysTTMSort.begin(),daysTTMSort.end());
        double indexMedianDbl = 
          std::round(static_cast<double>(daysTTMSort.size())*0.5);
        int indexMedian = std::max(0, (static_cast<int>(indexMedianDbl)-1) );      
        dateSetTTMUpd.days[0] = daysTTMSort[indexMedian];
      }

      //
      // Set the weights associated with each entry
      //
      double weight = 1.0;       
      double weightLowerThreshold = 
          (static_cast<double>(maximumTTMDateSetErrorInDays) / daysInAYear);
      double weightUpperThreshold = 1.0 - weightLowerThreshold;
      
      int countPrevious = 0;      
      bool isYearReached = false;
      std::vector< bool > eraseElement;

      count = 0;
      double countWeighted = 0.0;
      for(size_t i=0; i < dateSetTTMUpd.days.size(); ++i){
        count += dateSetTTMUpd.days[i];
        if(count < daysInAYear){
          weight = 1.0;
        }else{
          int remainder = daysInAYear-countPrevious;
          if(remainder <= 0){
            remainder=0;
            isYearReached=true;
          }

          weight = static_cast<double>(remainder)
                  /static_cast<double>(dateSetTTMUpd.days[i]);
          
          if(weight > weightUpperThreshold){
            weight = 1.0;
          }
          
        }
        
        
        if(!isYearReached){
          dateSetTTMUpd.weights.push_back(weight);
          countWeighted += weight * static_cast<double>(dateSetTTMUpd.days[i]);
          if(countWeighted >= static_cast<double>(daysInAYear)){
            isYearReached = true;
          }        
        }

        countPrevious = count;
      }

      //Trim excess data
      for(size_t i=0; i<dateSetTTMUpd.weights.size();++i){
        double days = dateSetTTMUpd.weights[i]*dateSetTTMUpd.days[i];
        if(days < maximumTTMDateSetErrorInDays){
          dateSetTTMUpd.weights.erase(dateSetTTMUpd.weights.begin()+i);
          dateSetTTMUpd.days.erase(dateSetTTMUpd.days.begin()+i);
          dateSetTTMUpd.dates.erase(dateSetTTMUpd.dates.begin()+i);
        }
      }

      //Trim excess data
      while(dateSetTTMUpd.dates.size()>dateSetTTMUpd.weights.size()){
        dateSetTTMUpd.dates.pop_back();
        dateSetTTMUpd.days.pop_back();
      }

      double daysTotal = 0.;
      for(size_t i=0; i<dateSetTTMUpd.days.size();++i){
        daysTotal += dateSetTTMUpd.weights[i] 
                    *static_cast<double>(dateSetTTMUpd.days[i]);
      }
      for(size_t i=0; i<dateSetTTMUpd.days.size();++i){
        double weightNormalized = 
          (static_cast<double>(dateSetTTMUpd.days[i])*dateSetTTMUpd.weights[i])
           /static_cast<double>(daysTotal);

        dateSetTTMUpd.weightsNormalized.push_back(
          weightNormalized);
      }


      double weightedDayError = countWeighted
                              - static_cast<double>(daysInAYear);

      //Here a valid TTM date set has at least 1 years worth of 
      //data in it. If companies occassionally have irregularities, there
      //may be more than 1 year's worth of data in the set.
      if( std::abs(weightedDayError) <= maximumTTMDateSetErrorInDays){
        return true;
      }else{
        return false;
      }
      
    };

};

#endif
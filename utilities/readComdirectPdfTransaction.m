function dataSeries = readComdirectPdfTransaction(fullFilePath, settings,verbose)



                 
                 
fid = fopen(fullFilePath);

lineData=fgetl(fid);
fileContents=[];
while( ~feof(fid))
  fileContents=[fileContents;{lineData}];
  lineData=fgetl(fid);  
end
fclose(fid);

dataSeries = cell(1,length(settings.labels));

isMultiTransaction=0;



isBuy=0;
isSell=0;
isForeign=0;

for i=1:1:length(settings.labels)
  
  switch settings.labels{i}
    case 'Date'
      n       = getLineNumberThatContainsKeyword(fileContents,'Geschäftstag');
      idxA    = strfind(fileContents{n},':');
      idxB    = strfind(fileContents{n},'Ausführungsplatz');
      dateStr = fileContents{n}((idxA(1)+1):(idxB(1)-1));
      dateStr = strtrim(dateStr);
      dateStr = strrep(dateStr,'.','/');
      dataSeries{i}=dateStr;
      
    case 'Type'
      n       = getLineNumberThatContainsKeyword(fileContents,'Wertpapierkauf');
      if(n~=-1)
        dataSeries{i}='Buy';
        isBuy=1;
      else 
        n = getLineNumberThatContainsKeyword(fileContents,'Wertpapierverkauf');
        if(n~=-1)
          dataSeries{i}='Sell';
          isSell=1;
        else
          assert(0,'Error: cannot identify if transaction is buy/sell');
        endif
      endif
      here=1;    
    case 'ISIN'
      n       = getLineNumberThatContainsKeyword(fileContents,'WPKNR/ISIN');
      idxA = strfind(fileContents{n},'WPKNR/ISIN')-10;
      assert(strcmp(fileContents{n}(idxA),' ')==1);
      n=n+2;      
      isinStr=  strtrim(fileContents{n}(idxA:end));
      dataSeries{i}=isinStr;
      
    case 'Name'
      n       = getLineNumberThatContainsKeyword(fileContents,'Wertpapier-Bezeichnung');
      m = n + 1;
      
      idxA = strfind(fileContents{n},'Wertpapier-Bezeichnung');
      idxB = strfind(fileContents{n},'WPKNR/ISIN');
      nameStr=strtrim(fileContents{m}(idxA:1:idxB));
      dataSeries{i}=nameStr;
            
    case 'Exchange'
      n       = getLineNumberThatContainsKeyword(fileContents,'Ausführungsplatz');        
      idxA    = strfind(fileContents{n},':');
      idxA    = idxA(2)+1;
      excStr  = strtrim(fileContents{n}(idxA:end));
      dataSeries{i}=excStr;
      
    case 'Currency'
      n       = getLineNumberThatContainsKeyword(fileContents,'Kurswert');        
      
      idxK   = strfind(fileContents{n},'Kurswert');
      idxEnd  = idxK+length('Kurswert')-1;
      
      idxColon = strfind(fileContents{n}(idxK:end),':');
      
      if(strcmp(fileContents{n+1}(idxK),'-')==0 ...
         && isempty(idxColon))
        isMultiTransaction=1;
      endif
      
      currStr='';      
            
      if(isMultiTransaction==1)
        idxT = length(fileContents{n});
        while (strcmp(fileContents{n}(idxT),'-')==0)
          n=n+1;
          idxT = length(fileContents{n});          
        endwhile
        n=n+1;  
        idxT = length(fileContents{n});
        
        while (strcmp(fileContents{n}(idxT),' ')==0)
          idxT=idxT-1;
        endwhile
        while (strcmp(fileContents{n}(idxT),' ')==1)
          idxT=idxT-1;
        endwhile
        idxB = idxT+1;
        while (strcmp(fileContents{n}(idxT),' ')==0)
          idxT=idxT-1;
        endwhile
        idxA = idxT;
        currStr = strtrim(fileContents{n}(idxA:1:idxB));
      
      endif 
      if(isMultiTransaction==0)
        idxA = strfind(fileContents{n},':');
        idxSp = strfind(fileContents{n}(idxA:end),' ');        
        idxB = idxA+idxSp(2);
        idxA=idxA+1;
        
        currStr = strtrim(fileContents{n}( idxA:1:idxB ) );      
      endif      
    

      if(strcmp(currStr,settings.currency)==0)
        isForeign=1;
        n = getLineNumberThatContainsKeyword(fileContents,'Umrechn. zum Dev.');
        idxA= strfind(fileContents{n},':');
        idxB= strfind(fileContents{n}(idxA:1:end),' ');
        idxB = idxA+idxB(2);
        idxA = idxA+1;
        currStr = strtrim(fileContents{n}(idxA:idxB));
      endif
      
      dataSeries{i}=currStr;
      
    case 'Market Value'
      
      n      = getLineNumberThatContainsKeyword(fileContents,'Kurswert');        
      idxKW  = strfind(fileContents{n},'Kurswert');
                      
      if(isMultiTransaction==0 && isForeign==0)
        idxA   = strfind(fileContents{n},':');        
        idxB   = strfind(fileContents{n}(idxA:end),',');
        idxC   = idxB(1)+idxA;
        idxD   = idxC; 
        while strcmp(fileContents{n}(idxC),' ')==0
          idxC=idxC-1;
        endwhile
        while (strcmp(fileContents{n}(idxD),' ')==0 ...
              && idxD < length(fileContents{n}))
          idxD=idxD+1;
        endwhile
        mktVal = strtrim(fileContents{n}(idxC:idxD)); 
        mktVal = formatPrice(mktVal);
        dataSeries{i}=mktVal;        
      endif 
      
      if(isMultiTransaction==1 && isForeign==0)
        idxKW   = strfind(fileContents{n},'Kurswert');
        
        while (strcmp(fileContents{n}(idxKW),'-')==0)
          n=n+1;
        endwhile
        n=n+1;        

        idxA = strfind(fileContents{n}(idxKW:end),',');
        idxB = idxA(1)+idxKW;
        idxC = idxB;
        
        while strcmp(fileContents{n}(idxB),' ')==0
          idxB=idxB-1;
        endwhile
        while (strcmp(fileContents{n}(idxC),' ')==0 ...
              && idxC < length(fileContents{n}))
          idxC=idxC+1;
        endwhile
                
        mktValStr=fileContents{n}(idxB:idxC);
        mktValStr=formatPrice(mktValStr);
        dataSeries{i}=mktValStr;
      endif

      if(isForeign==1)
        n = getLineNumberThatContainsKeyword(fileContents,'Umrechn. zum Dev.');
        idxA= strfind(fileContents{n},',');
        idxA=idxA(end);
        while strcmp(fileContents{n}(idxA),' ')==0
          idxA=idxA-1;
        endwhile
        mktValStr = strtrim(fileContents{n}(idxA:end));
        mktValStr = formatPrice(mktValStr);
        dataSeries{i}=mktValStr;
      endif
      
    case 'Share Count'
      n       = getLineNumberThatContainsKeyword(fileContents,'Nennwert');        
      idxB    = strfind(fileContents{n},'Zum Kurs von');
      idxB    = idxB-1;
      n       = n+1;
      idxStk  = strfind(fileContents{n},'St.');
      idxA    = idxStk+length('St.');
      
      if(isMultiTransaction==1)        
        while (strcmp(fileContents{n}(idxStk),'-')==0)
          n=n+1;
        endwhile
        n=n+1;        
      endif
      
      stkStr  =strtrim(fileContents{n}(idxA:1:idxB));
      dataSeries{i}=stkStr;        
      
      
      
    case 'Share Price'
      
##      n       = getLineNumberThatContainsKeyword(fileContents,'Zum Kurs von');        
##      idxA    = strfind(fileContents{n},'Zum Kurs von');
##      idxCur  = idxA;
##      
##      if(isMultiTransaction==1)
##        while (strcmp(fileContents{n}(idxCur),'-')==0)
##          n=n+1;
##        endwhile
##        n=n+1;        
##      else 
##        n=n+1;
##      endif
##            
##      idxB    = strfind(fileContents{n}(idxA:end),' ');
##      idxC    = idxA+idxB(1);
##      idxD    = strfind(fileContents{n}(idxA:end),',');
##      idxD    = idxA+idxD(1);
##      while (strcmp(fileContents{n}(idxD),' ')==0 ...
##             && idxD < length(fileContents{n}))
##        idxD=idxD+1;
##      endwhile
##      priceStr = fileContents{n}(idxC:1:idxD);
##      priceStr=formatPrice(priceStr);
      mktVal = str2double(dataSeries{settings.idxMarketValue});
      shareCount=str2double(dataSeries{settings.idxShareCount});
      priceVal=mktVal/shareCount;
      dataSeries{i}=sprintf('%1.2f',priceVal);         
      
      
      
    case 'Purchase Price'
      
      priceStr='';
      
      if(isBuy==1)
        idxA=0;      
        keyPhrase = 'Zu Ihren Lasten vor Steuern';
        n    = getLineNumberThatContainsKeyword(fileContents,keyPhrase);
        idxA = strfind(fileContents{n},keyPhrase);
        n=n+1;
        idxB = strfind(fileContents{n}(idxA:end),',');
        idxC=idxA+idxB;
        while( strcmp(fileContents{n}(idxC),' ')==0)
          idxC=idxC-1;
        endwhile
        priceStr = strtrim(fileContents{n}(idxC:end));
        priceStr = strrep(priceStr,'-','');
        priceStr = formatPrice(priceStr);        
      
      endif
      dataSeries{i}=priceStr;
      
    case 'Purchase Fees'
      feeStr='';
      if(isBuy==1)
        keyPhrase = 'Zu Ihren Lasten vor Steuern';
        totalStr = dataSeries{settings.idxPurchasePrice};
        totalVal = str2double(totalStr);
        mktValStr = dataSeries{settings.idxMarketValue};
        mktVal = str2double(mktValStr);
        fee=(totalVal-mktVal);
        feeStr = sprintf('%1.2f',fee);
      endif 
   
      dataSeries{i}=feeStr;
          
    case 'Sale Price'

      priceStr='';
      if(isSell==1)
        priceStr = dataSeries{settings.idxMarketValue};
      end  
    
      dataSeries{i}=priceStr;  
  
    case 'Sale Fees'

      feeStr='';
      
      if(isSell==1)
        idxA=0;      
        keyPhrase = 'Zu Ihren Gunsten vor Steuern';
        n    = getLineNumberThatContainsKeyword(fileContents,keyPhrase);
        idxA = strfind(fileContents{n},keyPhrase);
        n=n+1;
        idxB = strfind(fileContents{n}(idxA:end),',');
        idxC=idxA+idxB;
        while( strcmp(fileContents{n}(idxC),' ')==0)
          idxC=idxC-1;
        endwhile
        incomeAfterFeesStr = strtrim(fileContents{n}(idxC:end));
        incomeAfterFeesStr = formatPrice(incomeAfterFeesStr);              
        incomeAfterFees=str2double(incomeAfterFeesStr);
        incomeBeforeFees = str2double(dataSeries{settings.idxSalePrice});
        feeVal = incomeBeforeFees-incomeAfterFees;
        feeStr = sprintf('%1.2f',feeVal);
      endif
      dataSeries{i}=feeStr;    
      
    case 'Sale Taxes'
      
      taxStr='';
      
      if(isSell==1)
        n    = getLineNumberThatContainsKeyword(fileContents,'abgeführte Steuern');
        n=n+2;
        taxStr = strtrim(fileContents{n});
        taxStr = strrep(taxStr,'-','');  
        taxStr = formatPrice(taxStr);     
        taxVal = str2double(taxStr);
        if(taxVal < 0.01)
          dataSeries{i}='0.00';          
        end
      endif 
      dataSeries{i}=taxStr;

    case 'Net Income'
      
      netIncomeStr='';
      
      if(isSell==1)
        n    = getLineNumberThatContainsKeyword(fileContents,'Zu Ihren Gunsten nach Steuern:');
        idxA = strfind(fileContents{n},',');
        while( strcmp(fileContents{n}(idxA),' ')==0)
          idxA=idxA-1;
        endwhile
        netIncomeStr = strtrim(fileContents{n}(idxA:end));
        netIncomeStr = formatPrice(netIncomeStr);
      endif      
      dataSeries{i}=netIncomeStr;              

     
     
    otherwise
    assert(0,'Error: unrecognized label');
  endswitch
      
endfor



endfunction
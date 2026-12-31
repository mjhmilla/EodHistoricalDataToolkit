function dataSeries = readComdirectPdfTransaction(fullFilePath, settings,verbose)


%settings.labels={'Date',...
%                 'Type',...
%                 'ISIN',...
%                   'Name',...
%                   'Exchange',...
%                   'Number',...
%                   'Price',...
%                 'Currency',...
%                 'Market Value',...
%                 'Service Fees',...
%                 'Taxes'};
                 
                 
fid = fopen(fullFilePath);

lineData=fgetl(fid);
fileContents=[];
while( ~feof(fid))
  fileContents=[fileContents;{lineData}];
  lineData=fgetl(fid);  
end
fclose(fid);

dataSeries = cell(length(settings.labels),1);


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
      else 
        n = getLineNumberThatContainsKeyword(fileContents,'Wertpapierverkauf');
        if(n~=-1)
          dataSeries{i}='Sell';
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
      
    case 'Number'
      n       = getLineNumberThatContainsKeyword(fileContents,'Nennwert');        
      idxB    = strfind(fileContents{n},'Zum Kurs von');
      idxB    = idxB-1;
      n       =n+1;
      idxA    =strfind(fileContents{n},'St.')+length('St.');
      stkStr  =strtrim(fileContents{n}(idxA:1:idxB));
      dataSeries{i}=stkStr;
      
    case 'Price'
      n       = getLineNumberThatContainsKeyword(fileContents,'Zum Kurs von');        
      idxA    = strfind(fileContents{n},'Zum Kurs von');
      n=n+1;
      idxB    = strfind(fileContents{n}(idxA:end),' ');
      idxC    = idxA+idxB(1);
      priceStr = strtrim(fileContents{n}(idxC:end));
      priceStr=strrep(priceStr,',','.');
      dataSeries{i}=priceStr;            
    case 'Currency'
      n       = getLineNumberThatContainsKeyword(fileContents,'Zum Kurs von');        
      idxA    = strfind(fileContents{n},'Zum Kurs von');
      n=n+1;
      idxB    = strfind(fileContents{n}(idxA:end),' ');
      idxC    = idxA+idxB(1)-1;
      currStr = strtrim(fileContents{n}(idxA:1:idxC));
      dataSeries{i}=currStr;
    case 'Market Value'
      
      n      = getLineNumberThatContainsKeyword(fileContents,'Kurswert');        
      idxA   = strfind(fileContents{n},':');
      if(~isempty(idxA))
        idxB   = strfind(fileContents{n}(idxA:end),' ');
        idxB   = idxA + idxB(2);
        mktVal = strtrim(fileContents{n}(idxB:end));      
        mktVal = strrep(mktVal,'.','');      
        mktVal = strrep(mktVal,',','.');
        dataSeries{i}=mktVal;        
      else
        %There are multiple orders recorded in this single message.
        idxEnd   = strfind(fileContents{n},'Kurswert')+length('Kurswert');
        idxEnd   = min(idxEnd, length(fileContents{n}));
        n=n+1;
        mktValTotal = 0.;
        while (strcmp(fileContents{n}(idxEnd),'-')==0 && n < length(fileContents))
          idxA=idxEnd;
          while(strcmp(fileContents{n}(idxA),' ')==0 && idxA > 1)
            idxA=idxA-1;
          endwhile
          assert(idxA ~= 0,'Error: parsing multiple market value transactions');
          mktValStr=fileContents{n}(idxA:end);
          mktValStr=strrep(mktValStr,'.','');
          mktValStr=strrep(mktValStr,',','.');
          mktVal=str2double(mktValStr);
          mktValTotal=mktValTotal+mktVal;          
          n=n+1;
        endwhile
        assert(n < length(fileContents),'Error: parsing multiple market value transactions');
        
        mktValStr= sprintf('%1.2f',mktValTotal);
        dataSeries{i}=mktValStr;
      endif


      
    case 'Service Fees'
      found=0;
      feeSign=1;
      idxA=0;
      keyPhrase='';
      if(strcmp(dataSeries{settings.idxType},'Buy'))
        keyPhrase = 'Zu Ihren Lasten vor Steuern';
        feeSign   = 1;
        found     = 1;
      end 
      if(strcmp(dataSeries{settings.idxType},'Sell'))
        keyPhrase = 'Zu Ihren Gunsten vor Steuern';
        feeSign   = -1;
        found     =  1;
      end 
      if(found==1)      
        n    = getLineNumberThatContainsKeyword(fileContents,keyPhrase);
        idxA = strfind(fileContents{n},keyPhrase);
        n=n+1;
        idxB = strfind(fileContents{n}(idxA:end),',');
        idxC=idxA+idxB;
        while( strcmp(fileContents{n}(idxC),' ')==0)
          idxC=idxC-1;
        endwhile
        totalStr = strtrim(fileContents{n}(idxC:end));
        totalStr = strrep(totalStr,'-','');
        totalStr = strrep(totalStr,'.','');        
        totalStr = strrep(totalStr,',','.');
        mktVal   = str2double(dataSeries{settings.idxMarketValue});
        totalVal = str2double(totalStr);
        serviceFee=(totalVal-mktVal)*feeSign;
        serviceFeeStr = sprintf('%1.2f',serviceFee);
        dataSeries{i}=['-',serviceFeeStr];
      endif
      

      
      assert(found==1,'Error: transaction type not yet identified');
      
    case 'Taxes'
      
      found=0;
      if(strcmp(dataSeries{settings.idxType},'Buy'))
        dataSeries{i}=sprintf('%1.2f',0.00);
        found=1;
      endif
      if(strcmp(dataSeries{settings.idxType},'Sell'))
        n    = getLineNumberThatContainsKeyword(fileContents,'abgeführte Steuern');
        n=n+2;
        taxStr = strtrim(fileContents{n});
        taxStr = strrep(taxStr,'-','');        
        taxStr = strrep(taxStr,'.','');
        taxStr = strrep(taxStr,',','.');
        taxVal = str2double(taxStr);
        if(taxVal > 0.01)
          dataSeries{i}=['-',taxStr];        
        else
          dataSeries{i}='0.00';          
        end
        found=1;
      endif      

     assert(found==1,'Error: transaction type not yet identified');

    case 'Income'
      found=0;
      if(strcmp(dataSeries{settings.idxType},'Buy'))
        dataSeries{i}=sprintf('%1.2f',0.00);      
        found=1;
      endif
      if(strcmp(dataSeries{settings.idxType},'Sell'))
        n    = getLineNumberThatContainsKeyword(fileContents,'Zu Ihren Gunsten nach Steuern:');
        idxA = strfind(fileContents{n},',');
        while( strcmp(fileContents{n}(idxA),' ')==0)
          idxA=idxA-1;
        endwhile
        pftStr = strtrim(fileContents{n}(idxA:end));
        pftStr = strrep(pftStr,'.','');
        pftStr = strrep(pftStr,',','.');
        dataSeries{i}=pftStr;              
        found=1;
      endif      

     assert(found==1,'Error: transaction type not yet identified');
     
     
    otherwise
    assert(0,'Error: unrecognized label');
  endswitch
      
endfor



endfunction
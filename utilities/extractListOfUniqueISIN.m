function isinSet = extractListOfUniqueISIN(dataSet,settings,verbose)
%%
% Build a table with transactions grouped by ISIN-Currency and sorted by date
%%
isinSet=[];


##settings.idxDate          = 1;
##settings.idxType          = 2;
##settings.idxIsin          = 3;
##settings.idxName          = 4;
##settings.idxExchange      = 5;
##settings.idxCurrency        = 6;
##settings.idxMarketValue     = 7;
##settings.idxShareCount      = 8;
##settings.idxSharePrice      = 9;
##settings.idxPurchasePrice = 10;
##settings.idxPurchaseFees  = 11;
##settings.idxSalePrice     = 12;
##settings.idxSaleFees      = 13;
##settings.idxSaleTaxes       = 14;
##settings.idxNetIncome       = 15;

if(~isempty(dataSet))
  if(size(dataSet,1)>0)
    
    isinSet     = cell(size(dataSet,1),1);
    dateSet     = cell(size(dataSet,1),1);
    dateSetNum  = zeros(size(dataSet,1),1);
    idxGroup = 0;

    if(verbose==1)
      fprintf('\n----------------------------------------\n');
      fprintf('extractListOfUniqueISIN\n');
    end

    for i=1:1:size(dataSet,1)
            
      idStr = dataSet{i,settings.idxIsin};
      isFound=0;
      idxFound=0;
      if(idxGroup > 0)
        for j=1:1:idxGroup
          if(strcmp(isinSet{j},idStr)==1)
            isFound=1;
            idxFound=j;
          endif
        endfor
        if(isFound==0)
          idxGroup=idxGroup+1;
          isinSet{idxGroup}=idStr;
          dateSet{idxGroup}=dataSet{i,settings.idxDate};
          dateSetNum(idxGroup,1)=...
            datenum(dataSet{i,settings.idxDate},settings.dateFormat);
        else
          dateB = datenum(dateSet{idxFound},settings.dateFormat);
          dateA = datenum(dataSet{i,settings.idxDate},settings.dateFormat);
          if(dateA>dateB)
            dateSet{idxFound}=dataSet{i,settings.idxDate};
            dateSetNum(idxFound,1)=...
              datenum(dataSet{i,settings.idxDate},settings.dateFormat);
          end
        endif
      else
        idxGroup=idxGroup+1;
        isinSet{idxGroup}=idStr;
        dateSet{idxGroup}=dataSet{i,settings.idxDate};
        dateSetNum(idxGroup,1)=...
          datenum(dataSet{i,settings.idxDate},settings.dateFormat);
      endif
    endfor

    [s,idxSorted]=sort(-dateSetNum(1:1:idxGroup));

    isinSet=isinSet(idxSorted);
    dateSet=dateSet(idxSorted);

    if(verbose==1)
      for i=1:1:idxGroup
        fprintf('\t%s\t%s\n',isinSet{i},dateSet{i});
      endfor
    end  
  end
end
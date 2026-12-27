clc;
close all;
clear all;

settings.docType        = 'comdirect-email';
settings.extension      =   '.eml';

settings.tags = {'Date:';...
                 'Orderart:';...
                 'ISIN/WKN:';...
                 'Bezeichnung: ';...
                 'Handelsplatz:';...
                 'St=FCck/Nominale:';...
                 'Ausf=FChrungskurs:'};
settings.labels={'Date',...
                 'Type',...
                 'ISIN',...
                 'Name',...
                 'Exchange',...
                 'Number',...
                 'Price',...
                 'Currency'};
settings.dateFormat='dd/mm/yyyy';
settings.idxDate        = 1;
settings.idxType        = 2;
settings.idxIsin        = 3;
settings.idxName        = 4;
settings.idxExchange    = 5;
settings.idxShareCount  = 6;
settings.idxSharePrice  = 7;
settings.idxCurrency    = 8;


verbose=1;

rootDir=getRootProjectDirectory();
projectFolders=getProjectFolders(rootDir);
addpath(rootDir);

emailRecordFolder=fullfile(projectFolders.data,'emailRecords');
emailTradeFiles = dir(emailRecordFolder);

fidTable=fopen(fullfile(emailRecordFolder,'table.csv'),'wt');


fileCount=0;

%%
% Count the number of transactions
%%
nTransactions=0;
for i=1:1:length(emailTradeFiles)
  isExtensionValid=0;
  if(length(emailTradeFiles(i).name) > length(settings.extension))
    lext=length(settings.extension)-1;
    if(strcmp(emailTradeFiles(i).name(end-lext:end),settings.extension)==1)
      nTransactions=nTransactions+1;
    endif
  endif
end
fprintf('\n\n%i\tNumber of transactions\n',nTransactions);

transactionRecord(nTransactions)=...
  struct('isin','','name','','date','','type','',...
         'number',0,'price',0,'currency','');

%%
% Extract the transaction meta-data
%%
if(verbose==1)
  fprintf('Extracting transaction meta-data\n');
end

nCount=0;
for i=1:1:length(emailTradeFiles)

  isExtensionValid=0;
  if(length(emailTradeFiles(i).name) > length(settings.extension))
    lext=length(settings.extension)-1;
    if(strcmp(emailTradeFiles(i).name(end-lext:end),settings.extension)==1)
      isExtensionValid=1;
    endif
  endif

  if(isExtensionValid==1)
    fileCount=fileCount+1;
    fprintf('%i. %s\n',fileCount,emailTradeFiles(i).name);

    filePath = fullfile(emailRecordFolder,emailTradeFiles(i).name);

    if(strcmp(settings.docType,'comdirect-email')==1)
      dataSeries = readComdirectEmailTransaction(filePath, settings,verbose);
    else
      assert(0,'Error: unrecognized doc type');
    endif
    nCount=nCount+1;
    transactionRecord(nCount).isin     = dataSeries{settings.idxIsin};
    transactionRecord(nCount).name     = dataSeries{settings.idxName};
    transactionRecord(nCount).date     = dataSeries{settings.idxDate};
    transactionRecord(nCount).type     = dataSeries{settings.idxType};
    transactionRecord(nCount).number   = dataSeries{settings.idxShareCount};
    transactionRecord(nCount).price    = dataSeries{settings.idxSharePrice};
    transactionRecord(nCount).currency = dataSeries{settings.idxCurrency};
  endif
endfor

%%
% Build a table with transactions grouped by ISIN-Currency and sorted by date
%%
if(length(transactionRecord)>0)
  transactionGroup    = cell(nTransactions,1);
  lastTransactionDate = cell(nTransactions,1);
  lastTransactionDateNum=zeros(nTransactions,1);
  idxGroup = 0;

  if(verbose==1)
    fprintf('\n\nGrouping transactions by ISIN-Currency\n');
  end

  for i=1:1:length(transactionRecord)
    idStr = [transactionRecord(i).isin,'-',transactionRecord(i).currency];
    isFound=0;
    idxFound=0;
    if(idxGroup > 0)
      for j=1:1:idxGroup
        if(strcmp(transactionGroup{j},idStr)==1)
          isFound=1;
          idxFound=j;
        endif
      endfor
      if(isFound==0)
        idxGroup=idxGroup+1;
        transactionGroup{idxGroup}=idStr;
        lastTransactionDate{idxGroup}=transactionRecord(i).date;
        lastTransactionDateNum(idxGroup,1)=...
          datenum(transactionRecord(i).date,settings.dateFormat);
      else
        dateB = datenum(lastTransactionDate{idxFound},settings.dateFormat);
        dateA = datenum(transactionRecord(i).date,settings.dateFormat);
        if(dateA>dateB)
          lastTransactionDate{idxFound}=transactionRecord(i).date;
          lastTransactionDateNum(idxFound,1)=...
            datenum(transactionRecord(i).date,settings.dateFormat);
        end

      endif
    else
      idxGroup=idxGroup+1;
      transactionGroup{idxGroup}=idStr;
      lastTransactionDate{idxGroup}=transactionRecord(i).date;
      lastTransactionDateNum(idxGroup,1)=...
        datenum(transactionRecord(i).date,settings.dateFormat);

    endif
  endfor

  [s,idxSorted]=sort(-lastTransactionDateNum(1:1:idxGroup));

  transactionGroup=transactionGroup(idxSorted);
  lastTransactionDate=lastTransactionDate(idxSorted);

  if(verbose==1)
    for i=1:1:idxGroup
      fprintf('\t%s\t%s\n',transactionGroup{i},lastTransactionDate{i});
    endfor
  end

  if(verbose==1)
    fprintf('\n\nBuilding a table for each group\n');
  end

  plTotal=0;
  spentTotal=0;
  for i=1:1:length(transactionGroup)

    %Count the number of entries
    entrySeries=[];
    dateSeries=[];
    for j=1:1:length(transactionRecord)
      idStr = [transactionRecord(j).isin,'-',transactionRecord(j).currency];
      if(strcmp(transactionGroup{i},idStr)==1)
        entrySeries=[entrySeries;j];
        dateSeries =[dateSeries;datenum(transactionRecord(j).date,settings.dateFormat)];
      end
    endfor

    %Sort these by date
    [sDate,idxDate]=sort(dateSeries);
    entrySeries=entrySeries(idxDate);

    %Generate the table
    fprintf('%s\n',transactionRecord(entrySeries(1)).name);
    fprintf('%s\n',transactionRecord(entrySeries(1)).isin);
    fprintf('%-12s%-8s%-8s%-8s%-8s%-12s%-12s%-12s%-8s\n',...
            'Date','Type','No.','Price','Cur.','Spent','Hold.','Avg.P','P/L');

    fprintf(fidTable,'\"%s\"\n',transactionRecord(entrySeries(1)).name);
    fprintf(fidTable,'\"%s\"\n',transactionRecord(entrySeries(1)).isin);
    fprintf(fidTable,'%s,%s,%s,%s,%s,%s,%s,%s,%s\n',...
            'Date','Type','No.','Price','Cur.','Spent','Hold.','Avg.P','P/L');

    holdings=0;
    nShares=0;
    spentSum=0;
    spent=0;
    pl=0;
    plSum=0;

    for idxE=1:1:length(entrySeries)
      j=entrySeries(idxE);
      n = str2double(transactionRecord(j).number);
      p = str2double(transactionRecord(j).price);

      if(strcmp(transactionRecord(j).type,'Buy')==1)
        nShares=nShares+n;
        spent=spent+n*p;
        spentSum=spentSum+spent;
      endif



      if(strcmp(transactionRecord(j).type,'Sell')==1)
        pl=n*p-n*avgPrice;
        plSum=plSum+pl;
        spent = spent*(nShares-n)/nShares;
        nShares=nShares-n;

      endif


      holdings = nShares*p;
      if(nShares > 0)
        avgPrice = spent/nShares;
      end

      j=entrySeries(idxE);
      fprintf('%-12s%-8s%-8s%-8s%-8s%-12s%-12s%-12s%-8s\n',...
        transactionRecord(j).date,...
        transactionRecord(j).type,...
        sprintf('%1.0f',n),...
        sprintf('%1.2f',p),...
        transactionRecord(j).currency,...
        sprintf('%1.2f',spentSum),...
        sprintf('%1.2f',holdings),...
        sprintf('%1.2f',avgPrice),...
        sprintf('%1.2f',pl));

      fprintf(fidTable,'%s,%s,%i,%1.2f,%s,%1.2f,%1.2f,%1.2f,%1.2f\n',...
        transactionRecord(j).date,...
        transactionRecord(j).type,...
        n,...
        p,...
        transactionRecord(j).currency,...
        spentSum,
        holdings,...
        avgPrice,...
        pl);

    endfor

    fprintf('%-12s%-8s%-8s%-8s%-8s%-12s%-12s%-12s%-8s\n',...
      '',...
      'Total:',...
      sprintf('%1.0f',nShares),...
      '',...
      'Total:',...
      sprintf('%1.2f',spentSum),...
      '',...
      'Total:',...
      sprintf('%1.2f',plSum));
    fprintf('\n\n');

    fprintf(fidTable,'%s,%s,%i,%s,%s,%1.2f,%s,%s,%1.2f\n',...
      '',...
      'Total:',...
      nShares,...
      '',...
      'Total:',...
      spentSum,...
      '',...
      'Total:',...
      plSum);
    fprintf(fidTable,'\n\n');


    plTotal=plTotal+plSum;
    spentTotal=spentTotal+spent;
  end

  fprintf('%-12s%-8s%-8s%-8s%-8s%-12s%-12s%-12s%-8s\n',...
    '',...
    '',...
    '',...
    '',...
    'Total',...
    sprintf('%1.2f',spentTotal),...
    '',...
    'Total:',...
    sprintf('%1.2f',plTotal));
  fprintf('\n\n');

  fprintf(fidTable,'%s,%s,%s,%s,%s,%1.2f,%s,%s,%1.2f\n',...
    '',...
    '',...
    '',...
    '',...
    'Total:',...
    spentTotal,...
    '',...
    'Total:',...
    plTotal);
  fprintf(fidTable,'\n\n');

endif

fclose(fidTable);


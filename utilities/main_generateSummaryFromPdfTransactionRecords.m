clc;
close all;
clear all;



subfolders = {'2017','2018','2019','2020','2022','2023','2024','2026'};


settings.docType        = 'comdirect-message';
settings.extension      =   '.pdf';
settings.currency       = 'EUR';

settings.labels={'Date',...
                 'Type',...
                 'ISIN',...
                 'Name',...
                 'Exchange',...
                   'Currency',...                 
                   'Market Value',...                                  
                   'Share Count',...
                   'Share Price',...
                 'Purchase Price',...
                 'Purchase Fees',...  
                 'Sale Price',...               
                 'Sale Fees',...                 
                 'Sale Taxes',...
                 'Net Income'};
                 
settings.abb={'Date',...
             'Type',...
             'ISIN',...
             'Name',...
             'Exc',...
               'Cur',...                 
               'MktVal',...                                  
               'ShCnt',...
               'ShPrc',...
             'PPrc',...
             'PFee',...  
             'SPrc',...               
             'SFee',...                 
             'STax',...
             'NetInc'};                 

                 
settings.dateFormat='dd/mm/yyyy';

settings.idxDate          = 1;
settings.idxType          = 2;
settings.idxIsin          = 3;
settings.idxName          = 4;
settings.idxExchange      = 5;
settings.idxCurrency        = 6;
settings.idxMarketValue     = 7;
settings.idxShareCount      = 8;
settings.idxSharePrice      = 9;
settings.idxPurchasePrice = 10;
settings.idxPurchaseFees  = 11;
settings.idxSalePrice     = 12;
settings.idxSaleFees      = 13;
settings.idxSaleTaxes       = 14;
settings.idxNetIncome       = 15;


verbose=1;

rootDir=getRootProjectDirectory();
projectFolders=getProjectFolders(rootDir);
addpath(rootDir);

emailRecordFolder=fullfile(projectFolders.data,'pdfRecords');
emailTradeFiles  = [];

for i=1:1:length(subfolders)

  emailTradeSubfolderFiles = dir(fullfile(emailRecordFolder,subfolders{i}));
  emailTradeFiles = [emailTradeFiles;emailTradeSubfolderFiles];

end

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
         'number',0,'price',0,'currency','',...
         'marketValue',0,'fees',0,'taxes',0,'income',0);

%%
% Extract the transaction meta-data
%%
if(verbose==1)
  fprintf('Extracting transaction meta-data\n');
end

nCount=0;
dataSet=[];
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
    
    idxA=max(1,length(emailTradeFiles(i).name)-10);
    idxB = length(emailTradeFiles(i).name);
    idxC = strfind(emailTradeFiles(i).folder,filesep);
    
    fprintf('%i. %s\t%s\t(%i)\n',fileCount,...
                           emailTradeFiles(i).folder(idxC(end):end),...
                           emailTradeFiles(i).name(idxA:idxB),...
                           i);

    pdfFilePath = fullfile(emailTradeFiles(i).folder,emailTradeFiles(i).name);

    if(fileCount==84)
      here=1;
    endif    
    idStr = sprintf('%i',nCount);
    while length(idStr) < 3
      idStr = ['0',idStr];
    endwhile

    txtFileName=emailTradeFiles(i).name;
    txtFileName=strrep(txtFileName,'(','_');
    txtFileName=strrep(txtFileName,')','_');
    txtFileName=strrep(txtFileName,'.','_');

    txtFilePath = fullfile(emailTradeFiles(i).folder,txtFileName);

    cmd = sprintf('/usr/bin/pdftotext  -layout "%s" "%s"',pdfFilePath, txtFilePath);
    %fprintf('%s\n',cmd);
    [status,txt] = system(cmd);
    if(status~=0)
      fprintf('\t Error: pdftotext failed\n\t%s\n\t%s\n\n',...
               emailTradeFiles(i).name,...
               txtFileName);
    end


    if(strcmp(settings.docType,'comdirect-message')==1)
      dataSeries = readComdirectPdfTransaction(txtFilePath,settings,verbose);
      here=1;
    else
      assert(0,'Error: unrecognized doc type');
    endif
    
    nCount=nCount+1;
    dataSet = [dataSet;dataSeries];

  endif
endfor

for i=1:1:size(dataSet,1)    
  if(i==1)
    labelStr = '   .';
    for j=1:1:length(settings.abb)
      i0=1;
      i1=min(length(settings.abb{j}),8);
      entryStr =settings.abb{j}(i0:1:i1);
      while length(entryStr)<8
        entryStr=[' ',entryStr];
      endwhile
      entryStr = ['  ',entryStr];
      labelStr = [labelStr,entryStr];
    endfor
    fprintf('%s\n',labelStr);
  endif    
  
  nStr = sprintf('%i',i);
  while(length(nStr)<3)      
    nStr=[' ',nStr];
  endwhile
  dispStr= [nStr,'. '];
  for j=1:1:length(settings.abb)
    entryStr = dataSet{i,j};
    if(length(entryStr)>8)
      entryStr=entryStr(1:8);
    endif
    while length(entryStr)<8
      entryStr=[' ',entryStr];
    endwhile
    entryStr = [' ',entryStr,' '];      
    dispStr=[dispStr,entryStr];
  endfor
  fprintf('%s\n',dispStr);
endfor

%%
% Build a table with transactions grouped by ISIN-Currency and sorted by date
%%
##if(length(transactionRecord)>0)
##  transactionGroup    = cell(nTransactions,1);
##  lastTransactionDate = cell(nTransactions,1);
##  lastTransactionDateNum=zeros(nTransactions,1);
##  idxGroup = 0;
##
##  if(verbose==1)
##    fprintf('\n\nGrouping transactions by ISIN-Currency\n');
##  end
##
##  for i=1:1:length(transactionRecord)
##    idStr = [transactionRecord(i).isin,'-',transactionRecord(i).currency];
##    isFound=0;
##    idxFound=0;
##    if(idxGroup > 0)
##      for j=1:1:idxGroup
##        if(strcmp(transactionGroup{j},idStr)==1)
##          isFound=1;
##          idxFound=j;
##        endif
##      endfor
##      if(isFound==0)
##        idxGroup=idxGroup+1;
##        transactionGroup{idxGroup}=idStr;
##        lastTransactionDate{idxGroup}=transactionRecord(i).date;
##        lastTransactionDateNum(idxGroup,1)=...
##          datenum(transactionRecord(i).date,settings.dateFormat);
##      else
##        dateB = datenum(lastTransactionDate{idxFound},settings.dateFormat);
##        dateA = datenum(transactionRecord(i).date,settings.dateFormat);
##        if(dateA>dateB)
##          lastTransactionDate{idxFound}=transactionRecord(i).date;
##          lastTransactionDateNum(idxFound,1)=...
##            datenum(transactionRecord(i).date,settings.dateFormat);
##        end
##
##      endif
##    else
##      idxGroup=idxGroup+1;
##      transactionGroup{idxGroup}=idStr;
##      lastTransactionDate{idxGroup}=transactionRecord(i).date;
##      lastTransactionDateNum(idxGroup,1)=...
##        datenum(transactionRecord(i).date,settings.dateFormat);
##
##    endif
##  endfor
##
##  [s,idxSorted]=sort(-lastTransactionDateNum(1:1:idxGroup));
##
##  transactionGroup=transactionGroup(idxSorted);
##  lastTransactionDate=lastTransactionDate(idxSorted);
##
##  if(verbose==1)
##    for i=1:1:idxGroup
##      fprintf('\t%s\t%s\n',transactionGroup{i},lastTransactionDate{i});
##    endfor
##  end
##
##  if(verbose==1)
##    fprintf('\n\nBuilding a table for each group\n');
##  end
##
##  incTotal=0;
##  spentTotal=0;
##  for i=1:1:length(transactionGroup)
##
##    %Count the number of entries
##    entrySeries=[];
##    dateSeries=[];
##    for j=1:1:length(transactionRecord)
##      idStr = [transactionRecord(j).isin,'-',transactionRecord(j).currency];
##      if(strcmp(transactionGroup{i},idStr)==1)
##        entrySeries=[entrySeries;j];
##        dateSeries =[dateSeries;datenum(transactionRecord(j).date,settings.dateFormat)];
##      end
##    endfor
##
##    %Sort these by date
##    [sDate,idxDate]=sort(dateSeries);
##    entrySeries=entrySeries(idxDate);
##
##    %Generate the table
##    fprintf('%s\n',transactionRecord(entrySeries(1)).name);
##    fprintf('%s\n',transactionRecord(entrySeries(1)).isin);
##    fprintf('%-12s%-8s%-8s%-8s%-8s%-12s%-12s%-12s%-8s%-8s%-8s\n',...
##            'Date','Type','No.','Price','Cur.','Spent','Hold.','Avg.P','Fees','Taxes','Inc.');
##
##    fprintf(fidTable,'\"%s\"\n',transactionRecord(entrySeries(1)).name);
##    fprintf(fidTable,'\"%s\"\n',transactionRecord(entrySeries(1)).isin);
##    fprintf(fidTable,'%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n',...
##            'Date','Type','No.','Price','Cur.','Spent','Hold.','Avg.P','Fees','Taxes','Inc.');
##
##    holdings=0;
##    nShares=0;
##    mktValueSum=0;
##    
##    spentSum=0;
##    incomeSum=0;
##    pl=0;
##    plSum=0;
##    incSum=0;
##    flagSell=0;
##
##    for idxE=1:1:length(entrySeries)
##      j=entrySeries(idxE);
##      n     = str2double(transactionRecord(j).number);
##      p     = str2double(transactionRecord(j).price);
##      mktVal= str2double(transactionRecord(j).marketValue);
##      total = str2double(transactionRecord(j).total);
##      fees  = str2double(transactionRecord(j).fees);
##      taxes = str2double(transactionRecord(j).taxes);
##      inc   = str2double(transactionRecord(j).income);
##      incSum=incSum+inc;
##
##      if(strcmp(transactionRecord(j).type,'Buy')==1)
##        nShares=nShares+n;
##        mktValueSum=mktValueSum+mktVal;  
##        spentSum=spentSum-(mktVal+fees+taxes);      
##      endif
##
##      if(strcmp(transactionRecord(j).type,'Sell')==1)
##        pl=n*p-n*avgPrice;
##        plSum=plSum+pl;
##        mktValueSum = mktValueSum*(nShares-n)/nShares;
##        nShares=nShares-n;
##        flagSell=1;
##      endif
##
##      holdings = nShares*p;
##      if(nShares > 0)
##        avgPrice = mktValueSum/nShares;
##      end
##
##      j=entrySeries(idxE);
##      fprintf('%-12s%-8s%-8s%-8s%-8s%-12s%-12s%-12s%-8s%-8s%-8s\n',...
##        transactionRecord(j).date,...
##        transactionRecord(j).type,...
##        sprintf('%1.0f',n),...
##        sprintf('%1.2f',p),...
##        transactionRecord(j).currency,...
##        sprintf('%1.2f',spentSum),...
##        sprintf('%1.2f',holdings),...
##        sprintf('%1.2f',avgPrice),...
##        sprintf('%1.2f',fees),...
##        sprintf('%1.2f',taxes),...
##        sprintf('%1.2f',inc));
##
##      fprintf(fidTable,'%s,%s,%i,%1.2f,%s,%1.2f,%1.2f,%1.2f,%1.2f,%1.2f,%1.2f\n',...
##        transactionRecord(j).date,...
##        transactionRecord(j).type,...
##        n,...
##        p,...
##        transactionRecord(j).currency,...
##        spentSum,
##        holdings,...
##        avgPrice,...
##        fees,...
##        taxes,...
##        inc);
##
##    endfor
##
##    fprintf('%-12s%-8s%-8s%-8s%-8s%-12s%-12s%-12s%-8s%-8s%-8s\n',...
##      '',...
##      'Total:',...
##      sprintf('%1.0f',nShares),...
##      '',...
##      'Total:',...
##      sprintf('%1.2f',spentSum),...
##      '',...
##      '',...
##      '',...      
##      'Total:',...
##      sprintf('%1.2f',incSum));
##    if(flagSell==1)
##      fprintf('%-12s%-8s%-8s%-8s%-8s%-12s%-12s%-12s%-8s%-8s%-8s\n',...
##        '',...
##        '',...
##        '',...
##        '',...
##        '',...
##        '',...
##        '',...
##        '',...
##        '',...      
##        'Profits:',...
##        sprintf('%1.2f',incSum+spentSum));
##        fprintf('\n');
##        
##    end
##
##    fprintf(fidTable,'%s,%s,%i,%s,%s,%s,%s,%s,%s,%s,%1.2f\n',...
##      '',...
##      'Total:',...
##      nShares,...
##      '',...
##      'Total:',...
##      sprintf('%1.2f',spentSum),...
##      '',...
##      '',...
##      '',...      
##      'Total:',...
##      incSum);
##
##    fprintf('\n');    
##    
##    if(flagSell==1)
##      fprintf(fidTable,'%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%1.2f\n',...
##        '',...
##        '',...
##        '',...
##        '',...
##        '',...
##        '',...
##        '',...
##        '',...
##        '',...      
##        'Profits:',...
##        incSum+spentSum);
##      fprintf(fidTable,'\n\n');    
##    end
##
##    if(nShares==0)
##      incTotal=incTotal+incSum;
##      spentTotal=spentTotal+spentSum;
##    endif
##  end
##
##  fprintf('%-12s%-8s%-8s%-8s%-8s%-12s%-12s%-12s%-8s%-8s%-8s\n',...
##    '',...
##    '',...
##    '',...
##    '',...
##    'Total',...
##    sprintf('%1.2f',spentTotal),...
##    '',...
##    '',...
##    '',...    
##    'Total:',...
##    sprintf('%1.2f',incTotal));
##    
##  fprintf('%-12s%-8s%-8s%-8s%-8s%-12s%-12s%-12s%-8s%-8s%-8s\n',...
##    '',...
##    '',...
##    '',...
##    '',...
##    '',...
##    '',...
##    '',...
##    '',...
##    '',...    
##    'Profits:',...
##    sprintf('%1.2f',incTotal+spentTotal));    
##  fprintf('\n\n');
##
##  fprintf(fidTable,'%s,%s,%s,%s,%s,%1.2f,%s,%s,%s,%s,%1.2f\n',...
##    '',...
##    '',...
##    '',...
##    '',...
##    'Total:',...
##    spentTotal,...
##    '',...
##    '',...
##    '',...    
##    'Total:',...
##    incTotal);
##  fprintf(fidTable,'%s,%s,%s,%s,%s,%1.2f,%s,%s,%s,%s,%1.2f\n',...
##    '',...
##    '',...
##    '',...
##    '',...
##    '',...
##    '',...
##    '',...
##    '',...
##    '',...    
##    'Profits:',...
##    incTotal+spentTotal);    
##  fprintf(fidTable,'\n\n');
##
##endif

##fclose(fidTable);


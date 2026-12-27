function dataSeries = readComdirectEmailTransaction(fullFilePath, settings,verbose)

fid = fopen(fullFilePath);

dataSeries = cell(length(settings.tags)+1,1);

monthSeries={'Jan','Feb','Mar',...
             'Apr','May','Jun',...
             'Jul','Aug','Sep',...
             'Oct','Nov','Dec'};

lineData=fgetl(fid);

while( !feof(fid))
  idxDS=0;
  for j=1:1:length(settings.tags)
    idxDS=idxDS+1;
    if(isempty(dataSeries{idxDS}) && ~isempty(strfind(lineData,settings.tags{j})))
      idxKey = strfind(lineData,settings.tags{j});
      assert(length(idxKey)==1,'Error: there is more than one occurance of a key');

      idxA   = idxKey + length(settings.tags{j});
      idxB   = length(lineData);
      txtData=strtrim(lineData(idxA:1:idxB));

      switch (j)
        case settings.idxDate
          idxSpace=strfind(txtData,' ');
          d    = str2num(strtrim(txtData(idxSpace(1):1:idxSpace(2))));
          mstr =         strtrim(txtData(idxSpace(2):1:idxSpace(3)));
          y    = str2num(strtrim(txtData(idxSpace(3):1:idxSpace(4))));

          m=0;
          for k=1:1:length(monthSeries)
            if(strcmp(mstr,monthSeries{k})==1)
              m=k;
            endif
          endfor

          ds = num2str(d);
          ms = num2str(m);
          ys = num2str(y);

          if(length(ds) < 2)
            ds = ['0',ds];
          end
          if(length(ms) < 2)
            ms = ['0',ms];
          end
          assert(length(ys)==4,'Error: year should have 4 characters');

          txtData=sprintf('%s/%s/%s',ds,ms,ys);
          dataSeries(idxDS)=txtData;

          if(verbose==1)
            fprintf('\t%s\t%s\n',settings.labels{idxDS},dataSeries{idxDS});
          endif
        case settings.idxType
          if(strcmp(txtData,'Kauf')==1)
            txtData='Buy';
          endif
          if(strcmp(txtData,'Verkauf')==1)
            txtData='Sell';
          endif
          dataSeries(idxDS)=txtData;
          if(verbose==1)
            fprintf('\t%s\t%s\n',settings.labels{idxDS},dataSeries{idxDS});
          endif

        case settings.idxIsin
          idx=strfind(txtData,'/');
          txtData=txtData(1:1:(idx-1));

          dataSeries(idxDS)=txtData;
          if(verbose==1)
            fprintf('\t%s\t%s\n',settings.labels{idxDS},dataSeries{idxDS});
          endif

        case settings.idxName
          dataSeries(idxDS)=txtData;
          if(verbose==1)
            fprintf('\t%s\t%s\n',settings.labels{idxDS},dataSeries{idxDS});
          endif

        case settings.idxExchange
          dataSeries(idxDS)=txtData;
          if(verbose==1)
            fprintf('\t%s\t%s\n',settings.labels{idxDS},dataSeries{idxDS});
          endif

        case settings.idxShareCount
          idx=strfind(txtData,' ');
          txtData=txtData(1:1:(idx-1));
          idx=strfind(txtData,'.');
          if(~isempty(idx))
            idxSeries=[];
            for k=1:1:length(txtData)
              if(k~=idx)
                idxSeries=[idxSeries,k];
              endif
            endfor
            txtData=txtData(idxSeries);
          endif
          dataSeries(idxDS)=txtData;
          if(verbose==1)
            fprintf('\t%s\t%s\n',settings.labels{idxDS},dataSeries{idxDS});
          endif

        case settings.idxSharePrice


          idx = strfind(txtData,' ');
          ps = strtrim(txtData(1:1:idx));
          cur= strtrim(txtData(idx:1:end));

          ps=strrep(ps,'.','');
          ps=strrep(ps,',','.');

          dataSeries(idxDS)=ps;
          if(verbose==1)
            fprintf('\t%s\t%s\n',settings.labels{idxDS},dataSeries{idxDS});
          endif

          idxDS=idxDS+1;
          dataSeries(idxDS)=cur;
          if(verbose==1)
            fprintf('\t%s\t%s\n',settings.labels{idxDS},dataSeries{idxDS});
          endif


        otherwise
          assert(0,['Error: switch statement cases are not consistent',...
                    ' with the settings indices']);
      endswitch



    endif
  endfor
  lineData=fgetl(fid);
endwhile

fclose(fid);

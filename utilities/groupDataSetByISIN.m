function groupSet = groupDataSetByISIN(dataSet,isinSet,settings,verbose)
  
if(verbose==1)
  fprintf('\n----------------------------------------\n');
  fprintf('groupDataSetByISIN\n');
end  

groupSet(length(isinSet))= struct('data',[]);
          
for i=1:1:length(isinSet)

  indexSet   = [];
  dateSetNum = [];
  for j=1:1:size(dataSet,1)
    if(strcmp(isinSet{i},dataSet{j,settings.idxIsin})==1)
      indexSet=[indexSet,j];
      date = datenum(dataSet{j,settings.idxDate},settings.dateFormat);
      dateSetNum=[dateSetNum,date];
    endif
  endfor  
  [s,idxSorted]=sort(dateSetNum);
  indexSet = indexSet(idxSorted);
  
  groupSet(i).data = cell(length(indexSet),size(dataSet,2));
  for j=1:1:length(indexSet)
    groupSet(i).data(j,:) = dataSet(indexSet(j),:); 
  endfor 
  
  if(verbose==1)
    fprintf('%i.\n',i);  
    fprintf('%s\n',groupSet(i).data{1,settings.idxName});
    fprintf('%s\n',groupSet(i).data{1,settings.idxIsin});
    col = [8,9,7,11,10,12,13,14,15];
    line='';    
    for j=1:1:size(groupSet(i).data,1)
      line='';
      if j==1
        for k=1:1:length(col)
          c=col(1,k);
          w=settings.printWidth(1,c);
          str = settings.abb{c};
          if(length(str) > w)
            str=str(1,1:1:w);
          else
            while length(str) < w
              str=[' ',str];
            endwhile
          endif
          line=[line,' ',str];          
        endfor        
        fprintf('%s\n',line);        
      endif

      line='';      
      for k=1:1:length(col)
        c=col(1,k);
        w=settings.printWidth(1,c);
        str = groupSet(i).data{j,c};
        if(length(str) > w)
          str=str(1,1:1:w);
        else
          while length(str) < w
            str=[' ',str];
          endwhile
        endif
        line=[line,' ',str];
      endfor
      fprintf('%s\n',line);
    endfor    
  endif
endfor
          

  
                                      
                                      
                                      
                                      
                                      
                                      
                                      
                                      
                                      
                                      
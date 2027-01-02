function success = printDataSetToScreen(dataSet,settings,verbose)
  
if(verbose==1)
  fprintf('\n\n----------------------------------------\n');
  fprintf('printDataSetToScreen\n');
end  
for i=1:1:size(dataSet,1)    
  if(i==1)
    labelStr = '   .';
    for j=1:1:length(settings.abb)
      i0=1;
      n=settings.printWidth(j);
      i1=min(length(settings.abb{j}),n);
      entryStr =settings.abb{j}(i0:1:i1);
      while length(entryStr)<n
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
    n=settings.printWidth(j);
    entryStr = dataSet{i,j};
    if(length(entryStr)>n)
      entryStr=entryStr(1:n);
    endif
    while length(entryStr)<n
      entryStr=[' ',entryStr];
    endwhile
    entryStr = [' ',entryStr,' '];      
    dispStr=[dispStr,entryStr];
  endfor
  fprintf('%s\n',dispStr);
endfor  

success=1;
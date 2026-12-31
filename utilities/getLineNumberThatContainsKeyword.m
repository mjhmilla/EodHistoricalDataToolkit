function lineNo = getLineNumberThatContainsKeyword(text,keyword)
 
lineNo=-1; 
i=1;
found=0;
while i < length(text) && found == 0
  idx=strfind(text{i},keyword);
  if( ~isempty(idx))
    found=1;
    lineNo=i;    
  else
    i=i+1;
  endif
endwhile
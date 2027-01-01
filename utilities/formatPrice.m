function priceStr=formatPrice(priceStr)
  
  priceStr=strtrim(priceStr);
  priceStr=strrep(priceStr,'.','');
  priceStr=strrep(priceStr,',','.');
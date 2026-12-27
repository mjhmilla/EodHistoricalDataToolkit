function isAGreater = compareDates(dateA,dateB,dateFormat)

nA = datenum(dateA,dateFormat);
nB = datenumb(dateB,dateFormat);
return (nA > nB);

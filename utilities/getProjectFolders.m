%%
% SPDX-FileCopyrightText: 2023 Matthew Millard <millard.matthew@gmail.com>
%
% SPDX-License-Identifier: MIT
%
%
%%

function projectFolders = getProjectFolders(rootProjectDirectoryFullPath)

currDir = pwd();


cd(rootProjectDirectoryFullPath);
rootDirContents = dir();


flag_rootDirPathValid = 0;
for i=1:1:length(rootDirContents)
    if(strcmp(rootDirContents(i).name,'.rootDirectory') && ...
       rootDirContents(i).isdir == 0)
        flag_rootDirPathValid = 1;
    end
end
cd(currDir);

assert(flag_rootDirPathValid==1, ['Error: the rootProjectDirectoryFullPath ',...
    'does not appear to be the root project directory because it is missing ',...
    'hidden file (.rootDirectory) that marks it as the root project directory.']);

projectFolders.utilities = rootProjectDirectoryFullPath;

idx=strfind(projectFolders.utilities,'\');
if(isempty(idx))
  idx=strfind(projectFolders.utilities,'/');
end

projectFolders.eodHistoricalDataToolkit=projectFolders.utilities(1:(idx(end)));

projectFolders.data = fullfile(projectFolders.eodHistoricalDataToolkit,'data');


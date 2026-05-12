function bess_createRejFile(badepochs,filename)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_createRejFile
%    - function to write bad epochs to a binary file (.rej in BESS format)
% 
% Inputs:
%	badepochs   =   [numerical array] epoch numbers that are to be rejected 
%                   (represents 1s blocks in BESS)
%   filename    =   [string] name of the .rej file to be created
% 
% Outputs:
%   A BESS compatible binary file (".rej") with the specified file name 
% 
% NOTE: file name should be same as the .eeg file to be detected in BESS
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Jun 2017; Arun Sasidharan, ABRL
% 
% Copyright (C) 2017 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
% 
% Permission is hereby granted, free of charge, to any person obtaining a 
% copy of this software and associated documentation files (the "Software"), 
% to deal in the Software without restriction, including without limitation 
% the rights to use, copy, modify, merge, publish, distribute, sublicense, 
% and/or sell copies of the Software, and to permit persons to whom the 
% Software is furnished to do so, subject to the following conditions:
% 
% The above copyright notice and this permission notice shall be included 
% in all copies or substantial portions of the Software.
% 
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS 
% OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, 
% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL 
% THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR 
% OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, 
% ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR 
% OTHER DEALINGS IN THE SOFTWARE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Make sure the path and extension portion are removed from the filename
[~,filename,~] = fileparts(filename);

% Open a binary file in write mode
fid = fopen([filename,'.rej'],'w');

% Write the standard file header using US-ASCII char
fwrite(fid,'Axxonet','char');
fwrite(fid,' ','char',1);% add null with a space
fseek(fid,-1,0);% go back to ignore the space
fwrite(fid,'Marker','char');

% Skip the next 498 characters to complete the allowed 512 limit of the header 
fwrite(fid,' ','char',498);% add null with space
fseek(fid,-1,0);% go back to ignore the space

% Write the number of bad epochs to the 513th value
fwrite(fid,length(badepochs),'uint32');

% Write the indices of the bad epochs
for epoch_no = 1:length(badepochs)
  fwrite(fid,badepochs(epoch_no),'uint32');
end

% Close the binary file
fclose(fid);
 
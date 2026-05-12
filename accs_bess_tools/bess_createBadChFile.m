function bess_createBadChFile(badchan_indx,nbchan,filename)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_createBadChFile
%    - function to write bad channels to a binary file (.badCh in BESS format)
% 
% Inputs:
%	badchan_indx =  [numerical array] channel indices that are bad
%   nbchan 		 =  total number of channels
%   filename     =  [string] name of the .badCh file to be created
% 
% Outputs:
%   A BESS compatible binary file (".badCh") with the specified file name 
% 
% NOTE: file name should be same as the .eeg file to be detected in BESS
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Jun 2019; Arun Sasidharan, ABRL
% 
% Copyright (C) 2019 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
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

% Convert channel indices to logical array
badchan_array = ismember([1:nbchan],badchan_indx);

% Make sure the path and extension portion are removed from the filename
[~,filename,~] = fileparts(filename);

% Open a binary file in write mode
fid = fopen([filename,'.badCh'],'w');

% Write the standard file header using US-ASCII char
fwrite(fid,'Axxonet','char');
	fwrite(fid,' ','char',1);% add null with a space
	fseek(fid,-1,0);% go back to ignore the space
fwrite(fid,'BadChannels','char');
	fwrite(fid,' ','char',1);% add null with a space
	fseek(fid,-1,0);% go back to ignore the space
fwrite(fid,'Version-1.0','char');

% Skip the next 481 characters to complete the allowed 512 limit of the header 
fwrite(fid,' ','char',481);% add null with space
fseek(fid,-1,0);% go back to ignore the space

% Write the number of bad channels to the 513th value
fwrite(fid,length(badchan_array),'uint32');

% Write the indices of the bad channels
for chan_no = 1:length(badchan_array)
  fwrite(fid,badchan_array(chan_no),'uint32');
end

% Close the binary file
fclose(fid);
 
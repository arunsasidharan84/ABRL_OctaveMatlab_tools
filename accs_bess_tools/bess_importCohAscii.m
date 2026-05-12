function [chanpairlist,cohdata,freqbands] = bess_importCohAscii(filename)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_importCohAscii
%   - To import band coherence values exported by BESS
% 
% Usage: [chanpairlist,cohdata,freqbands] = bess_importCohAscii(filename)
% 
% Outputs:
%   chanpairlist  = string array of channel pairs
%   cohdata       = [nchans x nepochs x nfreqs]
%   freqbands     = cell list of frequency bands
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Oct 2018; Arun Sasidharan, ABRL
% 
% Copyright (C) 2018 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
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

%% Read the text file
fileID = fopen(filename,'r');
[filename_header,pos] = textscan(fileID, '%[^\n\r]', 100000, 'ReturnOnError', true);
fclose(fileID);
filename_header = filename_header{:};   

%% Extract data from tabular format
tableindx = find(strncmpi(filename_header,'----------Tabular Format---------------------',45));
table_data = filename_header(tableindx+1:end);
for row_no = 1:length(table_data)
    tempdata = strsplit(table_data{row_no},'\t');
    if row_no == 1
        parameter = cell(length(table_data),length(tempdata));
    end
    parameter(row_no,:) = tempdata;
end
freqbands       = parameter(2:end,1);
chanpairlist    = parameter(1,2:end);
cohdata         = str2double(parameter(2:end,2:end));


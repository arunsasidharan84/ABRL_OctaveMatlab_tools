function [EEGdata,srate,chanlist] = bess_importEEGAscii(filename)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_importEEGAscii
%   - To import EEG data exported as ASCII from BESS's data export
% 
% Usage: [EEGdata,srate,chanlist] = bess_importEEGAscii(filename)
% 
% Outputs:
%   EEGdata  = [nchan x nsamples]
%   srate    = sampling rate
%   chanlist = string array of channel list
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
  
%% Initialize variables.
delimiter = {'\t'};
    
%% Go through the text file to get header info 
fileID = fopen(filename,'r');
headerdata = textscan(fileID, '%s\t%[^\n]', 1,...
    'ReturnOnError', true,'Delimiter', delimiter);
fclose(fileID);

%% Get channel list from header
headerdata  = headerdata{2};
headerinfo  = strsplit(headerdata{1},'\t');
chanlist    = headerinfo;
nchan       = length(chanlist);

%% Generate format based on number of channels
formatSpec = '%f';
for chan_no = 1:nchan
    formatSpec = [formatSpec,'\t%f'];
end
formatSpec = [formatSpec,'%[^\n\r\t]'];

%% Again go through the text file and Extract EEG data
npts    = 10*60*60*1000;
fileID  = fopen(filename,'r');
EEGdata = textscan(fileID, formatSpec, npts,...
    'ReturnOnError', false,'Delimiter', delimiter,'HeaderLines',1);
fclose(fileID);

EEGdata(end)    = [];% Remove last cell
EEGdata         = cell2mat(EEGdata)';% Convert to matrix

srate           = round(1/mean(diff(EEGdata(1,:))));% Calculate srate from time sample series
EEGdata(1,:)    = [];% Remove the first row that contain time sample series

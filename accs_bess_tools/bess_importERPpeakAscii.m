function [ERPdetections] = bess_importERPpeakAscii(filename)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_importERPpeakAscii
%   - To import ERP peak info exported as ASCII from BESS
% 
% Usage: [ERPdetections] = bess_importERPpeakAscii(filename)
% 
% Inputs:
%   filename = [string] name of the ascii file
% 
% Outputs:
%   ERPdetections  = [structure] with following peak and latency info
%                       erp_list    [1 x no of ERPs]
%                       bin_no      [no of detections x 1]
%                       channame    [no of detections x 1]
%                       amplitude   [no of detections x no of ERPs]
%                       latency     [no of detections x no of ERPs]
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Dec 2019; Arun Sasidharan, ABRL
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


%% Read the text file
fileID = fopen(filename,'r');
[filename_header,~] = textscan(fileID, '%[^\n\r]', 100000, 'ReturnOnError', true);
fclose(fileID);
filename_header = filename_header{:};   

%% Extract header and data
headerinfo  = regexp([filename_header{1}],'\t','split');
datainfo    = regexp(filename_header(2:end),'\t','split');
datainfo(cellfun(@(x) length(x),datainfo) == length(headerinfo)) = [];
datainfo    = reshape([datainfo{:}],[length(datainfo{1}),length(datainfo)])';

%% Compile into data structure
ERPdetections.erp_list  = headerinfo(cellfun(@(x) ~isempty(regexp(x,'(µV-ms)', 'once')),headerinfo));
ERPdetections.erp_list  = strrep(ERPdetections.erp_list,'(µV-ms)','');
ERPdetections.bin_no    = datainfo(:,1);
ERPdetections.channame  = datainfo(:,2);
tempdata = str2double(datainfo(:,3:end));
tempdata(:,isnan(sum(tempdata,1))) = [];
ERPdetections.amplitude = tempdata(:,1:2:end);
ERPdetections.latency   = tempdata(:,2:2:end);
